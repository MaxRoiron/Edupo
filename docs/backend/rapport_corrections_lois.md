# Rapport des corrections des lois — 6 octobre 2026

## Résultat attendu et comportement obtenu

La chaîne des lois est reprise depuis les sources officielles jusqu’aux cartes Flutter et Next.js. Une synchronisation est demandée au démarrage du backend et à l’ouverture de l’application cliente. Les fiches existantes sont actualisées ; les nouvelles sont ajoutées sans duplication. Les questions conservent « Êtes-vous favorable à… ? », avec les contractions françaises nécessaires.

Les textes ne changent plus de statut parce qu’une date calculée est dépassée. Les votes parlementaires utilisent les chiffres officiels. L’avis citoyen est authentifié, enregistré et rechargé à la réouverture du texte.

Le fonctionnement et les contrats sont détaillés dans [le guide des lois](./lois.md).

La reprise du chargement et du défilement du 14 octobre 2026 fait l’objet d’un [rapport complémentaire de performance](./rapport_optimisation_lois.md). Il remplace notamment l’attente de la synchronisation au lancement par une lecture immédiate en parallèle de la collecte.

## Reprise point par point

| # | Problème constaté | Correction appliquée | Fichiers principaux |
|---|---|---|---|
| 1 | Sources de collecte et commentaires incohérents | Adaptateurs distincts pour dossiers AN, scrutins AN, organes et RSS Vie publique ; suppression de la référence obsolète à NosDéputés dans le scraper | `sources.py`, `scraper.py` |
| 2 | La synchronisation ne concernait que le démarrage du serveur | Le backend démarre la tâche dans son `lifespan` ; Flutter demande la mise à jour à l’ouverture, au retour au premier plan et à l’actualisation ; Next.js la demande au chargement du flux | `main.py`, `home_screen.dart`, `api_service.dart`, `front/src/app/page.tsx` |
| 3 | Exécutions simultanées et traitements lourds possibles | Tâche partagée par processus, verrou PostgreSQL, attente de l’autre worker, téléchargements bornés et concurrence limitée ; traitement hors de la boucle FastAPI | `scraper.py` |
| 4 | Téléchargement répété sans validation ni reprise | Cache disque validé, `ETag`, `Last-Modified`, réponses 304 et trois tentatives bornées ; empreinte du contenu validée dans la transaction des lois, garantissant la reprise après interruption ; snapshots inchangés non retraités, avec invalidation automatique après modification des adaptateurs ou de la formulation ; le cache valide n’est pas remplacé par une réponse invalide | `scraper.py`, `LawSyncState`, migration `ed20261006g` |
| 5 | Dates futures fictives attribuées aux projets | Suppression de toute génération de calendrier ; `vote_date` reste null sans scrutin officiel ; affichage « Date de vote non annoncée » | `sources.py`, `repository.py`, `law.dart` |
| 6 | Date absente transformée en « aujourd’hui » | Dates optionnelles dans le modèle mobile ; aucune date implicite ; calcul calendaire indépendant des heures et changements d’heure | `law.dart` |
| 7 | Un texte voté aujourd’hui restait classé « À venir » | Classement par statut explicite, indépendant de la comparaison à la date du téléphone | `sources.py`, `services.py`, `law.dart` |
| 8 | Imports existants jamais actualisés | Application idempotente du snapshot : titre officiel, question, résumé, statut, provenance, activité et dernier scrutin sont comparés et actualisés | `repository.py` |
| 9 | Une fiche par lecture pouvait multiplier les cartes | Une identité par dossier officiel, avec toutes les lectures dans `LawScrutin` ; dernier scrutin utilisé pour l’écran | `model.py`, `sources.py`, `repository.py` |
| 10 | Identifiant RSS utilisé comme identifiant de scrutin | Identifiant RSS stable distinct de l’UID AN ; côté mobile, identifiant de fiche et identifiant de scrutin séparés | `sources.py`, `model.py`, `law.dart` |
| 11 | Aucun passage fiable entre article RSS et dossier | Rapprochement par lien officiel de l’article ou titre normalisé exactement identique et non ambigu ; fusion conservant les avis et redirection de l’ancien identifiant | `sources.py`, `repository.py`, `services.py` |
| 12 | Titres mal reformulés (`à le`, `relatif au`, verbes coordonnés) | Formulation déterministe avec contractions `au`/`aux`, prise en charge des projets/propositions et mentions de lecture ; les actions complexes restent verbales et fidèles au texte | `text.py` |
| 13 | Normalisation instable et crash sur titre vide | Questions déjà formées stables ; texte vide traité sans exception ; repli grammatical explicite pour les formes inconnues | `text.py` |
| 14 | Titre officiel écrasé par la question | Conservation de `official_title`, `short_title` et question d’affichage dans `title` | `model.py`, `repository.py` |
| 15 | Description associée par quelques mots communs | Suppression du score de similarité permissif ; les intentions opposées ne reçoivent plus automatiquement le même résumé | `sources.py` |
| 16 | Métadonnées techniques présentées comme explication pédagogique | Résumé RSS attribué à Vie publique ; sans résumé disponible, message transparent et accès au dossier officiel, sans présenter les chiffres d’un scrutin comme une explication | `repository.py`, écrans de détail |
| 17 | HTML, entités et liens de suivi dans les descriptions | Nettoyage centralisé avec analyseur HTML, décodage des entités, paragraphes et retrait du lien de suivi | `text.py` |
| 18 | Sources absentes de toutes les anciennes fiches | URL officielle, liens associés et provenance du résumé persistés ; liens visibles dans les deux clients | `model.py`, `repository.py`, écrans de détail |
| 19 | Sous-titres présents en base mais absents du modèle | Suppression de la colonne obsolète après sauvegarde de son contenu dans `legacy_data` ; titre court explicite | migrations `ed20261006*`, `model.py` |
| 20 | Anciennes données, démonstrations et doublons mélangés au flux | Archives conservant les champs d’origine ; seuls les imports réidentifiés par les sources sont remis à jour ; les archives non vérifiées ne sont pas accessibles par la lecture publique. Le seed de démonstration exige une option explicite et une base dédiée | migrations, `repository.py`, `seed_real_laws.py` |
| 21 | Anciennes fiches restaient indéfiniment dans le flux | Activité officielle distincte de la date d’import ; archivage des dossiers retirés ou sans activité depuis un an ; le RSS roulant ne déclenche jamais seul un retrait | `repository.py`, `scraper.py` |
| 22 | Toutes les fiches chargées, triées à répétition pendant le rendu | Recherche et pagination côté serveur, taille bornée, tri stable par activité puis pertinence, recherche française indexée GIN ; suppression du tri/scoring dans chaque construction de carte | `services.py`, migrations, `home_screen.dart` |
| 23 | Mots-clés nombreux favorisaient les textes omnibus | Un score par thème plutôt que par chaque mot-clé ; actualité officielle prioritaire dans le flux ; disparition des limites arbitraires de 10 et 15 fiches | `text.py`, `services.py` |
| 24 | Badges et boutons débordaient sur mobile | Cartes adaptatives avec `Wrap`, textes contraints et dates séparées ; dates non répétées ; résumé court sur carte et détail accessible | `law_card.dart`, `law_detail_screen.dart` |
| 25 | Erreur réseau confondue avec liste vide ; absence de recherche et d’actualisation | États distincts, message d’erreur et bouton Réessayer, avertissement de synchronisation, recherche temporisée, actualisation par glissement et chargement de la suite | `home_screen.dart`, `api_service.dart`, page web |
| 26 | Vote citoyen uniquement dans l’état local | API GET/PUT authentifiée, identité issue du JWT, contrainte unique utilisateur/fiche, remplacement atomique d’un avis, fermeture sur changement de statut, suppression des avis avec le compte, confirmation après réussite et rechargement à l’ouverture | `services.py`, `router.py`, `UserVote`, `law_detail_screen.dart` |
| 27 | Absents et non-votants comptés comme abstentions ; dénominateur fixé à 577 | Conservation de la synthèse officielle ; sièges sans vote distincts ; pourcentages sur le nombre officiel de votants ; sièges anonymes correspondant aux totaux par groupe lorsque le détail nominatif manque | `assembly_votes.py`, `law_detail_screen.dart` |
| 28 | Cache des votes permanent et lecture dépendante du réseau | JSON officiel des scrutins conservé en base, actualisé avec les sources ; lecture des résultats sans nouveau téléchargement de ZIP ; cache des groupes suit la version du fichier revalidé | `assembly_votes.py`, `scraper.py`, `LawScrutin` |
| 29 | Répartition des groupes recommençait à chaque rangée de l’hémicycle | Affectation par colonnes angulaires sur toutes les rangées, secteurs continus ; couleurs invalides prises en charge et peinture limitée aux changements utiles | `hemicycle_chart.dart` |
| 30 | Route de resynchronisation administrative non protégée | Authentification obligatoire et contrôle du rôle administrateur ; le lancement public ne permet ni source arbitraire ni forçage de la protection anti-rafale | `router.py` |
| 31 | Le web affichait des lois statiques sans bénéficier du scraper | Données statiques remplacées par l’API ; proxy Next.js de même origine, filtres, recherche, pagination, sources et résultats officiels dans le détail | `front/src/app/api/laws`, pages et composants web |
| 32 | Un archivage administratif serait annulé par la prochaine collecte | Drapeau `hidden_by_admin` conservé pendant la synchronisation ; réactivation administrative explicite possible | `model.py`, `repository.py`, `services.py`, migration de modération |

