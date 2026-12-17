import 'package:flutter/material.dart';
import '../game_theme.dart';
import 'game_button.dart';

/// One row of a multi-selection list, independent of the data behind it.
class SelectionEntry {
  const SelectionEntry({
    required this.id,
    required this.title,
    this.mark,
    this.subtitle,
    this.subtitleWidget,
  });
  final String id, title;
  final String? subtitle;

  /// Replaces [subtitle] when a richer line is needed (e.g. party position).
  final Widget? subtitleWidget;

  /// Raw mark of the entry (icon, logo), shown as a faint watermark.
  final Widget? mark;
}

/// "n sélectionnés" label shared by headers and footers.
String selectionCountLabel(int n) => switch (n) {
  0 => 'Aucun sélectionné',
  1 => '1 sélectionné',
  _ => '$n sélectionnés',
};

/// Scrolling, multi-select list inside a large opaque panel.
class SelectionList extends StatelessWidget {
  const SelectionList({
    super.key,
    required this.entries,
    required this.selectedIds,
    required this.onToggle,
  });
  final List<SelectionEntry> entries;
  final Set<String> selectedIds;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        // Opaque panel: the table lightened, never see-through.
        color: Color.lerp(GameTheme.table, GameTheme.onTable, .07),
        borderRadius: BorderRadius.circular(GameTheme.radius + 6),
        border: Border.all(color: GameTheme.onTable.withValues(alpha: .12)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(GameTheme.radius + 6),
        child: ListView.separated(
          padding: const EdgeInsets.all(14),
          itemCount: entries.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final e = entries[i];
            final selected = selectedIds.contains(e.id);
            // Dark at rest; selected = white and pushed in (see GameButton).
            return GameButton.card(
              selected: selected,
              inverted: true,
              radius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              semanticLabel: e.title,
              watermark: e.mark,
              onPressed: () => onToggle(e.id),
              child: Builder(
                builder: (context) {
                  final colors = GameCardColors.of(context);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.title,
                        style: GameTheme.title(16, color: colors.text),
                      ),
                      if (e.subtitleWidget != null) ...[
                        const SizedBox(height: 4),
                        e.subtitleWidget!,
                      ] else if (e.subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          e.subtitle!,
                          style: GameTheme.body(
                            13,
                            color: colors.muted,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
