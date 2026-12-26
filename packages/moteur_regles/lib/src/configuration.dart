/// Tous les réglages du moteur. Les valeurs par défaut sont des points de
/// départ, à ajuster après utilisation réelle.
class ConfigurationMoteur {
  const ConfigurationMoteur({
    this.facteurBase = 1.2,
    this.partEnergieSeances = 0.5,
    this.deficitKcal = 400,
    this.ajustementKcal = 100,
    this.seuilRepasLeger = 0.75,
    this.seuilRepasComplet = 1.25,
    this.delaiSeanceRecente = const Duration(hours: 2),
    this.seuilNuitCourte = const Duration(hours: 6),
    this.peseesMinTendance = 4,
    this.joursMinTendance = 21,
    this.joursAncienneteMax = 84,
    this.joursTendanceValide = 28,
    this.partStable = 0.002,
    this.partBaisseRapide = 0.01,
  });

  /// Base = métabolisme de repos x ce facteur.
  final double facteurBase;

  /// Part de l'énergie des séances du jour ajoutée au budget.
  final double partEnergieSeances;

  /// Déficit quotidien retiré du budget quand un objectif de perte est actif,
  /// avant application du plancher.
  final double deficitKcal;

  /// Baisse supplémentaire, si l'utilisateur l'accepte quand son poids est
  /// stable.
  final double ajustementKcal;

  /// Le niveau compare la part disponible pour le prochain repas à un repas
  /// moyen (budget / nombre de repas par jour). En dessous de ce rapport, le
  /// repas est léger.
  final double seuilRepasLeger;

  /// Au-dessus de ce rapport, le repas est complet.
  final double seuilRepasComplet;

  /// Une séance terminée depuis moins longtemps que ce délai est récente.
  final Duration delaiSeanceRecente;

  /// Une nuit strictement plus courte que cette durée est courte.
  final Duration seuilNuitCourte;

  /// Il faut ce nombre de pesées, sur cette durée, pour une tendance.
  final int peseesMinTendance;
  final int joursMinTendance;

  /// Les pesées plus anciennes sont ignorées.
  final int joursAncienneteMax;

  /// Sans nouvelle pesée pendant ce délai, la tendance n'est plus à jour.
  final int joursTendanceValide;

  /// Variation par semaine, en part du poids, en dessous de laquelle le poids
  /// est stable.
  final double partStable;

  /// Baisse par semaine, en part du poids, au-delà de laquelle elle est trop
  /// rapide.
  final double partBaisseRapide;
}
