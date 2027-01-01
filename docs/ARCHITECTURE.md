# Architecture

## Flux actuel

1. [Données](../lexicon/) et [catalogue](../locales/ie.json) sont des fichiers JSON UTF-8. Aucune dépendance vers Elm dans le référentiel.
2. [data.mjs](../scripts/data.mjs) valide les schémas avec Ajv, les identifiants, les relations, les renvois aux sources et le concept initial. [build.mjs](../scripts/build.mjs) sélectionne les champs d’affichage, échappe les données intégrées au HTML et copie les ressources statiques. Le compilateur produit `dist/elm.js`.
3. La construction combine les fiches avec les ajouts provisoires de `lexicon/desktop.json` et les chaînes de `locales/desktop.ie.json`. Le navigateur lance Elm avec les données et le profil local. Deux ports couvrent la sauvegarde dans localStorage et les erreurs. Aucun réseau requis.
4. Main.elm coordonne les fenêtres et les cinq applications. Files.elm, Calc.elm et Lexicon.elm isolent les opérations réutilisables. CSS et SVG restent dans public/.

## Étape 02

Le champ facultatif data du profil v1 contient préférences et collections locales. Les états de travail et les 40 derniers événements restent en mémoire. Data.elm encode les collections, Writer.elm gère les plages de style et Sheet.elm évalue les formules sans exécution de code. Les documents structurés portent un en-tête IEOS/2. Le port audio commande uniquement les sons locaux. Les ajouts provisoires et leur traduction sont lus à la construction depuis lexicon/suite.json et locales/suite.ie.json.

## Étape 04

Learn.elm définit les gains, missions et exercices. Main.elm relie les événements aux changements de profil. Le bureau et dictionary.html partagent la vue lexicale Elm. Le portail utilise une clé locale distincte. bridge.js isole les interactions explicites avec les fichiers, le presse-papiers et le formulaire GitHub. reference.mjs produit les exports et une version liée aux données. offline.mjs génère le service worker après compilation. Les profils ne font jamais partie des ressources du cache statique.

Learn.elm définit les exercices pratiques et les succès. L’application cible déclenche la validation du seul exercice lancé. La consigne en cours reste temporaire. Le profil conserve les gains et le dernier jour récompensé. Les nouvelles chaînes figurent dans locales/activities.ie.json.

Sites.elm décrit le réseau simulé et les routes locales ie://. Les visites acceptent les anciennes chaînes simples et les nouveaux enregistrements horodatés. Les exemples initiaux apparaissent uniquement en l’absence de clé history. Un historique vidé est enregistré comme liste vide. Le mode privé garde la navigation dans les onglets temporaires. Avec l’effacement à la fermeture, l’historique reste en mémoire et sort vide dans les sauvegardes et exports.

Console.elm résout les chemins sur les fichiers virtuels. Il partage la liste des commandes avec l’aide et la complétion. Les sorties et les 60 dernières saisies restent en mémoire. Aucun processus externe ne peut être lancé.

Writer.elm calcule les plages et les styles à partir du format IEOS/2. Le composant ie-paper de public/writer.js restitue les plages en nœuds texte et synchronise la sélection native en unités UTF-16. Les exemples du laboratoire proviennent du champ sample des fiches de lexicon/suite.json. Le champ context conserve la phrase d’usage en ie et definition la définition française.

Les classeurs .ies conservent les clés de la première feuille. Le champ facultatif `_sheets` contient les autres feuilles sérialisées. Les formules se réfèrent à la feuille active et les 25 derniers états d’annulation sont conservés jusqu’au changement de feuille.

Dans l’atelier, Elm gère les outils, les options et les piles de gestes. Le composant ie-canvas de public/paint.js capture les coordonnées relatives à la toile, trace la prévisualisation et renvoie une commande par geste. Il relit aussi les segments IEOS/2 historiques. Le quadrillage et le zoom restent des aides visuelles, absentes du PNG. Les commandes antérieures au dernier effacement restent annulables pendant la séance et sont exclues du fichier enregistré.

Chess.elm calcule les coups légaux puis simule les réponses. Le niveau débutant examine un demi-coup et le niveau intermédiaire en examine deux. La notation interne utilise des indices de 0 (a8) à 63 (h1). Le profil conserve la couleur, le niveau et les coups sous `chess.board`. Les coups sont rejoués après validation à la restauration, dans la limite de 600 demi-coups. L’ordinateur attend que la fenêtre soit active. La triple répétition et la règle des cinquante coups donnent automatiquement la nulle.

Free.elm applique les règles de déplacement. Le champ `free.board` conserve la graine initiale et les coups. À la restauration, chaque coup est vérifié avant d’être rejoué. Les figures proviennent du dessin original court.svg.

Le composant local-video ouvre un fichier vidéo choisi dans le navigateur. Il révoque son URL temporaire lors d’un changement de fichier ou à la fermeture. Le contenu reste hors du profil et du cache de l’application.

## Orientations historiques pour les extensions

- Le modèle racine coordonnera fenêtres, fichiers et corbeille virtuels, presse-papiers, préférences système et graphiques, lexique, apprentissage, expérience, succès, records, sauvegardes et missions actives.
- Chaque application ou jeu aura son propre modèle, ses messages, sa fonction de mise à jour et ses tests. Le parent traitera les demandes sur les ressources communes. Un événement de domaine comme « document enregistré » pourra informer missions et progression sans que le traitement de texte attribue de points.
- Les opérations resteront dans la simulation. Les paramètres et fichiers réels de la machine sont hors périmètre. Pour la persistance, prévoir un profil local versionné, des migrations testées par version, un export volontaire et un import vérifié avant remplacement. Au besoin, des ports dédiés relieront Elm à IndexedDB. Garder décodage et migrations en Elm.
- Le futur mode de révision associera chaque commande à son identifiant. Après consultation de la fiche, l’utilisateur pourra ouvrir le formulaire GitHub de correction prérempli et vérifier son contenu avant envoi. Uniquement les champs du formulaire, contexte générique, aucune clé API ni transmission automatique de données ou de fichiers.
- Les futurs exports JSON, CSV, TBX, PO et glossaire HTML dériveront des données communes validées, en filtrant selon les droits. Ils resteront reproductibles et sans édition manuelle. Le portail pourra les utiliser sans le bureau.
