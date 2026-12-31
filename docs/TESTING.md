# Vérifications

Après `npm ci` à la racine, installer une fois le Chromium de test avec `npm run browser:install`. Répéter cette installation après une mise à jour de Playwright. Sous Linux, ajouter `-- --with-deps` si les bibliothèques système manquent. La préparation initiale demande un accès réseau.

| Commande | Effet |
| --- | --- |
| `npm run validate` | Vérifie le JSON, les trois schémas, les doublons, les relations, les sources et la référence du catalogue, sans Elm. |
| `npm run format` | Reformate les sources Elm sur place. |
| `npm run format:check` | Contrôle leur mise en forme sans écrire. |
| `npm run build` | Valide, génère la page et compile Elm en mode optimisé dans `dist/`. |
| `npm test` | Construit le site puis lance les tests Node et Chromium. |
| `npm run check` | Vérifie le format puis lance `npm test`. C’est le contrôle de référence sur chaque push et pull request. |
| `node scripts/research.mjs --check` | Vérifie localement les empreintes, clés et formes après [préparation du cache](SOURCES.md). Les sources sans empreinte demandent une vérification manuelle. |

Les tests de données altèrent des copies en mémoire pour éprouver les refus de validation. Le test Chromium ouvre la page locale hors connexion, compare les libellés affichés au JSON, change de concept au clavier et contrôle les traductions.

Pour une vérification manuelle, ouvrir `dist/index.html` après une construction réussie. Avec Tab puis Entrée, passer au second terme. Vérifier le focus, le bouton sélectionné, le changement d’identifiant et des deux équivalents. Les tests ne jugent ni la valeur linguistique ni les droits des sources.
