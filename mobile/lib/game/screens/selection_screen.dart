import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../game_theme.dart';
import '../widgets/desk_background.dart';
import '../widgets/desk_decor_config.dart';
import '../widgets/game_app_bar.dart';
import '../widgets/selection_list.dart';
import '../widgets/game_button.dart';

/// Common multi-selection page (themes, parties…). Variants only provide the
/// title, the way to load entries and what to do with the chosen ids.
class SelectionScreen extends StatefulWidget {
  const SelectionScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.loadEntries,
    required this.onStart,
    this.initialIds = const {},
  });
  final String title, subtitle;
  final Future<List<SelectionEntry>> Function() loadEntries;

  /// Called with the chosen ids when the player validates.
  final ValueChanged<List<String>> onStart;
  final Set<String> initialIds;

  @override
  State<SelectionScreen> createState() => _SelectionScreenState();
}

class _SelectionScreenState extends State<SelectionScreen> {
  late Future<List<SelectionEntry>> _entries = widget.loadEntries();
  late final Set<String> _selected = {...widget.initialIds};

  void _toggle(String id) => setState(() {
    if (!_selected.remove(id)) _selected.add(id);
  });

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: GameTheme.table,
      body: DeskBackground(
        items: DeskLayouts.selection,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: GameTheme.maxContentWidth,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GameAppBar(
                      title: widget.title,
                      subtitle: widget.subtitle,
                      onBack: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(height: 18),
                    Expanded(
                      child: FutureBuilder<List<SelectionEntry>>(
                        future: _entries,
                        builder: (context, snap) {
                          if (snap.hasError) {
                            return _Message(
                              text: 'Impossible de charger la liste.',
                              action: 'Réessayer',
                              onAction: () => setState(
                                () => _entries = widget.loadEntries(),
                              ),
                            );
                          }
                          if (!snap.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(
                                color: GameTheme.onTable,
                              ),
                            );
                          }
                          return SelectionList(
                            entries: snap.data!,
                            selectedIds: _selected,
                            onToggle: _toggle,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        selectionCountLabel(_selected.length),
                        textAlign: TextAlign.center,
                        style: GameTheme.body(
                          14,
                          color: _selected.isEmpty
                              ? GameTheme.onTableMuted
                              : GameTheme.onTable,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    GameButton(
                      label: 'Valider',
                      onPressed: _selected.isEmpty
                          ? null
                          : () => widget.onStart(_selected.toList()),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Message extends StatelessWidget {
  const _Message({
    required this.text,
    required this.action,
    required this.onAction,
  });
  final String text, action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, style: GameTheme.body(15, color: GameTheme.onTable)),
        const SizedBox(height: 14),
        SizedBox(
          width: 200,
          child: GameButton(
            label: action,
            icon: Icons.refresh_rounded,
            onPressed: onAction,
          ),
        ),
      ],
    ),
  );
}
