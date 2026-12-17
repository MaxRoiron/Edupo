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
import '../../widgets/reliability_badge.dart';
import '../../widgets/sticky_note.dart';
import '../game_registry.dart';
import 'groups_rules.dart';

/// Game type `groups`: sort the concepts of the pile into unnamed groups.
///
/// Each zone shows the name of its group and how many concepts it takes.
/// Everything fits on one screen (no scroll, so dragging never fights
/// scrolling). Tap a zone to send the pile's card there, or drag it; placed
/// concepts move by drag or by tap-then-tap. A zone can be over-filled while
/// sorting; Valider only works once every group has its exact count.
class GroupsGame extends StatefulWidget {
  const GroupsGame({
    super.key,
    required this.payload,
    required this.reliability,
    required this.info,
    this.random,
  });
  final GroupsPayload payload;
  final Reliability reliability;
  final GamePlayInfo info;

  /// Shuffle seed, for tests.
  final Random? random;

  @override
  State<GroupsGame> createState() => _GroupsGameState();
}

/// What is being dragged: a concept and the zone it comes from (null = pile).
class _DragData {
  const _DragData(this.item, this.fromZone);
  final GroupItem item;
  final int? fromZone;
}

/// A concept moving across the screen (stack coordinates).
class _Flight {
  const _Flight({
    required this.item,
    required this.from,
    required this.to,
    required this.onLand,
    this.card = false,
    this.endScale = 1,
    this.fade = false,
    this.ok,
  });
  final GroupItem item;
  final Rect from, to;
  final VoidCallback onLand;

  /// Drawn as the pile card (else as a pill).
  final bool card, fade;
  final double endScale;
  final bool? ok;
}

class _GroupsGameState extends State<GroupsGame> with TickerProviderStateMixin {
  static const _zoneStagger = 350; // ms between two zone reveals
  static const _zoneMs = 450;

  GroupsPayload get _p => widget.payload;
  int get _k => _p.groups.length;

  late final List<GroupItem> _pool = [..._p.items]..shuffle(widget.random);
  late final List<List<GroupItem>> _zones = List.generate(_k, (_) => []);
  late final List<int> _capacity = [for (final g in _p.groups) g.items.length];
  late final Map<String, int> _truth = {
    for (var g = 0; g < _k; g++)
      for (final i in _p.groups[g].items) i.id: g,
  };

  GroupItem? _selected;
  bool _draggingPlaced = false;

  /// Items not drawn in place (flying, or about to fly).
  final _hidden = <String>{};
  List<_Flight> _flights = const [];
  VoidCallback? _afterFlights;

  /// Right concepts per zone, set when the player validates.
  List<int>? _zoneScore;
  bool _solutionShown = false, _solutionLanded = false;

  final _stackKey = GlobalKey();
  final _pileKey = GlobalKey();
  late final _zoneKeys = List.generate(_k, (_) => GlobalKey());
  final _pillKeys = <String, GlobalKey>{};

