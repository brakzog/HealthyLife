import 'dart:math';

import 'package:moteur_regles/moteur_regles.dart';

import '../donnees/modeles.dart';
import 'idees_locales.dart';

const nombreIdees = 3;

/// Idée affichée : un favori de l'utilisateur ou une idée embarquée.
class Proposition {
  Proposition.favori(Favori favori)
    : titre = favori.texte,
      taille = favori.taille,
      estFavori = true,
      dureeMin = null,
      dehors = false;

  Proposition.idee(Idee idee)
    : titre = idee.titre,
      taille = TailleRepas.pourNiveau(idee.niveau),
      estFavori = false,
      dureeMin = idee.dureeMin,
      dehors = idee.dehors;

  final String titre;
  final TailleRepas taille;
  final bool estFavori;
  final int? dureeMin;
  final bool dehors;
}

/// Trois idées adaptées au conseil, dont au plus un favori.
///
/// L'ordre change chaque jour mais reste stable dans la journée. [page]
/// augmente à chaque demande d'autres idées.
List<Proposition> proposerIdees({
  required MomentRepas moment,
  required NiveauRepas niveau,
  required Set<Signal> signaux,
  required Etat etat,
  required Iterable<Repas> repasDuJour,
  required DateTime jour,
  int page = 0,
}) {
  final graine = jour.year * 10000 + jour.month * 100 + jour.day;
  final dejaPris = {for (final r in repasDuJour) r.texte.toLowerCase()};

  final favoris = [
    for (final f in etat.favoris)
      if (f.moment == moment &&
          f.taille.niveau == niveau &&
          !dejaPris.contains(f.texte.toLowerCase()))
        f,
  ]..shuffle(Random(graine));
  final titresFavoris = {for (final f in favoris) f.texte.toLowerCase()};

  final melange = [
    for (final i in ideesLocales)
      if (i.niveau == niveau &&
          i.moments.contains(moment) &&
          (i.equipement == null || etat.equipement.contains(i.equipement)) &&
          !titresFavoris.contains(i.titre.toLowerCase()))
        i,
  ]..shuffle(Random(graine));
  // Les idées qui répondent au plus de signaux passent en premier.
  final idees = [
    for (var n = signaux.length; n >= 0; n--)
      ...melange.where((i) => i.signaux.intersection(signaux).length == n),
  ];

  final places = min(nombreIdees - (favoris.isEmpty ? 0 : 1), idees.length);
  return [
    if (favoris.isNotEmpty) Proposition.favori(favoris[page % favoris.length]),
    for (var n = 0; n < places; n++)
      Proposition.idee(idees[(page * places + n) % idees.length]),
  ];
}
