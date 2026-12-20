import 'dart:async';

import '../models/structure_content.dart';
import '../services/api_service.dart';
import '../services/public_cache.dart';

typedef _Row = Map<String, dynamic>;

class StructureCatalog {
  const StructureCatalog(this.revision, this.checkedAt, this.countries);
  final int revision;
  final String checkedAt;
  final List<StructureCountry> countries;

  static const bundled = StructureCatalog(
    bundledRevision,
    bundledCheckedAt,
    structureCountries,
  );

  static StructureCatalog parse(Map<String, dynamic> data) {
    final revision = data['revision'] as int;
    final countries = _list(data, 'countries', _country);
    if (data['schemaVersion'] != 1 ||
        revision < 1 ||
        countries.map((c) => c.code).join(',') != 'fr,us') {
      throw const FormatException('Catalogue incompatible');
    }
    return StructureCatalog(revision, _date(data, 'checkedAt'), countries);
  }

  static String _text(_Row row, String key) {
    final value = (row[key] as String).trim();
    if (value.isEmpty) throw FormatException(key);
    return value;
  }

  static String _date(_Row row, String key) {
    final date = _text(row, key);
    if (DateTime.parse(date).toIso8601String().split('T').first != date) {
      throw FormatException(key);
    }
    return date;
  }

  static String _url(_Row row, String key) {
    final url = Uri.parse(_text(row, key));
    if (url.scheme != 'https' || url.host.isEmpty || url.userInfo.isNotEmpty) {
      throw FormatException(key);
    }
    return url.toString();
  }

  static List<T> _list<T>(_Row row, String key, T Function(_Row) parse) {
    final items = (row[key] as List).cast<_Row>();
    if (items.isEmpty) throw FormatException(key);
    return items.map(parse).toList(growable: false);
  }

  static StructureLevel _level(_Row l) => StructureLevel(
    _text(l, 'title'),
    _text(l, 'subtitle'),
    _text(l, 'example'),
  );

  static StructureCountry _country(_Row row) {
    final code = _text(row, 'code');
    final levels = _list(row, 'levels', _level);
    final sources = _list(
      row,
      'sources',
      (s) => StructureSource(_text(s, 'label'), _url(s, 'url')),
    );
    final quizzes = _list(row, 'quizzes', (q) {
      final correct = q['correct'] as int;
      final answers = List<String>.from(q['answers']);
      final url = _url(q, 'sourceUrl');
      if (answers.length < 2 ||
          answers.any((a) => a.trim().isEmpty) ||
          correct < 0 ||
          correct >= answers.length ||
          !sources.any((s) => s.url == url)) {
        throw const FormatException('Quiz incomplet');
      }
      return StructureQuiz(
        _text(q, 'question'),
        answers,
        correct,
        _text(q, 'explanation'),
        _text(q, 'sourceLabel'),
        url,
      );
    });
    final territories = _list(
      row,
      'territories',
      (t) => <String, String>{
        for (final k in [
          'id',
          'name',
          'capital',
          'leader',
          'role',
          'assembly',
          'structure',
          'fact',
        ])
          k: _text(t, k),
        'source': _url(t, 'source'),
        'verified': _date(t, 'verified'),
        if (t['leaderVerified'] != null)
          'leaderVerified': _date(t, 'leaderVerified'),
      },
    );
    // These identifiers must match the geometry bundled with this version.
    final ids =
        (code == 'fr'
                ? '01 02 03 04 06 11 24 27 28 32 44 52 53 75 76 84 93 94'
                : 'AL AK AZ AR CA CO CT DE FL GA HI ID IL IN IA KS KY LA ME MD MA MI MN MS MO MT NE NV NH NJ NM NY NC ND OH OK OR PA RI SC SD TN TX UT VT VA WA WV WI WY')
            .split(' ');
    if (levels.length != 4 ||
        territories.length != ids.length ||
        !territories.map((t) => t['id']).toSet().containsAll(ids)) {
      throw const FormatException('Carte incompatible');
    }
    return StructureCountry(
      code: code,
      name: _text(row, 'name'),
      flag: _text(row, 'flag'),
      system: _text(row, 'system'),
      subtitle: _text(row, 'subtitle'),
      headline: _text(row, 'headline'),
      keyIdea: _text(row, 'keyIdea'),
      electionIntro: _text(row, 'electionIntro'),
      elections: _list(row, 'elections', _level),
      institutions: _list(
        row,
        'institutions',
        (i) => StructureInstitution(
          name: _text(i, 'name'),
          role: _text(i, 'role'),
          detail: _text(i, 'detail'),
          power: _text(i, 'power'),
          example: _text(i, 'example'),
        ),
      ),
      lawSteps: _list(
        row,
        'lawSteps',
        (s) => StructureStep(
          _text(s, 'title'),
          _text(s, 'summary'),
          _text(s, 'detail'),
        ),
      ),
      terms: _list(
        row,
        'terms',
        (t) => StructureTerm(_text(t, 'word'), _text(t, 'definition')),
      ),
      levels: levels,
      sources: sources,
      quizzes: quizzes,
      territories: territories,
    );
  }
}

class StructureRepository {
  const StructureRepository({this.readCache, this.writeCache});

  final Future<dynamic> Function()? readCache;
  final Future<void> Function(Object)? writeCache;

  static StructureCatalog? _decode(dynamic row) {
    if (row is! _Row) return null;
    try {
      return StructureCatalog.parse(row);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  // One writer per screen. Never let a stale API response overwrite the cache.
  Stream<StructureCatalog> editions(int current) async* {
    final read = readCache ?? PublicCache.institutions.read;
    final cached = _decode(
      await read().timeout(const Duration(seconds: 1), onTimeout: () => null),
    );
    if (cached != null && cached.revision > current) {
      current = cached.revision;
      yield cached;
    }
    final response = await ApiService.getInstitutionCatalog();
    final next = _decode(response.data);
    if (response.success && next != null && next.revision > current) {
      final write = writeCache ?? PublicCache.institutions.write;
      await write(
        response.data!,
      ).timeout(const Duration(seconds: 1), onTimeout: () {});
      yield next;
    }
  }
}
