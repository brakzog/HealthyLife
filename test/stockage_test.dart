import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moteur_regles/moteur_regles.dart';
import 'package:repas/donnees/depot.dart';
import 'package:repas/donnees/magasin.dart';
import 'package:repas/donnees/modeles.dart';
import 'package:repas/rappels/rappel.dart';

import 'outils.dart';

void main() {
  late Directory racine;
  late Depot depot;
  File fichier() => File('${depot.dossier.path}/repas.json');

  setUp(() async {
    racine = await Directory.systemTemp.createTemp('repas_test');
    depot = Depot(Directory('${racine.path}/donnees'));
  });
  tearDown(() => racine.delete(recursive: true));

  test('état vide au premier lancement', () async {
    final lecture = await depot.lire();
    expect(lecture.etat.profil, isNull);
    expect(lecture.fichierIllisible, isFalse);
  });

  test('tout est relu après redémarrage', () async {
    final magasin = await Magasin.charger(depot);
    magasin
      ..changerProfil(profil)
      ..ajouterRepas(
        texte: ' Pâtes ',
        taille: TailleRepas.copieux,
        moment: MomentRepas.dejeuner,
      )
      ..ajouterRepas(texte: 'Pomme', taille: TailleRepas.petit, moment: null)
      ..ajouterFavori(
        const Favori(
          texte: 'Pâtes',
          taille: TailleRepas.copieux,
          moment: MomentRepas.dejeuner,
        ),
      )
      ..changerEquipement({Equipement.cookeo})
      ..changerAffichageCalories(true)
      ..changerObjectifPerte(true)
      ..ajouterPesee(90.4)
      ..changerMasquagePoids(true)
      ..changerEcriturePoidsSante(true)
      ..changerRappel(
        const Rappel(
          actif: true,
          frequence: FrequenceRappel.deuxSemaines,
        ).avecPause(DateTime(2030, 2)),
      )
      ..repondreAjustement(accepte: true)
      ..noterConseil(
        const MoteurRegles().conseiller(
          profil: profil,
          maintenant: DateTime.now(),
          prochainRepas: MomentRepas.diner,
        ),
        utile: true,
      );
    await magasin.enregistrementTermine;

    final relu = (await Magasin.charger(depot)).etat;
    expect(relu.versJson(), magasin.etat.versJson());
    expect(relu.repas.first.texte, 'Pâtes');
    expect(relu.repas.last.moment, isNull);
    expect(relu.profil!.poidsKg, 90);
  });

  for (final (nom, contenu) in [
    ('tronqué', '{"version": 1, "rep'),
    ('de forme inattendue', '[]'),
    ('aux champs manquants', '{"version": 1}'),
    ("d'une version inconnue", '{"version": 99}'),
  ]) {
    test('un fichier $nom est mis de côté, pas perdu', () async {
      await depot.dossier.create(recursive: true);
      await fichier().writeAsString(contenu);

      final magasin = await Magasin.charger(depot);
      expect(magasin.fichierIllisible, isTrue);
      magasin.changerProfil(profil);
      await magasin.enregistrementTermine;

      final aCote = depot.dossier.listSync().whereType<File>().singleWhere(
        (f) => f.path.contains('illisible'),
      );
      expect(aCote.readAsStringSync(), contenu);
      expect((await depot.lire()).etat.profil, isNotNull);
    });
  }

  // Fichier écrit par la version installée avant l'étape 4.
  test('un fichier de la version 1 est repris sans rien perdre', () async {
    await depot.dossier.create(recursive: true);
    await fichier().writeAsString('''
{"version":1,
 "profil":{"sexe":"homme","age":40,"tailleCm":180,"poidsKg":90},
 "repas":[{"id":"a","heure":"2030-01-15T08:00:00.000Z","texte":"Tartines","taille":"moyen","moment":"petitDejeuner"}],
 "favoris":[{"texte":"Pâtes","taille":"copieux","moment":null}],
 "retours":[],
 "equipement":["cookeo"],
 "afficherCalories":true}
''');
    final lecture = await depot.lire();
    expect(lecture.fichierIllisible, isFalse);
    final etat = lecture.etat;
    expect(etat.profil!.poidsKg, 90);
    expect(etat.repas.single.texte, 'Tartines');
    expect(etat.favoris.single.texte, 'Pâtes');
    expect(etat.afficherCalories, isTrue);
    // Le déficit était toujours appliqué : le conseil ne change pas.
    expect(etat.objectifPerte, isTrue);
    expect(etat.pesees, isEmpty);
    expect(etat.rappel.actif, isFalse);

    await depot.ecrire(etat);
    expect((await depot.lire()).etat.versJson(), etat.versJson());
  });

  test('effacer supprime tous les fichiers et garde le dossier', () async {
    final magasin = await Magasin.charger(depot);
    magasin.changerProfil(profil);
    await magasin.enregistrementTermine;
    await File('${depot.dossier.path}/illisible-1.json').writeAsString('x');

    // Une écriture en attente ne doit pas recréer le fichier.
    magasin.changerAffichageCalories(true);
    await magasin.toutEffacer();
    await magasin.enregistrementTermine;

    expect(depot.dossier.existsSync(), isTrue);
    expect(depot.dossier.listSync(), isEmpty);
    expect(magasin.etat.profil, isNull);
  });

  group('magasin', () {
    late DateTime maintenant;
    late DepotMemoire memoire;
    late Magasin magasin;
    setUp(() {
      maintenant = DateTime(2030, 1, 15, 12);
      memoire = DepotMemoire();
      magasin = Magasin(memoire, maintenant: () => maintenant);
    });

    Repas ajouter(String texte) => magasin.ajouterRepas(
      texte: texte,
      taille: TailleRepas.moyen,
      moment: MomentRepas.dejeuner,
    );

    test('ne montre que les repas du jour', () {
      ajouter('Hier');
      maintenant = DateTime(2030, 1, 16, 0, 1);
      ajouter('Nuit');
      expect(magasin.repasDuJour.map((r) => r.texte), ['Nuit']);
    });

    test('supprime puis rétablit un repas', () {
      final premier = ajouter('A');
      ajouter('B');
      magasin.supprimerRepas(premier.id);
      expect(magasin.repasDuJour.map((r) => r.texte), ['B']);
      magasin.enregistrerRepas(premier);
      expect(magasin.etat.repas, hasLength(2));
    });

    test('un favori de même texte est mis à jour, sans doublon', () {
      const f = Favori(texte: 'Pizza', taille: TailleRepas.moyen, moment: null);
      magasin
        ..ajouterFavori(f)
        ..ajouterFavori(
          const Favori(
            texte: 'pizza',
            taille: TailleRepas.copieux,
            moment: null,
          ),
        );
      expect(magasin.etat.favoris.single.taille, TailleRepas.copieux);
      expect(magasin.estFavori(' PIZZA '), isTrue);
    });

    test('un seul avis par repas et par jour', () {
      final conseil = const MoteurRegles().conseiller(
        profil: profil,
        maintenant: maintenant,
        prochainRepas: MomentRepas.diner,
      );
      magasin
        ..noterConseil(conseil, utile: true)
        ..noterConseil(conseil, utile: false);
      expect(magasin.etat.retours.single.utile, isFalse);

      maintenant = maintenant.add(const Duration(days: 1));
      expect(magasin.retourDuJour(MomentRepas.diner), isNull);
      magasin.noterConseil(conseil, utile: true);
      expect(magasin.etat.retours, hasLength(2));
    });

    test('signale un échec puis se rétablit', () async {
      memoire.enPanne = true;
      ajouter('A');
      await magasin.enregistrementTermine;
      expect(magasin.erreurEnregistrement, isTrue);
      expect(magasin.repasDuJour, hasLength(1));

      memoire.enPanne = false;
      ajouter('B');
      await magasin.enregistrementTermine;
      expect(magasin.erreurEnregistrement, isFalse);
      expect(memoire.enregistre!.repas, hasLength(2));
    });

    test('un effacement raté garde les données', () async {
      ajouter('A');
      await magasin.enregistrementTermine;
      memoire.enPanne = true;
      await expectLater(
        magasin.toutEffacer(),
        throwsA(isA<FileSystemException>()),
      );
      expect(magasin.etat.repas, hasLength(1));
    });
  });
}
