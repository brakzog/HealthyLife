import 'package:moteur_regles/moteur_regles.dart';

import '../donnees/modeles.dart';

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
