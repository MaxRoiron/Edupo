import '../../theme/political_identity.dart';
import '../models/party.dart';

Party _p(String id, String name, String shortName) => Party(
  id: id,
  name: name,
  shortName: shortName,
  color: politicalIdentity(id).color,
);

/// Same formations as the app's catalogue (alphabetical order).
final partiesMock = <Party>[
  _p('apres', 'L’Après', 'L’Après'),
  _p('debout', 'Debout !', 'Debout !'),
  _p('dlf', 'Debout la France', 'DLF'),
  _p('ecologistes', 'Les Écologistes', 'Les Écologistes'),
  _p('horizons', 'Horizons', 'HOR'),
  _p('lfi', 'La France insoumise', 'LFI'),
  _p('lr', 'Les Républicains', 'LR'),
  _p('les-patriotes', 'Les Patriotes', 'LP'),
  _p('lutte-ouvriere', 'Lutte ouvrière', 'LO'),
  _p('modem', 'Mouvement démocrate', 'MoDem'),
  _p('npa-anticapitaliste', 'NPA — L’Anticapitaliste', 'NPA-A'),
  _p('npa-revolutionnaires', 'NPA — Révolutionnaires', 'NPA-R'),
  _p('nous-france', 'Nous France', 'NF'),
  _p('nouvelle-energie', 'Nouvelle Énergie', 'NE'),
  _p('pcf', 'Parti communiste français', 'PCF'),
  _p('ps', 'Parti socialiste', 'PS'),
  _p('place-publique', 'Place publique', 'PP'),
  _p('rn', 'Rassemblement national', 'RN'),
  _p('renaissance', 'Renaissance', 'RE'),
  _p('reconquete', 'Reconquête', 'R!'),
  _p('resistons', 'Résistons !', 'RES'),
  _p('revolution-permanente', 'Révolution permanente', 'RP'),
  _p('udi', 'Union des démocrates et indépendants', 'UDI'),
  _p('udr', 'Union des droites pour la République', 'UDR'),
  _p('upr', 'Union populaire républicaine', 'UPR'),
];
