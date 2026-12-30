# Conventions terminologiques

## Un concept par fiche

[entries.json](../lexicon/entries.json) est la source de vérité. Son [schéma](../lexicon/schemas/entries.schema.json) fixe les champs et contraintes. Conserver un identifiant ASCII stable par sens, avec des segments séparés par des points et des mots reliés par un souligné. Changer un libellé conserve son identifiant. Distinguer par exemple `file.save`, `file.save_as` et `backup.create`. Ne jamais recycler un identifiant.

- `domain`, `definition` et `context` délimitent le concept et sa situation d’emploi. Les notes éditoriales sont actuellement en français.
- `preferred` désigne la forme d’affichage en Occidental-Interlingue (`ie`). Conserver orthographe, accents et dérivation. Écarter toute confusion avec l’Interlingua (`ia`). Documenter catégorie grammaticale, variantes et synonymes, exemples originaux, termes déconseillés et justification.
- `equivalents` associe des codes de langues à des listes ordonnées. Le premier équivalent est celui de la démonstration. Français et anglais obligatoires. Ajouter une autre langue par une clé supplémentaire.
- `attestations` relie chaque forme observée à un `sourceId`, un emplacement précis et une description du sens attesté. Plusieurs observations sont possibles. Appliquer les [règles de provenance](SOURCES.md).
- `related` contient d’autres identifiants existants. Ajouter à `revisions` une date ISO et une note pour chaque modification, y compris les motifs d’un changement de statut. Conserver les anciennes décisions dans Git.

## Deux axes indépendants

| Axe | Valeurs |
| --- | --- |
| Origine de la forme préférée | `attested` avec attestation localisée, `derived` avec règle de dérivation expliquée, `modern_proposal` pour une proposition moderne |
| État éditorial | `pending` à examiner, `discussed` discuté, `validated` validé après examen, `replaced` remplacé avec renvoi documenté |

Une attestation ancienne peut concerner un autre sens. Évaluer explicitement l’emploi informatique moderne. Une suggestion automatique ne reçoit jamais de validation automatique. Les démonstrations portent `demo: true`, restent à examiner et ne servent pas de preuves. Avant validation, retirer le caractère expérimental dans une révision motivée et suivre la [procédure de relecture](../CONTRIBUTING.md).

## Chaînes d’interface

Le [catalogue ie](../locales/ie.json) contient les phrases entières et référence le concept initial par identifiant. Les commandes affichent la forme préférée lue dans le lexique. Une correction se propage à la prochaine construction.

Pour les futures erreurs, notifications, instructions, confirmations et infobulles, prévoir des clés de messages stables et des paramètres nommés. Distinguer références de concepts, valeurs variables et formes de nombre (singulier, pluriel). Valider les références et paramètres avant d’ajouter leur rendu. Ne pas assembler des fragments de phrases traduits isolément.
