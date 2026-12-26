import 'package:flutter/foundation.dart';
import 'package:moteur_regles/moteur_regles.dart' show Pesee;

import 'donnees_sante.dart';
import 'lecteur_sante.dart';

enum EtatSante {
  /// Pas de Santé sur cet appareil.
  indisponible,

  /// L'accès n'a pas encore été demandé.
  aDemander,
  lecture,
  lue,
  verrouillee,
  erreur,
}

/// Données de santé en mémoire. Elles ne sont ni enregistrées ni envoyées.
class ServiceSante extends ChangeNotifier {
  ServiceSante(this._lecteur, {this.maintenant = DateTime.now})
    : _etat = _lecteur == null ? EtatSante.indisponible : EtatSante.lecture;

  final LecteurSante? _lecteur;
  final DateTime Function() maintenant;

  EtatSante _etat;
  EtatSante get etat => _etat;

  /// Vide tant que la dernière lecture n'a pas réussi.
  DonneesSante get donnees => _donnees;
  DonneesSante _donnees = const DonneesSante();

  Future<void>? _enCours;
  Future<bool> _ecritures = Future.value(true);

  /// Lit les données si l'accès a déjà été demandé. À appeler à l'ouverture et
  /// au retour dans l'appli : en arrière-plan, l'iPhone peut être verrouillé.
  Future<void> actualiser() => _lancer((lecteur) async {
    if (await lecteur.accesADemander()) return EtatSante.aDemander;
    return _lire(lecteur);
  });

  /// Présente la demande d'accès, puis lit les données.
  Future<void> relier() => _lancer((lecteur) async {
    await lecteur.demanderAcces();
    return _lire(lecteur);
  });

  /// Renvoie faux si l'écriture du poids est refusée ou impossible.
  Future<bool> autoriserEcriturePoids() =>
      _ecrire((lecteur) => lecteur.autoriserEcriturePoids());

  Future<bool> ecrirePesee(Pesee pesee) =>
      _ecrire((lecteur) => lecteur.ecrirePesee(pesee));

  /// Supprime la copie de l'appli dans Santé, puis relit les pesées.
  Future<bool> supprimerPesee(DateTime jour) async {
    final reussi = await _ecrire((lecteur) => lecteur.supprimerPesee(jour));
    // Une lecture déjà en cours a pu voir l'ancienne pesée.
    await _enCours;
    await actualiser();
    return reussi;
  }

  /// Les écritures se suivent dans l'ordre demandé.
  Future<bool> _ecrire(Future<bool> Function(LecteurSante) action) {
    final lecteur = _lecteur;
    if (lecteur == null) return Future.value(false);
    return _ecritures = _ecritures.then((_) => _tenter(lecteur, action));
  }

  Future<bool> _tenter(
    LecteurSante lecteur,
    Future<bool> Function(LecteurSante) action,
  ) async {
    try {
      return await action(lecteur);
    } on Exception catch (e) {
      debugPrint('Écriture dans Santé impossible : ${e.runtimeType}');
      return false;
    }
  }

  Future<EtatSante> _lire(LecteurSante lecteur) async {
    _donnees = await lecteur.lire(maintenant());
    return EtatSante.lue;
  }

  /// Une seule opération à la fois : un appel pendant une autre l'attend.
  Future<void> _lancer(Future<EtatSante> Function(LecteurSante) action) {
    final lecteur = _lecteur;
    if (lecteur == null) return Future.value();
    return _enCours ??= _executer(
      () => action(lecteur),
    ).whenComplete(() => _enCours = null);
  }

  Future<void> _executer(Future<EtatSante> Function() action) async {
    try {
      _etat = await action();
    } on SanteVerrouillee {
      _oublier(EtatSante.verrouillee);
    } on Exception catch (e) {
      // Le type seulement : pas de donnée de santé dans les journaux.
      debugPrint('Lecture de Santé impossible : ${e.runtimeType}');
      _oublier(EtatSante.erreur);
    }
    notifyListeners();
  }

  /// Des données périmées fausseraient le conseil.
  void _oublier(EtatSante etat) {
    _donnees = const DonneesSante();
    _etat = etat;
  }
}