## Défauts complémentaires révélés par les vérifications

| Défaut | Correction |
|---|---|
| Migration initiale vide, installation sur PostgreSQL vierge impossible | Création explicite de la table utilisateur si elle n’existe pas ; valeur par défaut lors de l’ajout historique de `created_at` ; anciens déploiements déjà migrés inchangés |
| Démarrage API avant disponibilité du schéma | Contrôle de santé PostgreSQL dans Compose ; entrypoint appliquant les migrations sous verrou entre réplicas avant Uvicorn ; mode production sans rechargement configurable |
| Import direct du client HTTP web empêchant la compilation native | Utilisation de la sélection conditionnelle de `package:http` ; tests Flutter natifs et build web vérifiés |
| Mobile attendant 200 pour une création renvoyant 201 | Contrats d’inscription et création de profil acceptant 201 |
| Création de profil exigeant un `user_id` fourni par le client | Champ retiré de l’entrée ; l’identité vient de l’utilisateur authentifié ; téléphone réellement optionnel |
| Suite pytest susceptible de supprimer les tables de la mauvaise base | Garde explicite imposant un nom de base contenant `test` ; tests exécutés dans une base dédiée |
| Date de promulgation de minuit français décalée au jour UTC précédent | Conservation du jour civil publié dans l’acte officiel |
| Lint web bloqué par deux apostrophes JSX préexistantes | Correction typographique minimale des formulaires concernés |

