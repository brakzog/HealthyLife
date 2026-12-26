import 'package:moteur_regles/moteur_regles.dart';

import '../donnees/modeles.dart';

class Idee {
  const Idee(
    this.titre, {
    required this.niveau,
    required this.moments,
    this.signaux = const {},
    this.equipement,
    this.dureeMin,
    this.dehors = false,
  });

  final String titre;
  final NiveauRepas niveau;
  final Set<MomentRepas> moments;

  /// Signaux auxquels cette idée répond bien.
  final Set<Signal> signaux;

  /// Appareil nécessaire, s'il y en a un.
  final Equipement? equipement;

  final int? dureeMin;

  /// Restaurant, boulangerie ou plat à emporter.
  final bool dehors;
}

const _matin = {MomentRepas.petitDejeuner};
const _midi = {MomentRepas.dejeuner};
const _midiSoir = {MomentRepas.dejeuner, MomentRepas.diner};
const _effort = {Signal.seanceRecente};
const _nuit = {Signal.nuitCourte};
const _effortEtNuit = {Signal.seanceRecente, Signal.nuitCourte};

const ideesLocales = [
  // Petit-déjeuner
  Idee(
    'Yaourt nature, fruit et quelques noix',
    niveau: NiveauRepas.leger,
    moments: _matin,
    dureeMin: 3,
  ),
  Idee(
    'Fromage blanc et fruits rouges',
    niveau: NiveauRepas.leger,
    moments: _matin,
    dureeMin: 3,
  ),
  Idee(
    'Tartine de pain complet et fromage frais',
    niveau: NiveauRepas.leger,
    moments: _matin,
    dureeMin: 5,
  ),
  Idee(
    'Œuf à la coque et mouillettes',
    niveau: NiveauRepas.leger,
    moments: _matin,
    signaux: _nuit,
    dureeMin: 8,
  ),
  Idee(
    "Flocons d'avoine, lait et banane",
    niveau: NiveauRepas.normal,
    moments: _matin,
    signaux: _effortEtNuit,
    dureeMin: 5,
  ),
  Idee(
    'Tartines beurre et confiture, yaourt et fruit',
    niveau: NiveauRepas.normal,
    moments: _matin,
    dureeMin: 5,
  ),
  Idee(
    'Œufs brouillés et pain complet',
    niveau: NiveauRepas.normal,
    moments: _matin,
    signaux: _effortEtNuit,
    dureeMin: 8,
  ),
  Idee(
    'Un croissant de la boulangerie, avec un yaourt et un fruit',
    niveau: NiveauRepas.normal,
    moments: _matin,
    dehors: true,
  ),
  Idee(
    'Œufs, pain complet, fromage et fruit',
    niveau: NiveauRepas.complet,
    moments: _matin,
    signaux: _effortEtNuit,
    dureeMin: 10,
  ),
  Idee(
    'Grand bol de muesli, fromage blanc et fruit',
    niveau: NiveauRepas.complet,
    moments: _matin,
    signaux: _effort,
    dureeMin: 5,
  ),
  Idee(
    'Tartines avocat et œuf, avec un fruit',
    niveau: NiveauRepas.complet,
    moments: _matin,
    signaux: _nuit,
    dureeMin: 10,
  ),

  // Déjeuner et dîner, légers
  Idee(
    'Omelette aux légumes et salade verte',
    niveau: NiveauRepas.leger,
    moments: _midiSoir,
    signaux: _nuit,
    dureeMin: 10,
  ),
  Idee(
    'Soupe de légumes, pain et fromage frais',
    niveau: NiveauRepas.leger,
    moments: _midiSoir,
    dureeMin: 10,
  ),
  Idee(
    'Salade de lentilles, tomates et feta',
    niveau: NiveauRepas.leger,
    moments: _midiSoir,
    signaux: _effortEtNuit,
    dureeMin: 10,
  ),
  Idee(
    'Filet de poisson et courgettes à la poêle',
    niveau: NiveauRepas.leger,
    moments: _midiSoir,
    signaux: _effort,
    dureeMin: 15,
  ),
  Idee(
    'Poisson et légumes au Cookeo',
    niveau: NiveauRepas.leger,
    moments: _midiSoir,
    signaux: _effort,
    equipement: Equipement.cookeo,
    dureeMin: 20,
  ),
  Idee(
    'Velouté de légumes au Thermomix et œuf mollet',
    niveau: NiveauRepas.leger,
    moments: _midiSoir,
    equipement: Equipement.thermomix,
    dureeMin: 30,
  ),
  Idee(
    'Au resto : poisson grillé et légumes',
    niveau: NiveauRepas.leger,
    moments: _midiSoir,
    dehors: true,
  ),
  Idee(
    'À la boulangerie : une salade composée et un petit pain',
    niveau: NiveauRepas.leger,
    moments: _midi,
    dehors: true,
  ),

  // Déjeuner et dîner, normaux
  Idee(
    'Poulet, riz et haricots verts',
    niveau: NiveauRepas.normal,
    moments: _midiSoir,
    signaux: _effort,
    dureeMin: 20,
  ),
  Idee(
    'Pâtes au thon et à la tomate',
    niveau: NiveauRepas.normal,
    moments: _midiSoir,
    signaux: _effortEtNuit,
    dureeMin: 15,
  ),
  Idee(
    'Wok de crevettes, légumes et nouilles',
    niveau: NiveauRepas.normal,
    moments: _midiSoir,
    signaux: _effort,
    dureeMin: 20,
  ),
  Idee(
    'Pommes de terre, jambon et salade',
    niveau: NiveauRepas.normal,
    moments: _midiSoir,
    signaux: _nuit,
    dureeMin: 25,
  ),
  Idee(
    'Saumon et légumes au four, avec du riz',
    niveau: NiveauRepas.normal,
    moments: _midiSoir,
    signaux: _effort,
    equipement: Equipement.four,
    dureeMin: 30,
  ),
  Idee(
    'Curry de pois chiches au Cookeo',
    niveau: NiveauRepas.normal,
    moments: _midiSoir,
    signaux: _nuit,
    equipement: Equipement.cookeo,
    dureeMin: 25,
  ),
  Idee(
    'Risotto aux champignons au Thermomix',
    niveau: NiveauRepas.normal,
    moments: _midiSoir,
    equipement: Equipement.thermomix,
    dureeMin: 30,
  ),
  Idee(
    'À la boulangerie : un sandwich poulet crudités et un fruit',
    niveau: NiveauRepas.normal,
    moments: _midi,
    dehors: true,
  ),
  Idee(
    'Une pizza à partager, avec une grande salade',
    niveau: NiveauRepas.normal,
    moments: _midiSoir,
    dehors: true,
  ),

  // Déjeuner et dîner, complets
  Idee(
    'Steak, pommes de terre sautées et salade, puis un yaourt',
    niveau: NiveauRepas.complet,
    moments: _midiSoir,
    signaux: _effort,
    dureeMin: 25,
  ),
  Idee(
    'Pâtes bolognaise, salade et fruit',
    niveau: NiveauRepas.complet,
    moments: _midiSoir,
    signaux: _effortEtNuit,
    dureeMin: 25,
  ),
  Idee(
    'Riz sauté au poulet et aux œufs, avec des légumes',
    niveau: NiveauRepas.complet,
    moments: _midiSoir,
    signaux: _effortEtNuit,
    dureeMin: 20,
  ),
  Idee(
    'Chili con carne au Cookeo, avec du riz',
    niveau: NiveauRepas.complet,
    moments: _midiSoir,
    signaux: _effortEtNuit,
    equipement: Equipement.cookeo,
    dureeMin: 35,
  ),
  Idee(
    'Gratin de pâtes au jambon et salade',
    niveau: NiveauRepas.complet,
    moments: _midiSoir,
    signaux: _nuit,
    equipement: Equipement.four,
    dureeMin: 35,
  ),
  Idee(
    'Une pizza et une salade',
    niveau: NiveauRepas.complet,
    moments: _midiSoir,
    dehors: true,
  ),
  Idee(
    'Au resto : le plat qui te fait envie, et un dessert à partager',
    niveau: NiveauRepas.complet,
    moments: _midiSoir,
    dehors: true,
  ),
];
