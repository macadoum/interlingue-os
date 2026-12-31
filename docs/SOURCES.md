# Sources et recherche locale

Le [registre](../lexicon/sources.json) contient 58 notices consultées les 30 et 31 décembre 2026. **L’unité est la ressource** (un fichier, un numéro, un catalogue ou une édition). Une notice vérifiée indique que le document a été ouvert et identifié au niveau décrit. Ni les éditions signalées par une annonce, ni chaque entrée d’un dictionnaire n’ont été vérifiées intégralement. Deux fichiers ou deux interfaces de recherche peuvent avoir la même origine.

## Reprendre une recherche

Après `npm ci`, la première commande ci-dessous prépare un cache privé ignoré par Git. C’est la seule option qui contacte le réseau. Elle lit 22 fichiers publics figés sur GitHub (3,4 Mo cumulés), sans compte ni serveur local. Les consultations suivantes relisent les octets et vérifient leur SHA-256. En cas d’écart, examiner la provenance avant tout changement d’empreinte.

```sh
node scripts/research.mjs --fetch --check
node scripts/research.mjs "Enregistrer sous"
node scripts/research.mjs --source=xed "Save"
node scripts/research.mjs --source=occ-de "Datei"
node scripts/research.mjs --fold folder
node scripts/research.mjs --near anular
node scripts/research.mjs --contains gard
node scripts/research.mjs --source=epiphany --contains "new tab"
```

- Sans cache, les fiches et leurs renvois restent consultables, y compris par équivalent français. Les corpus externes sont principalement anglais–ie et allemand–ie. Les fichiers absents sont signalés. Pour ne récupérer qu’une source, ajouter par exemple `--source=nautilus` à `--fetch`.
- Par défaut, mot entier ou valeur complète, sans distinction de casse, accents conservés. `--fold` ignore les marques diacritiques. `--near` accepte une insertion, suppression ou substitution sur un mot. `--contains` cherche une suite de caractères, utile pour les phrases et les familles, sans analyse morphologique.
- D’abord les concepts et leurs preuves, puis les résultats bruts avec source, emplacement, traduction et première référence de code disponible. Les mnémoniques PO sont aussi recherchés sans marqueur. Les clés des JSON peuvent être des identifiants techniques. La recherche d’un sens anglais doit alors passer aussi par le pilote.
- `--check` contrôle les formes à leur clé exacte dans les fichiers figés. Relire le contexte et contrôler séparément les pièces hors cache. Les tests de CI restent hors ligne pour la partie linguistique. Le volume ne justifie pas un index SQLite.

## Répertoire raisonné

### Dictionnaires, formation et langues de départ

