import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import '../../../theme/civic_theme.dart';
import '../../game_theme.dart';
import '../../models/game.dart';
import '../../models/reliability.dart';
import '../../widgets/desk_background.dart';
import '../../widgets/desk_decor_config.dart';
import '../../widgets/game_button.dart';
import '../../widgets/play_header.dart';
import '../../widgets/question_card.dart';
import '../../widgets/sticky_note.dart';
import '../game_registry.dart';

/// Pure rules of the timeline (no widget), unit-tested.
abstract final class TimelineOrder {
  /// Shuffled copy of [items] (given in the right order), never already in
  /// the right order.
  static List<TimelineItem> shuffled(
    List<TimelineItem> items, {
    Random? random,
  }) {
    final r = random ?? Random();
    final list = [...items];
    for (var i = 0; i < 20; i++) {
      list.shuffle(r);
      if (!isRight(list, items)) return list;
    }
    // Statistically unreachable for 2+ items: rotate by one.
    return [...items.skip(1), items.first];
  }

  static bool isRight(List<TimelineItem> order, List<TimelineItem> right) =>
      score(order, right) == right.length;

  /// Number of items at their right position.
  static int score(List<TimelineItem> order, List<TimelineItem> right) {
    var n = 0;
    for (var i = 0; i < order.length; i++) {
      if (order[i].id == right[i].id) n++;
    }
    return n;
  }

  /// French ordinal of a 1-based position: 1re, 2e, 3e…
  static String ordinal(int n) => n == 1 ? '1re' : '${n}e';
}

/// Game type `timeline`: put the events (or steps) back in order.
///
/// Drag with the handle (or the semantic actions Monter / Descendre), then
/// Valider reveals each card from top to bottom: date or step number, green
/// when well placed, red with its right position otherwise. One star per
/// well-placed card.
class TimelineGame extends StatefulWidget {
  const TimelineGame({
    super.key,
    required this.payload,
    required this.reliability,
    required this.info,
    this.random,
  });
  final TimelinePayload payload;
  final Reliability reliability;
  final GamePlayInfo info;

  /// Shuffle seed, for tests.
  final Random? random;

  @override
  State<TimelineGame> createState() => _TimelineGameState();
}

