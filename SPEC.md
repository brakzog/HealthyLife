# SPEC V1 : appli de conseils repas (nom à définir)

## 1. But

Répondre à une seule question : « qu'est-ce que je mange maintenant ? », en tenant compte des repas déjà pris, des efforts réalisés et de la tendance de poids.

Principes :
- Aucun aliment interdit. Resto, boulangerie et pizza sont intégrés au conseil, jamais bloqués.
- Noter un repas prend moins de 10 secondes.
- Chaque conseil donne sa raison en une phrase.
- L'appli encourage et conseille. Elle ne juge jamais (section 6).

V1 = usage personnel sur iPhone avec Apple Watch. Android ensuite. Publication sur les stores : plus tard.

## 2. Périmètre

Dans la V1 :
- Profil : âge, taille, sexe (pour la formule), poids, objectif facultatif
- Saisie d'un repas en texte libre ou avec la dictée du clavier, et repas favoris
- Lecture des données Santé
- 2 ou 3 idées pour le prochain repas
- Rappel de pesée, saisie et tendance de poids
- Retour « utile » / « pas utile » sous chaque conseil

Hors V1 : photo de repas, code-barres, menus de restos, compte utilisateur, synchronisation cloud, appli watchOS, fréquence cardiaque au repos et HRV.

## 3. Technique

