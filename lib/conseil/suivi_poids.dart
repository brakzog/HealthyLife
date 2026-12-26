import 'package:moteur_regles/moteur_regles.dart';

import '../donnees/modeles.dart';

/// Délai avant de proposer à nouveau l'ajustement après une réponse.
const _joursEntrePropositions = 21;

/// Jours sans repas noté avant le message de retour.
const _joursAbsence = 4;

/// Poids, tendance et déficit, à partir des pesées de l'appli et de Santé.
class SuiviPoids {
  SuiviPoids({
    required Etat etat,
    required List<Pesee> peseesSante,
    required DateTime maintenant,
  }) : this._(etat, _uneParJour(peseesSante, etat.pesees), maintenant);

  SuiviPoids._(this._etat, this.pesees, this._maintenant)
    : bilan = analyserPoids(pesees, _maintenant);

  static const _moteur = MoteurRegles();

  final Etat _etat;
  final DateTime _maintenant;

  /// Une pesée par jour, la plus récente d'abord.
  final List<Pesee> pesees;

  final BilanPoids bilan;

  Tendance? get tendance => bilan.tendance;

  double get deficitKcal => _moteur.deficit(
    objectifPerte: _etat.objectifPerte,
    ajustementAccepte: _etat.ajustementAccepte,
    tendance: tendance,
  );

  /// Profil utilisé par le calcul : poids moyen de la tendance s'il y en a une,
  /// sinon celui du profil. Une seule pesée ne change donc pas le conseil.
  Profil get profil {
    final profil = _etat.profil!;
    final poids = tendance?.poidsMoyen;
    if (poids == null) return profil;
    return Profil(
      sexe: profil.sexe,
      age: profil.age,
      tailleCm: profil.tailleCm,
      poidsKg: poids,
    );
  }

  bool get ajustementPossible {
    final reponse = _etat.reponseAjustement;
    return _etat.objectifPerte &&
        !_etat.ajustementAccepte &&
        tendance?.sens == SensTendance.stable &&
        (reponse == null ||
            _maintenant.difference(reponse).inDays >= _joursEntrePropositions);
  }

  /// Garde la dernière pesée de chaque jour. À heure égale, celle de l'appli
  /// passe avant sa copie lue dans Santé.
  static List<Pesee> _uneParJour(List<Pesee> sante, List<Pesee> appli) {
    final parJour = <DateTime, Pesee>{};
    for (final p in [...sante, ...appli]) {
      final jour = DateTime(p.date.year, p.date.month, p.date.day);
      final autre = parJour[jour];
      if (autre == null || !p.date.isBefore(autre.date)) parJour[jour] = p;
    }
    return parJour.values.toList()..sort((a, b) => b.date.compareTo(a.date));
  }
}

/// Vrai si le dernier repas noté date de plusieurs jours.
bool estDeRetour(Iterable<Repas> repas, DateTime maintenant) {
  if (repas.isEmpty) return false;
  final dernier = repas
      .map((r) => r.heure)
      .reduce((a, b) => a.isAfter(b) ? a : b);
  return maintenant.difference(dernier).inDays >= _joursAbsence;
}
