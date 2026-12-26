import 'donnees_sante.dart';

/// Retire les séances enregistrées plusieurs fois (montre, téléphone, applis
/// tierces).
///
/// Deux séances qui se recouvrent sur au moins la moitié de la plus courte
/// sont le même effort. On garde celle dont l'énergie est connue, puis celle
/// d'Apple, puis la plus longue.
List<SeanceSante> dedoublonnerSeances(Iterable<SeanceSante> seances) {
  final parPreference = seances.toList()..sort(_comparerPreference);
  final gardees = <SeanceSante>[];
  for (final seance in parPreference) {
    if (!gardees.any((g) => _memeEffort(g, seance))) gardees.add(seance);
  }
  return gardees..sort((a, b) => a.debut.compareTo(b.debut));
}

int _comparerPreference(SeanceSante a, SeanceSante b) {
  int vraiDAbord(bool a, bool b) => a == b ? 0 : (a ? -1 : 1);
  final energie = vraiDAbord(a.energieKcal != null, b.energieKcal != null);
  if (energie != 0) return energie;
  final apple = vraiDAbord(a.depuisApple, b.depuisApple);
  if (apple != 0) return apple;
  final duree = b.duree.compareTo(a.duree);
  return duree != 0 ? duree : a.debut.compareTo(b.debut);
}

bool _memeEffort(SeanceSante a, SeanceSante b) {
  final debut = a.debut.isAfter(b.debut) ? a.debut : b.debut;
  final fin = a.fin.isBefore(b.fin) ? a.fin : b.fin;
  final commun = fin.difference(debut);
  final plusCourte = a.duree < b.duree ? a.duree : b.duree;
  return !commun.isNegative && commun * 2 >= plusCourte;
}

/// Heure avant laquelle la nuit n'est pas considérée comme terminée.
const _finNuitMin = 4;

/// Fenêtre de la dernière nuit : de 18 h la veille à 14 h, sans dépasser
/// [maintenant]. `null` tant que la nuit n'est pas terminée : une nuit en cours
/// passerait pour une nuit courte.
Periode? fenetreNuit(DateTime maintenant) {
  if (maintenant.hour < _finNuitMin) return null;
  final jour = DateTime(maintenant.year, maintenant.month, maintenant.day);
  final fin = jour.copyWith(hour: 14);
  return Periode(
    DateTime(jour.year, jour.month, jour.day - 1, 18),
    fin.isBefore(maintenant) ? fin : maintenant,
  );
}

/// Temps de sommeil dans [fenetre]. Les périodes qui se recouvrent, par exemple
/// entre deux applis, ne comptent qu'une fois. `null` sans donnée.
Duration? dureeSommeil(Iterable<Periode> periodes, Periode fenetre) {
  final triees = periodes.toList()..sort((a, b) => a.debut.compareTo(b.debut));
  var total = Duration.zero;
  var compteJusqua = fenetre.debut;
  for (final p in triees) {
    final debut = p.debut.isAfter(compteJusqua) ? p.debut : compteJusqua;
    final fin = p.fin.isBefore(fenetre.fin) ? p.fin : fenetre.fin;
    if (fin.isAfter(debut)) {
      total += fin.difference(debut);
      compteJusqua = fin;
    }
  }
  return total == Duration.zero ? null : total;
}
