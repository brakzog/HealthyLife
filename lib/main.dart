import 'package:flutter/material.dart';

import 'appli.dart';
import 'donnees/depot.dart';
import 'donnees/magasin.dart';
import 'rappels/service_rappels.dart';
import 'sante/lecteur_sante.dart';
import 'sante/service_sante.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final magasin = await Magasin.charger(await Depot.ouvrir());
  final sante = ServiceSante(LecteurSante.pourCetAppareil());
  runApp(
    AppliRepas(
      magasin: magasin,
      sante: sante,
      rappels: ServiceRappels(Notificateur.pourCetAppareil(), magasin, sante),
    ),
  );
}
