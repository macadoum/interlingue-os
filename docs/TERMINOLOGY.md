# Méthode terminologique

[entries.json](../lexicon/entries.json) reste la source de vérité. Appliquer le [schéma de phase 01](../lexicon/schemas/entries.schema.json) et consulter le [registre](SOURCES.md) avant de chercher une nouvelle source. La cible est l’Occidental-Interlingue (`ie`, également `ile` dans certains outils). Écarter l’Interlingua (`ia`), les noms de langue seuls et les résultats de traduction automatique.

## Choisir une forme

1. **Définir l’effet observable.** Que peut faire l’utilisateur avant et après l’action, sur quel objet, avec quelle réversibilité ? Préciser le domaine, la catégorie grammaticale, le contexte et les sens exclus. *Reset* peut viser des valeurs d’usine ou simplement l’état précédent. Séparer ces sens dès que le produit les distingue.
2. **Rechercher dans les deux sens.** Partir du français et de l’anglais, vérifier chaque candidat en ie, puis ses flexions, graphies et parents. Consulter d’abord les données et le cache. Comparer les sens généraux, les usages en prose, les commandes et les messages complets. Conserver les contre-exemples utiles.
3. **Classer les preuves sur deux axes.** Pour le sens, privilégier la même opération en contexte réel, puis un usage voisin et enfin un sens général. Pour la forme, contrôler la grammaire, les ouvrages lexicographiques, la clarté et la continuité d’usage. Une interface peut établir un sens numérique et contenir une faute. Un dictionnaire ancien peut établir une forme et ignorer l’opération moderne.
4. **Peser les témoins.** Préférer une attestation localisée et relue à une occurrence isolée de provenance inconnue. Vérifier la date effective du texte, l’auteur, les reprises et la version du logiciel. Plusieurs dépôts peuvent partager traducteur, mémoire, code ou dictionnaire. Écarter les messages vides ou fuzzy, les calques inexpliqués et les passages manifestement automatiques. Ne pas additionner des occurrences comme des votes.
5. **Comparer les candidats.** Examiner intelligibilité, internationalité, ambiguïté, naturel, concision, régularité des dérivés, famille lexicale et usage contemporain. Un mot existant adéquat a priorité sur une invention. Tester le résultat en bouton, en phrase et dans le sens inverse. Documenter les limites et toute divergence avec une source forte.
6. **Décider provisoirement.** Un candidat bien attesté peut rester contestable. Si le schéma impose une forme et que seule une hypothèse existe, employer `modern_proposal`, `pending` et commencer la justification par « Candidature ouverte ». Si aucune hypothèse n’est défendable, garder la question en issue jusqu’à instruction. Ne jamais remplir le champ avec un faux mot ou un équivalent français.

## Formation et contrôle

