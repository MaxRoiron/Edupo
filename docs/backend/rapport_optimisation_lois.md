# Optimisation du chargement et du défilement des lois

Intervention du 14 octobre 2026. Le problème principal était la dépendance entre affichage et collecte : les clients attendaient le scraper avant de lire les lois disponibles en base. Le délai HTTP autorisé pour cette collecte était de 180 secondes. Sur mobile, des animations progressives et des effets graphiques permanents s’ajoutaient au travail du défilement.

## Modifications

| Problème | Correction | Effet attendu |
|---|---|---|
| Lecture des lois après la fin du scraper | Départ simultané de la lecture et de la synchronisation ; les cartes utilisent immédiatement la réponse de la base | Une collecte longue ne retarde plus la première liste |
| Recherche et filtres web déclenchaient aussi une collecte | Effets React distincts ; synchronisation au montage et à l’actualisation explicite | Aucune collecte supplémentaire pendant une recherche ou une pagination |
| Cliquer sur le filtre web déjà sélectionné pouvait vider la liste sans nouvelle requête | Changement de groupe ignoré si le groupe ne change pas ; temporisation de recherche activée seulement quand le texte change | Aucun effacement inutile ni retour tardif à la première page au montage |
| Plusieurs actions mobiles pouvaient attendre la même collecte | Une seule future de synchronisation par contrôleur, indépendante des lectures | Actualiser ou changer de recherche reste possible pendant la collecte |
| Disparition des cartes pendant une revalidation | Conservation des données visibles pendant la requête et en cas d’échec | Le flux reste consultable sur réseau lent |
| Retour à une recherche ou un filtre déjà visité | Cache en mémoire des huit dernières premières pages, borné à 25 fiches par entrée en usage normal, avec revalidation réseau | Retour rapide sans cache qui grossit indéfiniment |
| Réponses concurrentes susceptibles d’écraser une recherche récente | Version de requête mobile et annulation des lectures web dépassées | Le résultat correspond à la recherche courante |
| Base actualisée pendant que le mobile est en arrière-plan | Lecture de la base au retour, même si le scraper retourne un résultat en cache ; comparaison des fiches sans remplacer une liste déjà parcourue | Les mises à jour faites par le serveur ou d’autres clients ne sont pas ignorées, et la position est conservée |
| Collecte partiellement réussie | Revalidation des données effectivement importées en conservant l’avertissement de panne | Les nouveautés disponibles restent accessibles sans masquer le problème de source |
| Mise à jour tardive qui aurait ramené 50 fiches à 25 ou déplacé la lecture | Revalidation automatique seulement en haut de la première page ; action d’actualisation différée sinon | Conservation des pages et de la position pendant la lecture |
| Notifications insérées au-dessus des cartes | Informations de mise à jour affichées en surimpression ; statut de collecte dans le sous-titre du mobile | L’arrivée du résultat de collecte ne décale pas la liste |
| Animation d’entrée rejouée sur chaque carte | Suppression du `TweenAnimationBuilder` par élément et de l’opacité globale de l’accueil | Les cartes sont lisibles dès leur construction ; aucun délai croissant avec l’index |
| Durée d’animation `400 + index × 80 ms` | Suppression de cette progression | Suppression d’une animation de 2,32 s pour la 25e carte et de 8,32 s pour la 100e |
| Fond animé en boucle, flous et parallaxe au défilement | Dégradé fixe, suppression des `BackdropFilter` de l’accueil et de sa reconstruction à chaque déplacement | Moins de travail de composition et de reconstruction pendant le scroll ; retour au repos sans animation permanente |
| État de l’accueil détruit lors du changement d’onglet | Onglets créés à leur première ouverture et conservés dans un `IndexedStack`, avec `TickerMode` pour les onglets inactifs | Retour à la même liste et à la même position, sans nouvel appel de lecture |
| Préchargement global des portraits et logos au démarrage | Suppression du préchargement des images des autres onglets ; décodage du bandeau dimensionné à l’écran, plafonné à 1 200 px de largeur | Le premier affichage ne dépend plus des images de la section Programmes |
| Rendu d’une liste longue | `SliverList` paresseuse conservée, clés stables, cartes hors écran non maintenues artificiellement ; titre limité à quatre lignes et résumé à trois sur la carte | Le nombre de widgets montés dépend du viewport ; le détail conserve le texte intégral |
| Coût des longues listes web | `React.memo`, dédoublonnage incrémental par ensemble d’identifiants, `content-visibility: auto`, titres et résumés bornés visuellement | Les cartes déjà présentes et celles hors écran demandent moins de travail |
| Préchargement automatique des pages de détail web | Désactivation du préchargement de chaque lien de carte | Le défilement ne déclenche pas de chargements de détail inutilisés |

