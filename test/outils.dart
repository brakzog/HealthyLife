import 'dart:io';

import 'package:moteur_regles/moteur_regles.dart';
import 'package:repas/donnees/depot.dart';
import 'package:repas/donnees/modeles.dart';
import 'package:repas/rappels/service_rappels.dart';
import 'package:repas/sante/donnees_sante.dart';
import 'package:repas/sante/lecteur_sante.dart';

// Profil fictif. Ne jamais mettre de vraies données de santé ici.
final profil = Profil(sexe: Sexe.homme, age: 40, tailleCm: 180, poidsKg: 90);

Repas repas(
  String texte, {
  TailleRepas taille = TailleRepas.moyen,
  MomentRepas? moment,
  DateTime? heure,
}) => Repas(
  id: texte,
  heure: heure ?? DateTime(2030, 1, 15, 8),
  texte: texte,
  taille: taille,
  moment: moment,
);

/// Dépôt sans fichier, pour les tests d'écrans.
class DepotMemoire implements Depot {
  Etat? enregistre;
  bool enPanne = false;

  @override
  Directory get dossier => throw UnimplementedError();

  @override
  Future<({Etat etat, bool fichierIllisible})> lire() async =>
      (etat: enregistre ?? const Etat(), fichierIllisible: false);

  @override
  Future<void> ecrire(Etat etat) async {
    if (enPanne) throw const FileSystemException('disque plein');
    enregistre = etat;
  }

  @override
  Future<void> effacer() async {
    if (enPanne) throw const FileSystemException('fichier verrouillé');
    enregistre = null;
  }
}

class FauxLecteur implements LecteurSante {
  FauxLecteur(this.donnees);

  DonneesSante donnees;
  bool aDemander = false;
  Exception? erreur;
  int lectures = 0;
  bool ecritureAutorisee = true;
  final ecrites = <Pesee>[];
  final supprimees = <DateTime>[];

  @override
  Future<bool> accesADemander() async => aDemander;

  @override
  Future<void> demanderAcces() async => aDemander = false;

  @override
  Future<DonneesSante> lire(DateTime maintenant) async {
    lectures++;
    final erreur = this.erreur;
    if (erreur != null) throw erreur;
    return donnees;
  }

  @override
  Future<bool> autoriserEcriturePoids() async => ecritureAutorisee;

  @override
  Future<bool> ecrirePesee(Pesee pesee) async {
    if (ecritureAutorisee) ecrites.add(pesee);
    return ecritureAutorisee;
  }

  @override
  Future<bool> supprimerPesee(DateTime jour) async {
    supprimees.add(jour);
    return ecritureAutorisee;
  }
}

class FauxNotificateur implements Notificateur {
  bool autorise = true;
  Exception? erreur;
  final programmations = <List<DateTime>>[];

  @override
  Future<bool> autoriser() async => autorise;

  @override
  Future<void> programmer(List<DateTime> dates, String texte) async {
    final erreur = this.erreur;
    if (erreur != null) throw erreur;
    programmations.add(dates);
  }
}

/// Une pesée par semaine à 7 h, la dernière le [fin].
List<Pesee> hebdo(DateTime fin, List<double> kilos) => [
  for (final (i, kg) in kilos.indexed)
    Pesee(
      date: DateTime(
        fin.year,
        fin.month,
        fin.day - 7 * (kilos.length - 1 - i),
        7,
      ),
      kg: kg,
    ),
];
