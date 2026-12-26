import 'package:moteur_regles/moteur_regles.dart';

import '../donnees/modeles.dart';

/// Heures de fin des créneaux du petit-déjeuner et du déjeuner.
const _finPetitDejeuner = 11;
const _finDejeuner = 16;

MomentRepas momentSelonHeure(DateTime heure) => switch (heure.hour) {
  < _finPetitDejeuner => MomentRepas.petitDejeuner,
  < _finDejeuner => MomentRepas.dejeuner,
  _ => MomentRepas.diner,
};

/// Prochain repas à conseiller : celui du créneau actuel, ou le suivant s'il
/// est déjà noté. `null` quand le dîner est noté.
MomentRepas? prochainRepas(DateTime maintenant, Iterable<Repas> repasDuJour) {
  var index = momentSelonHeure(maintenant).index;
  for (final repas in repasDuJour) {
    final moment = repas.moment;
    if (moment != null && moment.index >= index) index = moment.index + 1;
  }
  return index < MomentRepas.values.length ? MomentRepas.values[index] : null;
}