- Flutter, iOS d'abord, code partagé prêt pour Android.
- Données Santé : package `health` (https://pub.dev/packages/health). Version 14.0.0 constatée le 26/12/2026, demandant Dart 3.12+, Flutter 3.44+ et iOS 15+. Revérifier la page avant l'installation.
- Stockage local sur le téléphone. Aucune donnée de santé dans iCloud (règle App Store 5.1.3(ii)), sauvegarde iCloud de l'appareil comprise : exclure la base locale de cette sauvegarde.
- IA appelée via un petit serveur. La clé API n'est jamais dans l'appli.
- Le moteur de règles est en Dart pur, sans dépendance à Flutter, avec tests unitaires.

### Données lues
Séances (type, début, durée, énergie), calories actives, pas, poids, sommeil.
Écriture : poids saisi dans l'appli, si l'utilisateur l'autorise.

### Pièges connus
- iPhone verrouillé : la lecture échoue. Calculer le conseil à l'ouverture de l'appli, pas en arrière-plan.
- iOS n'indique pas si la lecture a été refusée. Sans donnée, afficher « pas de données », jamais « tu n'as pas bougé ».
- Doublons possibles entre montre, téléphone et applis tierces : à traiter avant tout calcul.
- Android : Health Connect n'a pas de type pickleball dans ce package. Prévoir un type générique.
- Android : historique limité à 30 jours sans permission supplémentaire.

## 4. Moteur de règles (local)

Les valeurs ci-dessous sont des réglages de départ, à regrouper dans un seul fichier de configuration.

1. **Métabolisme de repos (MR)**, formule de Mifflin-St Jeor :
   - Homme : 10 x poids(kg) + 6,25 x taille(cm) - 5 x âge + 5
   - Femme : 10 x poids(kg) + 6,25 x taille(cm) - 5 x âge - 161
2. **Base** = MR x 1,2
3. **Bonus effort** = 50 % de l'énergie des séances du jour. Ne pas ajouter les autres calories actives, déjà couvertes en partie par le facteur 1,2. Séance sans énergie connue : bonus 0.
4. **Budget** = base + bonus - déficit. Déficit : 400 kcal si un objectif de perte est actif dans le profil, sinon 0.
5. **Plancher** : le budget ne descend jamais sous le MR.
6. **Reste du jour** = budget - repas notés. S'il est négatif : proposer un repas normal et léger. Ne jamais proposer de sauter un repas, de jeûner ou de « compenser » par du sport.
7. **Niveau du prochain repas** : léger, normal ou complet, selon le reste et le nombre de repas restants.

Affichage : le niveau et la raison. Les calories sont masquées par défaut, visibles via une option, et toujours marquées comme estimation.

Autres signaux :
- Séance terminée il y a moins de 2 h : favoriser protéines et féculents.
- Nuit courte (moins de 6 h) : favoriser un repas simple et rassasiant.

### Cas de test obligatoire
Homme, 40 ans, 180 cm, 90 kg, objectif de perte actif :
- MR = 1830, base = 2196
- Sans séance : 2196 - 400 = 1796, donc plancher appliqué, budget = 1830
- Séance de 400 kcal : 2196 + 200 - 400 = budget 1996

## 5. Suivi du poids

- Rappel de pesée hebdomadaire par défaut : même jour, le matin. Jour, heure et fréquence réglables. Fréquence maximale : une fois par jour.
- Rappel désactivable, avec un mode « pause ». Un seul rappel par pesée, aucune relance.
- Le poids arrive depuis Santé (balance connectée) ou par saisie manuelle.
- Écran : la tendance d'abord, le chiffre brut ensuite. Option pour masquer le chiffre.
- Tendance calculée à partir de 4 pesées couvrant au moins 3 semaines. Avant cela : « plus que X pesées pour voir ta tendance ».

### Ajustement
- Stable sur la période alors qu'un objectif de perte est actif : proposer une baisse de 100 kcal maximum. L'utilisateur accepte ou refuse. Le plancher reste prioritaire.
- Perte de plus de 1 % du poids par semaine en moyenne : supprimer le déficit de 400 kcal et suggérer d'en parler à un médecin.
- Une seule pesée ne change jamais le conseil. Une baisse rapide qui ne tient qu'à une pesée attend donc confirmation.
- Avec une tendance, le calcul utilise le poids moyen de la période à la place de celui du profil.
- Stable : variation de 0,2 % du poids par semaine au maximum (réglage de départ).
- Après une réponse, l'ajustement n'est pas proposé à nouveau avant 3 semaines.

## 6. Ton

### Règles
- Parler de tendance et de prochaine étape, jamais de faute.
- Aucun jugement sur le corps, la volonté ou un aliment.
- Mots exclus : échec, craquage, écart, tricher, mauvais, interdit, « encore », « trop gros ».
- Pas de rouge ni d'icône d'alerte sur le poids.
- Pas de série de jours à ne pas casser, pas de culpabilisation après une absence.
- Rester honnête : une hausse est dite simplement, sans la cacher ni la dramatiser.
- Pas de félicitations pour avoir peu mangé ou sauté un repas.

### Messages
Les messages sur le poids sont écrits à l'avance, jamais générés par l'IA.

| Situation | Message |
|---|---|
| Rappel | « C'est le moment de ta pesée, si tu veux. Une mesure de plus pour affiner tes conseils. » |
| Une pesée en hausse | « C'est noté. Le poids varie d'un jour à l'autre, on regarde la tendance. » |
| Tendance en hausse | « La tendance monte un peu. On ajuste ensemble : une idée simple pour cette semaine ? » |
| Tendance stable | « Ton poids est stable. Tu veux garder le rythme ou ajuster légèrement ? » |
| Tendance en baisse | « La tendance va dans le sens de ton objectif. On continue comme ça. » |
| Baisse trop rapide | « Ça descend vite. On remonte un peu les portions, et parles-en à ton médecin. » |
| Pesée oubliée | Aucun message |
| Retour après une absence | « Content de te revoir. On repart du prochain repas. » |

## 7. Rôle de l'IA

Deux tâches seulement :
1. **Comprendre un repas** : texte libre vers aliments, portions et fourchette de calories. L'utilisateur peut corriger.
2. **Proposer des idées** : à partir du niveau et du contexte calculés par le moteur.

Données envoyées : texte du repas, niveau demandé, raison courte, préférences alimentaires, équipement de cuisine.
Jamais envoyés : poids, tendance, nom, historique de santé, données brutes de la montre.

Exemple de requête :
```json
{
  "niveau": "leger",
  "raison": "déjeuner copieux, 40 min de nage",
  "moment": "diner",
  "preferences": [],
  "equipement": ["Cookeo", "Thermomix"]
}
```

Exemple de réponse :
```json
{
  "idees": [
    {
      "titre": "Poisson et légumes au Cookeo",
      "raison": "Léger après un déjeuner copieux, avec des protéines après la nage.",
      "duree_min": 20
    }
  ]
}
```

La réponse est validée (format et mots exclus). En cas d'échec, d'absence de réseau ou de réponse invalide : idées locales tirées des favoris et d'une petite liste embarquée.

## 8. Sécurité

- Appli de bien-être pour adultes. Aucun diagnostic ni promesse de résultat.
- Au premier lancement : demander un avis médical avant usage en cas de grossesse, de diabète traité, de maladie chronique ou de trouble alimentaire, actuel ou passé.
- Bouton pour exporter et effacer toutes les données.
- Ne jamais mettre de vraies données de santé dans le dépôt ou les tests.

## 9. Écrans

1. **Aujourd'hui** : conseil pour le prochain repas, repas notés, séances du jour
2. **Ajouter un repas** : champ texte et favoris
3. **Poids** : tendance et saisie
4. **Réglages** : profil, rappels, affichage, données

## 10. Ordre de développement

1. Moteur de règles et tests
2. Saisie des repas, favoris et stockage local, avec des idées locales
3. Lecture Santé sur un vrai iPhone
4. Pesée, tendance et messages
5. Serveur et IA
6. Utilisation réelle pendant 3 semaines, puis réglage

Critère de réussite : les repas sont encore notés après 3 semaines et au moins la moitié des conseils évalués sont jugés utiles.

## 11. À décider

- Nom de l'appli
- Fournisseur d'IA et hébergement du serveur
