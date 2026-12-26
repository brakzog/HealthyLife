import 'dart:io';

import 'package:flutter/services.dart';
import 'package:health/health.dart';
import 'package:moteur_regles/moteur_regles.dart' show Pesee;

import 'donnees_sante.dart';
import 'nettoyage.dart';

/// L'iPhone est verrouillé : les données sont illisibles pour le moment.
class SanteVerrouillee implements Exception {
  const SanteVerrouillee();
}

/// Accès aux données de santé du téléphone.
abstract interface class LecteurSante {
  /// Lecteur de cet appareil, ou `null` s'il n'est pas pris en charge.
  /// Android viendra plus tard, avec Health Connect.
  static LecteurSante? pourCetAppareil() =>
      Platform.isIOS ? LecteurAppleSante(Health()) : null;

  /// Vrai si la demande d'accès n'a jamais été présentée.
  Future<bool> accesADemander();

  /// Présente la demande d'accès. Ne dit pas ce que l'utilisateur a accepté :
  /// iOS ne le communique pas.
  Future<void> demanderAcces();

  /// Lève [SanteVerrouillee] si l'iPhone est verrouillé.
  Future<DonneesSante> lire(DateTime maintenant);

  /// Demande l'autorisation d'enregistrer le poids. Renvoie faux si elle est
  /// refusée.
  Future<bool> autoriserEcriturePoids();

  /// Remplace la pesée enregistrée par l'appli ce jour-là. Renvoie faux en cas
  /// d'échec.
  Future<bool> ecrirePesee(Pesee pesee);

  /// Supprime la pesée enregistrée par l'appli ce jour-là. Celles des autres
  /// applis ne sont jamais touchées.
  Future<bool> supprimerPesee(DateTime jour);
}

class LecteurAppleSante implements LecteurSante {
  LecteurAppleSante(this._sante);

  final Health _sante;
  late final Future<void> _configuration = _sante.configure();

  static const _typesSommeil = [
    HealthDataType.SLEEP_ASLEEP,
    HealthDataType.SLEEP_LIGHT,
    HealthDataType.SLEEP_DEEP,
    HealthDataType.SLEEP_REM,
  ];

  /// Assez pour la tendance.
  static const _joursPesees = 90;

  static const _types = [
    HealthDataType.WORKOUT,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    HealthDataType.STEPS,
    HealthDataType.WEIGHT,
    ..._typesSommeil,
  ];

  @override
  Future<bool> accesADemander() async {
    await _configuration;
    final statut = await _sante.getRequestStatusForAuthorization(_types);
    return statut != HealthAuthorizationRequestStatus.unnecessary;
  }

  @override
  Future<void> demanderAcces() async {
    await _configuration;
    if (!await _sante.requestAuthorization(_types)) {
      throw PlatformException(code: 'DEMANDE_IMPOSSIBLE');
    }
  }

  @override
  Future<DonneesSante> lire(DateTime maintenant) async {
    await _configuration;
    try {
      return await _lire(maintenant);
    } on HealthPlatformException catch (e) {
      if (e.errorCode == HealthErrorCode.deviceLocked) {
        throw const SanteVerrouillee();
      }
      rethrow;
    }
  }

  @override
  Future<bool> autoriserEcriturePoids() async {
    await _configuration;
    const types = [HealthDataType.WEIGHT];
    const acces = [HealthDataAccess.WRITE];
    await _sante.requestAuthorization(types, permissions: acces);
    // Contrairement à la lecture, iOS indique si l'écriture est autorisée.
    return await _sante.hasPermissions(types, permissions: acces) ?? false;
  }

  @override
  Future<bool> ecrirePesee(Pesee pesee) async {
    await supprimerPesee(pesee.date);
    return _sante.writeHealthData(
      value: pesee.kg,
      type: HealthDataType.WEIGHT,
      startTime: pesee.date,
      recordingMethod: RecordingMethod.manual,
    );
  }

  @override
  Future<bool> supprimerPesee(DateTime jour) async {
    await _configuration;
    return _sante.delete(
      type: HealthDataType.WEIGHT,
      startTime: DateTime(jour.year, jour.month, jour.day),
      endTime: DateTime(jour.year, jour.month, jour.day + 1),
    );
  }

