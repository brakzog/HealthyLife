import 'package:flutter_test/flutter_test.dart';
import 'package:moteur_regles/moteur_regles.dart';
import 'package:repas/conseil/messages.dart';
import 'package:repas/conseil/suivi_poids.dart';
import 'package:repas/donnees/magasin.dart';
import 'package:repas/donnees/modeles.dart';
import 'package:repas/rappels/rappel.dart';
import 'package:repas/rappels/service_rappels.dart';
import 'package:repas/sante/service_sante.dart';

import 'outils.dart';

// Mardi. Valeurs fictives.
final maintenant = DateTime(2030, 1, 15, 12);

void main() {
  SuiviPoids suivi(
    List<double> kilos, {
    List<Pesee> sante = const [],
    bool objectif = true,
    bool accepte = false,
    DateTime? reponse,
  }) => SuiviPoids(
    etat: Etat(
      profil: profil,
      objectifPerte: objectif,
      ajustementAccepte: accepte,
      reponseAjustement: reponse,
      pesees: hebdo(maintenant, kilos),
    ),
    peseesSante: sante,
    maintenant: maintenant,
  );

  group('suivi', () {
    test('une seule pesée ne change ni le budget ni le déficit', () {
      final s = suivi([70]);
      expect(s.profil.poidsKg, 90);
      expect(s.deficitKcal, 400);
    });

    test('avec une tendance, le poids moyen sert au calcul', () {
      final s = suivi([90, 89.5, 89, 88.5]);
      expect(s.profil.poidsKg, closeTo(89.25, 1e-9));
      expect(s.profil.tailleCm, 180);
    });

    test('Santé et appli réunies, une pesée par jour', () {
      final copie = hebdo(maintenant, [90, 90]);
      final s = suivi(
        [90, 90],
        sante: [
          ...copie,
          ...hebdo(DateTime(2030, 1, 1), [91, 91]),
        ],
      );
      expect(s.pesees, hasLength(4));
      expect(s.pesees.first.date, DateTime(2030, 1, 15, 7));
      // La pesée de l'appli reste supprimable : sa copie ne la remplace pas.
      expect(copie, isNot(contains(s.pesees.first)));
      expect(s.tendance, isNotNull);
    });

    test('ajustement proposé seulement si utile, sans insister', () {
      expect(suivi([90, 90, 90, 90]).ajustementPossible, isTrue);
      expect(suivi([90, 90, 90]).ajustementPossible, isFalse);
      expect(suivi([90, 89, 88.5, 88]).ajustementPossible, isFalse);
      expect(
        suivi([90, 90, 90, 90], objectif: false).ajustementPossible,
        isFalse,
      );
      expect(
        suivi([90, 90, 90, 90], accepte: true).ajustementPossible,
        isFalse,
      );
      bool apres(DateTime reponse) =>
          suivi([90, 90, 90, 90], reponse: reponse).ajustementPossible;
      expect(apres(DateTime(2030, 1, 10)), isFalse);
      expect(apres(DateTime(2029, 12, 20)), isTrue);
    });

    test('baisse trop rapide : plus de déficit', () {
      expect(suivi([90, 88.8, 87.6, 86.4], accepte: true).deficitKcal, 0);
    });

    test('retour après une absence', () {
      bool retour(DateTime heure) =>
          estDeRetour([repas('Soupe', heure: heure)], maintenant);
      expect(estDeRetour([], maintenant), isFalse);
      expect(retour(DateTime(2030, 1, 13)), isFalse);
      expect(retour(DateTime(2030, 1, 10)), isTrue);
    });
  });

  test('aucun mot exclu dans les messages', () {
    final messages = [
      messageRappel,
      messagePeseeNotee,
      messagePeseeEnHausse,
      messageRetour,
      ...ideesSemaine,
      for (final sens in SensTendance.values)
        for (final objectif in [true, false])
          for (final ajustement in [true, false])
            messageTendance(
              sens,
              objectifPerte: objectif,
              ajustementPossible: ajustement,
            ),
    ];
    final exclus = RegExp(
      'échec|craquage|écart|trich|mauvais|interdit|encore|trop gros',
      caseSensitive: false,
    );
    for (final message in messages) {
      expect(message, isNot(matches(exclus)));
    }
  });

  group('dates des rappels', () {
    List<DateTime> dates(Rappel rappel, {bool pese = false}) =>
        prochainsRappels(rappel, maintenant, peseAujourdhui: pese);

    test('désactivé : aucun', () => expect(dates(const Rappel()), isEmpty));

    test('chaque semaine, même jour, même heure', () {
      final d = dates(const Rappel(actif: true));
      expect(d, hasLength(nombreRappels));
      expect(d.first, DateTime(2030, 1, 20, 8));
      expect(d.every((x) => x.weekday == DateTime.sunday && x.hour == 8), true);
    });

    test('au plus un par jour, aucun si la pesée est faite', () {
      const rappel = Rappel(
        actif: true,
        frequence: FrequenceRappel.jour,
        heure: 18,
      );
      expect(dates(rappel).first, DateTime(2030, 1, 15, 18));
      expect(dates(rappel, pese: true).first, DateTime(2030, 1, 16, 18));
      expect(
        dates(rappel).map((d) => (d.month, d.day)).toSet(),
        hasLength(nombreRappels),
      );
    });

    test('toutes les 2 semaines : rythme gardé à chaque ouverture', () {
      const rappel = Rappel(
        actif: true,
        frequence: FrequenceRappel.deuxSemaines,
      );
      final d = dates(rappel);
      expect(
        DateTime.utc(
          d[1].year,
          d[1].month,
          d[1].day,
        ).difference(DateTime.utc(d[0].year, d[0].month, d[0].day)).inDays,
        14,
      );
      final plusTard = prochainsRappels(
        rappel,
        d.first.add(const Duration(days: 1)),
        peseAujourdhui: false,
      );
      expect(plusTard.first, d[1]);
    });

    test('pause', () {
      final d = dates(
        const Rappel(actif: true).avecPause(DateTime(2030, 1, 21)),
      );
      expect(d.first, DateTime(2030, 1, 27, 8));
    });
  });

  test('service : reprogramme au besoin, et réessaie après un échec', () async {
    final notificateur = FauxNotificateur();
    final magasin = Magasin(
      DepotMemoire(),
      etat: Etat(
        profil: profil,
        rappel: const Rappel(actif: true, frequence: FrequenceRappel.jour),
      ),
      maintenant: () => DateTime(2030, 1, 15, 7),
    );
    final service = ServiceRappels(notificateur, magasin, ServiceSante(null));
    await service.actualiser();
    await service.actualiser();
    expect(notificateur.programmations, hasLength(1));

    notificateur.erreur = Exception('refus');
    magasin.ajouterPesee(90);
    await service.actualiser();
    notificateur.erreur = null;
    await service.actualiser();
    expect(notificateur.programmations.last.first, DateTime(2030, 1, 16, 8));
  });
}
