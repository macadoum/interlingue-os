# Décisions durables

## Phase 01 · 2026-12-30

- **Autonomie.** Dépôt public distinct, sans dépendance de construction à Cosmoglottism. Les concepts, sources et messages sont séparés afin de permettre la réutilisation hors du bureau.
- **Données.** Un tableau de concepts suffit au petit volume actuel. JSON Schema draft-07 couvre la structure. Les contrôles transversaux restent dans un script Node. Réexaminer le découpage si les contributions concurrentes se gênent.
- **Exécution.** Elm 0.19.1 et paramètres d’initialisation intégrés à la page pour permettre l’ouverture locale. Node reste un outil de développement. Un test Chromium vérifie la chaîne réelle, de la compilation à l’interaction.
- **Licences.** MIT pour le code original, CC BY-SA 4.0 pour les données terminologiques originales. Vérifier séparément les droits de chaque apport externe. Ne pas intégrer une bibliothèque avant d’avoir établi son utilité, sa compatibilité technique et ses conditions de redistribution.

Les sept paquets Elm de [elm.json](../elm.json) acceptent Elm 0.19.1 et sont sous BSD-3-Clause. Leurs [notices](../public/THIRD-PARTY.txt) accompagnent la page. Les outils npm directs, verrouillés dans `package-lock.json`, sont le compilateur Elm et elm-format (BSD-3-Clause), Ajv et ajv-formats (MIT) ainsi que Playwright Core (Apache-2.0). Chromium sert uniquement aux tests. Revoir les licences et actualiser les notices lors des mises à jour.
