import 'package:moteur_regles/moteur_regles.dart' show Pesee;

/// Séance lue dans Santé.
class SeanceSante {
  const SeanceSante({
    required this.type,
    required this.debut,
    required this.fin,
    required this.depuisApple,
    this.energieKcal,
  });

  /// Nom affiché, par exemple « Natation ».
  final String type;
  final DateTime debut;
  final DateTime fin;

  /// Vrai si la séance vient de la montre ou de l'iPhone, et non d'une appli
  /// tierce.
  final bool depuisApple;

  /// `null` si l'énergie est inconnue.
  final double? energieKcal;

  Duration get duree => fin.difference(debut);
}

class Periode {
  const Periode(this.debut, this.fin);

  final DateTime debut;
  final DateTime fin;
}

/// Données lues à un instant donné. `null` signifie toujours « pas de
/// données » : iOS n'indique pas si la lecture a été refusée.
class DonneesSante {
  const DonneesSante({
    this.seances = const [],
    this.caloriesActives,
    this.pas,
    this.pesees = const [],
    this.sommeil,
  });

  /// Séances d'hier et d'aujourd'hui, sans doublon, dans l'ordre.
  final List<SeanceSante> seances;

  /// Calories actives et pas du jour.
  final double? caloriesActives;
  final int? pas;

  /// Pesées des derniers mois, toutes sources confondues.
  final List<Pesee> pesees;

  /// Durée de sommeil de la dernière nuit.
  final Duration? sommeil;
}
