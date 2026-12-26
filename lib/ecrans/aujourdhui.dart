import 'package:flutter/material.dart';
import 'package:moteur_regles/moteur_regles.dart';

import '../conseil/messages.dart';
import '../conseil/prochain_repas.dart';
import '../conseil/proposer_idees.dart';
import '../conseil/suivi_poids.dart';
import '../donnees/magasin.dart';
import '../donnees/modeles.dart';
import '../sante/donnees_sante.dart';
import '../sante/service_sante.dart';
import 'carte_sante.dart';
import 'libelles.dart';
import 'saisie_repas.dart';

const _moteur = MoteurRegles();

class EcranAujourdhui extends StatefulWidget {
  const EcranAujourdhui({
    super.key,
    required this.magasin,
    required this.sante,
  });

  final Magasin magasin;
  final ServiceSante sante;

  @override
  State<EcranAujourdhui> createState() => _EcranAujourdhuiState();
}

class _EcranAujourdhuiState extends State<EcranAujourdhui> {
  /// Repas choisi à la main. `null` : le prochain repas est déduit de l'heure.
  MomentRepas? _choix;
  int _page = 0;

  late final AppLifecycleListener _cycle;

  @override
  void initState() {
    super.initState();
    // L'heure a pu changer pendant que l'appli était en arrière-plan.
    _cycle = AppLifecycleListener(onResume: _reinitialiser);
    widget.magasin.addListener(_actualiser);
    widget.sante.addListener(_actualiser);
  }

  @override
  void dispose() {
    widget.magasin.removeListener(_actualiser);
    widget.sante.removeListener(_actualiser);
    _cycle.dispose();
    super.dispose();
  }

  void _actualiser() => setState(() {});

  void _reinitialiser() => setState(() {
    _choix = null;
    _page = 0;
  });

