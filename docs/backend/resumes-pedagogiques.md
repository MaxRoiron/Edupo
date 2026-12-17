# Résumés des lois : provenance et actualisation

Le flux combine les dossiers et scrutins de l'[Assemblée nationale](https://data.assemblee-nationale.fr/travaux-parlementaires/dossiers-legislatifs) avec les fiches du [flux Vie publique](https://www.vie-publique.fr/lois-feeds.xml).

## Niveaux de contenu

- **Synthèse Vie publique** : texte fourni par la fiche, avec son URL comme source.
- **Présentation des auteurs** : phrase d'objectif extraite de l'exposé des motifs du texte déposé à l'Assemblée, affichée comme position des auteurs et liée au document original. Elle décrit le dépôt, pas nécessairement la version votée ou promulguée.
- **Repère de lecture** : formulation prudente fondée uniquement sur l'intitulé officiel et l'état du dossier. Elle ne prétend pas détailler les dispositions.

Le scraper conserve une synthèse plus riche quand un nouveau passage ne dispose que d'un repère de titre. Les anciens messages « résumé pédagogique indisponible » sont remplacés par le repère explicite. Aucun contenu n'est inventé à partir d'un simple titre.

## Reprise de l'enrichissement

Le backfill lit les identifiants des documents déposés dans l'archive officielle et récupère leurs exposés en parallèle borné. Les documents téléchargés sont mis en cache. Les absences et les extraits sans objectif exploitable sont mémorisés sept jours ; les erreurs de connexion sont retentées après une heure. Une réponse de limitation ou plusieurs erreurs de connexion suspendent le lot. Chaque série enregistre ses résultats au fur et à mesure, et la commande peut être relancée :

```sh
docker compose run --rm --no-deps --entrypoint python backend -m app.modules.law.enrichment --all
```

Si une grande archive officielle est trop lente, le synchroniseur cesse le téléchargement après un délai global, conserve le dernier snapshot validé et signale la source en erreur. Le re-traitement du cache validé peut appliquer une nouvelle règle de présentation sans prétendre disposer d'une source plus récente :

```sh
docker compose run --rm --no-deps --entrypoint python backend -m app.modules.law.cache_reprocess
```
