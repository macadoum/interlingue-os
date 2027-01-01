# Décisions durables

## Étape 04 · Exercices pratiques

Une rotation de sept consignes suit le jour UTC déjà employé pour les révisions. Une première réussite par exercice rapporte 10 XP. Le bonus quotidien de 15 XP dépend du dernier jour récompensé. Les reprises restent libres, sans série obligatoire. Les dix missions historiques conservent leurs identifiants et leurs gains.

## Étape 04 · Dessin et échecs

Le dessin reste éditable dans le format .iep. Réserver le format PNG à une copie aplatie que le navigateur crée sur demande. Garder les règles et la recherche des coups dans Elm pour jouer sans service tiers, y compris hors connexion.

## Étape 04 · Classeur et médias

Conserver le format IEOS/2 des documents existants. Les feuilles supplémentaires utilisent un champ facultatif. Pour les vidéos, laisser le navigateur lire uniquement le fichier choisi pendant la session. Le profil local ne contient aucune copie du média.

## Étape 02

Conserver le profil local v1. Le navigateur et les échanges sont entièrement simulés. Les pièces jointes conservent une copie du document au moment de la sélection.

## Étape 01 · Version locale

Plan en quatre étapes. Le profil interlingue-os.v1 reste local au navigateur. Les propositions et le vocabulaire provisoire du bureau restent séparés des fiches de recherche.

## Phase 02 · 31 décembre 2026

- **Preuve et statut.** Conserver le schéma des concepts. Indiquer la portée de chaque observation dans `sense` et la justification du choix dans `rationale`. Un candidat obligatoire dans le JSON peut rester ouvert et exclu de la démonstration.
- **Provenance.** Étendre les quatre champs historiques du registre par des métadonnées de consultation. Figer les URL de fichiers dans les dépôts sources. Conserver les textes tiers à part, avec contrôle d’empreinte au lieu de les republier.
- **Recherche.** La lecture directe suffit au volume du pilote. `csv-parse` et `gettext-parser` (MIT, versions verrouillées) gèrent guillemets, entrées multilignes, contextes et pluriels sous Node 22. Ces outils de développement ne participent ni à la compilation Elm ni à l’exécution publique.

## Phase 01 · 2026-12-30

- **Progression locale.** Le profil v1 conserve les gains déjà attribués. Une découverte rapporte 2 XP, une étape 15 et une mission 50. Une victoire rapporte 25 XP par difficulté et un record 20 par jeu ou difficulté, une seule fois. Les scores continuent à évoluer séparément. Chaque palier de révision réussi rapporte 10 XP par concept une seule fois. Révisions après 1, 3, 7 puis 14 jours UTC, assimilation après trois réussites espacées et retour au départ sur erreur. Un niveau tous les 100 XP. Le signalement lui-même ne rapporte rien.
- **Autonomie.** Dépôt public distinct, sans dépendance de construction à Cosmoglottism. Les concepts, sources et messages sont séparés afin de permettre la réutilisation hors du bureau.
- **Données.** Un tableau de concepts suffit au petit volume actuel. JSON Schema draft-07 couvre la structure. Les contrôles transversaux restent dans un script Node. Réexaminer le découpage si les contributions concurrentes se gênent.
- **Exécution.** Elm 0.19.1 et paramètres d’initialisation intégrés à la page pour permettre l’ouverture locale. Node reste un outil de développement. Un test Chromium vérifie la chaîne réelle, de la compilation à l’interaction.
- **Licences.** MIT pour le code original, CC BY-SA 4.0 pour les données terminologiques originales. Vérifier séparément les droits de chaque apport externe. Ne pas intégrer une bibliothèque avant d’avoir établi son utilité, sa compatibilité technique et ses conditions de redistribution.

Les sept paquets Elm de [elm.json](../elm.json) acceptent Elm 0.19.1 et sont sous BSD-3-Clause. Leurs [notices](../public/THIRD-PARTY.txt) accompagnent la page. Les outils npm directs, verrouillés dans `package-lock.json`, sont le compilateur Elm et elm-format (BSD-3-Clause), Ajv et ajv-formats (MIT) ainsi que Playwright Core (Apache-2.0). Chromium sert uniquement aux tests. Revoir les licences et actualiser les notices lors des mises à jour.
