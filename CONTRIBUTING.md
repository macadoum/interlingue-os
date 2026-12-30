# Contribuer à Interlingue OS

## Signaler ou proposer

Choisir un [formulaire GitHub](https://github.com/macadoum/interlingue-os/issues/new/choose) pour une correction terminologique, un nouveau terme, un problème technique ou une idée pédagogique. Vérifier au préalable les issues existantes. Les échanges sont publics. Omettre toute donnée personnelle, tout secret et tout contenu de fichier virtuel.

Pour un terme, préciser le sens informatique, le contexte, la proposition et sa justification. Distinguer une source localisable d’une hypothèse. Une issue ne modifie aucune donnée.

## Soumettre une modification

1. Créer une branche dans une copie du dépôt. Limiter la modification à un sujet et relier l’issue si elle existe.
2. Pour une fiche, appliquer [les conventions éditoriales](docs/TERMINOLOGY.md), contrôler [les droits](docs/SOURCES.md) et ajouter une révision datée. Fournir uniquement des contributions originales ou autorisées sous les [conditions du lexique](lexicon/LICENSE.md).
3. Pour le code original sous MIT, respecter [l’architecture](docs/ARCHITECTURE.md), formater Elm avec `npm run format` et ajouter un test si le comportement change.
4. Suivre [les vérifications](docs/TESTING.md), puis ouvrir une pull request vers `main` avec motivation, fichiers touchés, résultats et incertitudes.

Toute modification du référentiel requiert une relecture humaine avant fusion. Un autre contributeur vérifie le sens, les preuves, les droits et la cohérence des relations. Documenter l’avis dans la pull request. La décision éditoriale reste distincte d’une réussite technique des tests.