## Exemples de formulation

| Texte de source | Question affichée |
|---|---|
| Projet de loi relatif au logement étudiant | Êtes-vous favorable au logement étudiant ? |
| Projet de loi relatif aux transports publics | Êtes-vous favorable aux transports publics ? |
| Proposition de loi visant à protéger et accompagner les étudiants | Êtes-vous favorable à une loi visant à protéger et accompagner les étudiants ? |
| Projet de loi de financement de la sécurité sociale pour 2027 | Êtes-vous favorable à une loi de financement de la sécurité sociale pour 2027 ? |
| Réforme des bourses sur critères sociaux | Êtes-vous favorable à la réforme des bourses sur critères sociaux ? |

La formulation ne raccourcit pas arbitrairement les compléments qui changent le sens d’une mesure. Les formes non reconnues sont citées dans une question grammaticale, plutôt que reformulées de manière incertaine.

## Sauvegarde et migrations

Une sauvegarde PostgreSQL au format restaurable a précédé les modifications :

`/home/max/.local/share/edupo/backups/before-laws-refactor-20261006.dump`

Le fichier est réservé au propriétaire. Le contenu original du seed a aussi été conservé dans ce dossier. Les migrations ont été appliquées à la base locale, vérifiées sur une copie restaurée de l’ancienne base et sur une base initialement vide. Les anciennes fiches ne sont pas supprimées ; leurs champs d’origine restent dans `legacy_data`.

