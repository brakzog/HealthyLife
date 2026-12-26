import 'package:flutter/material.dart';

import '../conseil/messages.dart';
import '../donnees/magasin.dart';
import '../rappels/rappel.dart';
import '../rappels/service_rappels.dart';
import 'libelles.dart';

/// Réglages du rappel de pesée : fréquence, jour, heure et pause.
class ReglagesRappel extends StatelessWidget {
  const ReglagesRappel({
    super.key,
    required this.magasin,
    required this.rappels,
  });

  final Magasin magasin;
  final ServiceRappels rappels;

  static const _dureesPause = {7: '1 semaine', 14: '2 semaines', 30: '1 mois'};

  Future<void> _basculer(BuildContext context, bool actif) async {
    if (!actif) {
      magasin.changerRappel(
        magasin.etat.rappel.copie(actif: false).avecPause(null),
      );
      return;
    }
    final messager = ScaffoldMessenger.of(context);
    if (!await rappels.activer()) {
      messager.showSnackBar(
        const SnackBar(content: Text(messageNotificationsRefusees)),
      );
    }
  }

  Future<void> _choisirHeure(BuildContext context) async {
    final rappel = magasin.etat.rappel;
    final heure = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: rappel.heure, minute: rappel.minute),
    );
    if (heure == null) return;
    magasin.changerRappel(
      magasin.etat.rappel.copie(heure: heure.hour, minute: heure.minute),
    );
  }

  void _pause(int jours) {
    final d = magasin.maintenant();
    magasin.changerRappel(
      magasin.etat.rappel.avecPause(DateTime(d.year, d.month, d.day + jours)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rappel = magasin.etat.rappel;
    final enPause = rappel.enPause(magasin.maintenant());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Rappel de pesée'),
          subtitle: rappel.actif
              ? Text(libelleRappel(rappel, magasin.maintenant()))
              : null,
          value: rappel.actif,
          onChanged: (actif) => _basculer(context, actif),
        ),
        if (rappel.actif) ...[
          Wrap(
            spacing: 8,
            children: [
              for (final f in FrequenceRappel.values)
                ChoiceChip(
                  label: Text(libelleFrequence(f)),
                  selected: rappel.frequence == f,
                  onSelected: (_) =>
                      magasin.changerRappel(rappel.copie(frequence: f)),
                ),
            ],
          ),
          if (rappel.frequence != FrequenceRappel.jour)
            Wrap(
              spacing: 8,
              children: [
                for (var j = DateTime.monday; j <= DateTime.sunday; j++)
                  ChoiceChip(
                    label: Text(libelleJour(j).substring(0, 3)),
                    selected: rappel.jourSemaine == j,
                    onSelected: (_) =>
                        magasin.changerRappel(rappel.copie(jourSemaine: j)),
                  ),
              ],
            ),
          TextButton(
            onPressed: () => _choisirHeure(context),
            child: const Text("Changer l'heure"),
          ),
          if (enPause)
            TextButton(
              onPressed: () => magasin.changerRappel(rappel.avecPause(null)),
              child: const Text('Reprendre les rappels'),
            )
          else
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Pause :'),
                for (final MapEntry(key: jours, value: nom)
                    in _dureesPause.entries)
                  ActionChip(label: Text(nom), onPressed: () => _pause(jours)),
              ],
            ),
        ],
      ],
    );
  }
}
