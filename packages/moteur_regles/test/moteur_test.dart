import 'package:moteur_regles/moteur_regles.dart';
import 'package:test/test.dart';

// Profils fictifs. Ne jamais mettre de vraies données de santé ici.
final homme = Profil(sexe: Sexe.homme, age: 40, tailleCm: 180, poidsKg: 90);
final femme = Profil(sexe: Sexe.femme, age: 40, tailleCm: 180, poidsKg: 90);

const moteur = MoteurRegles();
final maintenant = DateTime(2030, 1, 15, 19);

RepasNote repas(double kcal, {DateTime? heure}) =>
    RepasNote(heure: heure ?? DateTime(2030, 1, 15, 12), kcal: kcal);

Seance seance({DateTime? debut, int minutes = 60, double? kcal}) => Seance(
  debut: debut ?? DateTime(2030, 1, 15, 9),
  duree: Duration(minutes: minutes),
  energieKcal: kcal,
);

/// Séance d'une heure terminée depuis [ecoule].
Seance termineeDepuis(Duration ecoule) =>
    seance(debut: maintenant.subtract(ecoule + const Duration(hours: 1)));

Conseil conseil({
  MomentRepas moment = MomentRepas.diner,
  List<RepasNote> repas = const [],
  List<Seance> seances = const [],
  Duration? sommeil,
  MoteurRegles moteur = moteur,
}) => moteur.conseiller(
  profil: homme,
  maintenant: maintenant,
  prochainRepas: moment,
  repas: repas,
  seances: seances,
  sommeil: sommeil,
);

