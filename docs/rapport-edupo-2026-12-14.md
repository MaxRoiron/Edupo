# Édupo · Revue du 14 décembre 2026

L’intervention porte sur le site Next.js et l’application Flutter. Elle reprend les cartes, le comparateur et les fiches déjà présents dans le projet. Le tableau décrit les changements apportés pendant cette reprise.

## Parcours et corrections

| Parcours | Problème constaté | Modification |
| --- | --- | --- |
| Structure politique | Le niveau « Ville » sur mobile revenait à la carte nationale américaine. Le site regroupait villes et comtés. | Quatre niveaux de décision par pays. Le Colorado montre les comtés, puis Denver illustre une ville et un comté administrés ensemble. |
| Lecture des cartes | Le fond sombre détonnait sur les pages claires. Une image en cours de chargement pouvait perdre sa hauteur sur mobile. | Huit cartes partagées, fond bleu pâle, limites claires, repère citron. Proportions réservées pendant le chargement et fondu de 200 ms désactivable sur mobile. |
| Agrandissement | Sur petit écran, la fenêtre web ne permettait pas d’examiner un détail. | Zoom de 100 à 300 % par pas de 50 %, défilement au clavier et retour à 100 % à la fermeture. Le pincement reste disponible sur mobile. |
| Quiz | Le site renvoyait à une liste générale de sources. | Les dix corrections donnent un lien vers l’institution concernée. |
| Présidentielle | Deux fiches indiquaient encore que le vote des Écologistes était attendu. | Mise à jour du soutien, des personnes, des références et du contexte des propositions. Les tests distinguent candidat déclaré, soutien et retrait. |
| Recherche | Les détails des mesures et le dossier de Gilles Platret échappaient à la recherche. | Recherche étendue au détail et au contexte. La candidature hors parti et ses trois propositions sont accessibles directement, avec leurs sources. |
| Comparaison | On pouvait sélectionner un thème sans savoir si les deux partis étaient documentés. | Le sélecteur indique si des mesures existent pour les deux partis, pour un seul ou pour aucun. Une absence de donnée ne signifie pas une opposition. |
| Navigation web | Chargement et erreurs en anglais, message technique affiché, aucune page 404 propre au projet. | États en français, bouton de nouvel essai et liens vers les lois et les institutions. |

## Programmes et sources

Le catalogue mobile contient **26 formations et 112 fiches de mesures** rattachées aux partis, plus une candidature hors parti et trois mesures. Le total des fiches comprend les propositions communes affichées chez chacun des partenaires.

Le 13 décembre, les adhérents des Écologistes ont approuvé l’accord avec LFI à 67 % des suffrages exprimés. La fiche distingue Marine Tondelier, secrétaire nationale, de Jean-Luc Mélenchon, candidat soutenu. La validation officielle des candidatures reste distincte des annonces politiques.

Deux engagements sont désormais consultables dans les deux fiches. Le premier vise une transition vers les énergies renouvelables en 2060 et une sortie progressive du nucléaire. Le second propose la gratuité de la cantine scolaire avec des produits locaux et biologiques. Les fiches précisent qu’il s’agit de propositions communes, sans présumer de leur réalisation.

- [Résultats et participation, LCP, 13 décembre](https://lcp.fr/actualites/presidentielle-2027-les-ecologistes-approuvent-leur-accord-de-coalition-avec-la-france)
- [Annonce des Écologistes](https://www.lesecologistes.fr/posts/548xK1CZVif6lgjPDXeTBP/les-ecologistes-approuvent-l-accord-de-coalition-avec-la-france-insoumise)
- [Accord de coalition intégral](https://lesecologistes.fr/document/5aaH2VyUySaU3GsMOg2Yvl/accord-coalition-v2.pdf)
- [Sources et génération des cartes](atlas-civique.md)

La recherche du 14 décembre complète l’édition du 12. Elle cible les annonces nouvelles identifiées. Les autres formations conservent leurs dates de consultation. Le générateur a validé les références internes, les dates et le format HTTPS des sources. Ces contrôles ne garantissent pas que chaque lien externe est encore disponible.

## Contrôles et limites

- **Mobile** · 79 tests réussis dans le moteur Flutter avec un lanceur local sans serveur, dont les parcours de connexion, inscription, profil, fil de lois, détail, votes, favoris, archives, récapitulatif, institutions, quiz, programmes et comparaison. Les tests utilisent des réponses simulées. Analyse Dart sans anomalie. Les scénarios d’accessibilité comprennent une largeur de 320 px, du texte à 200 % et les animations réduites.
- **Site** · Compilation de production avec Webpack, TypeScript et ESLint. Contrôle du HTML généré et des fichiers de cartes. Les scénarios Playwright ont été étendus au zoom, à Denver et aux sources des quiz. Leur exécution interactive reste à faire, car le navigateur et le serveur local ne démarrent pas dans cet environnement.
- **Serveur** · Les tests Python s’arrêtent à l’import de Pydantic, absent de l’environnement. Un ancien journal signale un échec de synchronisation des lois avec conservation des données. Sa cause et l’état actuel de la collecte restent à confirmer. Aucune modification de la base.
- **Avant publication** · Vérifier sur une instance de test la connexion avec un vrai compte de test, la persistance après reconnexion, la collecte des lois et le parcours clavier dans Chrome. Le site ne propose toujours pas les programmes et l’historique personnel complet disponibles sur mobile. Aucun déploiement effectué.
