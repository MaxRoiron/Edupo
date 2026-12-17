import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/game/models/answer_option.dart';

void main() {
  test('number of answers adapts to the payload (A–D, max 4)', () {
    List<String> keys(Map<String, dynamic> m) =>
        AnswerOption.fromChoices(m).map((o) => o.key).toList();
    expect(keys({'A': 'x', 'B': 'y'}), ['A', 'B']);
    expect(keys({'A': 'x', 'B': 'y', 'C': 'z'}), ['A', 'B', 'C']);
    expect(keys({'D': 'd', 'B': 'b', 'A': 'a', 'C': 'c', 'E': 'e'}), [
      'A',
      'B',
      'C',
      'D',
    ]);
    expect(keys({'A': 'x', 'B': 'y', 'C': ' '}), ['A', 'B']);
  });
}
