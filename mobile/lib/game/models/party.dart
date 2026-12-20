import 'package:flutter/material.dart';

/// A party playable in the "partis politiques" mode.
/// [id] matches the id used by the rest of the app (e.g. `lfi`, `rn`).
class Party {
  const Party({
    required this.id,
    required this.name,
    required this.shortName,
    this.color,
    this.orientation,
  });
  final String id, name, shortName;
  final Color? color;
  final String? orientation;

  /// `color` travels as a `#RRGGBB` string.
  factory Party.fromJson(Map<String, dynamic> json) {
    final hex = json['color'] as String?;
    return Party(
      id: json['id'] as String,
      name: json['name'] as String,
      shortName: json['shortName'] as String,
      color: hex == null
          ? null
          : Color(0xFF000000 | int.parse(hex.replaceFirst('#', ''), radix: 16)),
    );
  }
}
