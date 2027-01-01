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

Le parcours activities.test.mjs vérifie les sept exercices, la rotation du jour, les gains uniques, les visites fictives et privées, les marque-pages persistants et le terminal virtuel. Il compare les entrées de l’aide cliquable à la sortie de help.

Le test chess.test.mjs compile tests/ChessRules.elm à part. Il vérifie les 8 902 suites de trois demi-coups depuis la position de départ, 2 039 suites de deux demi-coups sur une position avec roques et plusieurs cas particuliers. Les parcours Chromium couvrent le changement de couleur, les réponses, la reprise et l’annulation. Le test de dessin vérifie les pixels de la toile, y compris après ouverture d’un ancien fichier, et les dimensions du PNG.

Les parcours des applications vérifient également les missions. Le test learning.test.mjs lance un serveur statique temporaire sur une adresse de bouclage et un port libre pour le service worker, les téléchargements et le portail. Il simule le passage des jours. La vérification du manifeste sous Chromium ne remplace pas un essai d’installation sur appareil.

Les tests de données altèrent des copies en mémoire pour éprouver les refus de validation. Le test Chromium utilise un profil isolé et ouvre dist/index.html hors connexion. Il vérifie les interactions entre applications, les fenêtres, les traductions et la persistance après rechargement. Les captures sont dans test-results/. Pour le même parcours HTTP, définir DESKTOP_URL sur http://127.0.0.1:8071 avec le serveur en marche. Ces tests ne valident pas la terminologie.
