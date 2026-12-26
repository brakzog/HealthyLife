import 'package:flutter_test/flutter_test.dart';
import 'package:moteur_regles/moteur_regles.dart';
import 'package:repas/conseil/idees_locales.dart';
import 'package:repas/conseil/prochain_repas.dart';
import 'package:repas/conseil/proposer_idees.dart';
import 'package:repas/donnees/modeles.dart';

import 'outils.dart';

final jour = DateTime(2030, 1, 15);

List<Proposition> proposer({
  MomentRepas moment = MomentRepas.diner,
  NiveauRepas niveau = NiveauRepas.normal,
  Set<Signal> signaux = const {},
  Etat etat = const Etat(),
  List<Repas> repasDuJour = const [],
  int page = 0,
}) => proposerIdees(
  moment: moment,
  niveau: niveau,
  signaux: signaux,
  etat: etat,
  repasDuJour: repasDuJour,
  jour: jour,
  page: page,
);

List<String> titres(List<Proposition> idees) => [
  for (final i in idees) i.titre,
];

void main() {
  group('prochain repas', () {
    MomentRepas? prochain(int heure, [List<MomentRepas?> notes = const []]) =>
        prochainRepas(DateTime(2030, 1, 15, heure), [
          for (final m in notes) repas('Test', moment: m),
        ]);

    test("suit l'heure", () {
      expect(prochain(8), MomentRepas.petitDejeuner);
      expect(prochain(11), MomentRepas.dejeuner);
      expect(prochain(16), MomentRepas.diner);
    });

    test('passe au suivant quand le repas est noté', () {
      expect(prochain(8, [MomentRepas.petitDejeuner]), MomentRepas.dejeuner);
      expect(prochain(12, [MomentRepas.petitDejeuner]), MomentRepas.dejeuner);
      expect(prochain(20, [MomentRepas.diner]), isNull);
    });

    test("un en-cas ne remplace pas un repas", () {
      expect(prochain(12, [null]), MomentRepas.dejeuner);
    });
  });

  group('idées', () {
    test('trois idées distinctes sans équipement, dans tous les cas', () {
      for (final moment in MomentRepas.values) {
        for (final niveau in NiveauRepas.values) {
          for (var page = 0; page < 5; page++) {
            final idees = proposer(moment: moment, niveau: niveau, page: page);
            expect(
              titres(idees).toSet(),
              hasLength(3),
              reason: '$moment $niveau page $page',
            );
          }
        }
      }
    });

    test("stables dans la journée, différentes à la page suivante", () {
      expect(titres(proposer()), titres(proposer()));
      expect(titres(proposer()), isNot(titres(proposer(page: 1))));
    });

    test("un appareil absent n'est jamais proposé", () {
      Set<String> toutes(Etat etat) => {
        for (var page = 0; page < 20; page++)
          ...titres(proposer(etat: etat, page: page)),
      };
      const curry = 'Curry de pois chiches au Cookeo';
      expect(toutes(const Etat()), isNot(contains(curry)));
      expect(
        toutes(const Etat(equipement: {Equipement.cookeo})),
        contains(curry),
      );
    });

    test('les signaux passent en premier', () {
      final idees = titres(proposer(signaux: {Signal.seanceRecente}));
      for (final idee in ideesLocales.where((i) => idees.contains(i.titre))) {
        expect(idee.signaux, contains(Signal.seanceRecente));
      }
    });

    test('un favori adapté est proposé, sauf si déjà pris', () {
      const etat = Etat(
        favoris: [
          Favori(
            texte: 'Mon plat',
            taille: TailleRepas.moyen,
            moment: MomentRepas.diner,
          ),
          Favori(
            texte: 'Trop tôt',
            taille: TailleRepas.moyen,
            moment: MomentRepas.petitDejeuner,
          ),
          Favori(
            texte: 'Autre niveau',
            taille: TailleRepas.copieux,
            moment: MomentRepas.diner,
          ),
        ],
      );
      final idees = proposer(etat: etat);
      expect(idees, hasLength(3));
      expect(idees.where((i) => i.estFavori).single.titre, 'Mon plat');

      final apres = proposer(etat: etat, repasDuJour: [repas('mon plat')]);
      expect(apres, hasLength(3));
      expect(apres.where((i) => i.estFavori), isEmpty);
    });

    test('un favori identique à une idée ne fait pas doublon', () {
      const titre = 'Pâtes au thon et à la tomate';
      const etat = Etat(
        favoris: [
          Favori(
            texte: titre,
            taille: TailleRepas.moyen,
            moment: MomentRepas.diner,
          ),
        ],
      );
      for (var page = 0; page < 10; page++) {
        final idees = titres(proposer(etat: etat, page: page));
        expect(idees.where((t) => t == titre), hasLength(1));
      }
    });

    test('aucun mot exclu', () {
      final exclus = RegExp(
        'échec|craquage|écart|trich|mauvais|interdit|encore|trop gros',
        caseSensitive: false,
      );
      for (final idee in ideesLocales) {
        expect(idee.titre, isNot(contains(exclus)));
      }
    });
  });
}
