import 'package:flutter/material.dart';

import 'appli.dart';
import 'donnees/depot.dart';
import 'donnees/magasin.dart';
import 'sante/lecteur_sante.dart';
import 'sante/service_sante.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final magasin = await Magasin.charger(await Depot.ouvrir());
  runApp(
    AppliRepas(
      magasin: magasin,
      sante: ServiceSante(LecteurSante.pourCetAppareil()),
    ),
  );
}
