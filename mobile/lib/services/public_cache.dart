import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'api_config.dart';

/// Only public, unfiltered content. Never save queries, opinions or credentials.
enum PublicCache {
  pending,
  voted,
  institutions,
  games,
  ordinances,
  parties;

  Future<File> get _file async {
    final dir = await getApplicationCacheDirectory();
    return File('${dir.path}/edupo-v1-$name.json');
  }

  Future<dynamic> read() async {
    try {
      final file = await _file;
      if (await file.length() > 4000000) return null;
      final entry = jsonDecode(await file.readAsString());
      if (entry['origin'] == ApiConfig.baseUrl) return entry['data'];
    } catch (_) {
      // A missing, invalid or unavailable cache is a normal cache miss.
    }
    return null;
  }

  Future<void> write(Object data) async {
    try {
      final encoded = jsonEncode({'origin': ApiConfig.baseUrl, 'data': data});
      if (utf8.encode(encoded).length > 4000000) return;
      final file = await _file;
      final tmp = File(
        '${file.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
      );
      await tmp.writeAsString(encoded);
      await tmp.rename(file.path);
    } catch (_) {
      // Disk space or platform storage can be unavailable.
    }
  }
}
