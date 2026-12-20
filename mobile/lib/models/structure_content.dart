part 'structure_snapshot.dart';

/// Editorial, source-linked introductions to institutions. These descriptions
/// deliberately explain offices rather than naming their current holders.
class StructureSource {
  const StructureSource(this.label, this.url);
  final String label;
  final String url;
}

class StructureInstitution {
  const StructureInstitution({
    required this.name,
    required this.role,
    required this.detail,
    required this.power,
    required this.example,
  });
  final String name;
  final String role;
  final String detail;
  final String power;
  final String example;
}

class StructureStep {
  const StructureStep(this.title, this.summary, this.detail);
  final String title;
  final String summary;
  final String detail;
}

class StructureLevel {
  const StructureLevel(this.title, this.subtitle, this.example);
  final String title;
  final String subtitle;
  final String example;
}

class StructureTerm {
  const StructureTerm(this.word, this.definition);
  final String word;
  final String definition;
}

class StructureQuiz {
  const StructureQuiz(
    this.question,
    this.answers,
    this.correct,
    this.explanation,
    this.sourceLabel,
    this.sourceUrl,
  );
  final String question;
  final List<String> answers;
  final int correct;
  final String explanation;
  final String sourceLabel;
  final String sourceUrl;
}

class StructureCountry {
  const StructureCountry({
    required this.code,
    required this.name,
    required this.flag,
    required this.system,
    required this.subtitle,
    required this.headline,
    required this.keyIdea,
    required this.electionIntro,
    required this.elections,
    required this.institutions,
    required this.lawSteps,
    required this.levels,
    required this.terms,
    required this.quizzes,
    required this.sources,
    this.territories,
  });
  final String code;
  final String name;
  final String flag;
  final String system;
  final String subtitle;
  final String headline;
  final String keyIdea;
  final String electionIntro;
  final List<StructureLevel> elections;
  final List<StructureInstitution> institutions;
  final List<StructureStep> lawSteps;
  final List<StructureLevel> levels;
  final List<StructureTerm> terms;
  final List<StructureQuiz> quizzes;
  final List<StructureSource> sources;
  final List<Map<String, String>>? territories;
}
