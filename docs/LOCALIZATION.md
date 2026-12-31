# Guide provisoire de localisation en Occidental-Interlingue

Ces choix éditoriaux restent ouverts à la relecture. Le [pilote](../lexicon/entries.json) donne les sources exactes, variantes et réserves. Les phrases d’essai ci-dessous illustrent le style proposé.

## Choisir selon la situation

| Élément | Proposition |
|---|---|
| Menu, bouton, commande de raccourci | Infinitif pour nommer l’action disponible, par exemple *Gardar*, *Deleter*. Groupe nominal bref pour le résultat conventionnel *Nov carte*. |
| Rubrique, fenêtre, onglet | Nommer l’objet ou l’activité (*Preferenties*, *Diarium*). Pour une fenêtre de choix, préciser l’action et l’objet. |
| Instruction | Impératif pour guider une personne, par exemple *Selecte un file.* Dans une demande courtoise, *Ples selecter un file.* Éviter de mêler *tu* et *vu*. |
| Dialogue et confirmation | Poser une question sur l’objet concerné et indiquer les conséquences. Essai *Esque deleter «{file}»?* avec boutons *Deleter* et *Anullar*. Signaler explicitement si la récupération est impossible. |
| Erreur | Dire ce qui a échoué, puis proposer une action possible. Essai *Ne successat aperter li file. Ples verificar li nómine.* Ne pas exposer de secret ni inventer une cause. |
| Notification | Décrire l’état atteint, par exemple *File gardat.* Distinguer une demande de transfert, une progression et une réussite. |
| Infobulle | Expliquer l’effet ou la destination et compléter un bouton ambigu. Indiquer le raccourci séparément. |

La [grammaire, §§ 68 et 75](https://occidental-lang.com/Grammatica-de-Interlingue/10-Verb.html) distingue infinitif, impératif égal au présent sans pronom et demande polie avec *ples* suivi de l’infinitif. Le choix de l’infinitif pour les commandes s’appuie sur Xed, Thunar et Epiphany. Un message complet a sa propre syntaxe.

## Écrire et intégrer

- Initiale majuscule au début du libellé, casse ordinaire ensuite, noms propres et sigles préservés. Garder les accents (*Menú*, *Fólder*, *Nómine*). Pas de point final sur une étiquette courte. Terminer les phrases, y compris les questions, selon [Haas §§ 118–123](https://occidental-lang.com/Grammatica-de-Interlingue/16-Interpunction.html).
- Réserver « … » à une action demandant encore des informations, par exemple *Gardar quam…* avant un sélecteur. Une action immédiate n’en prend pas. Stocker la ponctuation dans la chaîne d’interface.
- Conserver les combinaisons réelles du système. Pour une touche, *Tab* et *Delete* peuvent être des noms de clavier, alors que *Carte* et *Deleter* désignent l’onglet et l’action. Replacer les marqueurs mnémoniques selon le format, vérifier les collisions entre éléments visibles et l’accès sans souris.
- Traduire la phrase entière. Préserver balises, variables, types, échappements et cardinalité. Respecter les syntaxes du logiciel, dont `%s`, `%(file_count)d`, `$1` et les références Fluent. Pour les futurs messages du projet, préférer des paramètres nommés. Tester les noms longs, accents et valeurs vides.
- Pour les nombres entiers, prévoir une branche pour 1 et une autre pour 0 et les autres valeurs selon les PO étudiés. Vérifier la règle du moteur pour les décimales. [Haas § 26](https://occidental-lang.com/Grammatica-de-Interlingue/06-Substantive.html) donne *-s* et l’insertion euphonique de *-e-* après consonne lorsque la prononciation le permet. Essai *1 file*, *2 files*. Éviter les finales entre parenthèses et l’ajout automatique d’un suffixe.
- Noter dans la justification si la solution est littérale (*New Tab → Nov carte*), adaptée à l’effet, dérivée par règle, empruntée (*Fólder*), créée pour le besoin ou simplement orthographique (*Aplicar / Applicar*). Le champ `origin` dépend des preuves disponibles pour la forme entière.

## Pièges rencontrés dans les logiciels

| Cas vérifiable | Conséquence pour la traduction |
|---|---|
| `mw/savechanges` publie, `xed/_Save` enregistre et `sticky/Back Up` sauvegarde | Vérifier la visibilité et l’existence d’une copie. Conserver *Gardar* pour l’écriture courante et *Gardar quam* pour un nouveau nom. *Archivar* demande un contexte de récupération. |
| `nautilus/Cancel`, `_Cancel` et `Cance_l` | Trois graphies après retrait des mnémoniques. Préférer provisoirement *Anullar* pour abandonner le dialogue et *Defar / Refar* pour l’historique. |
| `epiphany/Bookmark` et `mozilla-tbx` c595, c596 | Le nom *marca-págine* et le verbe *marcar* ont deux rôles. Contrôler aussi le nom d’action et le résultat, comme *Descargar / Descarga* et le fichier obtenu. |
| `mw/login`, `logout`, `tooltip-pt-logout` et `syphon/button-login` | Le wiki alterne nom et verbe à la sortie. Essayer *Aperter session / Cluder li session* ensemble. Ne pas confondre déconnexion, fermeture et suppression du compte. |
| `mw/wrongpassword` et `userlogin-resetpassword-link` | Vérifier la formule de demande et le possessif. Le second associe *Vu* à *tui*. Préférer une phrase cohérente et une indication de reprise. |
| `gtk`, message commençant par *A file named*, et `warpinator`, demande contenant `%(sender_name)s` | Conserver la cible dans une confirmation de remplacement et le nombre dans un transfert. Vérifier avec 0, 1 et 2 fichiers. |
| `kiwix/settings`, `settings/Settings` et `epiphany/Privacy` | *Preferenties* et *Parametres* se recouvrent. Nommer la rubrique par sa fonction. *Privatie* couvre la vie privée, sans garantir le chiffrement. |
| `koodo/Search my highlights` et `panel/Close Window` | *Serchar my highlights* reste hybride. *Clúder* et *Cluder* demandent une décision d’accentuation. La présence d’une valeur ne garantit pas une bonne traduction. |
