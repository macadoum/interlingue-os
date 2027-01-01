# Suivi · Étape 04

**Branche `etape-04-finalisation` issue de `4d9f28f`. [Version d’essai publique](https://interlingue-os.netlify.app/) indépendante de Cosmoglottism.**

- [Lancement et exports](../README.md) · [Bureau](http://127.0.0.1:8071/) · [Dictionnaire](http://127.0.0.1:8071/dictionary.html). Academie regroupe les missions automatiques, exercices, assistance et profil. Aucun compte requis.
- Sept exercices en situation, une mission du jour et quatre succès. Navigator propose neuf sites simulés, des favoris modifiables, un historique d’exemple et des options de confidentialité. Terminal propose seize commandes documentées dans l’aide.
- Feuille éditable, menus, infobulles, styles et alignement par paragraphe. Même format IEOS/2. Le tableur propose des feuilles, une barre de formules, des outils de mise en forme et un budget d’exemple. Liber celluls est jouable avec reprise locale. Le lecteur ouvre les vidéos choisies sur l’appareil.
- Atelier de dessin propose douze outils avec infobulles, la palette, le zoom et une copie PNG. Chac permet de jouer avec les deux couleurs contre le programme local.
- Laboratoria donne accès à 300 exemples dans trente domaines. Pour les 100 derniers concepts, 34 renvois aux sources figées du cache, sans validation automatique.
- 574 concepts dans 40 domaines, tous provisoires. 183 fiches avec observations ou renvois, 26 avec variantes. Les renvois ponctuels n’établissent pas à eux seuls le sens informatique.
- Contrôle ciblé des identifiants, chaînes et graphies. Cinq paires homographes à maintenir distinctes (Carte, Range, Chac, Rey, Dama). Les domaines séparent notamment cartes et échecs. Vérifier en relecture la proximité entre Navigator et Navigator Web, et entre Posta et Electronic posta. Les nouveaux libellés pédagogiques, dont Academie et Immersion, restent dans le catalogue en attente d’étude. Aucune attestation ajoutée.
- Contrôle de référence par `npm run check`. Captures dans `test-results/`. La vérification de l’issue préremplie intercepte son URL sans envoi à GitHub. À poursuivre sur appareils réels et avec une relecture indépendante.

## Archives · Étape 03

- Start → Ludes à http://127.0.0.1:8071 après compilation. Chac et Liber celluls sont pédagogiques. Dragga-mines et Serpente sont jouables, avec résultats et records dans le profil local.
- 74 ajouts provisoires dans lexicon/suite.json, dont 18 avec renvoi ponctuel à OcciDict. 274 fiches à relire. Les événements restent en mémoire, sans points de progression.
- npm run check inclut les parcours Chromium de tests/games.test.mjs. Captures dans test-results/.

## Archives · Étape 02

- Après compilation avec `npm run build`, lancer `npm start` et ouvrir http://127.0.0.1:8071. Le menu Start regroupe les applications. Même profil local que pour le bureau initial.
- Panneau de configuration, corbeille, navigateur fictif, bureautique, échanges locaux et cinq accessoires. Formats internes .ied, .ies et .iep. Les brouillons et préférences sont locaux. Les documents doivent être enregistrés.
- 124 ajouts provisoires dans lexicon/suite.json, dont sept avec repères dans le cache. Total de 200 entrées en attente de relecture. Interface complémentaire dans locales/suite.ie.json.
- Les sept types d’événements métier restent en mémoire, sans points ni missions. Contrôle avec `npm run check` et les parcours Chromium de tests/suite.test.mjs.

## Archives · Étape 01

**Bureau virtuel livré localement. Étape 02 non commencée.** Le [plan en quatre étapes](ROADMAP.md) remplace les anciennes phases. Le nom de branche historique reste inchangé. Aucune publication.

- Depuis la racine, `npm start` puis http://127.0.0.1:8071 après compilation. Utiliser la même adresse et le même profil pour retrouver documents, préférences et propositions. Les textes en cours doivent être enregistrés.
- Elm gère les fenêtres, l’explorateur, le bloc-notes, la calculatrice, l’affichage et le dictionnaire. Une fenêtre par application. Déplacement et redimensionnement à la souris. Double clic pour ouvrir un fichier, clic droit pour les commandes, bouton ? pour les traductions au survol.
- Les 57 fiches de recherche restent intactes. Les 19 ajouts de lexicon/desktop.json renvoient à locales/desktop.ie.json. Tout reste provisoire. Prévoir une relecture humaine avant toute validation.
- Contrôle avec `npm run check` et captures Chromium dans test-results/.

## Archives de la recherche antérieure
### État réel · 31 décembre 2026

**Recherche de phase 02 terminée, relecture humaine en attente. Phase 03 non commencée.** Dépôt [macadoum/interlingue-os](https://github.com/macadoum/interlingue-os). Vérifier [Actions](https://github.com/macadoum/interlingue-os/actions) pour la révision considérée.

- 57 concepts étudiés, dont les deux démonstrations de phase 01. Tous sont `pending`. 56 ont au moins une observation de sens exact, dont 54 dans une localisation. Pour `browser.address_bar`, seule la construction proposée est disponible. L’affichage de démonstration conserve ses deux libellés, sans changement Elm.
- Le [registre et son mode d’emploi](SOURCES.md) sont le point de départ. Après `npm ci`, lancer `node scripts/research.mjs --fetch --check` sur un nouveau poste. Pour le pilote, 182 observations sur 192 ont été retrouvées par clé et forme dans les fichiers figés. Les dix autres ont été contrôlées directement (quatre passages web, trois entrées TBX, trois chemins YAML).
- Relire les [choix terminologiques](TERMINOLOGY.md) avec le [guide provisoire](LOCALIZATION.md). Les discussions prioritaires concernent la barre d’adresse, la distinction entre sauvegarde et archivage, les commandes de session, les accents et les consonnes doubles. Les recherches documentaires encore ouvertes figurent dans SOURCES.
- Aucun déploiement, développement d’application ou signalement interactif. Les modifications du référentiel requièrent un [avis indépendant avant fusion](../CONTRIBUTING.md).
