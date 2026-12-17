export type CountrySlug = 'france' | 'etats-unis';

export type Institution = {
  id: string;
  eyebrow: string;
  name: string;
  summary: string;
  details: string;
  examples: string[];
  accent: 'blue' | 'coral' | 'lime';
};

export type QuizQuestion = {
  question: string;
  options: [string, string, string];
  correctIndex: number;
  source: string;
  explanation: string;
};

export type Country = {
  slug: CountrySlug;
  name: string;
  shortName: string;
  label: string;
  system: string;
  constitution: string;
  intro: string;
  question: string;
  answer: string;
  statistics: { value: string; label: string }[];
  institutions: Institution[];
  relations: { from: string; to: string; label: string }[];
  elections: { name: string; detail: string; rhythm: string }[];
  lawSteps: { title: string; explanation: string; aside?: string }[];
  territories: { name: string; role: string; examples: string; source?: string }[];
  quiz: QuizQuestion[];
  sources: { label: string; url: string }[];
};

export const countries: Record<CountrySlug, Country> = {
  france: {
    slug: 'france',
    name: 'France',
    shortName: 'FR',
    label: 'République · Ve République',
    system: 'Un État unitaire décentralisé',
    constitution: 'Constitution du 4 octobre 1958',
    intro: 'Un président et un Premier ministre partagent l’exécutif. Le Parlement vote les lois et contrôle le Gouvernement. Les collectivités prennent aussi des décisions près de chez vous.',
    question: 'Qui dirige vraiment le pays ?',
    answer: 'Le président est chef de l’État. Le Premier ministre dirige le Gouvernement, qui détermine et conduit la politique de la Nation. Leur poids politique peut varier selon la majorité à l’Assemblée nationale.',
    statistics: [
      { value: '2', label: 'chambres au Parlement' },
      { value: '577', label: 'sièges à l’Assemblée' },
      { value: '348', label: 'sièges au Sénat' },
    ],
    institutions: [
      {
        id: 'executif', eyebrow: '01 · Exécutif', name: 'Décider et gouverner',
        summary: 'Le président, le Premier ministre et les ministres conduisent l’action de l’État.',
        details: 'Le président nomme le Premier ministre, préside le Conseil des ministres, promulgue les lois et peut dissoudre l’Assemblée nationale. Le Premier ministre dirige le Gouvernement, assure l’exécution des lois et dispose du pouvoir réglementaire de droit commun.',
        examples: ['Président : nommer le Premier ministre', 'Gouvernement : conduire une politique publique', 'Premier ministre : faire appliquer une loi'],
        accent: 'blue',
      },
      {
        id: 'legislatif', eyebrow: '02 · Législatif', name: 'Débattre et voter',
        summary: 'Assemblée nationale et Sénat forment le Parlement.',
        details: 'Les 577 députés sont élus directement. Les 348 sénateurs sont élus indirectement par un collège de grands électeurs. Les deux chambres examinent les textes, votent les lois et contrôlent le Gouvernement. Seule l’Assemblée nationale peut mettre en cause sa responsabilité par une motion de censure.',
        examples: ['Députés : amender et voter un texte', 'Sénateurs : représenter les collectivités', 'Parlement : contrôler le Gouvernement'],
        accent: 'coral',
      },
      {
        id: 'justice', eyebrow: '03 · Justice et Constitution', name: 'Vérifier et juger',
        summary: 'Les juridictions tranchent les litiges ; le Conseil constitutionnel veille au respect de la Constitution.',
        details: 'Les juridictions judiciaires et administratives rendent la justice dans leurs domaines respectifs. Le Conseil constitutionnel peut contrôler la conformité des lois à la Constitution et la régularité des élections nationales. Il ne se confond pas avec l’ensemble des tribunaux.',
        examples: ['Tribunal : trancher un litige', 'Conseil constitutionnel : contrôler une loi', 'Conseil d’État : juger un recours administratif'],
        accent: 'lime',
      },
    ],
    relations: [
      { from: 'Citoyens', to: 'Président', label: 'élisent directement' },
      { from: 'Citoyens', to: 'Assemblée', label: 'élisent les députés' },
      { from: 'Président', to: 'Gouvernement', label: 'nomme le Premier ministre' },
      { from: 'Parlement', to: 'Gouvernement', label: 'contrôle' },
    ],
    elections: [
      { name: 'Présidentielle', detail: 'Les citoyens élisent directement le chef de l’État au scrutin à deux tours.', rhythm: '5 ans' },
      { name: 'Législatives', detail: 'Les citoyens élisent les députés par circonscription, au scrutin majoritaire à deux tours.', rhythm: '5 ans*' },
      { name: 'Sénatoriales', detail: 'Des élus, surtout locaux, élisent indirectement les sénateurs.', rhythm: '6 ans' },
    ],
    lawSteps: [
      { title: 'Une idée devient un texte', explanation: 'Le Gouvernement dépose un projet de loi ; un parlementaire peut déposer une proposition de loi.' },
      { title: 'Une commission l’étudie', explanation: 'Des parlementaires examinent le texte, auditionnent, débattent et proposent des modifications.' },
      { title: 'Une première chambre vote', explanation: 'En séance publique, les articles et amendements sont discutés, puis le texte est voté.' },
      { title: 'Le texte fait la navette', explanation: 'L’autre chambre l’examine à son tour. Les deux doivent en principe adopter les mêmes mots.', aside: 'En cas de désaccord persistant, une commission mixte paritaire peut chercher un compromis. Dans certains cas, l’Assemblée nationale a le dernier mot.' },
      { title: 'La loi est promulguée', explanation: 'Après adoption définitive et un éventuel contrôle constitutionnel, le président promulgue la loi dans un délai de quinze jours ; elle est publiée au Journal officiel.' },
    ],
    territories: [
      { name: 'État', role: 'Définit les règles nationales et assure les fonctions régaliennes.', examples: 'Justice, défense, diplomatie', source: 'https://www.elysee.fr/la-presidence/les-institutions-de-la-cinquieme-republique' },
      { name: 'Régions', role: 'Organisent des politiques à grande échelle territoriale.', examples: 'Développement économique, lycées, transports régionaux', source: 'https://www.vie-publique.fr/files/2021-09/9782111574519_DEP_Actu_Decentralisation_Extrait.pdf' },
      { name: 'Départements', role: 'Agissent notamment pour les solidarités et les collèges.', examples: 'Aide sociale à l’enfance, RSA, collèges', source: 'https://www.vie-publique.fr/infographie/270019-infographie-quel-est-le-role-du-departement' },
      { name: 'Communes', role: 'S’occupent de nombreux services de proximité.', examples: 'Urbanisme, écoles primaires, services municipaux', source: 'https://www.vie-publique.fr/files/2021-09/9782111574519_DEP_Actu_Decentralisation_Extrait.pdf' },
    ],
    quiz: [
      { source: 'https://www.info.gouv.fr/quest-ce-quun-gouvernement', question: 'Qui dirige l’action du Gouvernement ?', options: ['Le Sénat', 'Le Premier ministre', 'Le Conseil constitutionnel'], correctIndex: 1, explanation: 'Le Premier ministre dirige l’action du Gouvernement et veille à l’exécution des lois.' },
      { source: 'https://www.senat.fr/connaitre-le-senat/role-et-fonctionnement.html', question: 'Quelles sont les deux chambres du Parlement ?', options: ['Assemblée nationale et Sénat', 'Assemblée nationale et Gouvernement', 'Sénat et Conseil constitutionnel'], correctIndex: 0, explanation: 'Le Parlement réunit l’Assemblée nationale et le Sénat. Le Gouvernement appartient à l’exécutif.' },
      { source: 'https://www.senat.fr/connaitre-le-senat/role-et-fonctionnement.html', question: 'Comment les sénateurs sont-ils élus ?', options: ['Directement par tous les électeurs', 'Par le président', 'Indirectement par un collège d’élus'], correctIndex: 2, explanation: 'Les sénateurs sont choisis par de grands électeurs, principalement des élus locaux.' },
      { source: 'https://www.assemblee-nationale.fr/dyn/actualites-accueil-hub/le-parcours-de-la-loi', question: 'Qu’est-ce que la « navette parlementaire » ?', options: ['Le déplacement des ministres', 'Les allers-retours d’un texte entre les deux chambres', 'La dissolution de l’Assemblée'], correctIndex: 1, explanation: 'Le texte circule entre l’Assemblée et le Sénat jusqu’à l’adoption d’une version commune, sous réserve des procédures particulières.' },
      { source: 'https://www.vie-publique.fr/infographie/37900-infographie-quel-est-le-role-du-conseil-constitutionnel', question: 'Qui peut vérifier la conformité d’une loi à la Constitution ?', options: ['Le Conseil constitutionnel', 'Chaque mairie', 'Le collège électoral'], correctIndex: 0, explanation: 'Le Conseil constitutionnel peut contrôler une loi avant sa promulgation ou, dans certains cas, après son entrée en vigueur.' },
    ],
    sources: [
      { label: 'Élysée · Les institutions de la Ve République', url: 'https://www.elysee.fr/la-presidence/les-institutions-de-la-cinquieme-republique' },
      { label: 'Gouvernement · Rôle du Gouvernement', url: 'https://www.info.gouv.fr/quest-ce-quun-gouvernement' },
      { label: 'Assemblée nationale · Le parcours de la loi', url: 'https://www.assemblee-nationale.fr/dyn/actualites-accueil-hub/le-parcours-de-la-loi' },
      { label: 'Sénat · Rôle et fonctionnement', url: 'https://www.senat.fr/connaitre-le-senat/role-et-fonctionnement.html' },
      { label: 'Vie publique · Conseil constitutionnel', url: 'https://www.vie-publique.fr/infographie/37900-infographie-quel-est-le-role-du-conseil-constitutionnel' },
      { label: 'Vie publique · Compétences des départements', url: 'https://www.vie-publique.fr/infographie/270019-infographie-quel-est-le-role-du-departement' },
      { label: 'Natural Earth · Contours cartographiques simplifiés', url: 'https://www.naturalearthdata.com/about/terms-of-use/' },
    ],
  },
  'etats-unis': {
    slug: 'etats-unis',
    name: 'États-Unis',
    shortName: 'US',
    label: 'République · Fédération',
    system: 'Un État fédéral',
    constitution: 'Constitution de 1787',
    intro: 'Le pouvoir fédéral est partagé entre trois branches qui se contrôlent mutuellement. Les 50 États disposent aussi de leurs propres gouvernements, lois et tribunaux.',
    question: 'Pourquoi trois branches ?',
    answer: 'Pour répartir le pouvoir. Le Congrès fait les lois fédérales, le président les met en œuvre et les tribunaux fédéraux les interprètent. Chacun dispose de moyens de contrôle sur les autres.',
    statistics: [
      { value: '3', label: 'branches fédérales' },
      { value: '50', label: 'États fédérés' },
      { value: '2', label: 'chambres au Congrès' },
    ],
    institutions: [
      {
        id: 'legislatif', eyebrow: '01 · Législatif', name: 'Écrire les lois',
        summary: 'Le Congrès rassemble la Chambre des représentants et le Sénat.',
        details: 'La Chambre compte 435 membres élus pour deux ans. Le Sénat compte 100 membres, deux par État, élus pour six ans avec un renouvellement partiel tous les deux ans. Le Congrès vote les lois fédérales et le budget ; le Sénat confirme certaines nominations présidentielles.',
        examples: ['Chambre : représenter la population', 'Sénat : représenter les États à égalité', 'Congrès : adopter une loi fédérale'],
        accent: 'coral',
      },
      {
        id: 'executif', eyebrow: '02 · Exécutif', name: 'Appliquer les lois',
        summary: 'Le président dirige l’exécutif fédéral, avec le vice-président et son administration.',
        details: 'Le président est à la fois chef de l’État et chef du gouvernement fédéral. Il fait appliquer les lois, dirige l’administration et peut opposer son veto à un texte voté par le Congrès. Il nomme des responsables et des juges fédéraux, sous réserve de confirmations prévues par la Constitution.',
        examples: ['Président : appliquer les lois fédérales', 'Administration : gérer les services fédéraux', 'Veto : renvoyer un texte au Congrès'],
        accent: 'blue',
      },
      {
        id: 'judiciaire', eyebrow: '03 · Judiciaire', name: 'Interpréter les lois',
        summary: 'La Cour suprême et les autres tribunaux fédéraux rendent des décisions de justice.',
        details: 'Les tribunaux fédéraux appliquent la loi à des affaires concrètes et peuvent écarter une loi contraire à la Constitution. La Cour suprême est la plus haute juridiction fédérale. Ses juges sont nommés par le président et confirmés par le Sénat.',
        examples: ['Tribunal fédéral : juger un litige', 'Cour suprême : trancher une question constitutionnelle', 'Contrôle : limiter un pouvoir contraire à la Constitution'],
        accent: 'lime',
      },
    ],
    relations: [
      { from: 'Électeurs', to: 'Congrès', label: 'élisent ses membres' },
      { from: 'Électeurs', to: 'Président', label: 'votent État par État' },
      { from: 'Président', to: 'Congrès', label: 'peut opposer un veto' },
      { from: 'Sénat', to: 'Juges fédéraux', label: 'confirme les nominations' },
    ],
    elections: [
      { name: 'Présidentielle', detail: 'Les électeurs votent dans chaque État ; les grands électeurs élisent ensuite le président. Il faut une majorité des 538 voix électorales.', rhythm: '4 ans' },
      { name: 'Chambre', detail: 'Les 435 représentants sont élus dans des circonscriptions.', rhythm: '2 ans' },
      { name: 'Sénat', detail: 'Deux sénateurs par État ; environ un tiers des sièges est renouvelé à chaque cycle.', rhythm: '6 ans' },
    ],
    lawSteps: [
      { title: 'Un élu dépose un texte', explanation: 'Une idée de loi est présentée à la Chambre des représentants ou au Sénat.' },
      { title: 'Une commission l’examine', explanation: 'Des élus l’étudient, en débattent et peuvent le modifier.' },
      { title: 'Chaque chambre vote', explanation: 'Le texte passe devant la Chambre et le Sénat. Les deux doivent finalement adopter une version identique.', aside: 'Si leurs versions diffèrent, les deux chambres cherchent un accord.' },
      { title: 'Le président décide', explanation: 'Il peut signer le texte, qui devient loi, ou lui opposer son veto.' },
      { title: 'Le Congrès peut répondre', explanation: 'En cas de veto ordinaire, une majorité des deux tiers dans chaque chambre peut tout de même adopter la loi.', aside: 'Il existe aussi des cas particuliers, dont le « pocket veto » à la fin d’une session.' },
    ],
    territories: [
      { name: 'Fédéral', role: 'Agit dans les domaines attribués par la Constitution au gouvernement national.', examples: 'Défense, monnaie, relations extérieures', source: 'https://www.whitehouse.gov/government/' },
      { name: 'États', role: 'Chacun possède un gouverneur, un législateur et des tribunaux. Leurs compétences varient selon le domaine.', examples: 'Éducation, droit local, élections', source: 'https://www.whitehouse.gov/government/' },
      { name: 'Comtés', role: 'Les compétences des comtés dépendent du droit de chaque État. La carte montre ceux du Colorado.', examples: 'Élections locales, services publics', source: 'https://www.usa.gov/state-governments/' },
      { name: 'Villes', role: 'À Denver, les services de la ville et du comté relèvent de la même administration. Cette organisation varie selon les villes.', examples: 'Aménagement, services urbains', source: 'https://denvergov.org/Government/Legislation-and-Transparency/How-City-Government-Works' },
    ],
    quiz: [
      { source: 'https://www.usa.gov/branches-of-government', question: 'Quelles sont les trois branches du pouvoir fédéral ?', options: ['Congrès, États, communes', 'Législatif, exécutif, judiciaire', 'Président, gouverneurs, maires'], correctIndex: 1, explanation: 'La Constitution répartit le pouvoir fédéral entre le Congrès, le président et les tribunaux fédéraux.' },
      { source: 'https://www.usa.gov/midterm-elections', question: 'Combien de temps dure le mandat d’un représentant à la Chambre ?', options: ['Deux ans', 'Quatre ans', 'Six ans'], correctIndex: 0, explanation: 'Les 435 sièges de la Chambre des représentants sont soumis à élection tous les deux ans.' },
      { source: 'https://www.archives.gov/electoral-college/about', question: 'Qui élit formellement le président ?', options: ['La Cour suprême', 'Le Sénat', 'Le collège électoral'], correctIndex: 2, explanation: 'Les électeurs votent État par État, puis les grands électeurs du collège électoral choisissent formellement le président.' },
      { source: 'https://www.usa.gov/how-laws-are-made', question: 'Comment le Congrès peut-il surmonter un veto présidentiel ordinaire ?', options: ['Par un référendum national', 'Par une majorité des deux tiers dans chaque chambre', 'Par une décision d’un gouverneur'], correctIndex: 1, explanation: 'Une majorité des deux tiers à la Chambre et au Sénat permet de passer outre un veto ordinaire.' },
      { source: 'https://www.whitehouse.gov/government/', question: 'Le pouvoir de chaque État est-il identique à celui d’une commune française ?', options: ['Oui, les deux ne gèrent que des services locaux', 'Oui, les deux peuvent voter des lois fédérales', 'Non, les États possèdent leurs propres gouvernements et lois'], correctIndex: 2, explanation: 'Les États fédérés possèdent leurs propres institutions et compétences législatives. Leurs pouvoirs diffèrent de ceux des collectivités françaises.' },
    ],
    sources: [
      { label: 'USAGov · Les trois branches du gouvernement', url: 'https://www.usa.gov/branches-of-government' },
      { label: 'USAGov · Comment se fait une loi', url: 'https://www.usa.gov/how-laws-are-made' },
      { label: 'USAGov · Élections du Congrès', url: 'https://www.usa.gov/midterm-elections' },
      { label: 'USAGov · Élection présidentielle', url: 'https://www.usa.gov/presidential-election-process' },
      { label: 'National Archives · Collège électoral', url: 'https://www.archives.gov/electoral-college/about' },
      { label: 'The White House · Our Government', url: 'https://www.whitehouse.gov/government/' },
      { label: 'Natural Earth · Contours cartographiques simplifiés', url: 'https://www.naturalearthdata.com/about/terms-of-use/' },
    ],
  },
};

export function isCountrySlug(value: string): value is CountrySlug {
  return value === 'france' || value === 'etats-unis';
}
