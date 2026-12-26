import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../conseil/messages.dart';
import '../donnees/magasin.dart';
import '../sante/service_sante.dart';
import 'rappel.dart';

/// Notifications locales du téléphone.
abstract interface class Notificateur {
  /// Notificateur de cet appareil, ou `null` s'il n'est pas pris en charge.
  /// Android viendra plus tard.
  static Notificateur? pourCetAppareil() =>
      Platform.isIOS ? NotificateurApple() : null;

  /// Demande l'autorisation si nécessaire. Renvoie faux si elle est refusée.
  Future<bool> autoriser();

  /// Remplace tous les rappels programmés.
  Future<void> programmer(List<DateTime> dates, String texte);
}

class NotificateurApple implements Notificateur {
  final _plugin = FlutterLocalNotificationsPlugin();

  /// L'autorisation est demandée par [autoriser], pas au démarrage.
  late final Future<void> _initialisation = _plugin.initialize(
    settings: const InitializationSettings(
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestSoundPermission: false,
        requestBadgePermission: false,
      ),
    ),
  );

  @override
  Future<bool> autoriser() async {
    await _initialisation;
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<void> programmer(List<DateTime> dates, String texte) async {
    await _initialisation;
    await _plugin.cancelAllPendingNotifications();
    for (final (id, date) in dates.indexed) {
      await _plugin.zonedSchedule(
        id: id,
        body: texte,
        // Instant précis : l'heure locale est déjà prise en compte par [date].
        scheduledDate: tz.TZDateTime.from(date, tz.UTC),
        notificationDetails: const NotificationDetails(
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexact,
      );
    }
  }
}

/// Garde les rappels programmés en accord avec les réglages et les pesées.
class ServiceRappels {
  ServiceRappels(this._notificateur, this._magasin, this._sante) {
    if (_notificateur == null) return;
    _magasin.addListener(actualiser);
    _sante.addListener(actualiser);
  }

  final Notificateur? _notificateur;
  final Magasin _magasin;
  final ServiceSante _sante;

  bool get disponible => _notificateur != null;

  List<DateTime>? _programmes;
  Future<void> _file = Future.value();

  /// Active le rappel. Renvoie faux si les notifications sont refusées.
  Future<bool> activer() async {
    try {
      if (!(await _notificateur?.autoriser() ?? false)) return false;
    } on Exception catch (e) {
      debugPrint('Autorisation des rappels impossible : $e');
      return false;
    }
    _magasin.changerRappel(_magasin.etat.rappel.copie(actif: true));
    return true;
  }

  /// Reprogramme les rappels si leurs dates ont changé. À appeler aussi à
  /// l'ouverture de l'appli, pour prolonger la série.
  Future<void> actualiser() {
    final notificateur = _notificateur;
    if (notificateur == null) return Future.value();
    final maintenant = _magasin.maintenant();
    final dates = prochainsRappels(
      _magasin.etat.rappel,
      maintenant,
      peseAujourdhui: [
        ..._magasin.etat.pesees,
        ..._sante.donnees.pesees,
      ].any((p) => memeJour(p.date, maintenant)),
    );
    if (listEquals(dates, _programmes)) return _file;
    _programmes = dates;
    return _file = _file.then((_) async {
      try {
        await notificateur.programmer(dates, messageRappel);
      } on Exception catch (e) {
        debugPrint('Programmation des rappels impossible : $e');
        _programmes = null;
      }
    });
  }
}
