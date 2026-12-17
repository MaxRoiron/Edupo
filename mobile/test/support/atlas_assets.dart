import 'dart:io';

import 'package:flutter/services.dart';

// Only atlas JSON needs synchronous I/O under the widget tests' fake clock.
// Flutter supplies the generated manifest and images in its asset bundle.
class AtlasAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => rootBundle.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    if (key.startsWith('assets/data/atlas/')) {
      return File(key).readAsStringSync();
    }
    return super.loadString(key, cache: cache);
  }
}
