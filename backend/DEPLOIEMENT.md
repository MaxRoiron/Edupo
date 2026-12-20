# Édupo mobile et API

## Développement local

Depuis la racine, `docker compose up -d --build` démarre PostgreSQL sur le réseau interne, exécute la migration et l’initialisation idempotente, puis lance l’API et un service de collecte. Les données existantes restent dans `docker/postgres_data`. Les secrets locaux sont lus dans `backend/.env`. Les anciennes versions du mobile doivent être mises à jour pour l’inscription et les avis.

- `GET /live` vérifie le processus. `GET /health` vérifie PostgreSQL et la présence de la table des consentements.
- Le Compose local active `ALLOW_LOCAL_DEV_ORIGINS` pour les ports variables de Flutter dans Chrome sur `localhost`, `127.0.0.1` et `[::1]`. Le Compose de production désactive cette option et utilise uniquement `CORS_ORIGINS`.
- Le service `law-worker` est le seul qui doit avoir `LAW_SYNC_ENABLED=true`. Il partage les fichiers de l’Assemblée avec l’API. Le délai par défaut est six heures. Suivre les erreurs avec `docker compose logs law-worker`. En cas d’import partiel, le fil renvoie l’en-tête `X-Edupo-Feed: partial`.
- Pour les migrations `ed20261219` et `ed20261220`, exécuter `alembic upgrade head` avant de relancer l’API et le collecteur. Les anciens clients conservent les champs `status` et `vote_date`. La première synchronisation remplit les nouvelles colonnes à partir des [dossiers législatifs](https://data.assemblee-nationale.fr/travaux-parlementaires/dossiers-legislatifs) et de l’[agenda de l’Assemblée](https://data.assemblee-nationale.fr/reunions/reunions).
- Sur `GET /law` et `GET /law/{id}`, `stage` et `stage_date` indiquent la dernière étape reconnue dans le dossier. Pour les textes en attente, `scheduled_event` et `scheduled_date` indiquent la prochaine réunion en commission (`committee`), séance publique (`plenary`) ou vote solennel (`vote`). Les dates suivent le calendrier de Paris. Le collecteur exige un identifiant de dossier exact et la confirmation de la réunion et du point à l’ordre du jour. Une date de séance ne remplit jamais `vote_date`. Les champs absents restent à `null`.
- `GET /catalog/parties` lit le fichier éditorial versionné dans le répertoire monté en lecture seule. Remplacer le fichier de manière atomique après relecture et validation des sources. Le mobile conserve un repli embarqué.
- Les CGU, les avis et la proximité ont des consentements distincts. Pour chaque changement de texte, mettre à jour la date de version dans `backend/catalog/legal.json` et redémarrer les processus de l’API ensemble. Le formulaire utilise la version présentée. Un accord donné pour une ancienne version est refusé. La version actuelle est provisoire. Aucun ancien compte n’a reçu de consentement automatique. Définir avec le responsable le sort des anciens avis et la procédure de réacceptation avant publication.

## Recette

- Depuis la racine, `backend/tests.sh` utilise un projet Docker de test séparé et une base temporaire. Il compare une installation neuve à une mise à niveau depuis `ed20261219` avec référentiels, puis lance les tests. Les deux bases de contrôle sont temporaires. Le rôle de test local doit pouvoir les créer.
- Depuis `mobile`, utiliser Flutter 3.41.2, Dart 3.11 et Java 17 pour reproduire la vérification. Exécuter `flutter pub get --enforce-lockfile`, `flutter analyze` puis `flutter test`.
- Pour la recette HTTP, utiliser une instance locale isolée avec migration, référentiels initialisés, catalogue et au moins une loi en cours. Depuis `mobile`, lancer `flutter test --dart-define=API_BASE_URL=http://127.0.0.1:8000 test/local_api.dart`, en adaptant le port. Ce scénario crée et efface un compte fictif. Le stockage sécurisé natif est simulé.
- Vérifier sur appareils la reprise hors ligne, le partage de l’export, les liens externes, la suppression, le changement de compte et la signature.

## Préproduction

Le fichier `backend/compose.production.yml` est une configuration distincte. Ne pas diriger la préproduction vers des données réelles. Utiliser un nom de projet séparé et éviter les conflits de port avec le développement.

1. Créer hors dépôt `backend/.env.production` avec POSTGRES_USER, POSTGRES_PASSWORD, POSTGRES_DB et SECRET_KEY. Utiliser des secrets aléatoires compatibles avec une URL de connexion. Prévoir un rôle PostgreSQL aux droits limités. Les processus se règlent via WEB_CONCURRENCY. Mesurer le budget total de DB_POOL_SIZE et DB_MAX_OVERFLOW par processus, y compris le collecteur.
2. Placer un proxy HTTPS devant le port local 8000 et ajouter une limite de débit partagée. La protection intégrée limite par défaut à 20 tentatives par minute par adresse et par processus. Configurer les proxys de confiance avant de se fier aux adresses transmises. CORS_ORIGINS est une liste JSON vide par défaut.
3. Pour chaque livraison, sauvegarder la base existante, reconstruire les images, contrôler la migration et la santé de l’API. Seules les lectures publiques explicitement marquées peuvent être mises en cache. Ne jamais partager une réponse privée entre comptes.
4. `backend/backup.sh NOM_CONTENEUR DOSSIER` produit une archive PostgreSQL privée. Utiliser un volume chiffré, externaliser et automatiser les sauvegardes, définir la rétention et vérifier la restauration mensuelle sur une base vide et isolée. Un contrôle du catalogue de l’archive ne garantit pas sa restauration.
5. Garder MATCHING_ENABLED désactivé tant que la méthode, les données des partis et la base juridique ne sont pas validées. Le seuil technique MATCH_MIN_VOTES vaut cinq par défaut. Google reste désactivé sans GOOGLE_REDIRECT_URI et nécessite des secrets adaptés. Seuls les comptes Google déjà liés peuvent utiliser ce retour.
6. Renseigner API_BASE_URL via `--dart-define` avec le domaine HTTPS validé. Confirmer la disponibilité de l’identifiant proposé `fr.edupo.mobile`. Pour Android, définir EDUPO_APPLICATION_ID si nécessaire, EDUPO_KEYSTORE (chemin absolu), EDUPO_STORE_PASSWORD, EDUPO_KEY_ALIAS et EDUPO_KEY_PASSWORD hors dépôt. Sans clé, la compilation de contrôle reste non signée. Configurer également les identifiants et la signature iOS dans Xcode.

La publication reste conditionnée à la validation des textes et des durées, aux URL publiques de confidentialité et d’effacement, au contrôle des licences, aux tests de charge, à la surveillance et à la recette sur Android et iOS.

## Actualisation des contenus Édupo

Les commandes suivantes se lancent à la racine du dépôt en développement.
Le service `law-worker` doit rester en marche. Il partage le répertoire
`LAW_SOURCE_CACHE_DIR` avec l’API. En production, le worker y écrit et
l’API le monte en lecture seule. Préserver le volume entre déploiements.

### Lois et ordonnances

Le worker synchronise les sources au démarrage puis toutes les six heures
par défaut. Après un échec ou une synchronisation partielle, il réessaie
au bout de quinze minutes avec les paramètres par défaut. L’en-tête
`X-Edupo-Feed: partial` de `GET /law` signale un retard. Consulter les
journaux de `law-worker` et les dates de succès par source dans `lawsyncstate`.

- Les groupes `pending`, `voted` et `ordinances` sont distincts.
  Le champ `readings` contient les scrutins publics sur l’ensemble du texte,
  du plus récent au plus ancien, avec leur résultat et le lien officiel.
  Il peut être renseigné même si la dernière étape n’a pas de scrutin.
- Un 49.3 est confirmé par la décision structurée de l’Assemblée. Si
  les données ouvertes tardent, le service recherche aussi le texte adopté
  daté sur la page du même dossier après rejet des motions en lecture
  définitive. Une motion seule ne vaut jamais scrutin sur le projet.
  Les justificatifs confirmés sont conservés pour le retraitement hors ligne.
- Une ordonnance conserve sa date de signature si le titre officiel la
  fournit. Un projet de ratification garde une fiche distincte.

### Veille présidentielle

Le worker consulte les flux politiques de Franceinfo et du Monde ainsi que
ceux de Public Sénat et de LCP. Chaque journée de collecte débute à 7 h,
heure de Paris. Au redémarrage, le worker rattrape la journée en cours.
Il réessaie les flux en erreur après une heure. Les URL sont dédupliquées.
Le fichier `political-watch.json` contient au maximum 500 références sur
90 jours, la date de dernière tentative et celle du dernier succès par source.

Ouvrir **Profil → Veille politique** avec un compte administrateur.
La route privée `GET /admin/political-watch` accepte le filtre `category`
avec `candidatures`, `retraits`, `alliances` ou `programmes`.
La sélection par mots-clés est indicative. Les flux peuvent omettre des
annonces et inclure des hypothèses, des démentis ou des articles hors sujet.
Vérifier la date et la déclaration originale du parti ou du candidat
avant de modifier le catalogue éditorial des partis. Aucune publication
automatique ne découle des titres de presse.

### Publier une nouvelle édition des institutions

1. Copier `backend/catalog/institutions.json` dans
   `backend/catalog/prochaine.json`. Modifier les données, les sources HTTPS
   et les dates de vérification pertinentes. Augmenter `revision` et conserver
   `schemaVersion` à 1. La révision initiale reprend le contenu embarqué.
2. Valider puis remplacer le fichier dans le même répertoire. La commande
   de validation compare la révision proposée à la révision en service.

```sh
docker compose exec -T backend python app/modules/institution/catalog.py catalog/prochaine.json &&
  mv backend/catalog/prochaine.json backend/catalog/institutions.json
```

3. Vérifier `GET /catalog/institutions`. Le serveur relit le fichier à
   chaque requête. Le cache HTTP public peut conserver l’ancienne version
   pendant 60 secondes. Flutter consulte le catalogue à l’ouverture, au retour
   au premier plan et sur le bouton « Actualiser les institutions ».
   Si nécessaire, republier le contenu précédent avec une révision supérieure.
   Le client conserve la dernière édition valide et dispose d’une copie
   embarquée en cas de première ouverture sans connexion.

Le schéma couvre les institutions, élections, étapes des lois, niveaux
territoriaux, lexiques, quiz, sources et fiches de 18 régions françaises et
50 États américains. La géométrie des cartes reste embarquée. Ajouter un
pays ou modifier les contours nécessite une évolution du client.

### Vérification mobile en lecture seule

Avec les services locaux démarrés et une première collecte terminée,
exécuter depuis `mobile/` la commande suivante. Elle vérifie le catalogue,
les trois groupes paginés et les résultats de tous les scrutins associés.

```sh
flutter test --no-pub --dart-define=API_BASE_URL=http://127.0.0.1:8000 test/local_content.dart
```

### Publier les catalogues et préparer une version mobile

Les fichiers servis sont dans `backend/catalog/`. L’API peut fonctionner sans accès au dossier Flutter. Utiliser une copie de travail pour préparer les éditions et conserver la dernière édition validée avant de remplacer les fichiers en exploitation.

1. Pour les partis, relire les sources dans `docs/research/presidentielle-2027/`. Modifier les compléments datés et la révision dans `backend/editorial/political_updates_2027.json`, les identités dans `backend/editorial/identities.json` et les photos vérifiées dans `backend/catalog/portraits/`. Depuis la racine, lancer `python3 backend/editorial/build_political_catalog.py`. Les photos demandées sur `/catalog/portraits/{filename}?version=…` sont contrôlées par le catalogue et par empreinte. Le portrait de Selma Labib reste dans les anciens fichiers mobiles. Vérifier sa réutilisation ou le remplacer avant diffusion.
2. Pour les jeux, modifier `backend/catalog/games.json`. Garder les identifiants de thèmes et de formations cohérents avec les tags. Incrémenter la révision. Les routes publiques `/catalog/parties`, `/catalog/games` et `/catalog/institutions` permettent une mise à jour sans nouvelle publication mobile pour les formats déjà pris en charge.
3. Les conditions sont exposées sur `/catalog/legal`. Conserver une archive de chaque texte accepté. La version est lue au lancement de l’API et utilisée pour l’inscription et les choix de confidentialité. Actualiser la version à chaque modification et laisser les intitulés des trois sections obligatoires inchangés.
4. Avant une livraison de Flutter, exécuter les commandes suivantes depuis la racine. Les fichiers Dart générés et les ressources hors ligne sont des copies de secours. Ne pas les éditer indépendamment. Contrôler les anciens fichiers si un paquet de jeux est retiré.

```sh
python3 scripts/sync_mobile_catalogs.py
python3 scripts/check_atlas_data.py
backend/tests.sh
(cd mobile && dart analyze lib test && flutter test --no-pub)
```

Pour la sauvegarde, associer au fichier produit par `backend/backup.sh` une copie datée de `backend/catalog/`, de `backend/editorial/`, des recherches et de `political-watch.json` dans le répertoire de cache du collecteur. Réinstaller la version de code correspondante, restaurer le fichier PostgreSQL avec `pg_restore --exit-on-error --no-owner --no-acl` dans une base vide isolée, puis remettre les catalogues et la veille avant le redémarrage du service. Contrôler les versions, les volumes et les crédits. Tester la restauration avant toute bascule.

### Exploitation et contrats mobiles

- Dans **Profil → Veille politique → Collectes et publications**, un administrateur peut consulter les dernières réussites, les échecs et les éditions, puis relancer la collecte des lois. Un succès ancien de plus d’un intervalle de collecte augmenté de 30 minutes est signalé. Le bouton d’actualisation recharge l’état.
- Sous Compose, `LAW_SYNC_DEDICATED=true` active la transmission au collecteur unique. `POST /admin/law/resync-voted` renvoie 202 quand la demande est en attente ou en cours. Les doublons sont regroupés en base. Un collecteur libre relève la file toutes les 30 secondes au plus et reprend une demande interrompue au démarrage. Son résultat est accessible sur `GET /admin/political-watch`. Les articles restent soumis à relecture humaine.
- `GET /law/assembly_votes/{id}?compact=true` transmet les totaux et groupes. Sans cette option, la réponse conserve la liste nominative. Le nombre de sièges sans vote est distinct des non-votants déclarés dans la synthèse nationale.
- `GET /me/votes?overview=true` renvoie une page, le total de la période, le nombre de résultats officiels et un indicateur de présence d’avis sans date dans le compte. Les bornes ISO avec fuseau `since` incluse et `until` exclue suivent le calendrier local du mobile. Sans l’option de bilan, la réponse reste une liste.
- `GET /stats/laws` et `GET /stats/laws/{id}` sont authentifiées et ne comptent que les dossiers et leurs lectures. Les avis privés restent séparés.
