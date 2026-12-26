import 'package:moteur_regles/moteur_regles.dart';

/// Taille indiquée à la saisie, avec une estimation de calories. Valeurs de
/// départ, en attendant l'analyse du texte (SPEC.md, étape 5).
enum TailleRepas {
  petit(350, NiveauRepas.leger),
  moyen(600, NiveauRepas.normal),
  copieux(900, NiveauRepas.complet);

  const TailleRepas(this.kcal, this.niveau);

  final double kcal;
  final NiveauRepas niveau;

  static TailleRepas pourNiveau(NiveauRepas niveau) =>
      values.firstWhere((t) => t.niveau == niveau);
}

enum Equipement { cookeo, thermomix, four }

class Repas {
  const Repas({
    required this.id,
    required this.heure,
    required this.texte,
    required this.taille,
    required this.moment,
  });

  factory Repas.depuisJson(Map<String, dynamic> json) => Repas(
    id: json['id'] as String,
    heure: DateTime.parse(json['heure'] as String).toLocal(),
    texte: json['texte'] as String,
    taille: TailleRepas.values.byName(json['taille'] as String),
    moment: _moment(json['moment']),
  );

  final String id;
  final DateTime heure;
  final String texte;
  final TailleRepas taille;

  /// `null` pour un en-cas.
  final MomentRepas? moment;

  Map<String, dynamic> versJson() => {
    'id': id,
    'heure': heure.toUtc().toIso8601String(),
    'texte': texte,
    'taille': taille.name,
    'moment': moment?.name,
  };
}

class Favori {
  const Favori({
    required this.texte,
    required this.taille,
    required this.moment,
  });

  factory Favori.depuisJson(Map<String, dynamic> json) => Favori(
    texte: json['texte'] as String,
    taille: TailleRepas.values.byName(json['taille'] as String),
    moment: _moment(json['moment']),
  );

  final String texte;
  final TailleRepas taille;

  /// Moment habituel. `null` pour un en-cas.
  final MomentRepas? moment;

  Map<String, dynamic> versJson() => {
    'texte': texte,
    'taille': taille.name,
    'moment': moment?.name,
  };
}

/// Avis « utile » ou « pas utile » sur le conseil d'un repas donné.
class Retour {
  const Retour({
    required this.date,
    required this.moment,
    required this.niveau,
    required this.utile,
  });

  factory Retour.depuisJson(Map<String, dynamic> json) => Retour(
    date: DateTime.parse(json['date'] as String).toLocal(),
    moment: MomentRepas.values.byName(json['moment'] as String),
    niveau: NiveauRepas.values.byName(json['niveau'] as String),
    utile: json['utile'] as bool,
  );

  final DateTime date;
  final MomentRepas moment;
  final NiveauRepas niveau;
  final bool utile;

  Map<String, dynamic> versJson() => {
    'date': date.toUtc().toIso8601String(),
    'moment': moment.name,
    'niveau': niveau.name,
    'utile': utile,
  };
}

/// Tout ce que l'appli enregistre.
class Etat {
  const Etat({
    this.profil,
    this.repas = const [],
    this.favoris = const [],
    this.retours = const [],
    this.equipement = const {},
    this.afficherCalories = false,
  });

  factory Etat.depuisJson(Map<String, dynamic> json) {
    if (json['version'] != version) {
      throw FormatException('Version inconnue : ${json['version']}');
    }
    final profil = json['profil'] as Map<String, dynamic>?;
    return Etat(
      profil: profil == null ? null : _profilDepuisJson(profil),
      repas: _liste(json['repas'], Repas.depuisJson),
      favoris: _liste(json['favoris'], Favori.depuisJson),
      retours: _liste(json['retours'], Retour.depuisJson),
      equipement: {
        for (final nom in json['equipement'] as List<dynamic>)
          Equipement.values.byName(nom as String),
      },
      afficherCalories: json['afficherCalories'] as bool,
    );
  }

  static const version = 1;

  /// `null` tant que le premier lancement n'est pas terminé.
  final Profil? profil;
  final List<Repas> repas;
  final List<Favori> favoris;
  final List<Retour> retours;
  final Set<Equipement> equipement;
  final bool afficherCalories;

  Etat copie({
    Profil? profil,
    List<Repas>? repas,
    List<Favori>? favoris,
    List<Retour>? retours,
    Set<Equipement>? equipement,
    bool? afficherCalories,
  }) => Etat(
    profil: profil ?? this.profil,
    repas: repas ?? this.repas,
    favoris: favoris ?? this.favoris,
    retours: retours ?? this.retours,
    equipement: equipement ?? this.equipement,
    afficherCalories: afficherCalories ?? this.afficherCalories,
  );

  Map<String, dynamic> versJson() {
    final profil = this.profil;
    return {
      'version': version,
      'profil': profil == null
          ? null
          : {
              'sexe': profil.sexe.name,
              'age': profil.age,
              'tailleCm': profil.tailleCm,
              'poidsKg': profil.poidsKg,
            },
      'repas': [for (final r in repas) r.versJson()],
      'favoris': [for (final f in favoris) f.versJson()],
      'retours': [for (final r in retours) r.versJson()],
      'equipement': [for (final e in equipement) e.name],
      'afficherCalories': afficherCalories,
    };
  }
}

Profil _profilDepuisJson(Map<String, dynamic> json) => Profil(
  sexe: Sexe.values.byName(json['sexe'] as String),
  age: json['age'] as int,
  tailleCm: (json['tailleCm'] as num).toDouble(),
  poidsKg: (json['poidsKg'] as num).toDouble(),
);

MomentRepas? _moment(Object? nom) =>
    nom == null ? null : MomentRepas.values.byName(nom as String);

List<T> _liste<T>(Object? json, T Function(Map<String, dynamic>) lire) => [
  for (final element in json as List<dynamic>)
    lire(element as Map<String, dynamic>),
];
