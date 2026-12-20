import 'package:flutter/widgets.dart';
import '../services/api_config.dart';

part 'portrait_snapshot.dart';

class PoliticalPortrait {
  const PoliticalPortrait({
    required this.asset,
    required this.author,
    required this.version,
    required this.license,
    required this.licenseUrl,
    required this.sourceUrl,
    this.remote = false,
  });
  final String asset, author, license, licenseUrl, sourceUrl, version;
  final bool remote;
  ImageProvider get image => remote ? NetworkImage(asset) : AssetImage(asset);

  static PoliticalPortrait? read(Map<String, dynamic> person) {
    final local = politicalPortraits[person['name']];
    final info = person['portrait'];
    if (info == null) return local;
    final file = info['file'] as String;
    final version = info['version'] as String;
    if (!RegExp(r'^[a-zA-Z0-9_-]+\.(png|jpg|jpeg|webp)$').hasMatch(file) ||
        !RegExp(r'^[a-f0-9]{16}$').hasMatch(version)) {
      return local;
    }
    final remote = local?.version != version;
    return PoliticalPortrait(
      remote: remote,
      version: version,
      asset: remote
          ? '${ApiConfig.baseUrl}/catalog/portraits/$file?version=$version'
          : local!.asset,
      author: info['author'],
      license: info['license'],
      licenseUrl: info['licenseUrl'],
      sourceUrl: info['sourceUrl'],
    );
  }
}