  late final AnimationController _flight = AnimationController(vsync: this)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _land();
    });
  late final AnimationController _reveal =
      AnimationController(
        vsync: this,
        duration: Duration(milliseconds: _zoneStagger * (_k - 1) + _zoneMs),
      )..addStatusListener((s) {
        if (s == AnimationStatus.completed && mounted) setState(() {});
      });

  bool get _noMotion => MediaQuery.disableAnimationsOf(context);
  bool get _validated => _zoneScore != null;
  bool get _perfect => _score == _p.maxScore;
  bool get _revealDone => _validated && _reveal.isCompleted;
  bool get _busy => _flights.isNotEmpty || (_validated && !_revealDone);
  bool get _explanationVisible => _revealDone && (_perfect || _solutionLanded);
  int get _score => _zoneScore?.fold<int>(0, (a, b) => a + b) ?? 0;
  bool get _countsMatch =>
      GroupsRules.countsMatch([for (final z in _zones) z.length], _p.groups);

  @override
  void dispose() {
    _flight.dispose();
    _reveal.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- geometry

  RenderBox? get _stackBox =>
      _stackKey.currentContext?.findRenderObject() as RenderBox?;

  /// Rect of [key]'s widget in the stack's coordinates.
  Rect? _rectOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final stack = _stackBox;
    if (box == null || stack == null || !box.attached) return null;
    return stack.globalToLocal(box.localToGlobal(Offset.zero)) & box.size;
  }

  // ----------------------------------------------------------------- flights

  void _startFlights(
    List<_Flight> flights,
    Duration duration, {
    VoidCallback? after,
  }) {
    _land();
    if (flights.isEmpty || _noMotion) {
      for (final f in flights) {
        f.onLand();
      }
      setState(() {});
      after?.call();
      return;
    }
    setState(() {
      _flights = flights;
      _afterFlights = after;
    });
    _flight
      ..duration = duration
      ..forward(from: 0);
  }

  /// Ends the running flights at once (or normally when they complete).
  void _land() {
    if (_flights.isEmpty) return;
    final flights = _flights, after = _afterFlights;
    _flight.stop();
    setState(() {
      for (final f in flights) {
        f.onLand();
      }
      _flights = const [];
      _afterFlights = null;
    });
    after?.call();
  }

  // ----------------------------------------------------------------- actions

  int? _zoneOf(GroupItem item) {
    for (var z = 0; z < _k; z++) {
      if (_zones[z].contains(item)) return z;
    }
    return null;
  }

  void _tapZone(int z) {
    if (_validated) return;
    _land();
    final sel = _selected;
    if (sel != null) return _moveSelected(sel, z);
    if (_pool.isEmpty) return;
    final item = _pool.first;
    final from = _rectOf(_pileKey), to = _rectOf(_zoneKeys[z]);
    HapticFeedback.selectionClick();
    setState(() => _pool.removeAt(0));
    if (from == null || to == null) {
      setState(() => _zones[z].add(item));
      return;
    }
    _startFlights([
      _Flight(
        item: item,
        from: from,
        to: to,
        card: true,
        endScale: .45,
        fade: true,
        onLand: () => _zones[z].add(item),
      ),
    ], const Duration(milliseconds: 250));
  }

  void _moveSelected(GroupItem item, int z) {
    final from = _zoneOf(item);
    if (from == z) return setState(() => _selected = null);
    final start = _pillKeys[item.id] == null
        ? null
        : _rectOf(_pillKeys[item.id]!);
    final to = _rectOf(_zoneKeys[z]);
    HapticFeedback.selectionClick();
    setState(() {
      _selected = null;
      if (from != null) _zones[from].remove(item);
    });
    if (start == null || to == null) {
      setState(() => _zones[z].add(item));
      return;
    }
    _startFlights([
      _Flight(
        item: item,
        from: start,
        to: Rect.fromCenter(
          center: to.center,
          width: start.width,
          height: start.height,
        ),
        endScale: .8,
        fade: true,
        onLand: () => _zones[z].add(item),
      ),
    ], const Duration(milliseconds: 250));
  }

  /// Instant move (drops and semantic actions).
  void _move(GroupItem item, int? fromZone, int? toZone) {
    if (_validated || fromZone == toZone) return;
    _land();
    HapticFeedback.selectionClick();
    setState(() {
      _selected = null;
      if (fromZone == null) {
        _pool.remove(item);
      } else {
        _zones[fromZone].remove(item);
      }
      if (toZone == null) {
        _pool.insert(0, item);
      } else {
        _zones[toZone].add(item);
      }
    });
  }

  /// A drop outside any zone: the concept glides back home.
  void _flyBack(GroupItem item, Offset globalTopLeft, {required bool card}) {
    final originKey = card ? _pileKey : _pillKeys[item.id];
    final origin = originKey == null ? null : _rectOf(originKey);
    final stack = _stackBox;
    if (origin == null || stack == null) return;
    setState(() => _hidden.add(item.id));
    _startFlights([
      _Flight(
        item: item,
        from: stack.globalToLocal(globalTopLeft) & origin.size,
        to: origin,
        card: card,
        onLand: () => _hidden.remove(item.id),
      ),
    ], const Duration(milliseconds: 280));
  }

  void _toggleSelect(GroupItem item) {
    if (_validated) return;
    HapticFeedback.selectionClick();
    setState(() => _selected = _selected == item ? null : item);
  }

  void _validate() {
    if (_validated || !_countsMatch) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _selected = null;
      _zoneOfAtValidation = {
        for (var z = 0; z < _k; z++)
          for (final i in _zones[z]) i.id: z,
      };
      _zoneScore = GroupsRules.zoneScores([
        for (final z in _zones) [for (final i in z) i.id],
      ], _p.groups);
    });
    if (_noMotion) {
      _reveal.value = 1;
    } else {
      _reveal.forward();
    }
  }

  bool _isRight(GroupItem item) {
    final z = _zoneOfAtValidation[item.id];
    return z != null && _truth[item.id] == z;
  }

  /// Zone of each concept when the player validated (kept for the colours
  /// once the solution moved them).
  Map<String, int> _zoneOfAtValidation = const {};

  /// Misplaced concepts fly to the zone of their real group.
  void _showSolution() {
    final wrong = [
      for (final z in _zones)
        for (final i in z)
          if (!_isRight(i)) i,
    ];
    final before = {for (final i in wrong) i.id: _rectOf(_pillKeys[i.id]!)};
    setState(() {
      _solutionShown = true;
      _hidden.addAll(wrong.map((i) => i.id));
      for (var z = 0; z < _k; z++) {
        _zones[z].removeWhere((i) => !_isRight(i));
      }
      for (final i in wrong) {
        _zones[_truth[i.id]!].add(i);
      }
    });
    // Measure the new places once laid out, then fly from the old ones.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startFlights(
        [
          for (final i in wrong)
            if (before[i.id] case final from?)
              if (_rectOf(_pillKeys[i.id]!) case final to?)
                _Flight(
                  item: i,
                  from: from,
                  to: to,
                  endScale: to.width / from.width,
                  ok: false,
                  onLand: () => _hidden.remove(i.id),
                ),
        ],
        const Duration(milliseconds: 600),
        after: () => setState(() {
          _hidden.clear();
          _solutionLanded = true;
        }),
      );
    });
  }

  // ------------------------------------------------------------------ reveal

  /// 0 → 1 reveal progress of zone [z].
  double _zoneT(int z) {
    if (!_validated) return 0;
    final ms = _reveal.value * _reveal.duration!.inMilliseconds;
    return ((ms - z * _zoneStagger) / _zoneMs).clamp(0.0, 1.0);
  }

  int get _shownScore {
    if (!_validated) return widget.info.score;
    var n = 0;
    for (var z = 0; z < _k; z++) {
      if (_zoneT(z) >= .5) n += _zoneScore![z];
    }
    return widget.info.score + n;
  }

  // ------------------------------------------------------------------- build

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
              animation: Listenable.merge([_flight, _reveal]),
              builder: (context, _) => LayoutBuilder(
                builder: (context, box) => Stack(
                  key: _stackKey,
                  clipBehavior: Clip.none,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PlayHeader(
                          current: widget.info.current,
                          total: widget.info.total,
                          score: _shownScore,
                          onClose: widget.info.onClose,
                        ),
                        const SizedBox(height: 12),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: box.maxHeight * .3,
                          ),
                          child: _top(),
                        ),
                        const SizedBox(height: 12),
                        Expanded(child: _zonesLayout()),
                        const SizedBox(height: 12),
                        AnimatedSize(
                          duration: Civic.duration(context),
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.bottomCenter,
                          child: _bottom(),
                        ),
                      ],
                    ),
                    for (final f in _flights) _flying(f),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _top() {
    final explanation = _p.explanation;
    return AnimatedSwitcher(
      duration: Civic.duration(context, true),
      child: _explanationVisible && explanation != null
          ? SingleChildScrollView(
              key: const ValueKey('explanation'),
              child: StickyNote(text: explanation),
            )
          : _CompactQuestion(
              title: _p.title,
              instruction: _p.instruction,
              reliability: widget.reliability,
            ),
    );
  }

  Widget _zonesLayout() {
    const gap = SizedBox.square(dimension: 10);
    Widget z(int i) => Expanded(child: _zone(i));
    return switch (_k) {
      2 => Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [z(0), gap, z(1)],
      ),
      3 => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [z(0), gap, z(1), gap, z(2)],
      ),
      _ => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [z(0), gap, z(1)],
            ),
          ),
          gap,
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [z(2), gap, z(3)],
            ),
          ),
        ],
      ),
    };
  }

  Widget _zone(int z) {
    final t = _zoneT(z);
    final group = _p.groups[z];
    final count = _zones[z].length, cap = _capacity[z];
    final over = !_validated && count > cap;
    final label = _validated && t >= .5
        ? '${group.name}, ${_zoneScore![z]} sur $count bien placés'
        : '${group.name}, $count sur $cap'
              '${over ? ', trop de cartes' : ''}';

    return DragTarget<_DragData>(
      onWillAcceptWithDetails: (d) => !_validated && d.data.fromZone != z,
      onAcceptWithDetails: (d) => _move(d.data.item, d.data.fromZone, z),
      builder: (context, candidates, _) {
        final hover = candidates.isNotEmpty;
        final selectable = _selected != null && _zoneOf(_selected!) != z;
        final borderColor = hover
            ? GameTheme.onTable.withValues(alpha: .9)
            : over
            ? GameTheme.error.withValues(alpha: .75)
            : GameTheme.onTable.withValues(alpha: selectable ? .32 : .14);
        return Semantics(
          key: _zoneKeys[z],
          container: true,
          button: !_validated,
          label: label,
          onTap: _validated ? null : () => _tapZone(z),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: () => _tapZone(z),
            child: AnimatedScale(
              scale: hover ? 1.02 : 1,
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOut,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                decoration: BoxDecoration(
                  color: GameTheme.onTable.withValues(
                    alpha: hover ? .17 : (selectable ? .11 : .08),
                  ),
                  borderRadius: BorderRadius.circular(GameTheme.radius - 2),
                  border: Border.all(width: 2, color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ExcludeSemantics(child: _zoneHeader(z, t)),
                    const SizedBox(height: 8),
                    Expanded(child: _zoneContent(z)),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Group name, then "2/4" while sorting (red when over-filled), replaced
  /// by the number of right concepts once revealed.
  Widget _zoneHeader(int z, double t) {
    final style = GameTheme.body(
      12.5,
      color: GameTheme.onTable,
      weight: FontWeight.w800,
      height: 1.15,
    );
    final count = _zones[z].length, cap = _capacity[z];
    final Widget counter;
    if (_validated && t >= .5) {
      final right = _zoneScore![z];
      final k = Curves.easeOutBack.transform((t - .5) * 2);
      counter = Opacity(
        opacity: ((t - .5) * 2).clamp(0.0, 1.0),
        child: Transform.scale(
          scale: .6 + .4 * k,
          child: Text(
            '$right/$count',
            style: style.copyWith(
              color: right == count ? GameTheme.success : GameTheme.error,
            ),
          ),
        ),
      );
    } else {
      counter = Opacity(
        opacity: _validated ? 1 - t * 2 : 1,
        child: Text(
          '$count/$cap',
          style: style.copyWith(
            color: count > cap
                ? GameTheme.error
                : count == cap
                ? GameTheme.onTable
                : GameTheme.onTableMuted,
          ),
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(_p.groups[z].name, maxLines: 2, style: style)),
        const SizedBox(width: 6),
        counter,
      ],
    );
  }

  /// Pills wrap on several lines; if they still don't fit, the whole block
  /// scales down a little (never a scroll).
  Widget _zoneContent(int z) => LayoutBuilder(
    builder: (context, box) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: box.maxWidth,
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final item in _zones[z]) _placed(item, z, box.maxWidth),
          ],
        ),
      ),
    ),
  );

  Widget _placed(GroupItem item, int z, double maxWidth) {
    final key = _pillKeys.putIfAbsent(item.id, GlobalKey.new);
    final revealed = _validated && _zoneT(_zoneOfAtValidation[item.id]!) >= .3;
    final ok = revealed ? _isRight(item) : null;
    final selected = _selected == item;
    final pill = _Pill(
      label: item.label,
      maxWidth: maxWidth,
      ok: ok,
      selected: selected,
    );
    final status = ok == null
        ? (selected ? ', sélectionné' : '')
        : (ok ? ', bien placé' : ', mal placé');
    Widget child = pill;
    if (!_validated) {
      child = Draggable<_DragData>(
        data: _DragData(item, z),
        dragAnchorStrategy: _liftedAnchor,
        feedback: _lifted(
          _Pill(label: item.label, maxWidth: maxWidth),
          GameTheme.radius,
        ),
        childWhenDragging: Opacity(opacity: 0, child: pill),
        onDragStarted: () {
          _land();
          setState(() {
            _selected = null;
            _draggingPlaced = true;
          });
        },
        onDragEnd: (_) => setState(() => _draggingPlaced = false),
        onDraggableCanceled: (_, offset) => _flyBack(item, offset, card: false),
        child: GestureDetector(
          excludeFromSemantics: true,
          onTap: () => _toggleSelect(item),
          child: pill,
        ),
      );
    }
    return Semantics(
      container: true,
      button: !_validated,
      selected: selected,
      label: '${item.label}$status',
      onTap: _validated ? null : () => _toggleSelect(item),
      customSemanticsActions: _validated
          ? null
          : {
              for (var j = 0; j < _k; j++)
                if (j != z)
                  CustomSemanticsAction(
                    label: 'Déplacer vers ${_p.groups[j].name}',
                  ): () =>
                      _move(item, z, j),
              const CustomSemanticsAction(
                label: 'Remettre dans la pioche',
              ): () =>
                  _move(item, z, null),
            },
      child: ExcludeSemantics(
        child: KeyedSubtree(
          key: key,
          child: Opacity(
            opacity: _hidden.contains(item.id) ? 0 : 1,
            child: _PopIn(child: child),
          ),
        ),
      ),
    );
  }

  Widget _bottom() {
    if (_validated) {
      final solution = !_perfect && !_solutionShown;
      return GameButton(
        key: const ValueKey('next'),
        label: solution ? 'Voir la solution' : 'Continuer',
        onPressed: _busy || (_solutionShown && !_solutionLanded)
            ? null
            : solution
            ? _showSolution
            : () => widget.info.onCompleted(_score),
      );
    }
    if (_pool.isNotEmpty) return _pile();
    if (_draggingPlaced || _selected != null) return _emptyPile();
    final ok = _countsMatch;
    return Column(
      key: const ValueKey('validate'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!ok) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              'Chaque groupe doit avoir son nombre exact de cartes.',
              textAlign: TextAlign.center,
              style: GameTheme.body(
                13,
                color: GameTheme.onTable,
                weight: FontWeight.w700,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        GameButton(label: 'Valider', onPressed: ok ? _validate : null),
      ],
    );
  }

  /// Accepts concepts sent back from a zone.
  Widget _pileTarget(Widget Function(bool hover) builder) =>
      DragTarget<_DragData>(
        onWillAcceptWithDetails: (d) => d.data.fromZone != null,
        onAcceptWithDetails: (d) => _move(d.data.item, d.data.fromZone, null),
        builder: (context, candidates, _) => builder(candidates.isNotEmpty),
      );

  Widget _pile() {
    final item = _pool.first;
    final n = _pool.length;
    return Column(
      key: const ValueKey('pile'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            n == 1 ? '1 restant' : '$n restants',
            textAlign: TextAlign.center,
            style: GameTheme.body(
              13,
              color: GameTheme.onTableMuted,
              weight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 8),
        _pileTarget(
          (hover) => LayoutBuilder(
            builder: (context, box) {
              final card = _PileCard(label: item.label, highlight: hover);
              return Semantics(
                container: true,
                label: 'Pioche : ${item.label}. $n restants',
                hint: _selected == null
                    ? 'Touche un groupe pour y ranger ce concept'
                    : null,
                onTap: _selected == null
                    ? null
                    : () => _move(_selected!, _zoneOf(_selected!), null),
                customSemanticsActions: {
                  for (var j = 0; j < _k; j++)
                    CustomSemanticsAction(
                      label: 'Déplacer vers ${_p.groups[j].name}',
                    ): () =>
                        _move(item, null, j),
                },
                child: ExcludeSemantics(
                  child: GestureDetector(
                    onTap: _selected == null
                        ? null
                        : () => _move(_selected!, _zoneOf(_selected!), null),
                    child: SizedBox(
                      key: _pileKey,
                      width: box.maxWidth,
                      child: AnimatedSwitcher(
                        duration: _noMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 380),
                        layoutBuilder: (current, _) =>
                            current ?? const SizedBox.shrink(),
                        transitionBuilder: (child, anim) {
                          final a = CurvedAnimation(
                            parent: anim,
                            curve: const Interval(
                              .3,
                              1,
                              curve: Curves.easeOutCubic,
                            ),
                          );
                          return FadeTransition(
                            opacity: a,
                            child: SlideTransition(
                              position: Tween(
                                begin: const Offset(1.1, 0),
                                end: Offset.zero,
                              ).animate(a),
                              child: child,
                            ),
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey(item.id),
                          child: Opacity(
                            opacity: _hidden.contains(item.id) ? 0 : 1,
                            child: Draggable<_DragData>(
                              data: _DragData(item, null),
                              dragAnchorStrategy: _liftedAnchor,
                              feedback: _lifted(
                                SizedBox(
                                  width: box.maxWidth,
                                  child: _PileCard(label: item.label),
                                ),
                                GameTheme.radius,
                              ),
                              childWhenDragging: Opacity(
                                opacity: 0,
                                child: card,
                              ),
                              onDragStarted: () {
                                _land();
                                setState(() => _selected = null);
                              },
                              onDraggableCanceled: (_, offset) =>
                                  _flyBack(item, offset, card: true),
                              child: card,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Pile empty but a concept is being taken out of a zone: room to drop it.
  Widget _emptyPile() => _pileTarget(
    (hover) => Semantics(
      key: const ValueKey('empty-pile'),
      button: true,
      label: 'Remettre dans la pioche',
      onTap: _selected == null
          ? null
          : () => _move(_selected!, _zoneOf(_selected!), null),
      child: GestureDetector(
        excludeFromSemantics: true,
        onTap: _selected == null
            ? null
            : () => _move(_selected!, _zoneOf(_selected!), null),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: GameTheme.onTable.withValues(alpha: hover ? .17 : .06),
            borderRadius: BorderRadius.circular(GameTheme.buttonRadius),
            border: Border.all(
              width: 2,
              color: GameTheme.onTable.withValues(alpha: hover ? .9 : .35),
            ),
          ),
          child: Text(
            'Remettre dans la pioche',
            style: GameTheme.body(
              15,
              color: GameTheme.onTable,
              weight: FontWeight.w800,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _flying(_Flight f) {
    final t = Curves.easeInOutCubic.transform(_flight.value);
    final d = (f.to.center - f.from.center) * t;
    final s = 1 + (f.endScale - 1) * t;
    return Positioned.fromRect(
      rect: f.from,
      child: IgnorePointer(
        child: Transform.translate(
          offset: d,
          child: Transform.scale(
            scale: s,
            child: Opacity(
              opacity: f.fade ? 1 - .7 * Curves.easeIn.transform(t) : 1,
              child: f.card
                  ? _PileCard(label: f.item.label)
                  : _Pill(
                      label: f.item.label,
                      maxWidth: f.from.width,
                      ok: f.ok,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The dragged concept stays visible above the finger.
Offset _liftedAnchor(
  Draggable<Object> draggable,
  BuildContext context,
  Offset position,
) {
  final box = context.findRenderObject()! as RenderBox;
  return box.globalToLocal(position) + const Offset(0, 28);
}

/// Look of a dragged concept: slightly bigger, tilted, deep shadow.
Widget _lifted(Widget child, double radius) => Material(
  type: MaterialType.transparency,
  child: Transform.rotate(
    angle: -.045,
    child: Transform.scale(
      scale: 1.05,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .4),
              blurRadius: 22,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: child,
      ),
    ),
  ),
);

/// Small grow-in when a concept lands in a zone.
class _PopIn extends StatelessWidget {
  const _PopIn({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: .7, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220),
    curve: Curves.easeOutBack,
    builder: (context, s, child) => Transform.scale(scale: s, child: child),
    child: child,
  );
}

/// Placed concept: small white pill, green / red once revealed.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.maxWidth,
    this.ok,
    this.selected = false,
  });
  final String label;
  final double maxWidth;
  final bool? ok;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final ok = this.ok;
    final status = ok == null
        ? null
        : (ok ? GameTheme.success : GameTheme.error);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: status == null
              ? GameTheme.surface
              : Color.lerp(GameTheme.surface, status, .14),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            width: 2,
            color: status ?? (selected ? GameTheme.accent : GameTheme.surface),
          ),
          boxShadow: [
            if (selected)
              BoxShadow(
                color: GameTheme.accent.withValues(alpha: .55),
                blurRadius: 12,
              )
            else
              BoxShadow(
                color: Colors.black.withValues(alpha: .2),
                blurRadius: 3,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Text(
          label,
          style: GameTheme.body(
            12.5,
            color: status != null
                ? Color.lerp(GameTheme.onSurface, status, .35)!
                : GameTheme.onSurface,
            weight: FontWeight.w700,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}

/// The concept waiting in the pile: game card with its slice underneath.
class _PileCard extends StatelessWidget {
  const _PileCard({required this.label, this.highlight = false});
  final String label;
  final bool highlight;

  static final _edge = Color.lerp(GameTheme.surface, Civic.blue, .35)!;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(GameTheme.radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _edge,
        borderRadius: radius,
        boxShadow: GameTheme.restShadow(),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          constraints: const BoxConstraints(minHeight: 64),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: GameTheme.surface,
            borderRadius: radius,
            border: Border.all(
              width: 2.5,
              color: highlight ? GameTheme.accent : GameTheme.surface,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GameTheme.body(16, weight: FontWeight.w800, height: 1.25),
          ),
        ),
      ),
    );
  }
}

/// Short "QUESTION" card: the zones need the height.
class _CompactQuestion extends StatelessWidget {
  const _CompactQuestion({
    required this.title,
    required this.instruction,
    required this.reliability,
  });
  final String title, instruction;
  final Reliability reliability;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
    decoration: BoxDecoration(
      color: GameTheme.surface,
      borderRadius: BorderRadius.circular(GameTheme.radius),
      boxShadow: GameTheme.restShadow(),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'QUESTION',
                style: GameTheme.body(
                  10.5,
                  color: GameTheme.onSurfaceMuted,
                  weight: FontWeight.w800,
                ).copyWith(letterSpacing: 1.2),
              ),
            ),
            ReliabilityBadge(reliability),
          ],
        ),
        const SizedBox(height: 6),
        Semantics(
          header: true,
          child: Text(
            title,
            style: GameTheme.title(19, color: GameTheme.onSurface),
          ),
        ),
        if (instruction.isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            instruction,
            style: GameTheme.body(
              13.5,
              color: GameTheme.onSurfaceMuted,
              height: 1.3,
            ),
          ),
        ],
      ],
    ),
  );
}
