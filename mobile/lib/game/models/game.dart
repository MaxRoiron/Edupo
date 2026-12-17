import 'package:flutter/foundation.dart';
import 'answer_option.dart';
import 'game_mode.dart';
import 'reliability.dart';

/// Values of the `type` field understood by the app.
abstract final class GameTypes {
  static const quiz = 'quiz';
  static const timeline = 'timeline';
  static const groups = 'groups';
}

/// One game of a session, whatever its type: the common envelope sent by the
/// back. [payload] holds the content of `data`, parsed according to [type].
///
/// ```json
/// { "id": "…", "mode": "structure_politique", "tags": ["constitution"],
///   "type": "timeline", "verifiable": true, "data": { … } }
/// ```
class Game {
  const Game({
    required this.id,
    required this.mode,
    required this.tags,
    required this.verifiable,
    required this.payload,
  });

  final String id;
  final GameMode mode;

  /// Topic ids (mode structure) or party ids (mode parties), same ids as the
  /// selection screens.
  final List<String> tags;
  final bool verifiable;
  final GamePayload payload;

  String get type => payload.type;
  Reliability get reliability =>
      verifiable ? Reliability.green : Reliability.red;

  /// Parses one envelope. Returns null, without throwing, when the game can't
  /// be played by this version of the app: unknown type or mode, missing
  /// field, invalid `data`. The back can thus ship new types early.
  static Game? tryParse(Object? json) {
    if (json is! Map) return null;
    try {
      final mode = GameMode.tryFromId(json['mode'] as String);
      final payload = GamePayload.tryParse(
        json['type'] as String,
        Map<String, dynamic>.from(json['data'] as Map),
      );
      if (mode == null || payload == null) return null;
      return Game(
        id: json['id'] as String,
        mode: mode,
        tags: List<String>.from(json['tags'] as List),
        verifiable: json['verifiable'] as bool? ?? true,
        payload: payload,
      );
    } on TypeError catch (e) {
      _log(json, e);
      return null;
    } on FormatException catch (e) {
      _log(json, e);
      return null;
    }
  }

  static void _log(Map<dynamic, dynamic> json, Object error) {
    if (kDebugMode) debugPrint('Jeu ignoré (${json['id']}): $error');
  }

  /// Parses a JSON list, silently dropping the games that can't be played.
  static List<Game> parseList(Object? json) => [
    if (json is List)
      for (final item in json) ?tryParse(item),
  ];
}

/// Content of `data`, one subclass per game type.
sealed class GamePayload {
  const GamePayload();

  String get type;

  /// Stars earned when everything is right.
  int get maxScore;

  /// Null for an unknown type. Throws [FormatException] for invalid data.
  static GamePayload? tryParse(String type, Map<String, dynamic> data) =>
      switch (type) {
        GameTypes.quiz => QuizPayload.fromJson(data),
        GameTypes.timeline => TimelinePayload.fromJson(data),
        GameTypes.groups => GroupsPayload.fromJson(data),
        _ => null,
      };
}

/// `data` of a quiz: the format of the existing multiple-choice question.
/// `{ "prompt", "choices": { "A": "…", "B": "…" }, "correct": "A",
///    "explanation", "source"? }` — 2 to 4 choices (A–D).
class QuizPayload extends GamePayload {
  QuizPayload({
    required this.prompt,
    required this.options,
    required this.correct,
    required this.explanation,
    this.source,
  }) {
    if (options.length < 2) {
      throw const FormatException('quiz: need at least 2 answers');
    }
    if (!options.any((o) => o.key == correct)) {
      throw FormatException('quiz: unknown correct "$correct"');
    }
  }

  factory QuizPayload.fromJson(Map<String, dynamic> json) {
    final choices = json['choices'];
    if (choices is! Map) throw const FormatException('quiz: choices missing');
    return QuizPayload(
      prompt: json['prompt'] as String,
      options: AnswerOption.fromChoices(Map<String, dynamic>.from(choices)),
      correct: json['correct'] as String? ?? '',
      explanation: json['explanation'] as String? ?? '',
      source: json['source'] as String?,
    );
  }

  final String prompt, correct, explanation;
  final List<AnswerOption> options;
  final String? source;

  @override
  String get type => GameTypes.quiz;
  @override
  int get maxScore => 1;
}

