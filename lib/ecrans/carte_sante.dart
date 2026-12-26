import 'package:flutter/material.dart';

import '../sante/service_sante.dart';

/// Invitation à relier Santé, ou explication si la lecture n'a pas abouti.
/// Vide dans les autres cas.
class CarteSante extends StatelessWidget {
  const CarteSante({super.key, required this.sante});

  final ServiceSante sante;

  @override
  Widget build(BuildContext context) => switch (sante.etat) {
    EtatSante.aDemander => _carte(
      'Relie Santé pour tenir compte de tes séances et de ton sommeil. '
          'Les données restent sur ton iPhone.',
      'Relier Santé',
      sante.relier,
    ),
    EtatSante.verrouillee => _carte(
      "L'iPhone était verrouillé, les données Santé n'ont pas pu être lues.",
      'Réessayer',
      sante.actualiser,
    ),
    EtatSante.erreur => _carte(
      "Les données Santé n'ont pas pu être lues. Le conseil se base sur tes "
          'repas notés.',
      'Réessayer',
      sante.actualiser,
    ),
    EtatSante.indisponible ||
    EtatSante.lecture ||
    EtatSante.lue => const SizedBox.shrink(),
  };

  Widget _carte(String texte, String action, VoidCallback surAppui) => Card(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(texte),
          TextButton(onPressed: surAppui, child: Text(action)),
        ],
      ),
    ),
  );
}
