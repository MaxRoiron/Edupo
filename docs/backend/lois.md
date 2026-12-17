# Lois : collecte, stockage et affichage

## Flux

Au démarrage du backend, le gestionnaire `lifespan` démarre une synchronisation. Flutter la demande aussi à l’ouverture de l’accueil, au retour au premier plan et lors d’une actualisation manuelle. Le web la demande au chargement du flux et à l’actualisation. Le backend continue de vérifier les sources toutes les six heures.

La lecture des fiches et la synchronisation partent en parallèle : les clients affichent les lois déjà en base sans attendre la collecte. Une recherche, un changement de filtre ou une pagination n’enclenche pas de nouvelle collecte. Après synchronisation, la première page est revalidée discrètement si l’utilisateur est encore en haut du flux ; sinon une action d’actualisation permet de conserver sa position et les pages déjà chargées. Une lecture HTTP commencée avant l’import ne remplace jamais une recherche plus récente.

Au retour du mobile au premier plan, une lecture de la base a également lieu, même si le scraper retourne un résultat en cache : un autre utilisateur ou le traitement périodique a pu actualiser la base pendant l’absence. Si la liste est déjà parcourue ou paginée, cette vérification compare la première page sans remplacer les cartes affichées. Une collecte partiellement réussie revalide aussi les données disponibles, tout en conservant son avertissement.

Le mobile sépare cette coordination dans `LawFeedController`. Chaque client garde au maximum huit premières pages en mémoire, toujours revalidées par le réseau. Ce cache concerne des lois publiques ; il ne persiste pas après l’arrêt complet du processus. Le mobile conserve également l’état de l’accueil entre les onglets. La liste construit uniquement les cartes proches du viewport ; elle ne joue plus d’animation d’entrée par carte ni d’animation permanente du fond.

Les demandes simultanées partagent une tâche par processus et un verrou PostgreSQL entre processus. Une fenêtre de 60 secondes regroupe les demandes rapprochées. Il s’agit d’une protection contre les lancements simultanés, pas d’un cache permanent des lois. Les sources HTTP sont revalidées avec `ETag` et `Last-Modified` ; une réponse `304` réutilise le téléchargement local validé. L’empreinte SHA-256 du contenu est enregistrée dans la transaction qui applique les lois. Un fichier téléchargé avant une interruption, mais pas encore importé en base, sera donc téléchargé et retraité au prochain lancement. Si les quatre sources sont inchangées, les snapshots ne sont pas retraités. Une empreinte du code des adaptateurs et de la formulation impose toutefois un nouveau traitement après une modification du processeur. Un autre worker attend la synchronisation déjà en cours avant de répondre au client, dans la limite de 120 secondes.

Les accès HTTP et le traitement des ZIP s’exécutent hors de la boucle événementielle FastAPI. Quatre téléchargements au maximum sont concurrents. Les téléchargements sont bornés à 64 Mio, les archives décompressées à 512 Mio, les erreurs réseau ont trois tentatives. Une panne conserve le dernier contenu enregistré et remonte un état explicite au client.

## Sources et identités