  Future<DonneesSante> _lire(DateTime maintenant) async {
    final minuit = DateTime(maintenant.year, maintenant.month, maintenant.day);
    final hier = DateTime(minuit.year, minuit.month, minuit.day - 1);
    final nuit = fenetreNuit(maintenant);

    // Hier compris : une séance finie après minuit reste récente.
    final seances = await _sante.getHealthDataFromTypes(
      types: const [HealthDataType.WORKOUT],
      startTime: hier,
      endTime: maintenant,
    );
    // Pour ces deux totaux, HealthKit retire lui-même les doublons entre la
    // montre et le téléphone.
    final calories = await _sante.getHealthIntervalDataFromTypes(
      types: const [HealthDataType.ACTIVE_ENERGY_BURNED],
      startDate: minuit,
      endDate: maintenant,
      interval: Duration.secondsPerDay,
    );
    final pas = await _sante.getTotalStepsInInterval(minuit, maintenant);
    final poids = await _sante.getHealthDataFromTypes(
      types: const [HealthDataType.WEIGHT],
      startTime: DateTime(minuit.year, minuit.month, minuit.day - _joursPesees),
      endTime: maintenant,
    );
    final sommeil = nuit == null
        ? const <HealthDataPoint>[]
        : await _sante.getHealthDataFromTypes(
            types: _typesSommeil,
            startTime: nuit.debut,
            endTime: nuit.fin,
          );

    return DonneesSante(
      seances: dedoublonnerSeances(seances.map(convertirSeance)),
      caloriesActives: sommeOuNull(calories),
      pas: pas > 0 ? pas : null,
      pesees: poids.map(convertirPesee).toList(),
      sommeil: nuit == null
          ? null
          : dureeSommeil([
              for (final p in sommeil) Periode(p.dateFrom, p.dateTo),
            ], nuit),
    );
  }
}

Pesee convertirPesee(HealthDataPoint point) => Pesee(
  date: point.dateFrom,
  kg: (point.value as NumericHealthValue).numericValue.toDouble(),
);

SeanceSante convertirSeance(HealthDataPoint point) {
  final seance = point.value as WorkoutHealthValue;
  final energie = seance.totalEnergyBurned;
  return SeanceSante(
    type: _nomSeance(seance.workoutActivityType),
    debut: point.dateFrom,
    fin: point.dateTo,
    depuisApple: point.sourceId.startsWith('com.apple.'),
    energieKcal: energie != null && energie > 0 ? energie.toDouble() : null,
  );
}

/// Somme des valeurs, ou `null` s'il n'y en a pas ou si elle est nulle.
double? sommeOuNull(Iterable<HealthDataPoint> points) {
  final somme = points.fold(
    0.0,
    (total, p) => total + (p.value as NumericHealthValue).numericValue,
  );
  return somme > 0 ? somme : null;
}

String _nomSeance(HealthWorkoutActivityType type) => switch (type) {
  HealthWorkoutActivityType.SWIMMING ||
  HealthWorkoutActivityType.SWIMMING_OPEN_WATER ||
  HealthWorkoutActivityType.SWIMMING_POOL => 'Natation',
  HealthWorkoutActivityType.WALKING => 'Marche',
  HealthWorkoutActivityType.RUNNING ||
  HealthWorkoutActivityType.RUNNING_TREADMILL => 'Course',
  HealthWorkoutActivityType.BIKING ||
  HealthWorkoutActivityType.BIKING_STATIONARY => 'Vélo',
  HealthWorkoutActivityType.HIKING => 'Randonnée',
  HealthWorkoutActivityType.TABLE_TENNIS => 'Tennis de table',
  HealthWorkoutActivityType.PICKLEBALL => 'Pickleball',
  HealthWorkoutActivityType.TENNIS => 'Tennis',
  HealthWorkoutActivityType.BADMINTON => 'Badminton',
  HealthWorkoutActivityType.SOCCER => 'Football',
  HealthWorkoutActivityType.YOGA => 'Yoga',
  HealthWorkoutActivityType.PILATES => 'Pilates',
  HealthWorkoutActivityType.ELLIPTICAL => 'Vélo elliptique',
  HealthWorkoutActivityType.ROWING ||
  HealthWorkoutActivityType.ROWING_MACHINE => 'Rameur',
  HealthWorkoutActivityType.STRENGTH_TRAINING ||
  HealthWorkoutActivityType.TRADITIONAL_STRENGTH_TRAINING ||
  HealthWorkoutActivityType.FUNCTIONAL_STRENGTH_TRAINING => 'Musculation',
  _ => 'Séance de sport',
};
