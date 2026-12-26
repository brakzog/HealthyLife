import 'package:flutter/material.dart';
import 'package:moteur_regles/moteur_regles.dart';

import '../conseil/messages.dart';
import '../conseil/suivi_poids.dart';
import '../donnees/magasin.dart';
import '../rappels/service_rappels.dart';
import '../sante/service_sante.dart';
import 'libelles.dart';

/// Tendance d'abord, chiffres ensuite. Ni rouge ni icône d'alerte ici.
class EcranPoids extends StatefulWidget {
  const EcranPoids({
    super.key,
    required this.magasin,
    required this.sante,
    required this.rappels,
  });

  final Magasin magasin;
  final ServiceSante sante;
  final ServiceRappels rappels;

  @override
  State<EcranPoids> createState() => _EcranPoidsState();
}

class _EcranPoidsState extends State<EcranPoids> {
  static const _peseesAffichees = 10;

  final _saisie = TextEditingController();
  bool _ideeVisible = false;

  @override
  void dispose() {
    _saisie.dispose();
    super.dispose();
  }

  void _informer(String texte) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(texte)));

  SuiviPoids get _suivi => SuiviPoids(
    etat: widget.magasin.etat,
    peseesSante: widget.sante.donnees.pesees,
    maintenant: widget.magasin.maintenant(),
  );

  Future<void> _enregistrer(double kg) async {
    final maintenant = widget.magasin.maintenant();
    final precedente = _suivi.pesees
        .where((p) => !memeJour(p.date, maintenant))
        .firstOrNull;
    final pesee = widget.magasin.ajouterPesee(kg);
    _saisie.clear();
    FocusScope.of(context).unfocus();
    _informer(
      precedente != null && kg > precedente.kg
          ? messagePeseeEnHausse
          : messagePeseeNotee,
    );
    if (!widget.magasin.etat.ecrirePoidsSante) return;
    if (!await widget.sante.ecrirePesee(pesee) && mounted) {
      _informer("$messagePeseeNotee Elle n'a pas pu être ajoutée à Santé.");
    }
  }

  Future<void> _supprimer(Pesee pesee) async {
    widget.magasin.supprimerPesee(pesee.date);
    // Même si l'écriture est désactivée depuis : une copie peut y rester.
    final retiree = await widget.sante.supprimerPesee(pesee.date);
    if (!retiree && mounted && widget.magasin.etat.ecrirePoidsSante) {
      _informer("La pesée n'a pas pu être retirée de Santé.");
    }
  }

  Future<void> _changerEcritureSante(bool ecrire) async {
    if (ecrire && !await widget.sante.autoriserEcriturePoids()) {
      if (mounted) {
        _informer(
          "L'accès n'est pas autorisé. Tu peux le changer dans l'appli Santé : "
          'ta photo de profil, puis Apps, puis HealthyFood.',
        );
      }
      return;
    }
    widget.magasin.changerEcriturePoidsSante(ecrire);
  }

  Future<void> _activerRappel() async {
    if (!await widget.rappels.activer() && mounted) {
      _informer(messageNotificationsRefusees);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Poids')),
    body: ListenableBuilder(
      listenable: Listenable.merge([widget.magasin, widget.sante]),
      builder: (context, _) {
        final theme = Theme.of(context);
        final etat = widget.magasin.etat;
        final suivi = _suivi;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _carteTendance(theme, suivi),
              const SizedBox(height: 16),
              _champPesee(),
              if (widget.rappels.disponible)
                etat.rappel.actif
                    ? Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          libelleRappel(
                            etat.rappel,
                            widget.magasin.maintenant(),
                          ),
                          style: theme.textTheme.bodySmall,
                        ),
                      )
                    : Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: _activerRappel,
                          child: const Text('Me le rappeler chaque semaine'),
                        ),
                      ),
              if (widget.sante.etat != EtatSante.indisponible)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Enregistrer aussi dans Santé'),
                  value: etat.ecrirePoidsSante,
                  onChanged: _changerEcritureSante,
                ),
              if (suivi.pesees.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Dernières pesées', style: theme.textTheme.titleMedium),
                for (final pesee in suivi.pesees.take(_peseesAffichees))
                  _lignePesee(pesee),
              ],
            ],
          ),
        );
      },
    ),
  );

  Widget _carteTendance(ThemeData theme, SuiviPoids suivi) {
    final etat = widget.magasin.etat;
    final tendance = suivi.tendance;
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ta tendance', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            if (tendance == null)
              Text(libelleTendanceIncomplete(suivi.bilan))
            else ...[
              Text(
                libelleSens(tendance.sens),
                style: theme.textTheme.headlineSmall,
              ),
              if (!etat.masquerPoids && tendance.sens != SensTendance.stable)
                Text(
                  'environ ${libelleKg(tendance.kgParSemaine.abs())} '
                  'par semaine',
                ),
              const SizedBox(height: 8),
              Text(
                messageTendance(
                  tendance.sens,
                  objectifPerte: etat.objectifPerte,
                  ajustementPossible: suivi.ajustementPossible,
                ),
              ),
              if (tendance.sens == SensTendance.hausse)
                _ideeVisible
                    ? Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          ideeDeLaSemaine(widget.magasin.maintenant()),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      )
                    : TextButton(
                        onPressed: () => setState(() => _ideeVisible = true),
                        child: const Text('Voir une idée'),
                      ),
              if (suivi.ajustementPossible)
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () =>
                          widget.magasin.repondreAjustement(accepte: false),
                      child: const Text('Garder le rythme'),
                    ),
                    TextButton(
                      onPressed: () =>
                          widget.magasin.repondreAjustement(accepte: true),
                      child: const Text('Ajuster légèrement'),
                    ),
                  ],
                ),
            ],
            if (etat.ajustementAccepte) ...[
              const SizedBox(height: 8),
              const Text('Ajustement léger actif.'),
              TextButton(
                onPressed: () =>
                    widget.magasin.repondreAjustement(accepte: false),
                child: const Text("Arrêter l'ajustement"),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _champPesee() => ListenableBuilder(
    listenable: _saisie,
    builder: (context, _) {
      final kg = lireKg(_saisie.text);
      return Row(
        children: [
          Expanded(
            child: TextField(
              controller: _saisie,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: "Pesée d'aujourd'hui",
                suffixText: 'kg',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: kg == null ? null : () => _enregistrer(kg),
            child: const Text('Noter'),
          ),
        ],
      );
    },
  );

  Widget _lignePesee(Pesee pesee) {
    final etat = widget.magasin.etat;
    final date = libelleDate(pesee.date);
    // Seules les pesées saisies ici peuvent être supprimées ici.
    final saisieIci = etat.pesees.contains(pesee);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(etat.masquerPoids ? date : '$date · ${libelleKg(pesee.kg)}'),
      subtitle: saisieIci ? null : const Text('Depuis Santé'),
      trailing: saisieIci
          ? IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Supprimer la pesée',
              onPressed: () => _supprimer(pesee),
            )
          : null,
    );
  }
}
