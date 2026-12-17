import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/game/engines/groups/groups_rules.dart';
import 'package:mobile/game/models/game.dart';

/// [sizes] items per group; item ids are `g<group>i<n>`.
Map<String, dynamic> groupsData(List<int> sizes, {int labelLength = 8}) => {
  'title': 'T',
  'instruction': 'Regroupe.',
  'groups': [
    for (var g = 0; g < sizes.length; g++)
      {
        'id': 'g$g',
        'name': 'Groupe réel $g',
        'items': [
          for (var i = 0; i < sizes[g]; i++)
            {'id': 'g${g}i$i', 'label': 'x' * (labelLength - 1) + '$i'},
        ],
      },
  ],
};

void main() {
  group('validation', () {
    GroupsPayload? parse(Map<String, dynamic> data) =>
        Game.tryParse({
              'id': 'x',
              'mode': 'structure_politique',
              'tags': ['senat'],
              'type': 'groups',
              'verifiable': true,
              'data': data,
            })?.payload
            as GroupsPayload?;

    test('accepts 2–4 groups, 4–16 items, uneven sizes', () {
      expect(parse(groupsData([2, 2]))!.maxScore, 4);
      expect(parse(groupsData([3, 3, 3]))!.groups.length, 3);
      expect(parse(groupsData([4, 4, 4, 4]))!.maxScore, 16);
      expect(parse(groupsData([2, 5, 3])), isNotNull);
      expect(parse(groupsData([2, 2], labelLength: 42)), isNotNull);
    });

    test('rejects invalid games without throwing', () {
      expect(parse(groupsData([4])), isNull, reason: '1 group');
      expect(parse(groupsData([2, 2, 2, 2, 2])), isNull, reason: '5 groups');
      expect(parse(groupsData([5, 5, 5, 2])), isNull, reason: '17 items');
      expect(parse(groupsData([1, 3])), isNull, reason: '1 item in a group');
      expect(parse(groupsData([2, 2], labelLength: 43)), isNull);
      final dup = groupsData([2, 2]);
      ((dup['groups'] as List)[1] as Map)['items'] = [
        {'id': 'g0i0', 'label': 'a'},
        {'id': 'b', 'label': 'b'},
      ];
      expect(parse(dup), isNull, reason: 'duplicate item id');
      final empty = groupsData([2, 2]);
      (((empty['groups'] as List)[0] as Map)['items'] as List)[0] = {
        'id': 'e',
        'label': '  ',
      };
      expect(parse(empty), isNull, reason: 'empty label');
      expect(parse({'title': 'T'}), isNull, reason: 'no groups');
    });
  });

  group('scoring', () {
    final groups = GroupsPayload.fromJson(groupsData([2, 2, 3, 2])).groups;
    List<String> ids(int g) => [for (final i in groups[g].items) i.id];

    test('each zone is its named group: one star per right concept', () {
      expect(GroupsRules.zoneScores([ids(0), ids(1), ids(2), ids(3)], groups), [
        2,
        2,
        3,
        2,
      ]);
      // A whole group in another group's zone counts as wrong.
      expect(GroupsRules.zoneScores([ids(1), ids(0), ids(2), ids(3)], groups), [
        0,
        0,
        3,
        2,
      ]);
      expect(
        GroupsRules.zoneScores([
          [ids(0)[0], ids(1)[0]],
          [ids(0)[1], ids(1)[1]],
          ids(2),
          ids(3),
        ], groups),
        [1, 1, 3, 2],
      );
    });

    test('validation needs the exact count in every group', () {
      expect(GroupsRules.countsMatch([2, 2, 3, 2], groups), isTrue);
      expect(GroupsRules.countsMatch([3, 1, 3, 2], groups), isFalse);
      expect(GroupsRules.countsMatch([2, 2, 3, 1], groups), isFalse);
    });
  });
}