  Future<void> _ouvrirSaisie({Repas? repas, Proposition? proposition}) async {
    final magasin = widget.magasin;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SaisieRepas(
          magasin: magasin,
          moment:
              _choix ??
              prochainRepas(magasin.maintenant(), magasin.repasDuJour),
          repas: repas,
          texte: proposition?.titre ?? '',
          taille: proposition?.taille ?? TailleRepas.moyen,
        ),
      ),
    );
    if (mounted) _reinitialiser();
  }

  void _supprimer(Repas repas) {
    widget.magasin.supprimerRepas(repas.id);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: const Text('Repas supprimé.'),
          persist: false,
          action: SnackBarAction(
            label: 'Annuler',
            onPressed: () => widget.magasin.enregistrerRepas(repas),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final magasin = widget.magasin;
    final theme = Theme.of(context);
    final maintenant = magasin.maintenant();
    final repasDuJour = magasin.repasDuJour;
    final moment = _choix ?? prochainRepas(maintenant, repasDuJour);
    final suivi = SuiviPoids(
      etat: magasin.etat,
      peseesSante: widget.sante.donnees.pesees,
      maintenant: maintenant,
    );

    return Scaffold(
      appBar: AppBar(title: const Text("Aujourd'hui")),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _ouvrirSaisie,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter un repas'),
      ),
      body: SingleChildScrollView(
        // Laisse la place au bouton flottant.
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (magasin.erreurEnregistrement)
              const Card(
                child: ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text(
                    "La dernière modification n'a pas pu être enregistrée. "
                    "Vérifie l'espace libre sur l'appareil.",
                  ),
                ),
              ),
            if (estDeRetour(magasin.etat.repas, maintenant))
              const Card(child: ListTile(title: Text(messageRetour))),
            if (suivi.tendance?.sens == SensTendance.baisseRapide)
              Card(
                child: ListTile(
                  title: Text(
                    messageTendance(
                      SensTendance.baisseRapide,
                      objectifPerte: magasin.etat.objectifPerte,
                      ajustementPossible: false,
                    ),
                  ),
                ),
              ),
            Wrap(
              spacing: 8,
              children: [
                for (final m in MomentRepas.values)
                  ChoiceChip(
                    label: Text(libelleMoment(m)),
                    selected: m == moment,
                    onSelected: (_) => setState(() {
                      _choix = m;
                      _page = 0;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (moment == null)
              const Card(
                child: ListTile(
                  title: Text('Ton dîner est noté.'),
                  subtitle: Text(
                    'On repart du petit-déjeuner demain. Si tu as faim ce soir, '
                    'choisis un repas ci-dessus pour avoir des idées.',
                  ),
                ),
              )
            else
              ..._conseil(theme, moment, maintenant, repasDuJour, suivi),
            ..._seances(theme, maintenant),
            const SizedBox(height: 24),
            Text('Repas notés', style: theme.textTheme.titleMedium),
            if (repasDuJour.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text("Rien de noté pour l'instant."),
              ),
            for (final repas in repasDuJour)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(repas.texte),
                subtitle: Text(
                  [
                    libelleMoment(repas.moment),
                    libelleHeure(repas.heure),
                    libelleTaille(repas.taille),
                    if (magasin.etat.afficherCalories)
                      libelleCalories(repas.taille.kcal),
                  ].join(' · '),
                ),
                onTap: () => _ouvrirSaisie(repas: repas),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Supprimer',
                  onPressed: () => _supprimer(repas),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _seances(ThemeData theme, DateTime maintenant) {
    final sante = widget.sante;
    final duJour = [
      for (final s in sante.donnees.seances)
        if (memeJour(s.debut, maintenant)) s,
    ];
    return [
      CarteSante(sante: sante),
      if (sante.etat == EtatSante.lue) ...[
        const SizedBox(height: 24),
        Text('Séances du jour', style: theme.textTheme.titleMedium),
        if (duJour.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Pas de données.'),
          ),
        for (final s in duJour) _ligneSeance(s),
      ],
    ];
  }

  Widget _ligneSeance(SeanceSante seance) {
    final energie = seance.energieKcal;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(seance.type),
      subtitle: Text(
        [
          libelleHeure(seance.debut),
          libelleDuree(seance.duree),
          if (widget.magasin.etat.afficherCalories && energie != null)
            libelleCalories(energie),
        ].join(' · '),
      ),
    );
  }

  List<Widget> _conseil(
    ThemeData theme,
    MomentRepas moment,
    DateTime maintenant,
    List<Repas> repasDuJour,
    SuiviPoids suivi,
  ) {
    final magasin = widget.magasin;
    final etat = magasin.etat;
    final conseil = _moteur.conseiller(
      profil: suivi.profil,
      deficitKcal: suivi.deficitKcal,
      maintenant: maintenant,
      prochainRepas: moment,
      repas: [
        for (final r in repasDuJour)
          RepasNote(heure: r.heure, kcal: r.taille.kcal),
      ],
      seances: [
        for (final s in widget.sante.donnees.seances)
          Seance(debut: s.debut, duree: s.duree, energieKcal: s.energieKcal),
      ],
      sommeil: widget.sante.donnees.sommeil,
    );
    final idees = proposerIdees(
      moment: moment,
      niveau: conseil.niveau,
      signaux: conseil.signaux,
      etat: etat,
      repasDuJour: repasDuJour,
      jour: maintenant,
      page: _page,
    );
    final avis = magasin.retourDuJour(moment)?.utile;

    return [
      Card(
        color: theme.colorScheme.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                libelleNiveau(conseil.niveau),
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(conseil.raison),
              if (etat.afficherCalories) ...[
                const SizedBox(height: 8),
                Text(
                  conseil.resteKcal > 0
                      ? 'Reste du jour : ${libelleCalories(conseil.resteKcal)}'
                      : 'Budget du jour déjà atteint (estimation)',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
      for (final idee in idees)
        Card(
          child: ListTile(
            leading: Icon(
              idee.estFavori
                  ? Icons.star
                  : idee.dehors
                  ? Icons.storefront
                  : Icons.restaurant,
            ),
            title: Text(idee.titre),
            subtitle: switch (idee) {
              Proposition(estFavori: true) => const Text('Un de tes favoris'),
              Proposition(:final dureeMin?) => Text('$dureeMin min'),
              _ => null,
            },
            trailing: const Icon(Icons.add),
            onTap: () => _ouvrirSaisie(proposition: idee),
          ),
        ),
      Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          TextButton.icon(
            onPressed: () => setState(() => _page++),
            icon: const Icon(Icons.refresh),
            label: const Text("D'autres idées"),
          ),
          ChoiceChip(
            label: const Text('Utile'),
            selected: avis == true,
            onSelected: (_) => magasin.noterConseil(conseil, utile: true),
          ),
          ChoiceChip(
            label: const Text('Pas utile'),
            selected: avis == false,
            onSelected: (_) => magasin.noterConseil(conseil, utile: false),
          ),
        ],
      ),
    ];
  }
}
