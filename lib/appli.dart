import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'donnees/magasin.dart';
import 'ecrans/aujourdhui.dart';
import 'ecrans/poids.dart';
import 'ecrans/premier_lancement.dart';
import 'ecrans/reglages.dart';
import 'rappels/service_rappels.dart';
import 'sante/service_sante.dart';

class AppliRepas extends StatelessWidget {
  const AppliRepas({
    super.key,
    required this.magasin,
    required this.sante,
    required this.rappels,
  });

  final Magasin magasin;
  final ServiceSante sante;
  final ServiceRappels rappels;

  static ThemeData _theme(Brightness luminosite) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Colors.teal,
      brightness: luminosite,
    ),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'HealthyFood',
    locale: const Locale('fr'),
    supportedLocales: const [Locale('fr')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: ListenableBuilder(
      listenable: magasin,
      builder: (context, _) => magasin.etat.profil == null
          ? PremierLancement(magasin: magasin)
          : _Accueil(magasin: magasin, sante: sante, rappels: rappels),
    ),
  );
}

class _Accueil extends StatefulWidget {
  const _Accueil({
    required this.magasin,
    required this.sante,
    required this.rappels,
  });

  final Magasin magasin;
  final ServiceSante sante;
  final ServiceRappels rappels;

  @override
  State<_Accueil> createState() => _AccueilState();
}

class _AccueilState extends State<_Accueil> {
  int _onglet = 0;
  late final AppLifecycleListener _cycle;

  @override
  void initState() {
    super.initState();
    _cycle = AppLifecycleListener(onResume: _actualiser);
    _actualiser();
  }

  void _actualiser() {
    widget.sante.actualiser();
    widget.rappels.actualiser();
  }

  @override
  void dispose() {
    _cycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: switch (_onglet) {
      0 => EcranAujourdhui(magasin: widget.magasin, sante: widget.sante),
      1 => EcranPoids(
        magasin: widget.magasin,
        sante: widget.sante,
        rappels: widget.rappels,
      ),
      _ => EcranReglages(
        magasin: widget.magasin,
        sante: widget.sante,
        rappels: widget.rappels,
      ),
    },
    bottomNavigationBar: NavigationBar(
      selectedIndex: _onglet,
      onDestinationSelected: (index) => setState(() => _onglet = index),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.today), label: "Aujourd'hui"),
        NavigationDestination(
          icon: Icon(Icons.monitor_weight_outlined),
          label: 'Poids',
        ),
        NavigationDestination(icon: Icon(Icons.settings), label: 'Réglages'),
      ],
    ),
  );
}
