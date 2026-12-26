# Repas

Appli de conseils repas décrite dans [SPEC.md](SPEC.md). Le nom et
l'identifiant `com.example.repas` sont provisoires : fixer l'identifiant avant
l'étape 3 (lecture Santé).

- `packages/moteur_regles` : moteur de règles en Dart pur
- `lib/donnees` : modèles et stockage local (un fichier JSON)
- `lib/conseil` : choix du prochain repas et idées locales
- `lib/ecrans` : écrans

Tests : `flutter test` à la racine, `dart test` dans `packages/moteur_regles`.
