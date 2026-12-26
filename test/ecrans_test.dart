import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moteur_regles/moteur_regles.dart';
import 'package:repas/appli.dart';
import 'package:repas/donnees/magasin.dart';
import 'package:repas/donnees/modeles.dart';

import 'outils.dart';

void main() {
  late DateTime maintenant;
  late DepotMemoire depot;
  setUp(() {
    maintenant = DateTime(2030, 1, 15, 12, 30);
    depot = DepotMemoire();
  });

  Future<Magasin> lancer(WidgetTester tester, [Etat? etat]) async {
    // Petit iPhone.
    tester.view
      ..physicalSize = const Size(375, 667)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final magasin = Magasin(
      depot,
      etat: etat ?? Etat(profil: profil),
      maintenant: () => maintenant,
    );
    await tester.pumpWidget(AppliRepas(magasin: magasin));
    return magasin;
  }

  Future<void> toucher(WidgetTester tester, Finder cible) async {
    await tester.ensureVisible(cible);
    await tester.pumpAndSettle();
    await tester.tap(cible);
    await tester.pumpAndSettle();
  }

  testWidgets('premier lancement : information lue, puis profil', (
    tester,
  ) async {
    final magasin = await lancer(tester, const Etat());
    expect(find.textContaining('avis médical'), findsOneWidget);

    final commencer = find.text('Commencer');
    await toucher(tester, commencer);
    expect(find.text('Choisis une option'), findsNothing);

    await toucher(tester, find.text("J'ai lu ces informations"));
    await toucher(tester, commencer);
    expect(find.text('Choisis une option'), findsOneWidget);

    await toucher(tester, find.text('Homme'));
    final champs = find.byType(TextFormField);
    await tester.enterText(champs.at(0), '17');
    await tester.enterText(champs.at(1), '180');
    await tester.enterText(champs.at(2), '90,5');
    await toucher(tester, commencer);
    expect(find.text("L'appli est réservée aux adultes"), findsOneWidget);
    expect(magasin.etat.profil, isNull);

    await tester.enterText(champs.at(0), '40');
    await toucher(tester, commencer);
    expect(magasin.etat.profil!.poidsKg, 90.5);
    expect(find.text('Ajouter un repas'), findsOneWidget);
  });

  testWidgets('noter un repas fait passer au suivant, annuler revient', (
    tester,
  ) async {
    final magasin = await lancer(tester);
    ChoiceChip puce(String libelle) =>
        tester.widget(find.widgetWithText(ChoiceChip, libelle));
    expect(puce('Déjeuner').selected, isTrue);

    await toucher(tester, find.text('Ajouter un repas'));
    await tester.enterText(find.byType(TextField), 'Poulet et riz');
    await tester.pump();
    await toucher(tester, find.text('Garder en favori'));
    await toucher(tester, find.text('Enregistrer'));

    expect(magasin.repasDuJour.single.moment, MomentRepas.dejeuner);
    expect(magasin.estFavori('Poulet et riz'), isTrue);
    expect(depot.enregistre!.repas, hasLength(1));
    expect(puce('Dîner').selected, isTrue);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(magasin.repasDuJour, isEmpty);
    expect(puce('Déjeuner').selected, isTrue);
  });

  testWidgets('un favori se note en deux appuis', (tester) async {
    final magasin = await lancer(
      tester,
      Etat(
        profil: profil,
        favoris: const [
          Favori(
            texte: 'Ma salade habituelle',
            taille: TailleRepas.petit,
            moment: null,
          ),
        ],
      ),
    );
    await toucher(tester, find.text('Ajouter un repas'));
    await toucher(tester, find.text('Ma salade habituelle'));
    final note = magasin.repasDuJour.single;
    expect(note.taille, TailleRepas.petit);
    expect(note.moment, MomentRepas.dejeuner);
  });

  testWidgets('une idée préremplit la saisie', (tester) async {
    final magasin = await lancer(tester);
    final carte = find.widgetWithIcon(ListTile, Icons.add).first;
    final titre = ((tester.widget<ListTile>(carte)).title! as Text).data!;
    await toucher(tester, carte);
    await toucher(tester, find.text('Enregistrer'));
    expect(magasin.repasDuJour.single.texte, titre);
  });

  testWidgets('modifier et supprimer un repas', (tester) async {
    final magasin = await lancer(
      tester,
      Etat(
        profil: profil,
        repas: [repas('Tartines', moment: MomentRepas.petitDejeuner)],
      ),
    );
    await toucher(tester, find.text('Tartines'));
    expect(find.text('Modifier le repas'), findsOneWidget);
    await toucher(tester, find.text('Copieux'));
    await toucher(tester, find.text('Enregistrer'));
    expect(magasin.repasDuJour.single.taille, TailleRepas.copieux);
    expect(magasin.repasDuJour.single.heure, DateTime(2030, 1, 15, 8));

    await toucher(tester, find.byTooltip('Supprimer'));
    expect(magasin.repasDuJour, isEmpty);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(magasin.repasDuJour, hasLength(1));
  });

  testWidgets('dîner noté : message, et idées possibles à la demande', (
    tester,
  ) async {
    maintenant = DateTime(2030, 1, 15, 21);
    await lancer(
      tester,
      Etat(
        profil: profil,
        repas: [repas('Soupe', moment: MomentRepas.diner)],
      ),
    );
    expect(find.text('Ton dîner est noté.'), findsOneWidget);
    await toucher(tester, find.widgetWithText(ChoiceChip, 'Dîner'));
    expect(find.text("D'autres idées"), findsOneWidget);
  });

  testWidgets("l'avis est enregistré", (tester) async {
    final magasin = await lancer(tester);
    await toucher(tester, find.text('Pas utile'));
    expect(magasin.etat.retours.single.utile, isFalse);
  });

  testWidgets('calories masquées par défaut, visibles en option', (
    tester,
  ) async {
    await lancer(tester, Etat(profil: profil, repas: [repas('Tartines')]));
    expect(find.textContaining('kcal'), findsNothing);
    await toucher(tester, find.text('Réglages'));
    await toucher(tester, find.text('Afficher les calories'));
    await toucher(tester, find.text("Aujourd'hui"));
    for (final texte in tester.widgetList<Text>(find.textContaining('kcal'))) {
      expect(texte.data, contains('estimation'));
    }
    expect(find.textContaining('kcal'), findsWidgets);
  });

  testWidgets('effacer demande une confirmation', (tester) async {
    final magasin = await lancer(tester);
    await toucher(tester, find.text('Réglages'));
    await toucher(tester, find.text('Effacer toutes les données'));
    await toucher(tester, find.text('Annuler'));
    expect(magasin.etat.profil, isNotNull);

    await toucher(tester, find.text('Effacer toutes les données'));
    await toucher(tester, find.text('Effacer'));
    expect(magasin.etat.profil, isNull);
    expect(find.text('Bienvenue'), findsOneWidget);
  });
}