Les responsabilités de cache, de requêtes et de synchronisation mobiles sont regroupées dans [LawFeedController](../../mobile/lib/services/law_feed_controller.dart). L’accueil se concentre sur le rendu et les interactions. Aucune dépendance Flutter supplémentaire n’a été ajoutée.

Les textes, les questions « Êtes-vous favorable à… ? », les résultats parlementaires et les règles de mise à jour du backend sont conservés. La fréquence automatique de six heures et la protection de 60 secondes restent configurées côté serveur. Aucun changement de schéma ni migration supplémentaire n’est nécessaire pour cette intervention.

## Vérifications et mesures

| Vérification | Résultat |
|---|---|
| Suite Flutter complète | **27 tests réussis**, dont onze nouveaux tests de performance fonctionnelle et de concurrence |
| Analyse Flutter | Aucun problème détecté |
| Collecte maintenue en attente dans un test de widget | Les cartes sont affichées et aucun indicateur bloquant ne reste présent ; le rendu revient au repos alors que la collecte attend encore |
| Liste de stress de 200 fiches | Moins de 12 cartes montées au début et après un défilement rapide ; aucune animation permanente ni erreur de rendu après stabilisation |
| Retour entre onglets | Position de défilement inchangée et aucun nouvel appel de lecture |
| Recherches concurrentes et cache | Une ancienne réponse ne remplace pas la nouvelle ; les cartes en cache restent visibles si la revalidation échoue ; pagination conservée après collecte |
| Tests navigateur Next.js | **5 tests Playwright réussis** dans Chrome : collecte lente, recherche sans nouvelle collecte, pagination et position conservées, cache sur panne, réponses hors ordre et import partiel |
| Vérifications web | ESLint, TypeScript et build de production réussis |
| Flutter compilé | Builds web de profil et de production réussis ; contrôle dans Chrome à 390 × 844 px sur la véritable API, avec réponse de synchronisation volontairement retenue : liste visible, défilement utilisable, aucune exception JavaScript |

Mesures HTTP locales : la première page contient 25 fiches, soit environ **27 Ko** pour les textes en attente et **32 Ko** pour les textes déjà votés. Avant modification de l’interface, les lectures à chaud prenaient environ **18 à 35 ms** ; la première mesure à froid était de 117 ms. Quinze lectures supplémentaires pendant une synchronisation forcée ont donné une **médiane de 32,6 ms** et un maximum de **135,7 ms**. Ces mesures concernent cette machine et ce réseau local, pas le temps total d’ouverture sur un téléphone.

Une synchronisation forcée sur les sources officielles a également abouti : **2 596 enregistrements traités**, `status=ok`, aucune erreur. La collecte reste donc fonctionnelle pendant cette optimisation.

## Reproduire les contrôles

Depuis `mobile/` :

```bash
flutter test --no-pub
flutter analyze --no-pub
flutter build web --release --no-pub --no-web-resources-cdn
```

Depuis `front/` :

```bash
npm ci
npx playwright install chromium
npm run lint
npx tsc --noEmit
npm run build
npm run test:e2e
```

Les tests web lancent une instance de production sur le port 3100 et simulent les réponses API ; ils ne modifient pas la base. Un Chrome déjà installé peut être utilisé via `PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH=/chemin/vers/google-chrome`.

## Portée des résultats

Le cache ajouté est un cache mémoire : il accélère les retours et revalidations dans le processus courant, mais ne constitue pas un mode hors ligne après fermeture complète. Le premier lancement nécessite encore une réponse réseau pour les lois, sans attendre la collecte.

Les tests éliminent les attentes et animations identifiées, mais ne constituent pas une mesure de fréquence d’affichage sur un téléphone physique. Aucun chiffre de 60 ou 120 images par seconde n’est annoncé sans profilage sur l’appareil cible. Les mesures de rendu doivent utiliser une compilation de profil ou de production, le mode debug ajoutant ses propres coûts.

Référence utilisée pour le rendu : [bonnes pratiques de performance Flutter](https://docs.flutter.dev/perf/best-practices), notamment la construction paresseuse, la limitation des opacités et le coût des couches de composition.