void main() {
  group('budget', () {
    test('cas obligatoire sans séance : plancher appliqué', () {
      final budget = moteur.calculerBudget(homme, []);
      expect(budget.metabolismeRepos, 1830);
      expect(budget.base, closeTo(2196, 1e-9));
      expect(budget.bonusEffort, 0);
      expect(budget.total, 1830);
    });

    test('cas obligatoire avec une séance de 400 kcal', () {
      final budget = moteur.calculerBudget(homme, [seance(kcal: 400)]);
      expect(budget.bonusEffort, 200);
      expect(budget.total, closeTo(1996, 1e-9));
    });

    test('formule femme', () {
      expect(moteur.metabolismeRepos(femme), 1664);
    });

    test('additionne les séances, énergie inconnue sans bonus', () {
      final budget = moteur.calculerBudget(homme, [
        seance(kcal: 300),
        seance(),
        seance(kcal: 100),
      ]);
      expect(budget.bonusEffort, 200);
    });

    test('utilise la configuration', () {
      const sansDeficit = MoteurRegles(
        configuration: ConfigurationMoteur(deficitKcal: 0),
      );
      expect(sansDeficit.calculerBudget(homme, []).total, closeTo(2196, 1e-9));
    });
  });

  group('reste du jour', () {
    test('retire les repas du jour', () {
      expect(conseil(repas: [repas(500), repas(600)]).resteKcal, 730);
    });

    test('ignore les repas et séances des autres jours ou à venir', () {
      final c = conseil(
        repas: [
          repas(500, heure: DateTime(2030, 1, 14, 23, 59)),
          repas(500, heure: DateTime(2030, 1, 15, 20)),
        ],
        seances: [
          seance(debut: DateTime(2030, 1, 14, 9), kcal: 400),
          seance(debut: DateTime(2030, 1, 15, 20), kcal: 400),
        ],
      );
      expect(c.resteKcal, 1830);
      expect(c.budget.bonusEffort, 0);
    });

    test('compte un repas pris à minuit pile', () {
      final c = conseil(repas: [repas(500, heure: DateTime(2030, 1, 15))]);
      expect(c.resteKcal, 1330);
    });
  });

  group('niveau', () {
    // Budget 1830, soit un repas moyen de 610 kcal.
    test('normal en début de journée', () {
      final c = conseil(moment: MomentRepas.petitDejeuner);
      expect(c.niveau, NiveauRepas.normal);
    });

    test('léger, normal ou complet au dîner selon le reste', () {
      expect(conseil(repas: [repas(1400)]).niveau, NiveauRepas.leger);
      expect(conseil(repas: [repas(1220)]).niveau, NiveauRepas.normal);
      expect(conseil(repas: [repas(1000)]).niveau, NiveauRepas.complet);
    });

    test('les seuils exacts restent en normal', () {
      expect(conseil(repas: [repas(1372.5)]).niveau, NiveauRepas.normal);
      expect(conseil(repas: [repas(1067.5)]).niveau, NiveauRepas.normal);
    });

    test('tient compte du nombre de repas restants', () {
      final pris = [repas(1000)];
      expect(
        conseil(moment: MomentRepas.dejeuner, repas: pris).niveau,
        NiveauRepas.leger,
      );
      expect(
        conseil(moment: MomentRepas.diner, repas: pris).niveau,
        NiveauRepas.complet,
      );
    });

    test('reste négatif : un vrai repas léger est proposé', () {
      final c = conseil(repas: [repas(3000)]);
      expect(c.resteKcal, -1170);
      expect(c.niveau, NiveauRepas.leger);
      expect(c.raison, startsWith('Un vrai repas'));
    });
  });

  group('signaux', () {
    test('aucun sans données', () {
      expect(conseil().signaux, isEmpty);
    });

    test('séance récente : strictement moins de 2 h', () {
      expect(
        conseil(
          seances: [termineeDepuis(const Duration(minutes: 119))],
        ).signaux,
        {Signal.seanceRecente},
      );
      expect(
        conseil(seances: [termineeDepuis(const Duration(hours: 2))]).signaux,
        isEmpty,
      );
    });

    test('séance en cours : pas terminée, donc pas récente', () {
      final enCours = seance(debut: DateTime(2030, 1, 15, 18, 30));
      expect(conseil(seances: [enCours]).signaux, isEmpty);
    });

    test('séance de la veille finie après minuit : récente, sans bonus', () {
      final c = moteur.conseiller(
        profil: homme,
        maintenant: DateTime(2030, 1, 15, 1),
        prochainRepas: MomentRepas.petitDejeuner,
        seances: [seance(debut: DateTime(2030, 1, 14, 23, 30), kcal: 400)],
      );
      expect(c.signaux, {Signal.seanceRecente});
      expect(c.budget.bonusEffort, 0);
    });

    test('nuit courte : strictement moins de 6 h', () {
      expect(conseil(sommeil: const Duration(hours: 5, minutes: 59)).signaux, {
        Signal.nuitCourte,
      });
      expect(conseil(sommeil: const Duration(hours: 6)).signaux, isEmpty);
    });
  });

  test('raison : une phrase, sans calories ni mot exclu', () {
    final exclus = RegExp(
      'échec|craquage|écart|trich|mauvais|interdit|encore|trop gros|'
      r'saute|jeûn|compens|kcal|calorie|\d',
      caseSensitive: false,
    );
    final niveaux = <NiveauRepas>{};
    for (final kcal in [3000.0, 1220.0, 0.0]) {
      for (final seances in [
        <Seance>[],
        [termineeDepuis(const Duration(hours: 1))],
      ]) {
        for (final sommeil in [null, const Duration(hours: 5)]) {
          final c = conseil(
            repas: [repas(kcal)],
            seances: seances,
            sommeil: sommeil,
          );
          niveaux.add(c.niveau);
          expect(c.raison, isNot(contains(exclus)));
          expect('.'.allMatches(c.raison), hasLength(1));
          expect(c.raison, endsWith('.'));
          expect(c.raison.contains('séance'), seances.isNotEmpty);
          expect(c.raison.contains('nuit courte'), sommeil != null);
        }
      }
    }
    expect(niveaux, NiveauRepas.values.toSet());
  });

  test('refuse les valeurs impossibles', () {
    Profil profil({int age = 40, double taille = 180, double poids = 90}) =>
        Profil(sexe: Sexe.homme, age: age, tailleCm: taille, poidsKg: poids);
    expect(() => profil(age: 17), throwsArgumentError);
    expect(() => profil(taille: 0), throwsArgumentError);
    expect(() => profil(poids: double.nan), throwsArgumentError);
    expect(() => repas(-1), throwsArgumentError);
    expect(() => seance(kcal: -1), throwsArgumentError);
    expect(() => seance(minutes: -1), throwsArgumentError);
  });
}