/// `data` of a timeline: [items] are given in the RIGHT order.
class TimelinePayload extends GamePayload {
  TimelinePayload({
    required this.title,
    required this.instruction,
    required this.items,
    this.explanation,
  }) {
    if (items.length < 2) {
      throw const FormatException('timeline: need at least 2 items');
    }
    if (items.map((i) => i.id).toSet().length != items.length) {
      throw const FormatException('timeline: duplicate item ids');
    }
  }

  factory TimelinePayload.fromJson(Map<String, dynamic> json) {
    final explanation = (json['explanation'] as String?)?.trim();
    return TimelinePayload(
      title: json['title'] as String,
      instruction: json['instruction'] as String? ?? '',
      items: [
        for (final item in json['items'] as List)
          TimelineItem.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
      explanation: explanation == null || explanation.isEmpty
          ? null
          : explanation,
    );
  }

  final String title, instruction;
  final List<TimelineItem> items;
  final String? explanation;

  @override
  String get type => GameTypes.timeline;
  @override
  int get maxScore => items.length;
}

class TimelineItem {
  const TimelineItem({required this.id, required this.label, this.dateLabel});

  factory TimelineItem.fromJson(Map<String, dynamic> json) {
    final date = (json['dateLabel'] as String?)?.trim();
    return TimelineItem(
      id: json['id'] as String,
      label: json['label'] as String,
      dateLabel: date == null || date.isEmpty ? null : date,
    );
  }

  final String id, label;

  /// Optional (e.g. steps of a procedure): the step number is shown instead.
  final String? dateLabel;
}

/// `data` of a groups game: sort the concepts into their groups.
/// `{ "title", "instruction", "groups": [{ "id", "name", "items": [{ "id",
/// "label" }] }], "explanation"? }`
class GroupsPayload extends GamePayload {
  GroupsPayload({
    required this.title,
    required this.instruction,
    required this.groups,
    this.explanation,
  }) {
    if (groups.length < minGroups || groups.length > maxGroups) {
      throw FormatException('groups: $minGroups to $maxGroups groups');
    }
    final items = [for (final g in groups) ...g.items];
    if (items.length < minItems || items.length > maxItems) {
      throw FormatException('groups: $minItems to $maxItems items');
    }
    if (groups.any((g) => g.items.length < minPerGroup)) {
      throw FormatException('groups: at least $minPerGroup items per group');
    }
    if (groups.map((g) => g.id).toSet().length != groups.length ||
        items.map((i) => i.id).toSet().length != items.length) {
      throw const FormatException('groups: duplicate ids');
    }
    for (final i in items) {
      if (i.label.isEmpty || i.label.length > maxLabelLength) {
        throw FormatException('groups: label "${i.label}" too long or empty');
      }
    }
  }

  static const minGroups = 2, maxGroups = 4;
  static const minItems = 4, maxItems = 16;
  static const minPerGroup = 2;

  /// Longest concept label, so the pills stay readable on a phone.
  static const maxLabelLength = 42;

  factory GroupsPayload.fromJson(Map<String, dynamic> json) {
    final explanation = (json['explanation'] as String?)?.trim();
    return GroupsPayload(
      title: json['title'] as String,
      instruction: json['instruction'] as String? ?? '',
      groups: [
        for (final g in json['groups'] as List)
          GroupDef.fromJson(Map<String, dynamic>.from(g as Map)),
      ],
      explanation: explanation == null || explanation.isEmpty
          ? null
          : explanation,
    );
  }

  final String title, instruction;
  final List<GroupDef> groups;
  final String? explanation;

  List<GroupItem> get items => [for (final g in groups) ...g.items];

  @override
  String get type => GameTypes.groups;
  @override
  int get maxScore => items.length;
}

class GroupDef {
  const GroupDef({required this.id, required this.name, required this.items});

  factory GroupDef.fromJson(Map<String, dynamic> json) => GroupDef(
    id: json['id'] as String,
    name: json['name'] as String,
    items: [
      for (final i in json['items'] as List)
        GroupItem.fromJson(Map<String, dynamic>.from(i as Map)),
    ],
  );

  final String id, name;
  final List<GroupItem> items;
}

class GroupItem {
  const GroupItem({required this.id, required this.label});

  factory GroupItem.fromJson(Map<String, dynamic> json) => GroupItem(
    id: json['id'] as String,
    label: (json['label'] as String).trim(),
  );

  final String id, label;
}
