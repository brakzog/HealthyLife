import 'dart:math' as math;

import 'configuration.dart';

class Pesee {
  Pesee({required this.date, required this.kg}) {
    if (!kg.isFinite || kg <= 0) {
      throw ArgumentError.value(kg, 'kg', 'Doit être strictement positif');
    }
  }

  final DateTime date;
  final double kg;
}

enum SensTendance {
  hausse,
  stable,
  baisse,

  /// Baisse au-delà du seuil rapide, mais qui ne tient qu'à une seule pesée.
  baisseAConfirmer,

  /// Baisse trop rapide : le déficit est supprimé.
  baisseRapide,
}

class Tendance {
  const Tendance({
    required this.sens,
    required this.kgParSemaine,
    required this.poidsMoyen,
  });

  final SensTendance sens;

  /// Négatif en cas de baisse.
  final double kgParSemaine;

  /// Poids moyen sur la période, moins variable qu'une pesée isolée.
  final double poidsMoyen;
}

/// Tendance, ou ce qu'il manque pour la calculer.
class BilanPoids {
  const BilanPoids.avecTendance(Tendance this.tendance)
    : peseesManquantes = 0,
      possibleLe = null;

  const BilanPoids.incomplet({required this.peseesManquantes, this.possibleLe})
    : tendance = null;

  final Tendance? tendance;

  /// Nombre minimal de pesées à ajouter pour obtenir une tendance.
  final int peseesManquantes;

  /// Premier jour où une pesée permettra de voir la tendance, quand il y a
  /// assez de pesées mais sur une période trop courte.
  final DateTime? possibleLe;
}

/// Analyse la plus courte période récente qui suffit à calculer une tendance.
/// Une seule pesée compte par jour : la dernière.
BilanPoids analyserPoids(
  Iterable<Pesee> pesees,
  DateTime maintenant, {
  ConfigurationMoteur configuration = const ConfigurationMoteur(),
}) {
  final aujourdhui = _numeroJour(maintenant);
  final parJour = <int, Pesee>{};
  for (final pesee in pesees) {
    final jour = _numeroJour(pesee.date);
    if (pesee.date.isAfter(maintenant) ||
        aujourdhui - jour > configuration.joursAncienneteMax) {
      continue;
    }
    final autre = parJour[jour];
    if (autre == null || pesee.date.isAfter(autre.date)) parJour[jour] = pesee;
  }
  final jours = parJour.keys.toList()..sort();
  final minimum = configuration.peseesMinTendance;
  final duree = configuration.joursMinTendance;

  if (jours.length < minimum) {
    return BilanPoids.incomplet(peseesManquantes: minimum - jours.length);
  }
  if (aujourdhui - jours.last > configuration.joursTendanceValide) {
    return const BilanPoids.incomplet(peseesManquantes: 1);
  }
  if (jours.last - jours.first < duree) {
    final premier = parJour[jours.first]!.date.toLocal();
    return BilanPoids.incomplet(
      peseesManquantes: 1,
      possibleLe: DateTime(premier.year, premier.month, premier.day + duree),
    );
  }

  var debut = jours.length - minimum;
  while (jours.last - jours[debut] < duree) {
    debut--;
  }
  final points = [
    for (final jour in jours.sublist(debut))
      (jour: jour, kg: parJour[jour]!.kg),
  ];
  return BilanPoids.avecTendance(_tendance(points, configuration));
}

typedef _Point = ({int jour, double kg});

Tendance _tendance(List<_Point> points, ConfigurationMoteur configuration) {
  final poidsMoyen = _moyenne(points.map((p) => p.kg));
  final pente = _kgParSemaine(points);
  final rapide = configuration.partBaisseRapide;
  final SensTendance sens;
  if (pente / poidsMoyen < -rapide) {
    // Une seule pesée ne doit jamais changer le conseil : la baisse doit
    // rester rapide quelle que soit la pesée retirée.
    final confirmee = [
      for (var i = 0; i < points.length; i++)
        _kgParSemaine([...points]..removeAt(i)),
    ].every((p) => p / poidsMoyen < -rapide);
    sens = confirmee
        ? SensTendance.baisseRapide
        : SensTendance.baisseAConfirmer;
  } else if (pente.abs() / poidsMoyen <= configuration.partStable) {
    sens = SensTendance.stable;
  } else {
    sens = pente > 0 ? SensTendance.hausse : SensTendance.baisse;
  }
  return Tendance(sens: sens, kgParSemaine: pente, poidsMoyen: poidsMoyen);
}

/// Pente de la droite des moindres carrés.
double _kgParSemaine(List<_Point> points) {
  final jourMoyen = _moyenne(points.map((p) => p.jour.toDouble()));
  final kgMoyen = _moyenne(points.map((p) => p.kg));
  var produit = 0.0;
  var carre = 0.0;
  for (final p in points) {
    produit += (p.jour - jourMoyen) * (p.kg - kgMoyen);
    carre += math.pow(p.jour - jourMoyen, 2);
  }
  return produit / carre * DateTime.daysPerWeek;
}

double _moyenne(Iterable<double> valeurs) =>
    valeurs.reduce((a, b) => a + b) / valeurs.length;

/// Numéro du jour local, insensible aux changements d'heure.
int _numeroJour(DateTime date) {
  final d = date.toLocal();
  return DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
}
