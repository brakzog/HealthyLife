import 'package:moteur_regles/moteur_regles.dart';

import '../donnees/modeles.dart';
import '../rappels/rappel.dart';

String libelleMoment(MomentRepas? moment) => switch (moment) {
  MomentRepas.petitDejeuner => 'Petit-déj.',
  MomentRepas.dejeuner => 'Déjeuner',
  MomentRepas.diner => 'Dîner',
  null => 'En-cas',
};

String libelleNiveau(NiveauRepas niveau) => switch (niveau) {
  NiveauRepas.leger => 'Repas léger',
  NiveauRepas.normal => 'Repas normal',
  NiveauRepas.complet => 'Repas complet',
};

String libelleTaille(TailleRepas taille) => switch (taille) {
  TailleRepas.petit => 'Petit',
  TailleRepas.moyen => 'Moyen',
  TailleRepas.copieux => 'Copieux',
};

String libelleEquipement(Equipement equipement) => switch (equipement) {
  Equipement.cookeo => 'Cookeo',
  Equipement.thermomix => 'Thermomix',
  Equipement.four => 'Four',
};

String libelleHeure(DateTime heure) =>
    '${heure.hour} h ${heure.minute.toString().padLeft(2, '0')}';

String libelleDuree(Duration duree) {
  final minutes = duree.inMinutes;
  return minutes < 60
      ? '$minutes min'
      : '${minutes ~/ 60} h ${(minutes % 60).toString().padLeft(2, '0')}';
}

/// Toujours présenté comme une estimation, arrondi à la dizaine.
String libelleCalories(double kcal) =>
    'environ ${(kcal / 10).round() * 10} kcal (estimation)';

/// Poids saisi, avec une virgule ou un point. `null` s'il n'est pas plausible.
double? lireKg(String texte) {
  final kg = double.tryParse(texte.trim().replaceAll(',', '.'));
  return kg != null && kg >= poidsMin && kg <= poidsMax ? kg : null;
}

const poidsMin = 30.0;
const poidsMax = 300.0;

String libelleKg(double kg) =>
    '${kg.toStringAsFixed(1).replaceAll('.', ',')} kg';

const _jours = [
  'lundi',
  'mardi',
  'mercredi',
  'jeudi',
  'vendredi',
  'samedi',
  'dimanche',
];

const _mois = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

String libelleJour(int jourSemaine) => _jours[jourSemaine - 1];

String libelleDate(DateTime date) =>
    '${date.day == 1 ? '1er' : date.day} ${_mois[date.month - 1]}';

String libelleSens(SensTendance sens) => switch (sens) {
  SensTendance.hausse => 'En légère hausse',
  SensTendance.stable => 'Stable',
  SensTendance.baisse ||
  SensTendance.baisseAConfirmer ||
  SensTendance.baisseRapide => 'En baisse',
};

String libelleTendanceIncomplete(BilanPoids bilan) {
  final date = bilan.possibleLe;
  if (date != null) {
    return 'Une pesée à partir du ${libelleDate(date)} permettra de voir ta '
        'tendance.';
  }
  final n = bilan.peseesManquantes;
  return n == 1
      ? "Plus qu'une pesée pour voir ta tendance."
      : 'Plus que $n pesées pour voir ta tendance, sur au moins 3 semaines.';
}

String libelleFrequence(FrequenceRappel frequence) => switch (frequence) {
  FrequenceRappel.jour => 'Chaque jour',
  FrequenceRappel.semaine => 'Chaque semaine',
  FrequenceRappel.deuxSemaines => 'Toutes les 2 semaines',
};

String libelleRappel(Rappel rappel, DateTime maintenant) {
  if (rappel.enPause(maintenant)) {
    return "Rappel en pause jusqu'au ${libelleDate(rappel.pauseJusquau!)}";
  }
  final heure = libelleHeure(DateTime(0, 1, 1, rappel.heure, rappel.minute));
  final jour = libelleJour(rappel.jourSemaine);
  return switch (rappel.frequence) {
    FrequenceRappel.jour => 'Rappel chaque jour à $heure',
    FrequenceRappel.semaine => 'Rappel chaque $jour à $heure',
    FrequenceRappel.deuxSemaines => 'Rappel un $jour sur deux à $heure',
  };
}
