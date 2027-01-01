# Interlingue OS

*Aprende, labora e lude in Interlingue.* — slogan provisoire

Un référentiel libre de concepts informatiques en **Occidental-Interlingue** (`ie`), utilisable indépendamment de la simulation de bureau. Projet autonome associé à Cosmoglottism.

Le bureau Elm en Interlingue réunit un panneau de configuration, des outils bureautiques, un navigateur fictif, des échanges simulés, quatre jeux et un dictionnaire de 574 concepts provisoires. Les données restent dans le navigateur. Ouvrir **Start** pour la liste complète.

## Démarrer

Installer Git et Node.js 22 avec npm. Depuis un terminal, y compris PowerShell sous Windows, exécuter les commandes suivantes.

```sh
git clone https://github.com/macadoum/interlingue-os.git
cd interlingue-os
git switch etape-04-finalisation
npm ci
npm run build
npm start
```

Ouvrir http://127.0.0.1:8071 dans un navigateur. La première compilation télécharge les paquets Elm. Le résultat statique est autonome. Relancer la construction après modification.

## Expérimenter

- Dans **Academie**, choisir la mission facultative du jour ou ouvrir **Practica** pour accéder aux sept consignes. L’application montre un bandeau que l’on peut fermer. L’action attendue valide automatiquement l’exercice. La première réussite rapporte 10 XP et la mission du jour ajoute 15 XP une fois par jour UTC. Les quatre nouveaux succès apparaissent dans **Progress**.
- Dans **Navigator**, explorer neuf sites locaux. Les articles, collections, recettes, horaires et prévisions sont fictifs. La barre d’adresse cherche aussi par mot-clé. L’étoile enregistre ou retire la page. **Marca-págine** permet de chercher, renommer, classer et supprimer les favoris. **Diarium** contient des visites d’exemple identifiées, supprimables et restaurables. Dans **Parametres**, choisir la page d’accueil, la conservation de l’historique, sa limite et l’ouverture de nouveaux onglets privés. Le mode privé du simulateur exclut les visites et la liste des téléchargements de son historique. Les fichiers virtuels et les favoris ajoutés volontairement restent disponibles.
- Dans **Terminal**, cliquer sur **Auxilie** pour insérer une commande ou saisir `help` pour voir les 16 commandes. Essayer `tree /`, `cd Documentes` puis `ls`. Les flèches haut et bas parcourent les dernières commandes, Tab complète les noms et Ctrl+L efface l’écran. Seuls `mkdir` et `touch` créent des éléments dans le bureau virtuel.
- Dans **Processor de textu**, écrire sur la feuille, sélectionner un passage ou choisir un style pour la suite. Ctrl+B, Ctrl+I et Ctrl+U changent le style. Ctrl+F ouvre la recherche. Les menus donnent accès aux mêmes commandes. Survoler les boutons ou les parcourir au clavier pour afficher les infobulles. Le papier est continu, l’impression reste simulée.
- Dans **Folie de calcules**, essayer **Exemple de budget**. Sélectionner D6 puis Σ pour additionner les nombres au-dessus. Le graphique suit la colonne active. Saisir une formule directement dans la grille ou dans la barre ƒx. Les flèches déplacent la sélection, les flèches horizontales passant à la cellule voisine en bout de texte. Le bouton + ajoute une feuille. Ctrl+S enregistre le classeur au format .ies.
- Dans **Atelier de dessin**, choisir un outil à gauche. Survoler les commandes pour lire les infobulles. Un clic gauche sur la palette change la couleur du trait et un clic droit celle de la gomme. Maj contraint les formes et les lignes. Pour écrire, saisir une légende puis cliquer sur la toile. Ctrl+Z annule le dernier geste. Ctrl+S enregistre le dessin en .iep dans le bureau. **↓ PNG** télécharge une copie de 700 × 340 pixels sur l’appareil.
- Dans **Chac**, sélectionner une pièce puis une case marquée. L’ordinateur répond hors ligne. **Intermediari** et **Comensante** permettent de changer de niveau et **Indication** suggère un coup. Le choix de l’autre couleur démarre une nouvelle partie. Pour roquer, déplacer le roi de deux cases. Lors d’une promotion, choisir la nouvelle pièce dans le panneau. La partie reprend automatiquement et **Defar** revient au tour précédent.
- Dans **Liber celluls**, choisir une carte ou une suite décroissante de couleurs alternées, puis une destination surlignée. Les quatre cellules libres accueillent chacune une carte. Reconstituer chaque famille de l’as au roi sur les fondations. La partie reprend automatiquement. **Indication** propose un coup possible.
- Dans **Lector multimedial → Video**, sélectionner un fichier local compatible avec le navigateur. Aucun clip n’est fourni. Le lecteur ne conserve pas le fichier après fermeture.
- Dans **Start → Laboratoria**, explorer trente panneaux et choisir un exemple. Le bouton **Dictionarium** ouvre sa fiche avec identifiant, domaine et version. Les valeurs sont fictives.
- Ouvrir **Academie** pour les dix missions, les exercices et la progression. Choisir l’assistance dans sa barre d’outils. Les exercices privilégient les termes à revoir. Les fiches des pièces de Chac et des cartes de Liber celluls restent accessibles pendant les parties.
- Dans **Progress**, exporter le profil avant de changer de navigateur ou d’adresse. Le JSON contient aussi les documents enregistrés, messages et brouillons locaux. Le garder privé. Enregistrer ses travaux avant tout import. Le remplacement demande confirmation.
- Dans **Dictionarium**, sélectionner une fiche pour l’ajouter à l’historique, puis ★ pour la conserver en favori. Le bouton **Aa** des fenêtres ou **Start → Revision lingual** permet d’inspecter une commande. Échap quitte ce mode.
- Après le premier chargement et la mise en cache, le bureau fonctionne hors connexion. Utiliser la commande d’installation du navigateur si disponible. Après une reconstruction, fermer les onglets du site puis rouvrir pour activer le nouveau cache.
- Vérifier les sources et les parcours Chromium avec `npm run browser:install` puis `npm run check`. Le fichier [netlify.toml](netlify.toml) prépare la publication statique de `dist/`. Le [site indépendant](https://interlingue-os.netlify.app/) utilise une publication statique manuelle.

## Réutiliser le référentiel

Le [portail indépendant](http://127.0.0.1:8071/dictionary.html) permet de consulter les variantes et les attestations disponibles, et de proposer une correction via **Detallies · GitHub**. Les brouillons du portail sont séparés du profil du bureau. Les liens externes nécessitent une connexion.

Après compilation, les fichiers `dist/interlingue.{json,csv,tbx,po}` dérivent de [la base de recherche](lexicon/entries.json), des [ajouts du bureau](lexicon/desktop.json), des [applications](lexicon/suite.json) et des catalogues. Utiliser l’identifiant stable, plusieurs concepts pouvant avoir la même graphie. Le JSON inclut le registre des sources. Le CSV encode les listes en JSON. Le TBX regroupe les termes par concept et par langue. Le PO fournit les libellés anglais → ie avec identifiant en `msgctxt` et marque `fuzzy` pour relecture. Il ne couvre pas les phrases sans équivalent anglais. Respecter les [droits des données](lexicon/LICENSE.md) et les restrictions propres aux sources.

## Repères

- [Vision](docs/VISION.md) · [Avancement](docs/PROGRESS.md) · [Feuille de route](docs/ROADMAP.md)
- [Terminologie](docs/TERMINOLOGY.md) · [Sources et recherche locale](docs/SOURCES.md) · [Localisation](docs/LOCALIZATION.md) · [Contribution](CONTRIBUTING.md)
- [Architecture](docs/ARCHITECTURE.md) · [Ergonomie](docs/DESIGN.md) · [Décisions](docs/DECISIONS.md) · [Tests](docs/TESTING.md)
- [Historique](CHANGELOG.md) · [Instructions pour les agents](AGENTS.md)

Le code original est sous [MIT](LICENSE). Les données terminologiques originales sont sous [CC BY-SA 4.0](lexicon/LICENSE.md). Les contenus tiers conservent leurs propres conditions.
