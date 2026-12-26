import 'package:moteur_regles/moteur_regles.dart';

// Messages sur le poids, écrits à l'avance (SPEC.md, section 6). Ils ne sont
// jamais générés par l'IA.

const messageRappel =
    "C'est le moment de ta pesée, si tu veux. Une mesure de plus pour affiner "
    'tes conseils.';

const messagePeseeNotee = "C'est noté.";

const messagePeseeEnHausse =
    "C'est noté. Le poids varie d'un jour à l'autre, on regarde la tendance.";

const messageNotificationsRefusees =
    "Les notifications ne sont pas autorisées. Tu peux les activer dans les "
    "réglages de l'iPhone : Notifications, puis HealthyFood.";

const messageRetour = 'Content de te revoir. On repart du prochain repas.';

/// [ajustementPossible] : l'ajustement léger peut être proposé maintenant.
String messageTendance(
  SensTendance sens, {
  required bool objectifPerte,
  required bool ajustementPossible,
}) => switch (sens) {
  SensTendance.hausse =>
    'La tendance monte un peu. On ajuste ensemble : une idée simple pour cette '
        'semaine ?',
  SensTendance.stable =>
    ajustementPossible
        ? 'Ton poids est stable. Tu veux garder le rythme ou ajuster '
              'légèrement ?'
        : 'Ton poids est stable.',
  SensTendance.baisse =>
    objectifPerte
        ? 'La tendance va dans le sens de ton objectif. On continue comme ça.'
        : 'La tendance descend un peu. On suit la suite ensemble.',
  SensTendance.baisseAConfirmer =>
    'La tendance descend nettement. Une pesée de plus permettra de confirmer.',
  SensTendance.baisseRapide =>
    'Ça descend vite. On remonte un peu les portions, et parles-en à ton '
        'médecin.',
};

/// Idées proposées quand la tendance monte, une par semaine.
const ideesSemaine = [
  'Ajoute un légume que tu aimes à ton dîner, trois soirs cette semaine.',
  "Prépare un plat d'avance pour les soirs où tu rentres tard.",
  'Garde des fruits à portée de main pour les petites faims.',
  'Prends le temps de manger à table, sans écran, une fois par jour.',
];

String ideeDeLaSemaine(DateTime jour) {
  final semaines =
      DateTime.utc(
        jour.year,
        jour.month,
        jour.day,
      ).difference(DateTime.utc(2024)).inDays ~/
      DateTime.daysPerWeek;
  return ideesSemaine[semaines % ideesSemaine.length];
}
