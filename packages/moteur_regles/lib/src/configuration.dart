/// Tous les réglages du moteur. Les valeurs par défaut sont des points de
/// départ, à ajuster après utilisation réelle.
class ConfigurationMoteur {
  const ConfigurationMoteur({
    this.facteurBase = 1.2,
    this.partEnergieSeances = 0.5,
    this.deficitKcal = 400,
    this.seuilRepasLeger = 0.75,
    this.seuilRepasComplet = 1.25,
    this.delaiSeanceRecente = const Duration(hours: 2),
    this.seuilNuitCourte = const Duration(hours: 6),
  });

  /// Base = métabolisme de repos x ce facteur.
  final double facteurBase;

  /// Part de l'énergie des séances du jour ajoutée au budget.
  final double partEnergieSeances;

  /// Déficit quotidien retiré du budget, avant application du plancher.
  final double deficitKcal;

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
}
