import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/civic_theme.dart';
import 'political_components.dart' show openPoliticalSource;

const _ocean = Color(0xff162747);

class _Area {
  _Area(this.info, this.bounds, this.path, this.inset, this.color);

  final Map<String, String> info;
  final Rect bounds;
  final Path path;
  final Rect? inset;
  final Color color;
  String get name => info['name']!;
  String get id => info['id']!;
}

class _Atlas {
  _Atlas(this.size, this.areas);

  final Size size;
  final List<_Area> areas;

  static const _colors = [
    Color(0xffd0dfff),
    Color(0xffa5c8ff),
    Color(0xff829ffb),
  ];

  static Future<_Atlas> load(
    AssetBundle bundle,
    String code,
    List<Map<String, String>>? profiles,
  ) async {
    final files = await Future.wait([
      for (final type in ['map', if (profiles == null) 'info'])
        bundle.loadString('assets/data/atlas/$code-$type.json'),
    ]);
    final map = jsonDecode(files.first) as Map<String, dynamic>;
    final info = {
      for (final row in profiles ?? (jsonDecode(files.last) as List))
        row['id'] as String: Map<String, String>.from(row),
    };
    Rect bounds(List values) => Rect.fromLTWH(
      values[0].toDouble(),
      values[1].toDouble(),
      values[2].toDouble(),
      values[3].toDouble(),
    );
    final insets = {
      for (final box in map['insets'] as List)
        box['id'] as String: bounds(box['bounds']),
    };
    final areas = <_Area>[];
    for (final data in map['areas'] as List) {
      final path = Path()..fillType = PathFillType.evenOdd;
      for (final ring in data['rings'] as List) {
        path.addPolygon([
          for (var i = 0; i < ring.length; i += 2)
            Offset(ring[i].toDouble(), ring[i + 1].toDouble()),
        ], true);
      }
      final id = data['id'];
      areas.add(
        _Area(
          info[id]!,
          bounds(data['bounds']),
          path,
          insets[id],
          _colors[areas.length % _colors.length],
        ),
      );
    }
    return _Atlas(
      Size(map['width'].toDouble(), map['height'].toDouble()),
      areas,
    );
  }

  _Area? hit(Offset point) {
    for (final area in areas.reversed) {
      if (area.bounds.contains(point) && area.path.contains(point)) return area;
    }
    // Include the frame and caption of tiny islands in their touch target.
    for (final area in areas) {
      if (area.inset?.contains(point) ?? false) return area;
    }
    return null;
  }
}

/// A shared, offline atlas for the country introduction and territory levels.
class TerritoryAtlas extends StatefulWidget {
  const TerritoryAtlas({super.key, required this.code, this.profiles});
  final List<Map<String, String>>? profiles;
  final String code;

  @override
  State<TerritoryAtlas> createState() => _TerritoryAtlasState();
}

class _TerritoryAtlasState extends State<TerritoryAtlas> {
  AssetBundle? _bundle;
  late Future<_Atlas> _data;
  _Area? _selected;
  String get _prefix => 'atlas-${widget.code}';
  bool get _fr => widget.code == 'fr';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bundle = DefaultAssetBundle.of(context);
    if (_bundle != bundle) {
      _bundle = bundle;
      _load();
    }
  }

  @override
  void didUpdateWidget(TerritoryAtlas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.code != widget.code || oldWidget.profiles != widget.profiles) {
      _load();
    }
  }

  void _load() {
    _selected = null;
    _data = _Atlas.load(_bundle!, widget.code, widget.profiles);
  }

  void _select(_Area area) {
    setState(() => _selected = area);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _selected != area) return;
      Scrollable.ensureVisible(
        context,
        duration: Civic.duration(context, true),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _reset() => setState(() => _selected = null);

  Future<void> _choose(_Atlas atlas) async {
    final data = _data;
    final sorted = [...atlas.areas]..sort((a, b) => a.name.compareTo(b.name));
    final area = await showModalBottomSheet<_Area>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => SafeArea(
        child: ListView.builder(
          itemCount: sorted.length,
          itemBuilder: (context, index) {
            final item = sorted[index];
            return ListTile(
              selected: item == _selected,
              title: Text(item.name),
              trailing: Text(item.id),
              onTap: () => Navigator.pop(context, item),
            );
          },
        ),
      ),
    );
    if (mounted && area != null && identical(_data, data)) {
      _select(area);
    }
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: _ocean,
    child: FutureBuilder<_Atlas>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return TextButton(
            onPressed: () => setState(_load),
            child: const Text(
              'Réessayer de charger la carte',
              style: TextStyle(color: Colors.white),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const AspectRatio(
            aspectRatio: 1.45,
            child: Center(
              child: CircularProgressIndicator(color: Civic.citron),
            ),
          );
        }
        final atlas = snapshot.requireData;
        final selected = _selected;
        final size = atlas.size;
        final overview = Offset.zero & size;
        final bounds = selected?.bounds ?? overview;
        final scale = selected == null
            ? 1.0
            : .82 *
                  math.min(
                    size.width / bounds.width,
                    size.height / bounds.height,
                  );
        final target = Rect.fromCenter(
          center: overview.center + (overview.center - bounds.center) * scale,
          width: size.width * scale,
          height: size.height * scale,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: size.aspectRatio,
              child: ClipRect(
                child: RepaintBoundary(
                  child: TweenAnimationBuilder<Rect?>(
                    tween: RectTween(begin: overview, end: target),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 480),
                    curve: Curves.easeInOutCubic,
                    builder: (context, frame, child) => LayoutBuilder(
                      builder: (context, box) {
                        final ratio = box.maxWidth / size.width;
                        final zoom = frame!.width / size.width;
                        return Semantics(
                          label: _fr
                              ? 'Carte des 18 régions françaises'
                              : 'Carte des 50 États américains',
                          hint: selected == null
                              ? 'Choisir un territoire dans la liste'
                              : 'Revenir à la vue générale',
                          button: true,
                          onTap: selected == null
                              ? () => _choose(atlas)
                              : _reset,
                          child: GestureDetector(
                            key: ValueKey(_prefix),
                            behavior: HitTestBehavior.opaque,
                            excludeFromSemantics: true,
                            onTapUp: (tap) {
                              final point =
                                  (tap.localPosition / ratio - frame.topLeft) /
                                  zoom;
                              if (selected != null) {
                                if (selected.path.contains(point)) _reset();
                                return;
                              }
                              if (zoom > 1.0001) return;
                              final area = atlas.hit(point);
                              if (area != null) {
                                _select(area);
                              }
                            },
                            child: CustomPaint(
                              painter: _AtlasPainter(atlas, frame, selected),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
              child: Text(
                selected == null
                    ? 'Touche un territoire pour zoomer.'
                    : 'Touche à nouveau le territoire pour dézoomer.',
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: Civic.citron),
                    key: ValueKey('$_prefix-list'),
                    onPressed: () => _choose(atlas),
                    icon: const Icon(
                      Icons.format_list_bulleted_rounded,
                      size: 20,
                    ),
                    label: Text(_fr ? 'Choisir une région' : 'Choisir un État'),
                  ),
                  if (selected != null)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                      ),
                      key: ValueKey('$_prefix-reset'),
                      onPressed: _reset,
                      child: const Text('Vue générale'),
                    ),
                ],
              ),
            ),
            if (selected != null)
              _Details(
                key: ValueKey('$_prefix-${selected.id}'),
                area: selected,
                fr: _fr,
              ),
          ],
        );
      },
    ),
  );
}

