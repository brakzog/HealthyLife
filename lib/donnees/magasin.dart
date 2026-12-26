import 'package:flutter/foundation.dart';
import 'package:moteur_regles/moteur_regles.dart';

import '../rappels/rappel.dart';
import 'depot.dart';
import 'modeles.dart';

/// État de l'appli en mémoire, enregistré à chaque modification.
class Magasin extends ChangeNotifier {
  Magasin(
    this._depot, {
    this._etat = const Etat(),
    this.fichierIllisible = false,
    this.maintenant = DateTime.now,
  });

  static Future<Magasin> charger(
    Depot depot, {
    DateTime Function() maintenant = DateTime.now,
  }) async {
    final lecture = await depot.lire();
    return Magasin(
      depot,
      etat: lecture.etat,
      fichierIllisible: lecture.fichierIllisible,
      maintenant: maintenant,
    );
  }

  final Depot _depot;
  final DateTime Function() maintenant;

  /// Vrai si les données précédentes n'ont pas pu être lues au démarrage.
  final bool fichierIllisible;

  Etat _etat;
  Etat get etat => _etat;

  /// Vrai si la dernière modification n'a pas pu être enregistrée.
  bool get erreurEnregistrement => _erreurEnregistrement;
  bool _erreurEnregistrement = false;

  Future<void> _file = Future.value();
  int _compteur = 0;

  /// Se termine quand toutes les écritures demandées sont faites.
  Future<void> get enregistrementTermine => _file;

  List<Repas> get repasDuJour {
    final jour = maintenant();
    return _etat.repas.where((r) => memeJour(r.heure, jour)).toList()
      ..sort((a, b) => a.heure.compareTo(b.heure));
  }

  Repas ajouterRepas({
    required String texte,
    required TailleRepas taille,
    required MomentRepas? moment,
  }) {
    final heure = maintenant();
    final repas = Repas(
      id: '${heure.microsecondsSinceEpoch}-${_compteur++}',
      heure: heure,
      texte: texte.trim(),
      taille: taille,
      moment: moment,
    );
    _modifier(_etat.copie(repas: [..._etat.repas, repas]));
    return repas;
  }

  /// Remplace le repas de même identifiant, ou le rétablit s'il a été supprimé.
  void enregistrerRepas(Repas repas) {
    _modifier(
      _etat.copie(
        repas: [
          for (final r in _etat.repas)
            if (r.id != repas.id) r,
          repas,
        ],
      ),
    );
  }

  void supprimerRepas(String id) {
    _modifier(
      _etat.copie(repas: _etat.repas.where((r) => r.id != id).toList()),
    );
  }

  bool estFavori(String texte) =>
      _etat.favoris.any((f) => _cle(f.texte) == _cle(texte));

  /// Ajoute le favori, ou met à jour celui qui a le même texte.
  void ajouterFavori(Favori favori) {
    _modifier(_etat.copie(favoris: [..._sansFavori(favori.texte), favori]));
  }

  void supprimerFavori(String texte) {
    _modifier(_etat.copie(favoris: _sansFavori(texte)));
  }

  /// Avis déjà donné aujourd'hui sur le conseil de ce repas.
  Retour? retourDuJour(MomentRepas moment) => _etat.retours
      .where((r) => r.moment == moment && memeJour(r.date, maintenant()))
      .firstOrNull;

  /// Un seul avis par repas et par jour : le dernier remplace le précédent.
  void noterConseil(Conseil conseil, {required bool utile}) {
    final precedent = retourDuJour(conseil.moment);
    _modifier(
      _etat.copie(
        retours: [
          for (final r in _etat.retours)
            if (!identical(r, precedent)) r,
          Retour(
            date: maintenant(),
            moment: conseil.moment,
            niveau: conseil.niveau,
            utile: utile,
          ),
        ],
      ),
    );
  }

  void changerProfil(Profil profil) => _modifier(_etat.copie(profil: profil));

  void changerEquipement(Set<Equipement> equipement) =>
      _modifier(_etat.copie(equipement: equipement));

  void changerAffichageCalories(bool afficher) =>
      _modifier(_etat.copie(afficherCalories: afficher));

  /// Changer d'objectif annule l'ajustement en cours.
  void changerObjectifPerte(bool actif) =>
      _modifier(_etat.copie(objectifPerte: actif, ajustementAccepte: false));

  /// Note la pesée du jour. Elle remplace celle déjà saisie le même jour.
  Pesee ajouterPesee(double kg) {
    final pesee = Pesee(date: maintenant(), kg: kg);
    _modifier(_etat.copie(pesees: [..._sansPesee(pesee.date), pesee]));
    return pesee;
  }

  void supprimerPesee(DateTime jour) =>
      _modifier(_etat.copie(pesees: _sansPesee(jour)));

  void changerMasquagePoids(bool masquer) =>
      _modifier(_etat.copie(masquerPoids: masquer));

  void changerEcriturePoidsSante(bool ecrire) =>
      _modifier(_etat.copie(ecrirePoidsSante: ecrire));

  void changerRappel(Rappel rappel) => _modifier(_etat.copie(rappel: rappel));

  void repondreAjustement({required bool accepte}) => _modifier(
    _etat.copie(ajustementAccepte: accepte, reponseAjustement: maintenant()),
  );

  /// Efface tout, sur l'appareil puis en mémoire. Lève une exception si les
  /// fichiers n'ont pas pu être supprimés.
  Future<void> toutEffacer() async {
    final effacement = _file.then((_) => _depot.effacer());
    _file = effacement.catchError((Object _) {});
    await effacement;
    _etat = const Etat();
    _erreurEnregistrement = false;
    notifyListeners();
  }

  void _modifier(Etat etat) {
    _etat = etat;
    notifyListeners();
    _file = _file.then((_) => _ecrire(etat));
  }

  Future<void> _ecrire(Etat etat) async {
    var erreur = false;
    try {
      await _depot.ecrire(etat);
    } on Exception catch (e) {
      debugPrint('Enregistrement impossible : $e');
      erreur = true;
    }
    if (erreur != _erreurEnregistrement) {
      _erreurEnregistrement = erreur;
      notifyListeners();
    }
  }

  List<Favori> _sansFavori(String texte) => [
    for (final f in _etat.favoris)
      if (_cle(f.texte) != _cle(texte)) f,
  ];

  List<Pesee> _sansPesee(DateTime jour) => [
    for (final p in _etat.pesees)
      if (!memeJour(p.date, jour)) p,
  ];

  static String _cle(String texte) => texte.trim().toLowerCase();
}

bool memeJour(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
