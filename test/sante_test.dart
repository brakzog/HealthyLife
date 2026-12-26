import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:repas/sante/donnees_sante.dart';
import 'package:repas/sante/lecteur_sante.dart';
import 'package:repas/sante/nettoyage.dart';
import 'package:repas/sante/service_sante.dart';

import 'outils.dart';

DateTime h(int heure, [int minute = 0]) => DateTime(2030, 1, 15, heure, minute);
DateTime hier(int heure, [int minute = 0]) =>
    DateTime(2030, 1, 14, heure, minute);

SeanceSante seance(
  DateTime debut,
  DateTime fin, {
  double? kcal,
  bool apple = true,
  String type = 'Natation',
}) => SeanceSante(
  type: type,
  debut: debut,
  fin: fin,
  depuisApple: apple,
  energieKcal: kcal,
);

HealthDataPoint point(
  HealthValue valeur, {
  HealthDataType type = HealthDataType.WORKOUT,
  String source = 'com.apple.health.ABC',
}) => HealthDataPoint(
  uuid: '1',
  value: valeur,
  type: type,
  unit: HealthDataUnit.NO_UNIT,
  dateFrom: h(9),
  dateTo: h(9, 40),
  sourcePlatform: HealthPlatformType.appleHealth,
  sourceDeviceId: '',
  sourceId: source,
  sourceName: '',
);

void main() {
  group('doublons de séances', () {
    test('montre et appli tierce : une seule séance, celle de la montre', () {
      final montre = seance(h(9), h(9, 40), kcal: 300);
      final tierce = seance(h(8, 58), h(9, 41), kcal: 350, apple: false);
      expect(dedoublonnerSeances([tierce, montre]), [montre]);
      expect(dedoublonnerSeances([montre, tierce]), [montre]);
    });

    test("une énergie connue passe avant l'origine", () {
      final montre = seance(h(9), h(9, 40));
      final tierce = seance(h(9), h(9, 40), kcal: 350, apple: false);
      expect(dedoublonnerSeances([montre, tierce]), [tierce]);
    });

    test('garde les séances distinctes, par heure', () {
      final a = seance(h(9), h(10));
      final b = seance(h(10), h(11));
      final c = seance(h(10, 50), h(12));
      expect(dedoublonnerSeances([c, a, b]), [a, b, c]);
    });

    test('trois copies : une seule reste', () {
      expect(
        dedoublonnerSeances([
          for (var i = 0; i < 3; i++)
            seance(h(9, i), h(9, 40 + i), kcal: 300, apple: i == 1),
        ]).single.depuisApple,
        isTrue,
      );
    });
  });

  group('sommeil', () {
    final nuit = fenetreNuit(h(9))!;

    test('additionne les phases sans compter deux fois', () {
      expect(
        dureeSommeil([
          Periode(hier(23), h(3)),
          Periode(h(2), h(4)), // recouvre la précédente
          Periode(h(5), h(6)),
          Periode(h(5, 10), h(5, 20)), // incluse
        ], nuit),
        const Duration(hours: 6),
      );
    });

    test('se limite à la fenêtre', () {
      expect(
        dureeSommeil([Periode(hier(15), hier(19)), Periode(h(8), h(12))], nuit),
        const Duration(hours: 2),
      );
    });

    test('pas de donnée ne veut pas dire nuit courte', () {
      expect(dureeSommeil([], nuit), isNull);
      expect(dureeSommeil([Periode(hier(14), hier(15))], nuit), isNull);
    });

    test('nuit en cours ignorée, sieste après 14 h non comptée', () {
      expect(fenetreNuit(h(3, 59)), isNull);
      expect(fenetreNuit(h(4)), isNotNull);
      expect(fenetreNuit(h(20))!.fin, h(14));
      expect(fenetreNuit(h(20))!.debut, hier(18));
    });
  });

  group('conversion', () {
    WorkoutHealthValue valeur(HealthWorkoutActivityType type, [int? kcal]) =>
        WorkoutHealthValue(workoutActivityType: type, totalEnergyBurned: kcal);

    test('séance de la montre', () {
      final s = convertirSeance(
        point(valeur(HealthWorkoutActivityType.PICKLEBALL, 250)),
      );
      expect(s.type, 'Pickleball');
      expect(s.duree, const Duration(minutes: 40));
      expect(s.energieKcal, 250);
      expect(s.depuisApple, isTrue);
    });

    test('énergie absente ou nulle, type inconnu, appli tierce', () {
      for (final kcal in [null, 0]) {
        final s = convertirSeance(
          point(
            valeur(HealthWorkoutActivityType.CURLING, kcal),
            source: 'com.strava',
          ),
        );
        expect(s.energieKcal, isNull);
        expect(s.type, 'Séance de sport');
        expect(s.depuisApple, isFalse);
      }
    });

    test('un total vide ou nul devient « pas de données »', () {
      HealthDataPoint kcal(double n) => point(
        NumericHealthValue(numericValue: n),
        type: HealthDataType.ACTIVE_ENERGY_BURNED,
      );
      expect(sommeOuNull([]), isNull);
      expect(sommeOuNull([kcal(0)]), isNull);
      expect(sommeOuNull([kcal(100), kcal(20.5)]), 120.5);
    });
  });

  group('service', () {
    late FauxLecteur lecteur;
    late ServiceSante service;
    setUp(() {
      lecteur = FauxLecteur(const DonneesSante(pas: 1200));
      service = ServiceSante(lecteur, maintenant: () => h(12));
    });

    test('sans lecteur : indisponible', () async {
      final s = ServiceSante(null);
      await s.actualiser();
      expect(s.etat, EtatSante.indisponible);
    });

    test("ne lit rien avant la demande d'accès", () async {
      lecteur.aDemander = true;
      await service.actualiser();
      expect(service.etat, EtatSante.aDemander);
      expect(lecteur.lectures, 0);

      await service.relier();
      expect(service.etat, EtatSante.lue);
      expect(service.donnees.pas, 1200);
    });

    test('un échec oublie les anciennes données, puis se rétablit', () async {
      await service.actualiser();
      lecteur.erreur = const SanteVerrouillee();
      await service.actualiser();
      expect(service.etat, EtatSante.verrouillee);
      expect(service.donnees.pas, isNull);

      lecteur.erreur = PlatformException(code: 'X');
      await service.actualiser();
      expect(service.etat, EtatSante.erreur);

      lecteur.erreur = null;
      await service.actualiser();
      expect(service.etat, EtatSante.lue);
    });

    test('deux appels simultanés : une seule lecture', () async {
      await Future.wait([service.actualiser(), service.actualiser()]);
      expect(lecteur.lectures, 1);
    });
  });
}
