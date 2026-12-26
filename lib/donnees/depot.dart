import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'modeles.dart';

/// Lit et écrit l'état dans un fichier JSON, sur l'appareil uniquement.
class Depot {
  Depot(this.dossier);

  /// Sur iOS, ce dossier est exclu de la sauvegarde iCloud par
  /// ios/Runner/AppDelegate.swift : garder le même chemin des deux côtés.
  static Future<Depot> ouvrir() async {
    final support = await getApplicationSupportDirectory();
    return Depot(Directory('${support.path}/donnees'));
  }

  final Directory dossier;

  File get _fichier => File('${dossier.path}/repas.json');

  /// Renvoie l'état enregistré, ou un état vide au premier lancement.
  ///
  /// Un fichier illisible est mis de côté, jamais écrasé.
  Future<({Etat etat, bool fichierIllisible})> lire() async {
    if (!await _fichier.exists()) {
      return (etat: const Etat(), fichierIllisible: false);
    }
    final octets = await _fichier.readAsBytes();
    try {
      final json = jsonDecode(utf8.decode(octets)) as Map<String, dynamic>;
      return (etat: Etat.depuisJson(json), fichierIllisible: false);
    } on Object catch (e) {
      // Contenu inattendu : FormatException, TypeError ou ArgumentError.
      if (e is! FormatException && e is! TypeError && e is! ArgumentError) {
        rethrow;
      }
      final horodatage = DateTime.now().microsecondsSinceEpoch;
      await _fichier.rename('${dossier.path}/illisible-$horodatage.json');
      return (etat: const Etat(), fichierIllisible: true);
    }
  }

  /// Passe par un fichier temporaire : une coupure en cours d'écriture laisse
  /// l'ancienne version intacte.
  Future<void> ecrire(Etat etat) async {
    await dossier.create(recursive: true);
    final temporaire = File('${_fichier.path}.tmp');
    await temporaire.writeAsString(jsonEncode(etat.versJson()), flush: true);
    await temporaire.rename(_fichier.path);
  }

  /// Supprime tous les fichiers. Le dossier reste, avec son exclusion iCloud.
  Future<void> effacer() async {
    if (!await dossier.exists()) return;
    await for (final element in dossier.list()) {
      await element.delete(recursive: true);
    }
  }
}
