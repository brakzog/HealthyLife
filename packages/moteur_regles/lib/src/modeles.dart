enum Sexe { homme, femme }

/// Repas de la journée, dans l'ordre.
enum MomentRepas {
  petitDejeuner,
  dejeuner,
  diner;

  /// Nombre de repas restants dans la journée, celui-ci compris.
  int get repasRestants => values.length - index;
}

enum NiveauRepas { leger, normal, complet }

/// Signaux qui orientent le contenu du repas sans changer son niveau.
enum Signal {
  /// Favoriser protéines et féculents.
  seanceRecente,

  /// Favoriser un repas simple et rassasiant.
  nuitCourte,
}

class Profil {
  Profil({
    required this.sexe,
    required this.age,
    required this.tailleCm,
    required this.poidsKg,
  }) {
    if (age < 18) {
      throw ArgumentError.value(age, 'age', 'Appli réservée aux adultes');
    }
    _verifierPositif(tailleCm, 'tailleCm');
    _verifierPositif(poidsKg, 'poidsKg');
  }

  final Sexe sexe;
  final int age;
  final double tailleCm;
  final double poidsKg;
}

class RepasNote {
  RepasNote({required this.heure, required this.kcal}) {
    _verifierNonNegatif(kcal, 'kcal');
  }

  final DateTime heure;

  /// Estimation des calories du repas.
  final double kcal;
}

class Seance {
  Seance({required this.debut, required this.duree, this.energieKcal}) {
    if (duree.isNegative) {
      throw ArgumentError.value(duree, 'duree', 'Doit être positive ou nulle');
    }
    final energie = energieKcal;
    if (energie != null) _verifierNonNegatif(energie, 'energieKcal');
  }

  final DateTime debut;
  final Duration duree;

  /// `null` si l'énergie est inconnue : la séance ne donne alors aucun bonus.
  final double? energieKcal;

  DateTime get fin => debut.add(duree);
}

/// Budget du jour. Toutes les valeurs sont des estimations en kcal.
class Budget {
  const Budget({
    required this.metabolismeRepos,
    required this.base,
    required this.bonusEffort,
    required this.total,
  });

  final double metabolismeRepos;
  final double base;
  final double bonusEffort;

  /// Budget final, plancher appliqué.
  final double total;
}

class Conseil {
  const Conseil({
    required this.moment,
    required this.niveau,
    required this.signaux,
    required this.raison,
    required this.budget,
    required this.resteKcal,
  });

  final MomentRepas moment;
  final NiveauRepas niveau;
  final Set<Signal> signaux;

  /// Explication en une phrase, sans calories.
  final String raison;

  final Budget budget;

  /// Budget moins repas notés. Peut être négatif.
  final double resteKcal;
}

void _verifierPositif(double valeur, String nom) {
  if (!valeur.isFinite || valeur <= 0) {
    throw ArgumentError.value(valeur, nom, 'Doit être strictement positif');
  }
}

void _verifierNonNegatif(double valeur, String nom) {
  if (!valeur.isFinite || valeur < 0) {
    throw ArgumentError.value(valeur, nom, 'Doit être positif ou nul');
  }
}
