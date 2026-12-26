import 'dart:math' as math;

import 'configuration.dart';
import 'modeles.dart';
import 'tendance.dart';

/// Calcule le conseil pour le prochain repas. Sans état ni accès à l'horloge :
/// l'heure courante est toujours fournie par l'appelant.
class MoteurRegles {
  const MoteurRegles({this.configuration = const ConfigurationMoteur()});

  final ConfigurationMoteur configuration;

  /// Formule de Mifflin-St Jeor, en kcal par jour.
  double metabolismeRepos(Profil profil) {
    final constante = switch (profil.sexe) {
      Sexe.homme => 5,
      Sexe.femme => -161,
    };
    return 10 * profil.poidsKg +
        6.25 * profil.tailleCm -
        5 * profil.age +
        constante;
  }

  /// Déficit quotidien : aucun sans objectif de perte, ni si le poids baisse
  /// trop vite.
  double deficit({
    required bool objectifPerte,
    bool ajustementAccepte = false,
    Tendance? tendance,
  }) {
    if (!objectifPerte || tendance?.sens == SensTendance.baisseRapide) return 0;
    return configuration.deficitKcal +
        (ajustementAccepte ? configuration.ajustementKcal : 0);
  }

  /// Budget du jour. [seancesDuJour] doit être sans doublon. [deficitKcal]
  /// vient de [deficit] ; par défaut, celui de la configuration.
  Budget calculerBudget(
    Profil profil,
    Iterable<Seance> seancesDuJour, {
    double? deficitKcal,
  }) {
    final repos = metabolismeRepos(profil);
    final base = repos * configuration.facteurBase;
    final energie = seancesDuJour.fold(
      0.0,
      (total, seance) => total + (seance.energieKcal ?? 0),
    );
    final bonus = energie * configuration.partEnergieSeances;
    return Budget(
      metabolismeRepos: repos,
      base: base,
      bonusEffort: bonus,
      total: math.max(
        repos,
        base + bonus - (deficitKcal ?? configuration.deficitKcal),
      ),
    );
  }

  /// Conseil pour [prochainRepas] à l'heure [maintenant].
  ///
  /// [repas] et [seances] peuvent couvrir plusieurs jours : seuls ceux du jour
  /// comptent dans le budget. Les doublons de séances (montre, téléphone,
  /// applis tierces) doivent avoir été retirés avant l'appel.
  /// [sommeil] vaut `null` en l'absence de données.
  Conseil conseiller({
    required Profil profil,
    required DateTime maintenant,
    required MomentRepas prochainRepas,
    Iterable<RepasNote> repas = const [],
    Iterable<Seance> seances = const [],
    Duration? sommeil,
    double? deficitKcal,
  }) {
    final budget = calculerBudget(
      profil,
      seances.where((s) => _dejaAujourdhui(s.debut, maintenant)),
      deficitKcal: deficitKcal,
    );
    final consomme = repas
        .where((r) => _dejaAujourdhui(r.heure, maintenant))
        .fold(0.0, (total, r) => total + r.kcal);
    final reste = budget.total - consomme;
    final niveau = _niveau(budget.total, reste, prochainRepas.repasRestants);
    final signaux = {
      if (seances.any((s) => _estRecente(s, maintenant))) Signal.seanceRecente,
      if (sommeil != null && sommeil < configuration.seuilNuitCourte)
        Signal.nuitCourte,
    };
    return Conseil(
      moment: prochainRepas,
      niveau: niveau,
      signaux: Set.unmodifiable(signaux),
      raison: _raison(niveau, signaux),
      budget: budget,
      resteKcal: reste,
    );
  }

  /// Un reste négatif donne un repas léger : il y a toujours un repas proposé.
  NiveauRepas _niveau(double budget, double reste, int repasRestants) {
    final repasMoyen = budget / MomentRepas.values.length;
    final rapport = reste / repasRestants / repasMoyen;
    if (rapport < configuration.seuilRepasLeger) return NiveauRepas.leger;
    if (rapport > configuration.seuilRepasComplet) return NiveauRepas.complet;
    return NiveauRepas.normal;
  }

  bool _estRecente(Seance seance, DateTime maintenant) {
    final ecoule = maintenant.difference(seance.fin);
    return !ecoule.isNegative && ecoule < configuration.delaiSeanceRecente;
  }

  String _raison(NiveauRepas niveau, Set<Signal> signaux) {
    final debut = switch (niveau) {
      NiveauRepas.leger =>
        'Un vrai repas en version légère, car tu as déjà bien mangé '
            "aujourd'hui",
      NiveauRepas.normal => 'Un repas normal, dans le rythme de ta journée',
      NiveauRepas.complet =>
        "Un repas complet, car il te reste de la marge aujourd'hui",
    };
    final details = [
      if (signaux.contains(Signal.seanceRecente))
        'avec des protéines et des féculents après ta séance',
      if (signaux.contains(Signal.nuitCourte))
        'simple et rassasiant après une nuit courte',
    ];
    return '${[debut, ...details].join(', ')}.';
  }
}

/// Vrai si [date] est passée et tombe le même jour local que [maintenant].
bool _dejaAujourdhui(DateTime date, DateTime maintenant) {
  final a = date.toLocal();
  final b = maintenant.toLocal();
  return !date.isAfter(maintenant) &&
      a.year == b.year &&
      a.month == b.month &&
      a.day == b.day;
}
