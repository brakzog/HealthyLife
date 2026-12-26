# HealthyFood

Appli de conseils repas décrite dans [SPEC.md](SPEC.md). Identifiant
iOS et Android : `com.jro.healthyfood`. Le package Dart s'appelle `repas`.

- `packages/moteur_regles` : moteur de règles en Dart pur
- `lib/donnees` : modèles et stockage local (un fichier JSON)
- `lib/sante` : lecture d'Apple Santé, retrait des doublons, écriture du poids
- `lib/rappels` : rappel de pesée (notifications locales, iOS pour l'instant)
- `lib/conseil` : prochain repas, idées locales, suivi du poids et messages
- `lib/ecrans` : écrans

Tests : `flutter test` à la racine, `dart test` dans `packages/moteur_regles`.

## Essai sur iPhone

Depuis Windows, `codemagic.yaml` définit deux compilations à lancer à la main :

- **Vérification iOS** : tests et compilation sans signature. Aucun compte
  développeur Apple nécessaire.
- **TestFlight** : compilation signée, envoyée vers TestFlight. Il faut, dans
  Codemagic, une clé App Store Connect nommée `healthyfood`, un certificat
  Apple Distribution et un profil App Store pour `com.jro.healthyfood` avec
  HealthKit. Ne jamais mettre ces fichiers dans le dépôt.

Avec un Mac : ouvrir `ios/Runner.xcworkspace` dans Xcode, choisir son équipe
dans « Signing & Capabilities », puis `flutter run --release`.

À vérifier :

- « Relier Santé » ouvre la demande d'accès d'iOS, et la carte disparaît ensuite.
- Les pas dans Réglages correspondent à ceux de l'appli Santé.
- Une séance de la montre apparaît une seule fois, même si une autre appli l'a
  aussi enregistrée, avec la bonne durée.
- Le sommeil est proche de celui affiché par Santé.
- Après un refus d'accès à une donnée, l'appli affiche « Pas de données ».
- Après verrouillage puis déverrouillage, les données sont relues.
- Une fois l'option des calories activée, l'énergie de la séance est la bonne.
- Après la mise à jour, le profil, les repas et les favoris sont toujours là.
- Le rappel de pesée arrive à l'heure choisie, appli fermée, et plus aucun
  n'arrive une fois désactivé ou en pause.
- Avec « Enregistrer aussi dans Santé », une pesée notée apparaît une seule fois
  dans Santé, et la supprimer dans l'appli l'y supprime aussi.
- La console n'affiche pas « Exclusion de la sauvegarde impossible ».
