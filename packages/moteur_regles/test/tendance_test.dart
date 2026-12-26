import 'package:moteur_regles/moteur_regles.dart';
import 'package:test/test.dart';

// Valeurs fictives.
final maintenant = DateTime(2030, 3, 31, 12);

/// Une pesée par semaine, la dernière aujourd'hui.
List<Pesee> hebdo(List<double> kilos) => [
  for (final (i, kg) in kilos.indexed)
    Pesee(date: DateTime(2030, 3, 31 - 7 * (kilos.length - 1 - i), 8), kg: kg),
];

BilanPoids analyser(List<Pesee> pesees) => analyserPoids(pesees, maintenant);

SensTendance? sens(List<double> kilos) => analyser(hebdo(kilos)).tendance?.sens;

void main() {
  group('données nécessaires', () {
    test('moins de 4 pesées', () {
      expect(analyser([]).peseesManquantes, 4);
      expect(analyser(hebdo([90, 90, 90])).peseesManquantes, 1);
      expect(analyser(hebdo([90, 90, 90])).tendance, isNull);
    });

    test('4 pesées sur moins de 3 semaines : date à partir de laquelle', () {
      final bilan = analyser([
        for (final jour in [11, 17, 24, 31])
          Pesee(date: DateTime(2030, 3, jour, 8), kg: 90),
      ]);
      expect(bilan.tendance, isNull);
      expect(bilan.possibleLe, DateTime(2030, 4, 1));
    });

    test('exactement 3 semaines, avec changement d\'heure, suffit', () {
      expect(sens([90, 90, 90, 90]), SensTendance.stable);
    });

    test('une seule pesée par jour, la dernière', () {
      final bilan = analyser([
        ...hebdo([90, 90, 90]),
        Pesee(date: DateTime(2030, 3, 31, 9), kg: 91),
      ]);
      expect(bilan.peseesManquantes, 1);

      final corrige = analyser([
        ...hebdo([90, 90, 90, 9]),
        Pesee(date: DateTime(2030, 3, 31, 8, 1), kg: 90),
      ]);
      expect(corrige.tendance!.sens, SensTendance.stable);
    });

    test('pesées anciennes ou futures ignorées, tendance périmée', () {
      expect(
        analyser([
          ...hebdo([90, 90, 90]),
          Pesee(date: DateTime(2029, 12), kg: 90),
          Pesee(date: DateTime(2030, 4, 1), kg: 90),
        ]).tendance,
        isNull,
      );
      final perime = analyserPoids(hebdo([90, 90, 90, 90]), DateTime(2030, 5));
      expect(perime.tendance, isNull);
      expect(perime.peseesManquantes, 1);
    });
  });

  group('sens', () {
    test('hausse, stable, baisse', () {
      expect(sens([90, 90.4, 90.8, 91.2]), SensTendance.hausse);
      expect(sens([90, 90.2, 89.9, 90.1]), SensTendance.stable);
      expect(sens([90, 89.6, 89.2, 88.8]), SensTendance.baisse);
    });

    test('valeurs calculées', () {
      final tendance = analyser(hebdo([90, 89.5, 89, 88.5])).tendance!;
      expect(tendance.kgParSemaine, closeTo(-0.5, 1e-9));
      expect(tendance.poidsMoyen, closeTo(89.25, 1e-9));
    });

    test('plus de 1 % par semaine : baisse rapide', () {
      expect(sens([90, 88.9, 87.8, 86.7]), SensTendance.baisseRapide);
      expect(sens([90, 89.2, 88.4, 87.6]), SensTendance.baisse);
    });

    test('une seule pesée ne suffit pas à déclarer une baisse rapide', () {
      expect(sens([90, 90, 90, 86]), SensTendance.baisseAConfirmer);
      expect(sens([94, 90, 90, 90]), SensTendance.baisseAConfirmer);
    });

    test('la période la plus récente compte', () {
      expect(sens([96, 95, 94, 90, 90, 90, 90]), SensTendance.stable);
    });

    test('pesées quotidiennes', () {
      final bilan = analyser([
        for (var i = 0; i < 40; i++)
          Pesee(
            date: DateTime(2030, 3, 31 - i, 8),
            kg: 90 + i * 0.05 + (i.isEven ? 0.4 : -0.4),
          ),
      ]);
      expect(bilan.tendance!.sens, SensTendance.baisse);
      expect(bilan.tendance!.kgParSemaine, closeTo(-0.35, 0.1));
    });
  });

  group('déficit', () {
    const moteur = MoteurRegles();
    final homme = Profil(sexe: Sexe.homme, age: 40, tailleCm: 180, poidsKg: 90);
    final seance = Seance(
      debut: maintenant,
      duree: const Duration(hours: 1),
      energieKcal: 400,
    );
    double budget(double deficit) =>
        moteur.calculerBudget(homme, [seance], deficitKcal: deficit).total;

    test('seulement avec un objectif de perte', () {
      expect(moteur.deficit(objectifPerte: false), 0);
      expect(moteur.deficit(objectifPerte: false, ajustementAccepte: true), 0);
      expect(moteur.deficit(objectifPerte: true), 400);
      expect(moteur.deficit(objectifPerte: true, ajustementAccepte: true), 500);
    });

    test('supprimé si la baisse est trop rapide', () {
      double pour(List<double> kilos) => moteur.deficit(
        objectifPerte: true,
        ajustementAccepte: true,
        tendance: analyser(hebdo(kilos)).tendance,
      );
      expect(pour([90, 88.9, 87.8, 86.7]), 0);
      expect(pour([90, 90, 90, 86]), 500);
    });

    test('le plancher reste prioritaire', () {
      expect(budget(400), closeTo(1996, 1e-9));
      expect(budget(500), closeTo(1896, 1e-9));
      expect(budget(5000), 1830);
      expect(budget(0), closeTo(2396, 1e-9));
    });
  });

  test('refuse un poids impossible', () {
    expect(() => Pesee(date: maintenant, kg: 0), throwsArgumentError);
    expect(() => Pesee(date: maintenant, kg: double.nan), throwsArgumentError);
  });
}
