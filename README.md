# Interlingue OS

*Aprende, labora e lude in Interlingue.* — slogan provisoire

Un référentiel libre de concepts informatiques en **Occidental-Interlingue** (`ie`), utilisable indépendamment de la simulation de bureau. Projet autonome associé à Cosmoglottism.

Le bureau Elm en Interlingue réunit un panneau de configuration, des outils bureautiques, un navigateur fictif, des échanges simulés et un dictionnaire de 200 termes provisoires. Les données restent dans le navigateur. Ouvrir **Start** pour la liste complète.

## Démarrer

Installer Git et Node.js 22 avec npm. Depuis un terminal, y compris PowerShell sous Windows, exécuter les commandes suivantes.

```sh
git clone https://github.com/macadoum/interlingue-os.git
cd interlingue-os
npm ci
npm run build
npm start
```

Ouvrir http://127.0.0.1:8071 dans un navigateur. La première compilation télécharge les paquets Elm. Le résultat statique est autonome. Relancer la construction après modification.

Pour consulter les données seules, ouvrir [entries.json](lexicon/entries.json). Pour les vérifier après `npm ci`, lancer `npm run validate` sans compiler Elm.

## Repères

- [Vision](docs/VISION.md) · [Avancement](docs/PROGRESS.md) · [Feuille de route](docs/ROADMAP.md)
- [Terminologie](docs/TERMINOLOGY.md) · [Sources et recherche locale](docs/SOURCES.md) · [Localisation](docs/LOCALIZATION.md) · [Contribution](CONTRIBUTING.md)
- [Architecture](docs/ARCHITECTURE.md) · [Ergonomie](docs/DESIGN.md) · [Décisions](docs/DECISIONS.md) · [Tests](docs/TESTING.md)
- [Historique](CHANGELOG.md) · [Instructions pour les agents](AGENTS.md)

Le code original est sous [MIT](LICENSE). Les données terminologiques originales sont sous [CC BY-SA 4.0](lexicon/LICENSE.md). Les contenus tiers conservent leurs propres conditions.
