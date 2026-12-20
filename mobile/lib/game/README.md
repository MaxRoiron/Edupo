# Module Jeu

Le dépôt de jeux charge la copie embarquée, puis vérifie les éditions
de `/catalog/games` et `/catalog/parties` en arrière-plan à l’ouverture de l’onglet.
Une session déjà lancée conserve ses questions. Les fichiers de `mocks/`
redirigent les anciens imports vers les données générées.

## Structure

```
lib/game/
  game_theme.dart        couleurs/styles dérivés du thème de l'app
  models/                Game (enveloppe + payloads), Topic, Party, GameMode…
  mocks/                 compatibilité des anciens imports
  data/
    game_repository      interface (fetchGames) + filtre mode/tags
    catalog_game_repository éditions distantes et cache
    local_game_repository lit assets/games/*.json
  engines/
    game_registry        type -> widget, GamePlayInfo
    quiz/                type « quiz » (vue ChoicePlayView, 2 à 4 réponses)
    timeline/            type « timeline » (frise à remettre dans l'ordre)
  session/               GameSession (mélange, progression, étoiles) + écran
  screens/ widgets/      accueil, sélections, écran de fin, composants communs
```

Flux : accueil → sélection (thèmes ou partis) → `GameSessionScreen` : tous les
jeux du mode ayant au moins un tag sélectionné, mélangés, quel que soit leur
type → écran de fin (étoiles / étoiles possibles).

## Format d'un jeu

```json
{
  "id": "constitution-timeline-001",
  "mode": "structure_politique",          // ou "partis_politiques"
  "tags": ["constitution"],               // ids des thèmes ou des partis
  "type": "quiz",                         // "quiz" | "timeline"
  "verifiable": true,                     // badge Vérifiable / À vérifier
  "data": { … }
}
```

`data` d'un quiz (format historique de la question) :
`{ "prompt", "choices": { "A": "…", "B": "…" }, "correct": "A", "explanation", "source"? }`
— 2 à 4 réponses (A–D), le nombre suit les clés présentes. 1 étoile.

`data` d'une frise : `{ "title", "instruction", "items": [{ "id", "label",
"dateLabel"? }], "explanation"? }` — `items` dans le BON ordre ; sans
`dateLabel`, le numéro d'étape est affiché. 1 étoile par carte bien placée.

Une édition distante illisible conserve la dernière édition utilisable.
Modifier `backend/catalog/games.json`, incrémenter `revision`, vérifier les
tags de thèmes et de partis puis lancer `python3 scripts/sync_mobile_catalogs.py`
depuis la racine pour actualiser la copie embarquée de la prochaine version.

## Ajouter un type de jeu (ex. `clues`)

1. Une sous-classe de `GamePayload` dans `models/game.dart` (+ son cas dans
   `GamePayload.tryParse`, `FormatException` si `data` est invalide).
2. Un widget dans `engines/clues/` qui reçoit son payload et `GamePlayInfo`
   (progression, étoiles, `onCompleted(étoiles)`, `onClose`).
3. Une ligne dans `GameRegistry.defaults`.

Session, sélections et écran de fin ne changent pas.
