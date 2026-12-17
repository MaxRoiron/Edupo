/// How verifiable a question is: `green` = probable and verifiable,
/// `red` = hard to assert or to check.
enum Reliability {
  green,
  red;

  static Reliability fromJson(String value) =>
      value == 'red' ? Reliability.red : Reliability.green;
}
