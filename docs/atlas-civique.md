# Édupo · atlas civique

## Direction produit

Une expérience d'éducation civique qui permet de passer d'une question simple
(« qui décide ? ») à une compréhension vérifiable des institutions. Le parcours
est accessible depuis l'onglet **Structure** sur mobile et depuis **Structure
politique** sur le web. La première édition couvre la France et les États-Unis.

## Inventaire du FigJam Édupo

Lecture du tableau « Édupo » le 10 novembre 2026. L'accès au tableau par le
plugin Figma était limité par le quota MCP du compte ; son contenu visible a été
consulté dans le navigateur. Aucun élément n'a été modifié sur le FigJam.

| Idée du tableau | État initial | Décision |
| --- | --- | --- |
| Structure : pays, régime, pouvoirs, élections, niveaux de décision | Onglet mobile vide | Intégrer France et États-Unis avec schémas et parcours d'une loi. |
| Lois, vote citoyen, résultat parlementaire | Déjà présent sur mobile ; flux web présent | Préserver et clarifier la distinction entre consultation citoyenne et vote parlementaire. |
| « Mes votes » et résultat de l'Assemblée | Absence d'une vue regroupée | Ajouter une vue personnelle authentifiée. |
| Effet concret des nouvelles lois | Résumé existant | Améliorer la pédagogie dans les fiches, avec données vérifiables. |
| Quiz après institutions et programmes | Absent | Commencer par un quiz court sur les institutions ; élargir aux programmes avec validation éditoriale. |
| Favoris et archivage | Absent | Intégré : choix indépendants, synchronisés avec le compte et visibles seulement par leur propriétaire. |
| Récapitulatif hebdomadaire | Absent | Intégré dans « Mes votes » sous forme de filtre sur la semaine en cours. Les votes historiques sans date connue restent hors de ce filtre ; aucun envoi programmé n'est mis en place. |
| Correspondance avec les partis, temps passé, statistiques de quiz | Absent | Requiert une méthode explicable, des données stables et un consentement distinct. |
| Profil avec données facultatives | Présent sur mobile | Conserver le caractère facultatif. |
| Photos de personnalités en arrière-plan | Fiches et portraits présents | À explorer après contrôle des droits des images et de la lisibilité. |
| Barre latérale, transitions rondes, DA ludique | Navigation existante, style institutionnel | Refonte « atlas civique » : papier, encre, bleu, corail, citron ; transitions qui guident la lecture. |
| Articles/vidéos d'experts et coûts des programmes | Données insuffisantes | Nécessite des contenus sourcés et un processus de mise à jour. |

## Sources éditoriales de la première édition

- France : [institutions de la Ve République](https://www.elysee.fr/la-presidence/les-institutions-de-la-cinquieme-republique), [Parlement](https://www.vie-publique.fr/fiches/19485-comment-definir-le-parlement), [parcours de la loi](https://www.assemblee-nationale.fr/dyn/actualites-accueil-hub/le-parcours-de-la-loi).
- États-Unis : [branches du gouvernement](https://www.usa.gov/branches-of-government), [élection présidentielle](https://www.usa.gov/presidential-election-process), [élaboration des lois](https://www.usa.gov/how-laws-are-made).
- Cartes : [Natural Earth 1:50m](https://www.naturalearthdata.com/downloads/50m-cultural-vectors/50m-admin-0-countries-2/), données du domaine public. Les silhouettes sont simplifiées et les petits territoires peuvent ne pas apparaître à cette échelle.

Le contenu porte sur les fonctions plutôt que sur les titulaires actuels. Les
chiffres et règles susceptibles de changer doivent être revérifiés lors des
mises à jour éditoriales.

## Mise à jour du 14 décembre 2026

Les huit cartes partagées par le site et l’application utilisent le même format
de 1 100 × 740 pixels. Le script `python3 scripts/generate_atlas_maps.py`
nécessite Pillow et la police Manrope du projet. Il télécharge les jeux de
données manquants puis réutilise les fichiers conservés dans le répertoire
temporaire. Les branches de données non versionnées peuvent évoluer.

- Les contours nationaux et encarts proviennent de [Natural Earth 5.1.2](https://github.com/nvkelso/natural-earth-vector/tree/v5.1.2/geojson).
- Les régions, départements et communes proviennent de [France GeoJSON](https://github.com/gregoiredavid/france-geojson). Les communes représentées sont celles d’Ille-et-Vilaine dans la fenêtre autour de Rennes.
- Les États américains proviennent de [PublicaMundi](https://github.com/PublicaMundi/MappingAPI/blob/master/data/geojson/us-states.json). Les comtés proviennent du [jeu de données de Plotly](https://github.com/plotly/datasets/blob/master/geojson-counties-fips.json). Le dernier niveau reprend le contour 08031 de [Denver, ville et comté réunis](https://denvergov.org/Government/Legislation-and-Transparency/How-City-Government-Works).
- Les couleurs séparent visuellement les territoires. Elles ne représentent ni un résultat électoral ni une intensité. Les encarts ont des échelles propres. Les tracés simplifiés servent à l’apprentissage et ne constituent pas des limites administratives opposables.