class _TimelineGameState extends State<TimelineGame>
    with TickerProviderStateMixin {
  static const _stagger = 80; // ms between two cards
  static const _cardMs = 320; // reveal of one card

  late List<TimelineItem> _order = TimelineOrder.shuffled(
    widget.payload.items,
    random: widget.random,
  );
  late final Map<String, int> _right = {
    for (var i = 0; i < widget.payload.items.length; i++)
      widget.payload.items[i].id: i,
  };

  /// id → right or wrong, frozen when the player validates.
  Map<String, bool>? _result;
  int _score = 0;
  bool _showedRightOrder = false;

  /// Vertical offset each card starts from when moving to the right order.
  Map<String, double> _moveFrom = const {};
  final _rowKeys = <String, GlobalKey>{};
  final _scroll = ScrollController();

  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _stagger * _n + _cardMs),
  )..addStatusListener(_onAnimationEnd);
  late final AnimationController _move = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..addStatusListener(_onAnimationEnd);

  int get _n => widget.payload.items.length;
  bool get _validated => _result != null;
  bool get _allRight => _score == _n;
  bool get _revealDone => _validated && _reveal.isCompleted;
  bool get _explanationVisible =>
      _revealDone && (_allRight || (_showedRightOrder && _move.isCompleted));

  @override
  void dispose() {
    _reveal.dispose();
    _move.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onAnimationEnd(AnimationStatus s) {
    if (s != AnimationStatus.completed || !mounted) return;
    setState(() {});
    if (_explanationVisible && widget.payload.explanation != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients) return;
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: Civic.duration(context, true),
          curve: Curves.easeOutCubic,
        );
      });
    }
  }

  /// [to] is the final index of the moved card.
  void _reorder(int from, int to) {
    if (_validated || from == to) return;
    setState(() => _order.insert(to, _order.removeAt(from)));
  }

  void _validate() {
    if (_validated) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _result = {
        for (var i = 0; i < _n; i++) _order[i].id: _right[_order[i].id] == i,
      };
      _score = TimelineOrder.score(_order, widget.payload.items);
    });
    if (MediaQuery.disableAnimationsOf(context)) {
      _reveal.value = 1;
      _onAnimationEnd(AnimationStatus.completed);
    } else {
      _reveal.forward();
    }
  }

  /// Moves every card to its right place, animating the displacement: the
  /// list is reordered at once and each card slides from its old position.
  void _showRightOrder() {
    final right = widget.payload.items;
    double heightOf(TimelineItem i) =>
        _rowKeys[i.id]?.currentContext?.size?.height ?? 0;
    final oldTop = <String, double>{}, newTop = <String, double>{};
    var y = 0.0;
    for (final i in _order) {
      oldTop[i.id] = y;
      y += heightOf(i);
    }
    y = 0;
    for (final i in right) {
      newTop[i.id] = y;
      y += heightOf(i);
    }
    setState(() {
      _moveFrom = {for (final i in right) i.id: oldTop[i.id]! - newTop[i.id]!};
      _order = [...right];
      _showedRightOrder = true;
    });
    if (MediaQuery.disableAnimationsOf(context)) {
      _move.value = 1;
      _onAnimationEnd(AnimationStatus.completed);
    } else {
      _move.forward(from: 0);
    }
  }

  /// 0 → 1 reveal progress of the card displayed at [index].
  double _cardT(int index) {
    if (!_validated) return 0;
    final ms = _reveal.value * _reveal.duration!.inMilliseconds;
    return ((ms - (index + .5) * _stagger) / _cardMs).clamp(0.0, 1.0);
  }

  /// Rail filling, top to bottom, ahead of the cards.
  double get _railFill {
    if (!_validated) return 0;
    final ms = _reveal.value * _reveal.duration!.inMilliseconds;
    return (ms / (_stagger * _n)).clamp(0.0, 1.0);
  }

  /// Stars shown in the header: they add up as green cards are revealed.
  int get _shownScore {
    final r = _result;
    if (r == null) return widget.info.score;
    var n = 0;
    for (var i = 0; i < _order.length; i++) {
      if ((r[_order[i].id] ?? false) && _cardT(i) >= .5) n++;
    }
    return widget.info.score + (_showedRightOrder ? _score : n);
  }

  String _marker(TimelineItem item) =>
      item.dateLabel ?? 'Étape ${_right[item.id]! + 1}';

  @override
  Widget build(BuildContext context) => DeskBackground(
    items: DeskLayouts.play,
    child: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: GameTheme.maxContentWidth,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: AnimatedBuilder(
              animation: Listenable.merge([_reveal, _move]),
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PlayHeader(
                    current: widget.info.current,
                    total: widget.info.total,
                    score: _shownScore,
                    onClose: widget.info.onClose,
                  ),
                  Expanded(child: _board(context)),
                  _validated
                      ? GameButton(
                          label: 'Continuer',
                          onPressed: () => widget.info.onCompleted(_score),
                        )
                      : GameButton(label: 'Valider', onPressed: _validate),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _board(BuildContext context) {
    final p = widget.payload;
    final fill = _railFill;
    return CustomScrollView(
      controller: _scroll,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.only(top: 22),
          sliver: SliverToBoxAdapter(
            child: QuestionCard(
              prompt: p.title,
              detail: p.instruction.isEmpty ? null : p.instruction,
              reliability: widget.reliability,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
        SliverToBoxAdapter(
          child: _RailEnd(label: 'Plus ancien', top: true, filled: fill > 0),
        ),
        DecoratedSliver(
          decoration: _RailDecoration(fill: fill),
          sliver: SliverReorderableList(
            itemCount: _order.length,
            // Flutter 3.41 reports the insertion slot before removing the card.
            onReorder: (from, slot) =>
                _reorder(from, slot > from ? slot - 1 : slot),
            onReorderStart: (_) => HapticFeedback.selectionClick(),
            proxyDecorator: (child, index, animation) =>
                _proxy(_order[index], animation),
            itemBuilder: _row,
          ),
        ),
        SliverToBoxAdapter(
          child: _RailEnd(label: 'Plus récent', top: false, filled: fill >= 1),
        ),
        SliverToBoxAdapter(child: _footer()),
        const SliverToBoxAdapter(child: SizedBox(height: 22)),
      ],
    );
  }

  Widget _row(BuildContext context, int index) {
    final item = _order[index];
    final t = _cardT(index);
    final ok = _result?[item.id];
    final move = _moveFrom[item.id] ?? 0;
    final dy =
        move * (1 - Curves.easeInOutCubic.transform(_move.value.clamp(0, 1)));
    final n = _order.length;
    final semantics = ok == null
        ? 'Position ${index + 1} sur $n : ${item.label}'
        : '${item.label}. ${_marker(item)}. '
              '${ok ? 'Bien placé' : 'Mal placé, bonne position : '
                        '${TimelineOrder.ordinal(_right[item.id]! + 1)}'}';
    return Semantics(
      key: ValueKey(item.id),
      container: true,
      label: semantics,
      customSemanticsActions: _validated
          ? null
          : {
              if (index > 0)
                const CustomSemanticsAction(label: 'Monter'): () =>
                    _reorder(index, index - 1),
              if (index < n - 1)
                const CustomSemanticsAction(label: 'Descendre'): () =>
                    _reorder(index, index + 1),
            },
      child: ExcludeSemantics(
        child: Transform.translate(
          offset: Offset(0, dy),
          child: Padding(
            key: _rowKeys.putIfAbsent(item.id, GlobalKey.new),
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: _railWidth,
                  child: Center(
                    child: _Dot(ok: ok, t: t),
                  ),
                ),
                Expanded(
                  child: _EventCard(
                    item: item,
                    ok: ok,
                    t: t,
                    marker: _marker(item),
                    rightPosition: ok == false && !_showedRightOrder
                        ? TimelineOrder.ordinal(_right[item.id]! + 1)
                        : null,
                    handle: _validated
                        ? null
                        : ReorderableDragStartListener(
                            index: index,
                            child: const _Handle(),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The card being dragged: lifted, slightly tilted, stronger shadow. Built
  /// from the item (not from the row) so the dot stays on the rail.
  Widget _proxy(TimelineItem item, Animation<double> animation) =>
      AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final t = Curves.easeOut.transform(animation.value);
          return Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  const SizedBox(width: _railWidth),
                  Expanded(
                    child: Transform.rotate(
                      angle: -.018 * t,
                      child: Transform.scale(
                        scale: 1 + .03 * t,
                        child: _EventCard(
                          item: item,
                          ok: null,
                          t: 0,
                          marker: '',
                          lift: t,
                          handle: const _Handle(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

  Widget _footer() {
    final explanation = widget.payload.explanation;
    final Widget child;
    if (_explanationVisible && explanation != null) {
      child = Padding(
        padding: const EdgeInsets.only(top: 14),
        child: StickyNote(text: explanation),
      );
    } else if (_revealDone && !_allRight && !_showedRightOrder) {
      child = Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Center(
          child: GameButton(
            label: 'Voir le bon ordre',
            icon: Icons.swap_vert_rounded,
            expand: false,
            onPressed: _showRightOrder,
          ),
        ),
      );
    } else {
      child = const SizedBox(width: double.infinity);
    }
    return AnimatedSize(
      duration: Civic.duration(context, true),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: child,
    );
  }
}

/// Width of the rail column, left of the cards.
const _railWidth = 30.0;
final _railColor = GameTheme.onTable.withValues(alpha: .25);

Color _statusColor(bool ok) => ok ? GameTheme.success : GameTheme.error;

/// Thin vertical line behind the list, filling from the top on reveal.
class _RailDecoration extends Decoration {
  const _RailDecoration({required this.fill});
  final double fill;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _RailPainter(fill);
}

class _RailPainter extends BoxPainter {
  _RailPainter(this.fill);
  final double fill;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null) return;
    final x = offset.dx + _railWidth / 2;
    final paint = Paint()
      ..strokeWidth = 2
      ..color = _railColor;
    canvas.drawLine(
      Offset(x, offset.dy),
      Offset(x, offset.dy + size.height),
      paint,
    );
    if (fill > 0) {
      canvas.drawLine(
        Offset(x, offset.dy),
        Offset(x, offset.dy + size.height * fill),
        paint
          ..strokeWidth = 3
          ..color = GameTheme.onTable.withValues(alpha: .9),
      );
    }
  }
}

/// "Plus ancien" / "Plus récent": end of the rail with a small cap.
class _RailEnd extends StatelessWidget {
  const _RailEnd({
    required this.label,
    required this.top,
    required this.filled,
  });
  final String label;
  final bool top, filled;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 30,
    child: Row(
      children: [
        SizedBox(
          width: _railWidth,
          height: double.infinity,
          child: CustomPaint(
            painter: _CapPainter(top: top, filled: filled),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label.toUpperCase(),
          style: GameTheme.body(
            11,
            color: GameTheme.onTableMuted,
            weight: FontWeight.w800,
            height: 1.1,
          ).copyWith(letterSpacing: 1.2),
        ),
      ],
    ),
  );
}

class _CapPainter extends CustomPainter {
  const _CapPainter({required this.top, required this.filled});
  final bool top, filled;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final solid = GameTheme.onTable.withValues(alpha: .9);
    canvas.drawLine(
      c,
      Offset(c.dx, top ? size.height : 0),
      Paint()
        ..strokeWidth = filled ? 3 : 2
        ..color = filled ? solid : _railColor,
    );
    canvas.drawCircle(c, 5, Paint()..color = GameTheme.table);
    canvas.drawCircle(
      c,
      5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = filled ? solid : GameTheme.onTable.withValues(alpha: .45),
    );
  }

  @override
  bool shouldRepaint(_CapPainter old) => old.top != top || old.filled != filled;
}

/// Point of the rail in front of a card: hollow at rest, green or red once
/// revealed.
class _Dot extends StatelessWidget {
  const _Dot({required this.ok, required this.t});
  final bool? ok;
  final double t;

  @override
  Widget build(BuildContext context) {
    final rest = GameTheme.onTable.withValues(alpha: .45);
    final ok = this.ok;
    final color = ok == null ? rest : Color.lerp(rest, _statusColor(ok), t)!;
    final size = 12 + 4 * t;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.lerp(GameTheme.table, color, t),
        border: Border.all(color: color, width: 2),
        boxShadow: t > 0 && ok != null
            ? [
                BoxShadow(
                  color: _statusColor(ok).withValues(alpha: .45 * t),
                  blurRadius: 10,
                ),
              ]
            : null,
      ),
    );
  }
}

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.grab,
    child: SizedBox(
      width: 44,
      height: 44,
      child: Icon(
        Icons.drag_indicator_rounded,
        color: GameTheme.onSurfaceMuted.withValues(alpha: .7),
      ),
    ),
  );
}

/// White card with the coloured slice underneath, like the other game
/// buttons, but static (it is dragged, not tapped).
class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.item,
    required this.ok,
    required this.t,
    required this.marker,
    this.rightPosition,
    this.handle,
    this.lift = 0,
  });
  final TimelineItem item;

  /// Null before validation.
  final bool? ok;

  /// Reveal progress (0 → 1).
  final double t;

  /// Date or "Étape n", shown once revealed.
  final String marker;

  /// "3e" when misplaced, before the right order is shown.
  final String? rightPosition;
  final Widget? handle;

  /// 0 → 1 while dragged.
  final double lift;

  static final _edge = Color.lerp(GameTheme.surface, Civic.blue, .35)!;

  @override
  Widget build(BuildContext context) {
    final status = ok == null ? null : _statusColor(ok!);
    final face = status == null
        ? GameTheme.surface
        : Color.lerp(GameTheme.surface, status, .12 * t)!;
    final edge = status == null
        ? _edge
        : Color.lerp(_edge, Color.lerp(status, Colors.black, .25), t)!;
    final border = status == null
        ? Colors.transparent
        : status.withValues(alpha: t);
    final radius = BorderRadius.circular(GameTheme.radius - 4);
    final revealed = status != null && t > 0;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: edge,
        borderRadius: radius,
        boxShadow: [
          ...GameTheme.restShadow(),
          if (lift > 0)
            BoxShadow(
              color: Colors.black.withValues(alpha: .35 * lift),
              blurRadius: 26 * lift,
              offset: Offset(0, 14 * lift),
            ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: face,
            borderRadius: radius,
            border: Border.all(color: border, width: 2.5),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 12, handle == null ? 12 : 2, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (revealed)
                        ClipRect(
                          child: Align(
                            alignment: Alignment.topLeft,
                            heightFactor: Curves.easeOut.transform(t),
                            child: Opacity(
                              opacity: t,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    _Pill(text: marker, color: status),
                                    if (rightPosition != null)
                                      _Pill(
                                        text: '→ $rightPosition',
                                        color: status,
                                        outlined: true,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      Text(
                        item.label,
                        style: GameTheme.body(
                          15.5,
                          weight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                if (handle != null)
                  handle!
                else if (revealed)
                  Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: Opacity(
                      opacity: t,
                      child: Icon(
                        ok! ? Icons.check_circle_rounded : Icons.cancel_rounded,
                        color: status,
                        size: 24,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color, this.outlined = false});
  final String text;
  final Color color;
  final bool outlined;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: outlined ? GameTheme.surface : color,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color, width: 1.5),
    ),
    child: Text(
      text,
      style: GameTheme.body(
        12.5,
        color: outlined ? color : GameTheme.surface,
        weight: FontWeight.w800,
        height: 1.2,
      ),
    ),
  );
}
