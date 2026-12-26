import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moteur_regles/moteur_regles.dart';
import 'package:repas/appli.dart';
import 'package:repas/donnees/magasin.dart';
import 'package:repas/donnees/modeles.dart';
import 'package:repas/rappels/rappel.dart';
import 'package:repas/rappels/service_rappels.dart';
import 'package:repas/sante/donnees_sante.dart';
import 'package:repas/sante/lecteur_sante.dart';
import 'package:repas/sante/service_sante.dart';

import 'outils.dart';

void main() {
  late DateTime maintenant;
  late DepotMemoire depot;
  setUp(() {
    maintenant = DateTime(2030, 1, 15, 12, 30);
    depot = DepotMemoire();
  });

  Future<Magasin> lancer(
    WidgetTester tester, [
    Etat? etat,
    LecteurSante? lecteur,
    Notificateur? notificateur,
  ]) async {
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
    final sante = ServiceSante(lecteur, maintenant: () => maintenant);
    await tester.pumpWidget(
      AppliRepas(
        magasin: magasin,
        sante: sante,
        rappels: ServiceRappels(notificateur, magasin, sante),
      ),
    );
    await tester.pump();
    return magasin;
  }

  Future<void> toucher(WidgetTester tester, Finder cible) async {
    await tester.ensureVisible(cible);
    await tester.pumpAndSettle();
    await tester.tap(cible);
    await tester.pumpAndSettle();
  }

  // Le profil a aussi un champ « Poids ».
  Future<void> ouvrirPoids(WidgetTester tester) => toucher(
    tester,
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Poids'),
    ),
  );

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
    expect(magasin.etat.objectifPerte, isFalse);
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

  group('Poids', () {
    Etat etatAvec(List<double> kilos, {bool objectif = true}) => Etat(
      profil: profil,
      objectifPerte: objectif,
      pesees: hebdo(DateTime(2030, 1, 14), kilos),
    );

    Future<void> noter(WidgetTester tester, String kg) async {
      await tester.enterText(find.byType(TextField), kg);
      await tester.pump();
      await toucher(tester, find.text('Noter'));
    }

    testWidgets('noter, puis hausse : message neutre', (tester) async {
      final magasin = await lancer(tester);
      await ouvrirPoids(tester);
      expect(find.textContaining('Plus que 4 pesées'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '5');
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Noter'))
            .onPressed,
        isNull,
      );

      await noter(tester, '90,4');
      expect(find.text("C'est noté."), findsOneWidget);
      expect(find.textContaining('Plus que 3 pesées'), findsOneWidget);
      expect(find.text('15 janvier · 90,4 kg'), findsOneWidget);

      maintenant = DateTime(2030, 1, 16, 8);
      await noter(tester, '91');
      expect(find.textContaining("varie d'un jour à l'autre"), findsOneWidget);
      expect(magasin.etat.pesees, hasLength(2));

      await toucher(tester, find.byTooltip('Supprimer la pesée').first);
      expect(magasin.etat.pesees.single.kg, 90.4);
    });

    testWidgets('stable : ajustement proposé, accepté, puis arrêté', (
      tester,
    ) async {
      final magasin = await lancer(tester, etatAvec([90, 90, 90, 90]));
      await ouvrirPoids(tester);
      expect(find.text('Stable'), findsOneWidget);
      await toucher(tester, find.text('Ajuster légèrement'));
      expect(magasin.etat.ajustementAccepte, isTrue);
      expect(find.text('Garder le rythme'), findsNothing);
      await toucher(tester, find.text("Arrêter l'ajustement"));
      expect(magasin.etat.ajustementAccepte, isFalse);
      expect(find.text('Ajuster légèrement'), findsNothing);
    });

    testWidgets('sans objectif, aucun ajustement proposé', (tester) async {
      await lancer(tester, etatAvec([90, 90, 90, 90], objectif: false));
      await ouvrirPoids(tester);
      expect(find.text('Ton poids est stable.'), findsOneWidget);
      expect(find.text('Ajuster légèrement'), findsNothing);
    });

    testWidgets('hausse : une idée à la demande', (tester) async {
      await lancer(tester, etatAvec([90, 90.5, 91, 91.5]));
      await ouvrirPoids(tester);
      expect(find.text('En légère hausse'), findsOneWidget);
      await toucher(tester, find.text('Voir une idée'));
      expect(find.text('Voir une idée'), findsNothing);
    });

    testWidgets("baisse rapide : médecin suggéré dès l'accueil", (
      tester,
    ) async {
      await lancer(tester, etatAvec([90, 88.8, 87.6, 86.4]));
      expect(find.textContaining('médecin'), findsOneWidget);
    });

    testWidgets('chiffres masqués : seule la tendance reste', (tester) async {
      await lancer(tester, etatAvec([90, 89.6, 89.2, 88.8]));
      await toucher(tester, find.text('Réglages'));
      await toucher(tester, find.text('Masquer les chiffres du poids'));
      await ouvrirPoids(tester);
      expect(find.text('En baisse'), findsOneWidget);
      expect(find.textContaining(RegExp(r'\d kg')), findsNothing);
    });

    testWidgets('écriture dans Santé : seulement si autorisée', (tester) async {
      final lecteur = FauxLecteur(const DonneesSante())
        ..ecritureAutorisee = false;
      final magasin = await lancer(tester, null, lecteur);
      await ouvrirPoids(tester);
      await noter(tester, '90');
      expect(lecteur.ecrites, isEmpty);

      await toucher(tester, find.text('Enregistrer aussi dans Santé'));
      expect(magasin.etat.ecrirePoidsSante, isFalse);
      expect(find.textContaining("pas autorisé"), findsOneWidget);

      lecteur.ecritureAutorisee = true;
      await toucher(tester, find.text('Enregistrer aussi dans Santé'));
      await noter(tester, '89,5');
      expect(lecteur.ecrites.single.kg, 89.5);

      await toucher(tester, find.byTooltip('Supprimer la pesée'));
      expect(lecteur.supprimees, hasLength(1));
      expect(magasin.etat.pesees, isEmpty);
    });

    testWidgets('rappel : activer, régler, mettre en pause, effacer', (
      tester,
    ) async {
      final notificateur = FauxNotificateur()..autorise = false;
      final magasin = await lancer(tester, null, null, notificateur);
      await ouvrirPoids(tester);
      await toucher(tester, find.text('Me le rappeler chaque semaine'));
      expect(magasin.etat.rappel.actif, isFalse);
      expect(find.textContaining('ne sont pas autorisées'), findsOneWidget);

      // Laisse le bandeau disparaître.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      notificateur.autorise = true;
      await toucher(tester, find.text('Me le rappeler chaque semaine'));
      expect(find.text('Rappel chaque dimanche à 8 h 00'), findsOneWidget);
      expect(notificateur.programmations.last.first, DateTime(2030, 1, 20, 8));

      await toucher(tester, find.text('Réglages'));
      await toucher(tester, find.text('Chaque jour'));
      expect(magasin.etat.rappel.frequence, FrequenceRappel.jour);
      await toucher(tester, find.text('1 semaine'));
      expect(find.textContaining("en pause jusqu'au 22 janvier"), findsOne);
      expect(notificateur.programmations.last.first, DateTime(2030, 1, 22, 8));
      await toucher(tester, find.text('Reprendre les rappels'));

      await toucher(tester, find.text('Effacer toutes les données'));
      await toucher(tester, find.text('Effacer'));
      expect(notificateur.programmations.last, isEmpty);
    });

    testWidgets('retour après une absence', (tester) async {
      await lancer(
        tester,
        Etat(
          profil: profil,
          repas: [repas('Soupe', heure: DateTime(2030, 1, 5, 20))],
        ),
      );
      expect(find.textContaining('Content de te revoir'), findsOneWidget);
    });
  });

  group('Santé', () {
    final nage = SeanceSante(
      type: 'Natation',
      debut: DateTime(2030, 1, 15, 11),
      fin: DateTime(2030, 1, 15, 11, 40),
      depuisApple: true,
      energieKcal: 400,
    );

    testWidgets('invisible sur un appareil sans Santé', (tester) async {
      await lancer(tester);
      expect(find.textContaining('Santé'), findsNothing);
      expect(find.text('Séances du jour'), findsNothing);
    });

    testWidgets('relier, puis la séance et la nuit changent le conseil', (
      tester,
    ) async {
      final lecteur = FauxLecteur(
        DonneesSante(seances: [nage], sommeil: const Duration(hours: 5)),
      )..aDemander = true;
      await lancer(tester, null, lecteur);
      expect(find.textContaining('après ta séance'), findsNothing);

      await toucher(tester, find.text('Relier Santé'));
      expect(find.text('Relier Santé'), findsNothing);
      expect(find.text('11 h 00 · 40 min'), findsOneWidget);
      expect(find.textContaining('après ta séance'), findsOneWidget);
      expect(find.textContaining('nuit courte'), findsOneWidget);
    });

    testWidgets("sans donnée, l'écran ne suppose rien", (tester) async {
      await lancer(tester, null, FauxLecteur(const DonneesSante()));
      expect(find.text('Pas de données.'), findsOneWidget);
      expect(find.textContaining('nuit courte'), findsNothing);

      await toucher(tester, find.text('Réglages'));
      expect(find.text('Pas de données'), findsNWidgets(2));
      expect(find.textContaining('kcal'), findsNothing);
    });

    testWidgets('le poids lu ne modifie pas le profil', (tester) async {
      final magasin = await lancer(
        tester,
        null,
        FauxLecteur(
          DonneesSante(
            pas: 4200,
            pesees: [Pesee(date: DateTime(2030, 1, 14, 7), kg: 88.25)],
          ),
        ),
      );
      await toucher(tester, find.text('Réglages'));
      expect(find.text('4200'), findsOneWidget);
      await ouvrirPoids(tester);
      expect(find.textContaining('88,'), findsOneWidget);
      expect(find.text('Depuis Santé'), findsOneWidget);
      expect(find.byTooltip('Supprimer la pesée'), findsNothing);
      expect(magasin.etat.profil!.poidsKg, 90);
    });

    testWidgets('lecture impossible : le conseil reste, et on peut réessayer', (
      tester,
    ) async {
      final lecteur = FauxLecteur(DonneesSante(seances: [nage]))
        ..erreur = const SanteVerrouillee();
      await lancer(tester, null, lecteur);
      expect(find.textContaining('verrouillé'), findsOneWidget);
      expect(find.text("D'autres idées"), findsOneWidget);

      lecteur.erreur = null;
      await toucher(tester, find.text('Réessayer'));
      expect(find.text('Natation'), findsOneWidget);
    });

    testWidgets("relit les données au retour dans l'appli", (tester) async {
      final lecteur = FauxLecteur(const DonneesSante());
      await lancer(tester, null, lecteur);
      final avant = lecteur.lectures;
      for (final etat in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(etat);
      }
      await tester.pump();
      expect(lecteur.lectures, avant + 1);
    });
  });
}
