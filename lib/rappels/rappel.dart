enum FrequenceRappel { jour, semaine, deuxSemaines }

/// Réglages du rappel de pesée. Désactivé tant que l'utilisateur ne l'a pas
/// demandé ; une fois activé : chaque dimanche matin par défaut.
class Rappel {
  const Rappel({
    this.actif = false,
    this.frequence = FrequenceRappel.semaine,
    this.jourSemaine = DateTime.sunday,
    this.heure = 8,
    this.minute = 0,
    this.pauseJusquau,
  });

  factory Rappel.depuisJson(Map<String, dynamic> json) {
    final pause = json['pauseJusquau'] as String?;
    return Rappel(
      actif: json['actif'] as bool,
      frequence: FrequenceRappel.values.byName(json['frequence'] as String),
      jourSemaine: json['jourSemaine'] as int,
      heure: json['heure'] as int,
      minute: json['minute'] as int,
      pauseJusquau: pause == null ? null : DateTime.parse(pause).toLocal(),
    );
  }

  final bool actif;
  final FrequenceRappel frequence;

  /// De [DateTime.monday] à [DateTime.sunday]. Sans effet pour un rappel
  /// quotidien.
  final int jourSemaine;
  final int heure;
  final int minute;

  /// Aucun rappel avant cette date.
  final DateTime? pauseJusquau;

  bool enPause(DateTime maintenant) =>
      pauseJusquau?.isAfter(maintenant) ?? false;

  Rappel copie({
    bool? actif,
    FrequenceRappel? frequence,
    int? jourSemaine,
    int? heure,
    int? minute,
  }) => Rappel(
    actif: actif ?? this.actif,
    frequence: frequence ?? this.frequence,
    jourSemaine: jourSemaine ?? this.jourSemaine,
    heure: heure ?? this.heure,
    minute: minute ?? this.minute,
    pauseJusquau: pauseJusquau,
  );

  Rappel avecPause(DateTime? jusquau) => Rappel(
    actif: actif,
    frequence: frequence,
    jourSemaine: jourSemaine,
    heure: heure,
    minute: minute,
    pauseJusquau: jusquau,
  );

  Map<String, dynamic> versJson() => {
    'actif': actif,
    'frequence': frequence.name,
    'jourSemaine': jourSemaine,
    'heure': heure,
    'minute': minute,
    'pauseJusquau': pauseJusquau?.toUtc().toIso8601String(),
  };
}

/// Nombre de rappels programmés d'avance. Ils s'arrêtent d'eux-mêmes si l'appli
/// n'est plus ouverte.
const nombreRappels = 12;

/// Dates des prochains rappels, au plus un par jour. Aucun aujourd'hui si la
/// pesée est déjà faite.
List<DateTime> prochainsRappels(
  Rappel rappel,
  DateTime maintenant, {
  required bool peseAujourdhui,
}) {
  if (!rappel.actif) return const [];
  final dates = <DateTime>[];
  for (var i = peseAujourdhui ? 1 : 0; dates.length < nombreRappels; i++) {
    final date = DateTime(
      maintenant.year,
      maintenant.month,
      maintenant.day + i,
      rappel.heure,
      rappel.minute,
    );
    final pause = rappel.pauseJusquau;
    if (date.isAfter(maintenant) &&
        (pause == null || !date.isBefore(pause)) &&
        _jourPrevu(rappel, date)) {
      dates.add(date);
    }
  }
  return dates;
}

bool _jourPrevu(Rappel rappel, DateTime date) => switch (rappel.frequence) {
  FrequenceRappel.jour => true,
  FrequenceRappel.semaine => date.weekday == rappel.jourSemaine,
  FrequenceRappel.deuxSemaines =>
    date.weekday == rappel.jourSemaine && _numeroSemaine(date).isEven,
};

/// Semaines écoulées depuis un lundi fixe : garde le même rythme d'une
/// programmation à l'autre.
int _numeroSemaine(DateTime date) =>
    DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(2024)).inDays ~/
    DateTime.daysPerWeek;