Consulter les paragraphes de Fritz Haas dans la [grammaire de 1956](https://occidental-lang.com/Grammatica-de-Interlingue/). Les recommandations de présentation sont réunies dans le [guide](LOCALIZATION.md).

- [Accent § 8](https://occidental-lang.com/Grammatica-de-Interlingue/03-Accentuation.html) et [orthographe §§ 10–11](https://occidental-lang.com/Grammatica-de-Interlingue/04-Ortografie.html). La règle générale place l’accent avant la dernière consonne, avec exceptions notamment pour *bil, ic, im, ul*. Vérifier les finales et les composés. L’accent écrit distinctif se conserve dans les données, notamment sur une voyelle finale (*menú*). Simplifier les consonnes doubles demande de vérifier prononciation et famille. Les graphies historiques restent recherchables.
- [Verbe §§ 65–81](https://occidental-lang.com/Grammatica-de-Interlingue/10-Verb.html). Pour les verbes dynamiques et les suffixes *-ion, -or, -ori, -iv, -ura*, établir le thème perfectif de Wahl. Ôter *-er* aux verbes en *-er*, sinon le *-r*. Après voyelle, ajouter *t*. Remplacer *d* ou *r* final par *s*. Garder les autres consonnes. Ainsi *crear → creat → creation, creator*, *exploder → explos → explosion*, *constructer → construct → construction*. Vérifier les exceptions, notamment *seder → session* et *venir → vention*, puis les radicaux particuliers du § 81. Ne pas appliquer la règle à tout substantif.
- [Formation §§ 124–143](https://occidental-lang.com/Grammatica-de-Interlingue/17-Parolformation.html). Examiner le sens des préfixes avant de les combiner. *Re-* exprime notamment la répétition (§ 128), compatible avec *Refar* et *Recargar*. Le § 136 distingue l’action ou le résultat en *-ion* et l’agent ou instrument en *-or*. Vérifier le sens de chaque dérivé. Certaines terminaisons expliquent des formes existantes sans être productives (§ 142).
- Pour un composé nouveau, essayer le complément antéposé avec trait d’union, puis la construction avec adjectif ou complément explicite (§ 143). Pour `browser.address_bar`, *Barre de adresse* rapproche deux usages voisins. La construction reste à discuter. Conserver un emprunt international compréhensible quand les emplois techniques le justifient, comme *fólder*. Vérifier le pluriel et l’accent indépendamment de la langue de départ.

## Inscrire les preuves

Un identifiant ASCII stable par sens, segments séparés par des points, mots par des soulignés. Ne jamais recycler un identifiant. Les notes sont en français. `equivalents` contient des listes ordonnées, français et anglais obligatoires. La démonstration utilise la première forme de chaque langue. `variants` réunit des possibilités à évaluer, sans les rendre interchangeables. Réserver `discouraged` aux exclusions motivées, `examples` aux exemples originaux, `related` aux identifiants existants.

Chaque observation contient `sourceId`, `locator`, `form` et `sense`. Conserver l’orthographe et les marqueurs internes du fragment observé. Les formes d’affichage peuvent retirer un mnémonique, modifier l’initiale ou isoler un terme de sa phrase. Ne pas déduire une forme de dictionnaire en la présentant comme citation.

| Préfixe de `sense` | Portée |
|---|---|
| `[exact]` | Le passage établit ce sens informatique, éventuellement sous une forme fléchie ou concurrente. |
| `[voisin]` | Opération différente, concept apparenté ou exemple contrastif. |
| `[général]` | Mot, racine ou construction sans preuve de ce sens technique. |
| `[incertain]` | Témoignage dont la langue, la qualité ou l’interprétation demande confirmation. |

Le couple source et emplacement doit suffire pour revenir à la preuve. Pour un PO conserver `msgid` et, s’il existe, `msgctxt`. Pour JSON ou YAML, clé ou chemin exact. Pour CSV, ligne physique et vedette. Pour TBX, identifiant du concept et langue. Pour un ouvrage, édition, page ou paragraphe. Pour une revue, numéro et période dans la notice, puis page et section ou ancre dans la fiche. Pour un wiki, numéro de révision et passage. Citer le minimum nécessaire. En cas de changement amont, ne pas déplacer une ancienne référence vers un autre état du texte sans vérifier les fiches liées.

## Statut et relecture communautaire

L’origine de `preferred` reste distincte de l’état de la discussion. `attested` demande une preuve directe de la forme ou de son usage en contexte. `derived` demande une base attestée et une règle explicitée. `modern_proposal` marque une adaptation ou création encore hypothétique. Une preuve portant seulement sur un composant ne suffit pas pour l’ensemble. Les deux exemples `demo: true` demeurent provisoires et leur présence à l’écran n’est jamais une preuve.

1. Via le [formulaire de correction](../CONTRIBUTING.md), donner identifiant, sens, contexte générique, changement et motivation. Une proposition peut viser la forme préférée, une variante, une définition, la grammaire, un usage, une preuve absente, une source erronée ou la cohérence entre fiches.
2. Laisser `pending` jusqu’à l’examen. Passer à `discussed` lorsqu’un débat documenté a eu lieu. Consigner objections, alternatives et lien de discussion dans la révision datée. Examiner ensemble les familles touchées.
3. Pour `validated`, exiger une relecture humaine indépendante du sens, de la langue, des droits et des relations, avec justification publique et tests réussis. Une création exige en outre une recherche infructueuse documentée et l’examen de la formation. Retirer le caractère expérimental dans une révision motivée et vérifier la dépendance de la démo avant de changer son concept initial.
4. Garder l’identifiant si seul le libellé change. Conserver l’ancienne forme parmi les variantes ou exclusions motivées et l’historique dans `revisions` et Git. Pour un sens abandonné, employer `replaced` avec renvoi au successeur. Rouvrir une décision sur preuve nouvelle, en documentant le retour à l’examen. Corriger la fiche puis les messages concernés.