| Accès | Portée et limites |
|---|---|
| [OcciDict](https://occidental-lang.com/dictionaries/) · [CSV](https://github.com/occidental-lang/dictionaries/tree/dc55b2c242fa60b64a718af5c1d3214bf14b7607/data) | `occ-en` et `occ-de` donnent respectivement 13 622 et 12 494 lignes de données, dont des doublons de vedettes. Interrogation inverse possible. Le projet rassemble des matériaux divers. Ne pas attribuer une ligne à Kemp et Pope sans collation. Pas de CSV français dans cette révision. |
| [Kemp et Pope](https://github.com/ne-alinome/english-interlingue-dictionary) · [colophon](https://github.com/ne-alinome/english-interlingue-dictionary/blob/eb61fb45069a363964748f8313b4d8dd95451c7a/src/header.adoc) | Charles Kemp et F.R. Pope, *English-Interlingue Dictionary*. Le colophon de Marcos Cruz indique 1958. Le [projet plurilingue](https://github.com/ne-alinome/dictionarium-plurilingual-de-interlingue) indique 1956. Retenir la date du colophon pour décrire cette source numérique et vérifier le tirage papier avant de trancher. Le projet plurilingue décrit les données allemandes de Thomas Schmidt et tchèques et espéranto de Bedřich Plavec. |
| [Narod](https://interlingue.narod.ru/vocabulariums.htm) | ZIP TXT et XLS annoncés pour Kemp et Pope. Dans `Rad/Radicarium.html`, métadonnée description, *Radicarium directiv* d’E. de Wahl, 1925. La [chronologie B 8, p. 42](https://cosmoglottism.netlify.app/numeros/b/1936/008/#p-42) mentionne huit langues. Vérifier la portée de l’adaptation HTML avant de lui attribuer cette couverture. Répertoire de racines, filiation étymologique à instruire séparément. |
| [Catalogue A 71, juillet–août 1930](https://occidental-lang.com/cosmoglotta/nro/071.html) | Chercher « BERGER ». *Dictionnaire Français-Occidental* (316 p.) et *Index Occidental-Français* (40 p.). [B 40](https://occidental-lang.com/cosmoglotta/nro/B-040.html) annonce l’épuisement. [A 145, p. 48](https://cosmoglottism.netlify.app/numeros/a/1949/145/#p-48) nomme Ric Berger. [A 149, p. 112](https://cosmoglottism.netlify.app/numeros/a/1949/149/#p-112) signale un retard sous le titre français–Interlingue. Aucune identité d’édition déduite. Pas d’entrée française citée de seconde main. Aucun dictionnaire étymologique spécialisé ni répertoire autonome classé par finales n’a été confirmé. |
| [B 94, p. 107](https://cosmoglottism.netlify.app/numeros/b/1947/094/#art-78) · [B 96, p. 10](https://cosmoglottism.netlify.app/numeros/b/1948/096/#p-10) | Le premier écrit **Josef Gär** et lui attribue le premier lexique allemand–Occidental. Le second cite le *Wörterbuch Occidental-Deutsch und Deutsch-Occidental* d’A. Matejka. Dates des articles uniquement. Retrouver les volumes. |
| [Haas](https://occidental-lang.com/Grammatica-de-Interlingue/) · [Ramstedt](https://github.com/ne-alinome/interlingue-course-in-10-lessons) | Grammaire de 1956 et adaptation pédagogique du cours de 1929, respectivement. Aucune attribution de dictionnaire à ces auteurs sur cette seule base. Voir la [méthode](TERMINOLOGY.md). |
| [Hunspell-ie](https://github.com/Carmina16/hunspell-ie) · [outil de dérivation](https://occidental-lang.com/derive-from-verb/) | Vérifier les flexions et les radicaux. Le correcteur et le calcul automatique ne prouvent aucun sens. |
| [Glosbe](https://glosbe.com/en/ie) · [Wiktionnaire](https://ie.wiktionary.org/) | Consultation manuelle. L’entrée `computator` du Wiktionnaire renvoyait 404. Exiger une provenance identifiable, écarter les sorties automatiques, y compris l’aide de traduction de la grammaire. |

### Presse, récits et communautés

Consulter [Cosmoglottism](https://cosmoglottism.netlify.app/), [son dépôt à la révision examinée](https://github.com/macadoum/cosmoglottism/tree/ea18598f6acc8075ff4748be67cff76bb812ff1d/data) et les [transcriptions A et B](https://occidental-lang.com/cosmoglotta/index.html). La réception d’un même article sur deux sites ne double pas son poids. Dans une copie déjà disponible, ajouter le chemin du répertoire de données, en lecture seule.

```powershell
node scripts/research.mjs --archive="C:\ProjetIA\Cosmoglotta\data" --contains "computatores electronic"
```

Le résultat donne le fichier, le numéro interne, l’article, la vue et le bloc. Exemple vérifié sur l’image locale, [Cosmoglotta 214, janvier–février 1960, p. 4](https://cosmoglottism.netlify.app/cosmoglotta-1951/nr-214/#p-4), *Li machine por traducter*, section *Li sub-programmas*. La vue ne correspond pas toujours à la page imprimée. Vérifier aussi les langues de citation et le statut OCR.

| Ensemble | Où chercher |
|---|---|
| Kosmoglott, Svissia et [Helvetia](https://cosmoglottism.netlify.app/helvetia/) | `--archive` lit `kosmoglott.json` et `bulletins.json`. |
| Cosmoglotta A et B | `data/catalogue.json` et `rg -n -i -C 1 'radicarium' pages/numeros` depuis une copie existante. |
| Suite 1951–1972, [IE-Munde](https://cosmoglottism.netlify.app/ie-munde/) et numéros modernes | `--archive` lit `continuation_text.json` et `periodica_text.json` selon les numéros disponibles. Consulter les métadonnées homonymes sans suffixe. |
| Autres numéros et lectures | `narod_text.json` par numéro, dont [290](https://cosmoglottism.netlify.app/cosmoglotta-modern/nr-290/#art-3) et [298](https://cosmoglottism.netlify.app/cosmoglotta-modern/nr-298/#art-3). Pour [Comunité](https://cosmoglottism.netlify.app/cosmoglotta-comunite/), utiliser la lecture du portail. Pour [Salute, Jonathan!](https://cosmoglottism.netlify.app/salute-jonathan/), consulter les sections de `jonathan.json`. |

[Computator](https://ie.wikipedia.org/wiki/Computator?oldid=139354) donne une définition et une coquille interne (*compatator*). Distinguer le texte de l’article des menus hérités de MediaWiki. Le [fil public sur une erreur de dictionnaire](https://groups.io/g/interlingue/topic/112254765) a été repéré par son extrait indexé. La page directe a renvoyé un contrôle d’accès. Fil non compté, aucune citation ni consultation de canal privé.

### Logiciels et glossaires

Les liens directs vers les fichiers, commits, dates et licences sont sous `type: localization` dans le registre. La colonne `quality` donne pour les PO le nombre de premières formes non vides hors `fuzzy` sur les messages actifs, puis les formes non vides signalées `fuzzy` après « + ». Pour JSON, clés anglaises présentes et non vides hors métadonnées au même commit. Pour Fluent, identifiants de messages communs au fragment. Ces mesures n’évaluent ni les pluriels complets ni la qualité humaine.

| Piste examinée | Résultat et interprétation |
|---|---|
| [MediaWiki](https://github.com/wikimedia/mediawiki/blob/cf34ef1432e38e977a8b46178b1fd5d8706873d4/languages/i18n/ie.json), VisualEditor | `mw` et `ve`, JSON, respectivement 1 430/4 043 et 7/31 pour le seul composant ve-wmf. [Mise à jour du 29 décembre](https://github.com/wikimedia/mediawiki/commit/e4e79072e69d0e06e178b66d3e810b660d36cd61) venant de Translatewiki. Portail Translatewiki direct en 403. Les sites Wikimedia réutilisent ces messages. |
| [GNOME 51](https://l10n.gnome.org/languages/ie/gnome-51/ui/) et [KDE KF6](https://l10n.kde.org/stats/gui/trunk-kf6/team/ie/) | PO de Web, Files, GTK, Settings, Evolution, Dolphin et Ark. Le miroir GitHub et [GitLab GNOME](https://gitlab.gnome.org/GNOME/epiphany/-/raw/main/po/ie.po) donnent accès au travail amont. Les PO GNOME datent souvent de 2022. Les statistiques de la branche stable actuelle diffèrent des catalogues historiques. |
| [Debian](https://www.debian.org/international/l10n/po/ie) et distributions | Index des paquets, dont VLC et Plasma à explorer. PO vérifiés pour Thunar, Xfce Panel, IceWM, Sticky, Warpinator et Xed. Ne pas attribuer les traductions amont à Debian. Le lien Ubuntu `/+lang/ie` a répondu 404. |
| [Weblate](https://hosted.weblate.org/api/projects/bottles/languages/) | La page publique exigeait un contrôle d’accès. L’API du projet Bottles donne 340/691 à `code=ie`. Le PO du dépôt confirme les chaînes, 328/676 hors fuzzy dans son état figé. IceWM renvoie à l’instance openSUSE. |
| [Pontoon](https://pontoon.mozilla.org/ie/) | [TBX](https://pontoon.mozilla.org/terminology/ie.tbx) de 58 concepts, [TMX](https://pontoon.mozilla.org/translation-memory/ie.all-projects.tmx) avec Common Voice et terminologie. Fichier Fluent de contribution vérifié. Aucun `ie` dans [all-locales de Firefox](https://github.com/mozilla-firefox/firefox/blob/main/browser/locales/all-locales). Ne pas annoncer Firefox traduit. |
| Web, lecteurs et mobile | Mastodon JS (JSON) et Rails (YAML), Kiwix Desktop, Koodo Reader et [Syphon](https://github.com/syphon-org/syphon) (JSON). Syphon atteste l’usage dans un client mobile. Pas de test sur appareil. Aucun XML Android ou XLIFF d’interface confirmé. TBX et TMX sont des échanges XML. |
| Autres recherches | [LibreOffice](https://translations.documentfoundation.org/languages/ie/) affichait zéro traduction. Pas d’équipe `ie` trouvée dans la [liste GNU Translation Project](https://translationproject.org/team/index.html). GitLab général en erreur 500 et recherche Codeberg limitée (429). Aucun résultat négatif ne prouve une absence universelle. |

### Droits et reproductibilité

Les valeurs `redistributable` signalent une licence libre identifiée, sous ses conditions. Conserver les notices, attributions, modifications et obligations de fourniture du source applicables. `reference_only` couvre les droits inconnus et les restrictions de reprise. Le champ `rights` détaille le doute. `download` désigne la possibilité technique d’obtenir des données, sans autorisation implicite de les publier. Les droits de réédition du dictionnaire de Berger, de la transcription de Kemp et Pope et des archives restent à établir.

Le cache distingue l’étude locale de la diffusion. Seuls les fichiers publics figés portant `sha256` alimentent le cache, y compris des fichiers dont l’intégration au lexique demanderait de clarifier les droits. Les autres restent des renvois. Ne pas versionner le cache, les textes complets, les exportations ni les coordonnées des traducteurs. La [licence des données](../lexicon/LICENSE.md) porte sur les contributions originales. Toute extension du cache demande de contrôler la provenance, la taille et la licence, puis de figer URL et empreinte et de vérifier à nouveau les attestations.
