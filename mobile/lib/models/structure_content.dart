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
}

const structureCountries = <StructureCountry>[
  StructureCountry(
    code: 'fr',
    name: 'France',
    flag: '🇫🇷',
    system: 'République · État unitaire décentralisé',
    subtitle: 'La Ve République, en clair',
    headline: 'Qui décide en France ?',
    keyIdea:
        'Le Président et le Gouvernement exercent l’exécutif. Le Parlement vote la loi et contrôle le Gouvernement. Le Conseil constitutionnel veille au respect de la Constitution.',
    electionIntro:
        'Les citoyens élisent directement le Président et les députés. Les sénateurs sont élus indirectement par un collège de grands électeurs. Le Gouvernement, lui, est nommé et n’est pas élu comme équipe.',
    elections: [
      StructureLevel(
        'Président',
        'Suffrage universel direct · scrutin majoritaire à deux tours',
        'Les électeurs votent pour une personne.',
      ),
      StructureLevel(
        'Députés',
        'Suffrage universel direct · circonscriptions',
        'Chaque circonscription élit un député.',
      ),
      StructureLevel(
        'Sénateurs',
        'Suffrage universel indirect',
        'Des grands électeurs, principalement des élus locaux, les désignent.',
      ),
      StructureLevel(
        'Collectivités',
        'Élections locales',
        'Les citoyens élisent notamment les conseils municipaux.',
      ),
    ],
    institutions: [
      StructureInstitution(
        name: 'Président de la République',
        role: 'Chef de l’État',
        power: 'Exécutif',
        detail:
            'Élu au suffrage universel direct pour cinq ans, il nomme le Premier ministre, préside le Conseil des ministres et promulgue les lois. Il peut dissoudre l’Assemblée nationale dans les conditions prévues par la Constitution.',
        example: 'Après l’adoption d’une loi, le Président la promulgue.',
      ),
      StructureInstitution(
        name: 'Gouvernement',
        role: 'Conduit la politique de la nation',
        power: 'Exécutif',
        detail:
            'Dirigé par le Premier ministre, il détermine et conduit la politique de la nation. Il prépare des projets de loi, dispose de l’administration et est responsable devant le Parlement.',
        example: 'Un ministre peut présenter un projet de loi.',
      ),
      StructureInstitution(
        name: 'Parlement',
        role: 'Assemblée nationale + Sénat',
        power: 'Législatif',
        detail:
            'Les deux assemblées examinent et votent les lois. Elles contrôlent aussi l’action du Gouvernement. Les députés sont élus directement ; les sénateurs sont élus indirectement. En cas de désaccord persistant sur une loi ordinaire, l’Assemblée nationale peut avoir le dernier mot.',
        example: 'Députés et sénateurs discutent et modifient un texte.',
      ),
      StructureInstitution(
        name: 'Conseil constitutionnel',
        role: 'Gardien de la Constitution',
        power: 'Contrôle',
        detail:
            'Il contrôle notamment la conformité des lois à la Constitution lorsqu’il est saisi. Il veille également à la régularité des élections nationales et des référendums.',
        example:
            'Une disposition contraire à la Constitution peut être censurée.',
      ),
      StructureInstitution(
        name: 'Justice',
        role: 'Applique le droit aux litiges',
        power: 'Judiciaire',
        detail:
            'Les juridictions tranchent les litiges et sanctionnent les infractions. L’autorité judiciaire est indépendante dans l’exercice de ses fonctions.',
        example: 'Un tribunal applique la loi dans une affaire concrète.',
      ),
    ],
    lawSteps: [
      StructureStep(
        'Une idée devient un texte',
        'Projet du Gouvernement ou proposition parlementaire',
        'Un projet de loi vient du Gouvernement ; une proposition de loi vient d’un député ou d’un sénateur. Le texte est déposé devant une assemblée.',
      ),
      StructureStep(
        'Examen et débats',
        'Commission, amendements puis séance publique',
        'La première assemblée étudie le texte en commission, puis le débat et vote en séance publique. Des amendements peuvent le modifier.',
      ),
      StructureStep(
        'La navette',
        'Assemblée nationale ↔ Sénat',
        'Le texte passe d’une assemblée à l’autre jusqu’à l’adoption des mêmes termes. Une commission mixte paritaire peut chercher un compromis. Selon la procédure, l’Assemblée nationale peut avoir le dernier mot.',
      ),
      StructureStep(
        'Contrôle et promulgation',
        'Constitution puis publication',
        'Le Conseil constitutionnel peut être saisi avant la promulgation. Le Président promulgue ensuite la loi, qui est publiée au Journal officiel.',
      ),
    ],
    levels: [
      StructureLevel(
        'National',
        'État et institutions de la République',
        'Défense, justice, lois nationales',
      ),
      StructureLevel(
        'Région',
        'Conseil régional élu',
        'Transports régionaux et lycées',
      ),
      StructureLevel(
        'Département',
        'Conseil départemental élu',
        'Action sociale et collèges',
      ),
      StructureLevel(
        'Commune',
        'Conseil municipal et maire',
        'Écoles primaires et services de proximité',
      ),
    ],
    terms: [
      StructureTerm(
        'Exécutif',
        'Institutions chargées de conduire la politique publique et de faire appliquer les lois.',
      ),
      StructureTerm(
        'Législatif',
        'Pouvoir d’élaborer et de voter les lois, exercé par le Parlement.',
      ),
      StructureTerm(
        'Amendement',
        'Modification proposée à un texte pendant son examen.',
      ),
      StructureTerm(
        'Navette',
        'Allers-retours d’un texte entre les deux assemblées.',
      ),
    ],
    quizzes: [
      StructureQuiz(
        'Qui vote les lois en France ?',
        ['Le Conseil constitutionnel', 'Le Parlement', 'Le Président seul'],
        1,
        'L’Assemblée nationale et le Sénat forment le Parlement. Ils examinent et votent les lois.',
        'Vie publique · Le Parlement',
        'https://www.vie-publique.fr/fiches/19485-comment-definir-le-parlement',
      ),
      StructureQuiz(
        'Qui nomme le Premier ministre ?',
        ['Le Président de la République', 'Le Sénat', 'Les maires'],
        0,
        'La Constitution confie au Président de la République la nomination du Premier ministre.',
        'Élysée · Les institutions',
        'https://www.elysee.fr/la-presidence/les-institutions-de-la-cinquieme-republique',
      ),
      StructureQuiz(
        'Comment les sénateurs sont-ils élus ?',
        [
          'Par tirage au sort',
          'Directement par tous les électeurs',
          'Indirectement par des grands électeurs',
        ],
        2,
        'Les sénateurs sont élus au suffrage universel indirect par un collège de grands électeurs.',
        'Élysée · Les institutions',
        'https://www.elysee.fr/la-presidence/les-institutions-de-la-cinquieme-republique',
      ),
      StructureQuiz(
        'Que désigne la « navette » ?',
        [
          'Les allers-retours d’un texte entre l’Assemblée et le Sénat',
          'La campagne électorale',
          'Le contrôle des tribunaux',
        ],
        0,
        'Les deux assemblées se transmettent le texte jusqu’à l’adoption d’une version commune ou la fin de la procédure.',
        'Assemblée nationale · Procédure législative',
        'https://www.assemblee-nationale.fr/dyn/synthese/fonctionnement-assemblee-nationale/travail-legislatif/la-procedure-legislative',
      ),
      StructureQuiz(
        'Qui peut vérifier une loi avant sa promulgation ?',
        ['Le conseil municipal', 'Le Conseil constitutionnel', 'La région'],
        1,
        'Le Conseil constitutionnel peut être saisi pour contrôler la conformité du texte à la Constitution.',
        'Assemblée nationale · Procédure législative',
        'https://www.assemblee-nationale.fr/dyn/synthese/fonctionnement-assemblee-nationale/travail-legislatif/la-procedure-legislative',
      ),
    ],
    sources: [
      StructureSource(
        'Élysée · Les institutions',
        'https://www.elysee.fr/la-presidence/les-institutions-de-la-cinquieme-republique',
      ),
      StructureSource(
        'Vie publique · Définir le Parlement',
        'https://www.vie-publique.fr/fiches/19485-comment-definir-le-parlement',
      ),
      StructureSource(
        'Assemblée nationale · Procédure législative',
        'https://www.assemblee-nationale.fr/dyn/synthese/fonctionnement-assemblee-nationale/travail-legislatif/la-procedure-legislative',
      ),
    ],
  ),
  StructureCountry(
    code: 'us',
    name: 'États-Unis',
    flag: '🇺🇸',
    system: 'République fédérale · régime présidentiel',
    subtitle: 'Le système fédéral, en clair',
    headline: 'Qui décide aux États-Unis ?',
    keyIdea:
        'Trois branches fédérales se partagent le pouvoir : le Congrès écrit les lois, le Président dirige l’exécutif et les tribunaux fédéraux interprètent le droit. Les États disposent aussi de leurs propres pouvoirs.',
    electionIntro:
        'Le Président est choisi par un processus de collège électoral. Les citoyens élisent directement les membres de la Chambre et les sénateurs. Les règles pratiques du vote varient selon les États.',
    elections: [
      StructureLevel(
        'Président',
        'Vote populaire par État → grands électeurs',
        'Les grands électeurs votent ensuite pour le Président.',
      ),
      StructureLevel(
        'Chambre',
        'Élection directe tous les deux ans',
        'Les électeurs choisissent leur représentant de circonscription.',
      ),
      StructureLevel(
        'Sénat',
        'Élection directe · mandats de six ans',
        'Chaque État élit deux sénateurs ; les sièges sont renouvelés par tiers.',
      ),
      StructureLevel(
        'États et villes',
        'Élections selon les règles locales',
        'Gouverneurs, assemblées et élus locaux sont choisis à leur échelle.',
      ),
    ],
    institutions: [
      StructureInstitution(
        name: 'Président',
        role: 'Chef de l’État et de l’exécutif fédéral',
        power: 'Exécutif',
        detail:
            'Le Président dirige l’exécutif fédéral, commande les forces armées et peut signer ou opposer son veto à une loi du Congrès. Son élection passe par le collège électoral : le vote populaire désigne des grands électeurs selon les règles des États.',
        example: 'Le Président peut opposer son veto à un projet de loi.',
      ),
      StructureInstitution(
        name: 'Congrès',
        role: 'Chambre des représentants + Sénat',
        power: 'Législatif',
        detail:
            'Les deux chambres discutent et votent les lois fédérales. La Chambre représente les habitants des circonscriptions ; chaque État dispose de deux sénateurs. Le Sénat confirme aussi certaines nominations présidentielles.',
        example: 'Les deux chambres doivent adopter le même texte.',
      ),
      StructureInstitution(
        name: 'Cour suprême et tribunaux fédéraux',
        role: 'Interprètent le droit',
        power: 'Judiciaire',
        detail:
            'Les tribunaux fédéraux tranchent les affaires relevant de leur compétence. La Cour suprême est la plus haute juridiction fédérale ; elle peut écarter une loi jugée contraire à la Constitution.',
        example:
            'La Cour suprême peut examiner une question constitutionnelle.',
      ),
      StructureInstitution(
        name: 'États fédérés',
        role: 'Leur propre gouvernement',
        power: 'Fédéralisme',
        detail:
            'Chaque État a un gouverneur, une assemblée législative et des tribunaux. Il agit dans les domaines que la Constitution ne réserve pas à l’Union fédérale, sous réserve du droit fédéral applicable.',
        example: 'Les règles scolaires et électorales varient selon les États.',
      ),
    ],
    lawSteps: [
      StructureStep(
        'Une proposition',
        'Un membre du Congrès présente un bill',
        'Une idée peut venir d’un élu, de citoyens ou d’un groupe. Un membre de la Chambre ou du Sénat dépose le projet de loi.',
      ),
      StructureStep(
        'Commission et première chambre',
        'Étude, modifications, vote',
        'Une commission examine le texte. La chambre où il a été déposé en débat et vote.',
      ),
      StructureStep(
        'Deuxième chambre',
        'Même texte dans les deux chambres',
        'L’autre chambre suit son propre examen. Les différences entre les versions doivent être résolues, puis les deux chambres votent un texte identique.',
      ),
      StructureStep(
        'Décision présidentielle',
        'Signature ou veto',
        'Le Président peut signer la loi ou opposer son veto. Le Congrès peut généralement surmonter le veto par un vote des deux tiers dans chaque chambre.',
      ),
    ],
    levels: [
      StructureLevel(
        'Fédéral',
        'Institutions des États-Unis',
        'Défense, monnaie, lois fédérales',
      ),
      StructureLevel(
        'État',
        'Gouverneur, législature, tribunaux',
        'Éducation et nombreuses règles locales',
      ),
      StructureLevel(
        'Comté',
        'Administration locale selon l’État',
        'Services publics et élections locales',
      ),
      StructureLevel(
        'Ville',
        'Maire ou conseil municipal',
        'Services urbains et aménagement',
      ),
    ],
    terms: [
      StructureTerm(
        'Fédéralisme',
        'Partage constitutionnel de compétences entre l’Union et les États.',
      ),
      StructureTerm(
        'Checks and balances',
        'Mécanismes par lesquels les branches fédérales se contrôlent mutuellement.',
      ),
      StructureTerm(
        'Veto',
        'Refus présidentiel d’approuver un projet de loi, que le Congrès peut généralement surmonter.',
      ),
      StructureTerm(
        'Collège électoral',
        'Processus par lequel des grands électeurs choisissent le Président et le Vice-président.',
      ),
    ],
    quizzes: [
      StructureQuiz(
        'Quelles institutions forment le Congrès ?',
        [
          'La Cour suprême et le Sénat',
          'Le Président et le Cabinet',
          'La Chambre des représentants et le Sénat',
        ],
        2,
        'Le Congrès comprend deux chambres : la Chambre des représentants et le Sénat.',
        'USAGov · Branches du gouvernement',
        'https://www.usa.gov/branches-of-government',
      ),
      StructureQuiz(
        'Quelle branche interprète les lois fédérales ?',
        [
          'La branche judiciaire',
          'La branche exécutive',
          'Les gouverneurs seuls',
        ],
        0,
        'La Cour suprême et les autres tribunaux fédéraux forment la branche judiciaire.',
        'USAGov · Branches du gouvernement',
        'https://www.usa.gov/branches-of-government',
      ),
      StructureQuiz(
        'Que peut faire le Président face à un texte adopté par le Congrès ?',
        [
          'Le modifier seul',
          'Le signer ou opposer son veto',
          'Dissoudre le Congrès',
        ],
        1,
        'Le Président peut signer le texte ou opposer son veto. Le Congrès peut généralement surmonter ce veto.',
        'USAGov · Comment naît une loi',
        'https://www.usa.gov/how-laws-are-made',
      ),
      StructureQuiz(
        'Quel processus choisit le Président des États-Unis ?',
        ['Un vote du Sénat seul', 'Un tirage au sort', 'Le collège électoral'],
        2,
        'Le vote populaire dans les États sert à désigner des grands électeurs, qui votent ensuite pour le Président.',
        'USAGov · Collège électoral',
        'https://www.usa.gov/electoral-college',
      ),
      StructureQuiz(
        'Qui doit adopter le même texte avant qu’il soit présenté au Président ?',
        [
          'Les deux chambres du Congrès',
          'La Cour suprême et le Cabinet',
          'Tous les gouverneurs',
        ],
        0,
        'La Chambre des représentants et le Sénat résolvent leurs différences et adoptent la même version du projet.',
        'USAGov · Comment naît une loi',
        'https://www.usa.gov/how-laws-are-made',
      ),
    ],
    sources: [
      StructureSource(
        'Denver · Organisation de la ville et du comté',
        'https://denvergov.org/Government/Legislation-and-Transparency/How-City-Government-Works',
      ),
      StructureSource(
        'USAGov · Branches du gouvernement',
        'https://www.usa.gov/branches-of-government',
      ),
      StructureSource(
        'USAGov · Comment naît une loi',
        'https://www.usa.gov/how-laws-are-made',
      ),
      StructureSource(
        'USAGov · Collège électoral',
        'https://www.usa.gov/electoral-college',
      ),
      StructureSource(
        'USAGov · Élections du Congrès',
        'https://www.usa.gov/midterm-elections',
      ),
    ],
  ),
];
