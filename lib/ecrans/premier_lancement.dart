import 'package:flutter/material.dart';

import '../donnees/magasin.dart';
import 'formulaire_profil.dart';

class PremierLancement extends StatefulWidget {
  const PremierLancement({super.key, required this.magasin});

  final Magasin magasin;

  @override
  State<PremierLancement> createState() => _PremierLancementState();
}

class _PremierLancementState extends State<PremierLancement> {
  bool _lu = false;
  bool _objectifPerte = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bienvenue')),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.magasin.fichierIllisible) ...[
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    "Les données précédentes n'ont pas pu être lues. Elles "
                    "sont conservées à part sur l'appareil, et l'appli repart "
                    'de zéro.',
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            const Text(
              "Cette appli de bien-être pour adultes t'aide à choisir ton "
              'prochain repas. Elle ne pose aucun diagnostic et ne remplace '
              'pas un médecin.',
            ),
            const SizedBox(height: 12),
            const Text(
              "Demande un avis médical avant de l'utiliser en cas de "
              'grossesse, de diabète traité, de maladie chronique ou de '
              'trouble alimentaire, actuel ou passé.',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _lu,
              onChanged: (valeur) => setState(() => _lu = valeur!),
              title: const Text("J'ai lu ces informations"),
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mon objectif : perdre du poids'),
              subtitle: const Text('Facultatif, modifiable à tout moment.'),
              value: _objectifPerte,
              onChanged: (valeur) => setState(() => _objectifPerte = valeur),
            ),
            FormulaireProfil(
              libelleBouton: 'Commencer',
              actif: _lu,
              surValidation: (profil) => widget.magasin
                ..changerObjectifPerte(_objectifPerte)
                ..changerProfil(profil),
            ),
            const SizedBox(height: 12),
            Text(
              'Tes données restent sur cet appareil.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    ),
  );
}
