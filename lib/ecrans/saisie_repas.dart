import 'package:flutter/material.dart';
import 'package:moteur_regles/moteur_regles.dart';

import '../donnees/magasin.dart';
import '../donnees/modeles.dart';
import 'libelles.dart';

/// Ajoute un repas, ou modifie [repas] s'il est fourni.
class SaisieRepas extends StatefulWidget {
  const SaisieRepas({
    super.key,
    required this.magasin,
    required this.moment,
    this.repas,
    this.texte = '',
    this.taille = TailleRepas.moyen,
  });

  final Magasin magasin;
  final MomentRepas? moment;
  final Repas? repas;
  final String texte;
  final TailleRepas taille;

  @override
  State<SaisieRepas> createState() => _SaisieRepasState();
}

class _SaisieRepasState extends State<SaisieRepas> {
  late final _texte = TextEditingController(
    text: widget.repas?.texte ?? widget.texte,
  );
  late TailleRepas _taille = widget.repas?.taille ?? widget.taille;
  late MomentRepas? _moment = widget.repas == null
      ? widget.moment
      : widget.repas!.moment;
  late bool _favori = widget.magasin.estFavori(_texte.text);

  bool get _modification => widget.repas != null;

  @override
  void dispose() {
    _texte.dispose();
    super.dispose();
  }

  void _enregistrer() {
    final texte = _texte.text.trim();
    if (texte.isEmpty) return;
    final magasin = widget.magasin;
    if (_favori) {
      magasin.ajouterFavori(
        Favori(texte: texte, taille: _taille, moment: _moment),
      );
    } else if (magasin.estFavori(texte)) {
      magasin.supprimerFavori(texte);
    }
    final repas = widget.repas;
    if (repas == null) {
      _ajouter(texte, _taille);
      return;
    }
    magasin.enregistrerRepas(
      Repas(
        id: repas.id,
        heure: repas.heure,
        texte: texte,
        taille: _taille,
        moment: _moment,
      ),
    );
    Navigator.pop(context);
  }

  void _ajouter(String texte, TailleRepas taille) {
    final magasin = widget.magasin;
    final messager = ScaffoldMessenger.of(context);
    final ajoute = magasin.ajouterRepas(
      texte: texte,
      taille: taille,
      moment: _moment,
    );
    Navigator.pop(context);
    messager
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: const Text("C'est noté."),
          persist: false,
          action: SnackBarAction(
            label: 'Annuler',
            onPressed: () => magasin.supprimerRepas(ajoute.id),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final favoris = widget.magasin.etat.favoris;
    return Scaffold(
      appBar: AppBar(
        title: Text(_modification ? 'Modifier le repas' : 'Ajouter un repas'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  for (final moment in [...MomentRepas.values, null])
                    ChoiceChip(
                      label: Text(libelleMoment(moment)),
                      selected: _moment == moment,
                      onSelected: (_) => setState(() => _moment = moment),
                    ),
                ],
              ),
              if (!_modification && favoris.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Favoris : un appui suffit',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final f in favoris.reversed)
                      ActionChip(
                        avatar: const Icon(Icons.star),
                        label: Text(f.texte, overflow: TextOverflow.ellipsis),
                        onPressed: () => _ajouter(f.texte, f.taille),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              TextField(
                controller: _texte,
                autofocus: !_modification && _texte.text.isEmpty,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: "Qu'as-tu mangé ?",
                  hintText: 'Poulet, riz, yaourt',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) => _enregistrer(),
              ),
              const SizedBox(height: 16),
              SegmentedButton<TailleRepas>(
                segments: [
                  for (final taille in TailleRepas.values)
                    ButtonSegment(
                      value: taille,
                      label: Text(libelleTaille(taille)),
                    ),
                ],
                selected: {_taille},
                onSelectionChanged: (choix) =>
                    setState(() => _taille = choix.single),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Garder en favori'),
                value: _favori,
                onChanged: (valeur) => setState(() => _favori = valeur),
              ),
              const SizedBox(height: 8),
              ListenableBuilder(
                listenable: _texte,
                builder: (context, _) => FilledButton(
                  onPressed: _texte.text.trim().isEmpty ? null : _enregistrer,
                  child: const Text('Enregistrer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