class _AtlasPainter extends CustomPainter {
  _AtlasPainter(this.atlas, this.frame, this.selected);
  final _Atlas atlas;
  final Rect frame;
  final _Area? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final ratio = size.width / atlas.size.width;
    final scale = frame.width / atlas.size.width * ratio;
    canvas.save();
    canvas.translate(frame.left * ratio, frame.top * ratio);
    canvas.scale(scale);
    final fill = Paint();
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15 / scale
      ..strokeJoin = StrokeJoin.round
      ..color = _ocean;
    final visible = canvas.getLocalClipBounds();
    final overview =
        selected == null && frame.width <= atlas.size.width * 1.0001;
    for (final area in atlas.areas) {
      final box = area.inset;
      if (!visible.overlaps(box ?? area.bounds)) continue;
      // Insets use their own scale and position. Keep them out of other
      // territories' close-ups (e.g. Hawaii alongside Texas).
      if (selected != null &&
          area != selected &&
          (box != null || selected?.inset != null)) {
        continue;
      }
      if (box != null && overview) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(box, const Radius.circular(18)),
          fill..color = const Color(0xff21375b),
        );
        final label = TextPainter(
          text: TextSpan(
            text: area.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final fit = math.min(1.0, (box.width - 12) / label.width);
        canvas.save();
        canvas.translate(box.center.dx, box.bottom - 18);
        canvas.scale(fit);
        label.paint(canvas, Offset(-label.width / 2, -label.height / 2));
        canvas.restore();
        label.dispose();
      }
      fill.color = area == selected
          ? Civic.citron
          : selected == null
          ? area.color
          : Color.lerp(_ocean, area.color, .16)!;
      canvas.drawPath(area.path, fill);
      canvas.drawPath(area.path, edge);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AtlasPainter old) =>
      old.atlas != atlas || old.selected != selected || old.frame != frame;
}

class _Details extends StatelessWidget {
  const _Details({super.key, required this.area, required this.fr});
  final _Area area;
  final bool fr;

  @override
  Widget build(BuildContext context) {
    final info = area.info;
    final date = info['verified']!.split('-').reversed.join('/');
    final leaderDate = info['leaderVerified']?.split('-').reversed.join('/');
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(area.name, style: Civic.heading(24)),
          ),
          for (final (label, value) in [
            (fr ? 'Chef-lieu' : 'Capitale', info['capital']!),
            (info['role']!, info['leader']!),
            ('Assemblée', info['assembly']!),
          ]) ...[
            const SizedBox(height: 14),
            Text(
              label,
              style: const TextStyle(
                color: Civic.blue,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(value, style: Civic.heading(17)),
          ],
          const Divider(height: 28),
          Text(info['structure']!, style: const TextStyle(height: 1.5)),
          const SizedBox(height: 14),
          Text('À retenir', style: Civic.heading(16, color: Civic.blue)),
          const SizedBox(height: 4),
          Text(info['fact']!, style: const TextStyle(height: 1.5)),
          const SizedBox(height: 12),
          Text(
            leaderDate == null
                ? 'Vérifié le $date'
                : 'Fiche du $date · Responsable vérifié le $leaderDate',
            style: const TextStyle(color: Civic.muted, fontSize: 13),
          ),
          TextButton.icon(
            onPressed: () => openPoliticalSource(context, info['source']!),
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text('Voir la source'),
          ),
        ],
      ),
    );
  }
}
