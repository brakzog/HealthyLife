import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'donnees/magasin.dart';
import 'ecrans/aujourdhui.dart';
import 'ecrans/premier_lancement.dart';
import 'ecrans/reglages.dart';

class AppliRepas extends StatelessWidget {
  const AppliRepas({super.key, required this.magasin});

  final Magasin magasin;

  static ThemeData _theme(Brightness luminosite) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.teal,
      brightness: luminosite,
    ),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Repas',
    locale: const Locale('fr'),
    supportedLocales: const [Locale('fr')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: ListenableBuilder(
      listenable: magasin,
      builder: (context, _) => magasin.etat.profil == null
          ? PremierLancement(magasin: magasin)
          : _Accueil(magasin: magasin),
    ),
  );
}

class _Accueil extends StatefulWidget {
  const _Accueil({required this.magasin});

  final Magasin magasin;

  @override
  State<_Accueil> createState() => _AccueilState();
}

class _AccueilState extends State<_Accueil> {
  int _onglet = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: _onglet == 0
        ? EcranAujourdhui(magasin: widget.magasin)
        : EcranReglages(magasin: widget.magasin),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _onglet,
      onDestinationSelected: (index) => setState(() => _onglet = index),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.today), label: "Aujourd'hui"),
        NavigationDestination(icon: Icon(Icons.settings), label: 'Réglages'),
      ],
    ),
  );
}
