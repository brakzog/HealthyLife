import 'package:flutter/material.dart';

import '../donnees/magasin.dart';
import '../donnees/modeles.dart';
import '../rappels/service_rappels.dart';
import '../sante/service_sante.dart';
import 'carte_sante.dart';
import 'formulaire_profil.dart';
import 'libelles.dart';
import 'reglages_rappel.dart';

class EcranReglages extends StatelessWidget {
  const EcranReglages({
    super.key,
    required this.magasin,
    required this.sante,
    required this.rappels,
  });

  final Magasin magasin;
  final ServiceSante sante;
  final ServiceRappels rappels;

  Future<void> _effacer(BuildContext context) async {
    final messager = ScaffoldMessenger.of(context);
    final confirme = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Effacer toutes les données ?'),
        content: const Text(
          'Profil, repas, favoris, pesées et avis seront supprimés de cet '
          'appareil. Les pesées déjà enregistrées dans Santé y restent. '
          'Cette action est définitive.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Effacer'),
          ),
        ],
      ),
    );
    if (confirme != true) return;
    try {
      await magasin.toutEffacer();
    } on Exception {
      messager.showSnackBar(
        const SnackBar(
          content: Text("Les données n'ont pas pu être effacées. Réessaie."),
        ),
      );
    }
  }

  List<Widget> _donneesSante(bool afficherCalories) {
    final donnees = sante.donnees;
    final calories = donnees.caloriesActives;
    final sommeil = donnees.sommeil;
    return [
      _ligne("Pas aujourd'hui", donnees.pas?.toString()),
      if (afficherCalories)
        _ligne(
          "Calories actives aujourd'hui",
          calories == null ? null : libelleCalories(calories),
        ),
      _ligne(
        'Sommeil de la dernière nuit',
        sommeil == null ? null : libelleDuree(sommeil),
      ),
      const Text(
        "S'il manque une donnée, vérifie l'accès dans l'appli Santé : "
        'ta photo de profil, puis Apps, puis HealthyFood.',
      ),
    ];
  }

  Widget _ligne(String titre, String? valeur) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(titre),
    subtitle: Text(valeur ?? 'Pas de données'),
  );

  @override
  Widget build(BuildContext context) {
    final titre = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: ListenableBuilder(
        listenable: Listenable.merge([magasin, sante]),
        builder: (context, _) {
          final etat = magasin.etat;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Profil', style: titre),
                const SizedBox(height: 8),
                FormulaireProfil(
                  profil: etat.profil,
                  libelleBouton: 'Enregistrer le profil',
                  surValidation: (profil) {
                    magasin.changerProfil(profil);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Profil mis à jour.')),
                    );
                  },
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mon objectif : perdre du poids'),
                  subtitle: const Text(
                    'Adapte légèrement les portions conseillées.',
                  ),
                  value: etat.objectifPerte,
                  onChanged: magasin.changerObjectifPerte,
                ),
                if (rappels.disponible)
                  ReglagesRappel(magasin: magasin, rappels: rappels),
                const SizedBox(height: 24),
                if (sante.etat != EtatSante.indisponible) ...[
                  Text('Santé', style: titre),
                  CarteSante(sante: sante),
                  if (sante.etat == EtatSante.lue)
                    ..._donneesSante(etat.afficherCalories),
                  const SizedBox(height: 24),
                ],
                Text('Affichage', style: titre),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Afficher les calories'),
                  subtitle: const Text('Ce sont toujours des estimations.'),
                  value: etat.afficherCalories,
                  onChanged: magasin.changerAffichageCalories,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Masquer les chiffres du poids'),
                  subtitle: const Text('Seule la tendance reste affichée.'),
                  value: etat.masquerPoids,
                  onChanged: magasin.changerMasquagePoids,
                ),
                const SizedBox(height: 16),
                Text('Équipement de cuisine', style: titre),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final e in Equipement.values)
                      FilterChip(
                        label: Text(libelleEquipement(e)),
                        selected: etat.equipement.contains(e),
                        onSelected: (choisi) => magasin.changerEquipement(
                          choisi
                              ? {...etat.equipement, e}
                              : etat.equipement.difference({e}),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Text('Favoris', style: titre),
                if (etat.favoris.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Active « Garder en favori » en ajoutant un repas.',
                    ),
                  ),
                for (final f in etat.favoris)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(f.texte),
                    subtitle: Text(
                      '${libelleMoment(f.moment)} · ${libelleTaille(f.taille)}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'Retirer des favoris',
                      onPressed: () => magasin.supprimerFavori(f.texte),
                    ),
                  ),
                const SizedBox(height: 24),
                Text('Données', style: titre),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => _effacer(context),
                  child: const Text('Effacer toutes les données'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
