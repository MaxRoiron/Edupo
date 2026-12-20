import 'package:flutter/material.dart';
import '../models/political_party.dart';
part 'identity_snapshot.dart';

extension PartyStyle on PoliticalParty {
  PoliticalIdentity get identity {
    final fallback = politicalIdentity(id);
    final color = int.tryParse(
      referenceColor?.replaceFirst('#', '') ?? '',
      radix: 16,
    );
    return PoliticalIdentity(
      orientation ?? fallback.position,
      color == null ? fallback.color : Color(0xff000000 | color),
    );
  }
}

/// Editorial orientation for navigation, not an official electoral designation.
/// Keep this map explicit: a new party should receive a reviewed label and colour.
class PoliticalIdentity {
  const PoliticalIdentity(this.position, this.color);

  final String position;
  final Color color;

  Color get surface => Color.lerp(
    color,
    Colors.white,
    color.computeLuminance() < .05 ? .88 : .86,
  )!;
  Color get border => Color.lerp(color, Colors.white, .54)!;
  Color get flagSurface => Color.lerp(color, Colors.white, .75)!;
  // Keep bright party colors on the stripe and darken only text and glyphs.
  Color get ink => Color.lerp(
    color,
    Colors.black,
    color.computeLuminance() > .29 ? .56 : .30,
  )!;

  Color get onColor =>
      color.computeLuminance() > .18 ? const Color(0xFF111827) : Colors.white;
}

PoliticalIdentity politicalIdentity(String partyId) =>
    politicalIdentities[partyId] ??
    const PoliticalIdentity('À préciser', Color(0xFF606779));

class PoliticalPositionFlag extends StatelessWidget {
  const PoliticalPositionFlag(this.identity, {super.key});

  final PoliticalIdentity identity;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: identity.flagSurface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.flag_rounded, size: 14, color: identity.ink),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              identity.position,
              softWrap: true,
              style: const TextStyle(
                color: Color(0xFF151B2B),
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
