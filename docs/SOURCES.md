# Registre des sources

Aucune source linguistique vérifiée ou incorporée en phase 01. Le [registre JSON](../lexicon/sources.json) est volontairement vide. Les pistes suivantes sont à instruire en phase 02.

| Piste | Vérifications attendues |
| --- | --- |
| Dictionnaires historiques d’Occidental-Interlingue | Édition, graphie, sens, localisation et droits |
| Grammaires et travaux de dérivation | Règle, productivité et exemples documentés |
| Presse et corpus, dont Cosmoglotta | Numéro, date, page et contrôle de la transcription sur l’original |
| Usages informatiques contemporains | Langue réelle, contexte logiciel, auteur ou projet et version |

Pour chaque source retenue, inscrire un identifiant stable, une référence bibliographique complète, les droits et l’usage autorisé selon le [schéma](../lexicon/schemas/sources.schema.json). Conserver le lien vers les conditions ou la preuve d’autorisation dans `rights`.

- **Données originales** — rédiger les définitions et justifications du projet sous la [licence des données](../lexicon/LICENSE.md).
- **Attestations** — privilégier le renvoi précis et la description originale. Classer en `reference_only` par défaut, notamment si les droits sont inconnus. Ne pas reproduire de passage sans base documentée.
- **Apports tiers redistribuables** — réserver `redistributable` aux droits vérifiés. Distinguer l’apport, l’attribution et la licence d’origine dans chaque diffusion. En cas d’incompatibilité, conserver uniquement la référence.

Les démonstrations ne citent aucun dictionnaire. Une source consultable en ligne ne donne pas en soi l’autorisation d’en reprendre les données.
