# Architecture

## Flux actuel

1. [Données](../lexicon/) et [catalogue](../locales/ie.json) sont des fichiers JSON UTF-8. Aucune dépendance vers Elm dans le référentiel.
2. [data.mjs](../scripts/data.mjs) valide les schémas avec Ajv, les identifiants, les relations, les renvois aux sources et le concept initial. [build.mjs](../scripts/build.mjs) sélectionne les champs d’affichage, échappe les données intégrées au HTML et copie les ressources statiques. Le compilateur produit `dist/elm.js`.
3. Le seul JavaScript écrit pour le navigateur initialise Elm avec les données en paramètres (`flags`). Aucun accès réseau requis. [Lexicon.elm](../src/Lexicon.elm) décode la projection des fiches. [Main.elm](../src/Main.elm) applique Model – Update – View avec `Browser.element`. Le modèle contient le catalogue, les entrées et la sélection, ou une erreur. Le message `Select` change la sélection. La vue affiche les données correspondantes.
4. Le CSS reste séparé. Aucun serveur applicatif, service distant ou port Elm en phase 01.

## Limites à conserver lors des extensions

En phase 02, la projection de démonstration est limitée aux fiches `demo: true`. Le concept initial doit en faire partie. Le script de recherche et son cache sont indépendants de la construction.

- Le modèle racine coordonnera fenêtres, fichiers et corbeille virtuels, presse-papiers, préférences système et graphiques, lexique, apprentissage, expérience, succès, records, sauvegardes et missions actives.
- Chaque application ou jeu aura son propre modèle, ses messages, sa fonction de mise à jour et ses tests. Le parent traitera les demandes sur les ressources communes. Un événement de domaine comme « document enregistré » pourra informer missions et progression sans que le traitement de texte attribue de points.
- Les opérations resteront dans la simulation. Les paramètres et fichiers réels de la machine sont hors périmètre. Pour la persistance, prévoir un profil local versionné, des migrations testées par version, un export volontaire et un import vérifié avant remplacement. Au besoin, des ports dédiés relieront Elm à IndexedDB. Garder décodage et migrations en Elm.
- Le futur mode de révision associera chaque commande à son identifiant. Après consultation de la fiche, l’utilisateur pourra ouvrir le formulaire GitHub de correction prérempli et vérifier son contenu avant envoi. Uniquement les champs du formulaire, contexte générique, aucune clé API ni transmission automatique de données ou de fichiers.
- Les futurs exports JSON, CSV, TBX, PO et glossaire HTML dériveront des données communes validées, en filtrant selon les droits. Ils resteront reproductibles et sans édition manuelle. Le portail pourra les utiliser sans le bureau.