La migration de la contrainte des avis conserve le dernier choix si des doublons historiques existent. Dans la base locale examinée avant intervention, les tables d’avis et de résultats structurés étaient vides.

## Vérifications finales

Validation achevée le 6 octobre 2026 sur le code et les services locaux.

| Vérification | Résultat |
|---|---|
| Suite backend complète sur PostgreSQL dédié (`edupo_laws_test`) | **129 tests réussis**, couverture globale **89 %** |
| Tests ciblés de la chaîne et des routes des lois | **33 tests réussis** ; formulation, rapprochement des sources, actualisation, cache 304, reprise après interruption, panne partielle, verrou partagé, pagination, droits et avis persistants |
| Flutter | **16 tests réussis** ; cartes sur largeurs 320, 360, 390 et 600 px, tailles de texte normales et doublées ; recherche pendant la synchronisation ; analyse statique sans problème ; build web réussi |
| Next.js | ESLint, TypeScript et build de production réussis |
| Requêtes HTTP réelles | Accueil web, listes filtrées, détail, résultats officiels et synchronisation : **200** ; question normalisée et pagination vérifiées sur les réponses |
| Résultat parlementaire vérifié via le proxy web | Exemple officiel : **76 pour, 0 contre, 0 abstention, 76 votants et 501 sièges sans vote**, sans convertir les non-votants en abstentions |
| Migrations | Installation initialement vide et copie restaurée de l’ancienne base vérifiées ; les deux parcours ainsi que la base locale sont à la révision **`ed20261006g`** |
| Docker | Configuration Compose valide ; PostgreSQL sain ; backend démarré avec application des migrations |
| Contrôle des modifications | `git diff --check` sans erreur |

Deux synchronisations forcées successives sur les véritables sources officielles ont chacune traité **2 493 enregistrements**, avec `status=ok`, aucune erreur, **0 création et 0 modification** : elles confirment la stabilité d’un nouveau passage sur les données déjà importées. La synchronisation de lancement via le web a ensuite réutilisé ce résultat dans la fenêtre de 60 secondes. Un passage supplémentaire, sans forçage du traitement et avec la fenêtre temporairement désactivée pour ce seul contrôle, a revalidé les sources et retourné `status=ok`, `not_modified=true` sans retraitement ni erreur : le chemin optimisé du cache est aussi vérifié sur les sources réelles.

État mesuré en base après ces passages :

| Mesure | Valeur |
|---|---:|
| Fiches totales, archives comprises | 2 790 |
| Fiches actives | 1 084 |
| Projets/propositions en attente | 945 |
| Textes adoptés, rejetés ou promulgués | 131 |
| Ordonnances au statut inconnu, hors des deux flux filtrés | 8 |
| Scrutins officiels persistés | 204 |
| Fiches d’origine conservées avec leurs champs bruts | 366 |
| Anciennes fiches restant archivées faute de vérification officielle | 297 |
| Fiches actives sans URL source | 0 |
| Doublons d’identité `source_key` | 0 |
| Dates de vote actives sans UID de scrutin officiel | 0 |
| Anciennes descriptions techniques « Le texte original est intitulé… » dans le flux actif | 0 |

Les 69 autres fiches d’origine ont été réidentifiées et actualisées depuis les sources. Le nombre total inclut les archives conservées et ne correspond donc pas au nombre de cartes proposées aux utilisateurs.

## Limites explicites

- Une date de vote non publiée n’est pas devinée : la carte l’indique.
- Un résumé absent du RSS et non déjà enregistré reste signalé comme indisponible. Le scraper n’invente pas d’explication politique.
- Un lien ou un titre ambigu ne suffit pas à fusionner deux textes. Une fiche peut rester distincte tant que la source ne fournit pas de rapprochement fiable.
- La fenêtre de 60 secondes mutualise les ouvertures rapprochées ; elle est configurable. Le cache HTTP est revalidé lors des synchronisations, et une panne laisse les dernières données consultables avec un avertissement.
- « Adopté à l’Assemblée » décrit un vote de cette institution, distinct d’une promulgation constatée dans le dossier.
- Aucun navigateur pilotable n’était disponible dans cette session : les vérifications web sont la compilation et les requêtes HTTP réelles. Les mises en page Flutter sont vérifiées par tests de widgets.