- [Dossiers législatifs de l’Assemblée nationale](https://data.assemblee-nationale.fr/travaux-parlementaires/dossiers-legislatifs) : identifiant du dossier, titre, étapes, retraits et promulgation.
- [Scrutins officiels](https://data.assemblee-nationale.fr/travaux-parlementaires/votes) : dates et résultats des votes sur l’ensemble du texte, avec toutes les lectures conservées.
- Données des organes de l’Assemblée : noms et couleurs des groupes.
- [RSS lois de Vie publique](https://www.vie-publique.fr/lois-feeds.xml) : résumés pédagogiques et liens de provenance.

Un dossier produit une fiche, plusieurs scrutins peuvent lui être rattachés. Les références officielles du dossier établissent ce rattachement. Si elles manquent, seul un sujet normalisé identique et non ambigu permet le rapprochement ; sinon le scrutin reste dans une identité de sujet distincte. Les résumés RSS sont associés par un lien officiel présent dans l’article ou par un titre normalisé identique et non ambigu. Aucun rapprochement par quelques mots communs n’est autorisé.

Les identités RSS utilisent `dc:identifier`, ou le lien canonique sans paramètres de suivi. Lorsqu’une identité RSS est reliée ensuite à un dossier, les fiches fusionnent, les avis sont réaffectés et l’ancien identifiant redirige vers la fiche canonique. Les enregistrements historiques ne sont pas supprimés.

## Organisation du code

| Fichier | Responsabilité |
|---|---|
| `text.py` | Nettoyage HTML, questions françaises stables, normalisation et pertinence |
| `sources.py` | Adaptateurs et analyse des documents officiels ; aucune requête réseau ni écriture en base |
| `repository.py` | Application transactionnelle des snapshots, mises à jour et fusions |
| `scraper.py` | Téléchargements, cache, reprises, orchestration et verrou partagé |
| `assembly_votes.py` | Comptes officiels et représentation des sièges, sans confondre absence et abstention |
| `services.py` | Lecture paginée, recherche et avis citoyens |
| `router.py` | Contrats HTTP et contrôle des autorisations |

## Données

`Law.title` contient la question « Êtes-vous favorable à… ? », avec les contractions françaises `au` et `aux`. `official_title` conserve le titre de la source et `short_title` son sujet sans mentions administratives. La formulation garde les verbes et leurs compléments pour éviter de modifier le sens d’une mesure complexe ; les formes inconnues utilisent une citation explicite du titre.

`source_key` est unique ; `source_url`, `source_urls` et `description_source_url` conservent la provenance. `updated_at` change lorsque le contenu change, `last_seen_at` indique la dernière observation et `activity_at` l’activité officielle du dossier. `legacy_data` conserve les champs des anciens imports, y compris dates, sous-titres et numéros devenus non fiables.

Les statuts sont `pending`, `adopted`, `rejected`, `promulgated`, `withdrawn` et `unknown`. « Adopté » et « Rejeté » décrivent le dernier vote de l’Assemblée sur l’ensemble du texte ; ils ne signifient pas à eux seuls qu’une loi est promulguée. La promulgation et le retrait proviennent des actes officiels du dossier. Une date absente reste absente. Les dates civiles de promulgation conservent le jour français, sans décalage au jour UTC précédent.

`LawScrutin` conserve chaque UID unique, son dossier, sa date, sa source et le JSON officiel. L’écran utilise le dernier scrutin, les lectures précédentes restent en base. Les groupes sont revalidés au lancement et leur cache en mémoire suit la modification du fichier téléchargé.

Les dossiers retirés et ceux sans activité depuis plus d’un an sont archivés du flux. Un dossier absent d’un snapshot AN complet est également archivé. L’absence d’un article dans le RSS roulant n’indique jamais, à elle seule, un retrait. Les derniers résumés connus sont conservés lorsqu’une source temporairement indisponible ne permet plus de les récupérer.

## API

| Méthode / route | Usage |
|---|---|
| `POST /law/sync` | Synchronisation partagée demandée au lancement ; aucun paramètre de source ni forçage public |
| `GET /law/sync/status` | Date de réussite et erreurs par source |
| `GET /law?group=pending&q=logement&limit=25&offset=0` | Recherche paginée ; `group` accepte `pending` ou `voted`, limite 1–200 |
| `GET /law/{id}` | Fiche et éventuelle redirection interne d’identité |
| `GET /law/assembly_votes/{uid}` | Résultats officiels persistés ; 404 si aucun scrutin correspondant |
| `GET /law/{id}/my-vote` | Avis de l’utilisateur authentifié |
| `PUT /law/{id}/my-vote` | Enregistre ou remplace `pour`, `contre` ou `abstention` ; identité issue du JWT |
| `POST /admin/law/resync-voted` | Synchronisation forcée réservée aux administrateurs |

La recherche utilise le plein texte PostgreSQL en français et un index GIN. Le flux est trié par activité officielle décroissante, puis pertinence et identifiant, avec une limite de taille. Les anciens imports non vérifiés sont exclus du flux et de la lecture publique par identifiant. Ils restent conservés en base pour la reprise et l’inspection administrative. La suppression administrative d’une fiche est un archivage, afin de conserver son historique et ses avis. Le drapeau `hidden_by_admin` empêche une synchronisation ultérieure de la réafficher ; une réactivation administrative explicite enlève ce drapeau.

Les résultats parlementaires conservent les nombres officiels de pour, contre, abstentions et votants. Les sièges sans vote sont distincts et visualisés séparément. Lorsque seules les sommes par groupe sont disponibles, la visualisation crée des sièges anonymes correspondant à ces sommes, sans inventer des votes nominatifs.

L’avis citoyen est une consultation distincte du scrutin parlementaire. Un utilisateur dispose d’un avis par fiche ; une nouvelle réponse remplace la précédente. L’enregistrement est authentifié, atomique et soumis à une contrainte unique. La suppression du compte supprime aussi ses avis. Une fiche dont le statut n’est plus `pending` refuse les nouveaux avis avec 409. Le mobile confirme l’avis uniquement après réussite du serveur et le recharge à la réouverture.

## Configuration et lancement

Les variables suivantes sont facultatives dans `backend/.env` :

| Variable | Défaut |
|---|---|
| `LAW_SYNC_ENABLED` | `true` ; mettre `false` dans les tests |
| `LAW_LEGISLATURE` | `17` |
| `LAW_SYNC_INTERVAL_SECONDS` | `21600` |
| `LAW_SYNC_COOLDOWN_SECONDS` | `60` |
| `LAW_SYNC_TIMEOUT_SECONDS` | `30` par tentative HTTP |
| `LAW_SOURCE_CACHE_DIR` | `.cache/laws` |

Docker attend un PostgreSQL sain, applique `alembic upgrade head` sous verrou PostgreSQL entre réplicas, puis lance Uvicorn. Le mode de développement utilise le rechargement automatique. En production, `EDUPO_RELOAD=false` active le mode sans rechargement ; `WEB_CONCURRENCY` configure le nombre de workers (1 par défaut). Pour intégrer le nouvel entrypoint à une image existante :

```bash
docker compose up -d --build
```

Le web se lance dans `front/` avec `npm run dev`. `API_BACKEND_URL` configure l’origine backend côté serveur Next.js, par défaut `http://127.0.0.1:8000`. Le navigateur utilise uniquement les routes de même origine `/api/laws`.

Flutter accepte `--dart-define=API_BASE_URL=https://votre-api.example` pour un appareil réel ou un déploiement. Les valeurs locales restent disponibles pour les émulateurs.

`seed_data.py` reste le seed des référentiels. `seed_real_laws.py` est désormais explicitement un jeu de démonstration : il exige `--demo` et une base dont le nom contient `demo` ou `test`. Ses anciens numéros et dates sont des métadonnées de fixture, jamais des résultats officiels.

## Vérifications

- Pytest : fixtures officielles minimales, contrats HTTP, pagination, provenance, idempotence, panne, fusion, verrou partagé et persistance des avis.
- Flutter : modèle sans dates artificielles, cartes avec texte à 200 %, écrans de détail, lecture pendant une collecte en attente, recherche concurrente, pagination conservée, erreur réseau, cache borné et défilement d’une liste longue.
- Web : ESLint, TypeScript, build de production, contrôles HTTP des proxys réels et tests Playwright avec collecte lente, panne et réponses hors ordre.
- Migrations : base vide et copie restaurée de l’ancienne base.

La suite pytest refuse de démarrer sur une base dont le nom ne contient pas `test`, car ses fixtures créent et suppriment les tables.

Les modifications de performance et leurs mesures sont détaillées dans le [rapport du 14 octobre 2026](./rapport_optimisation_lois.md).
