import 'dart:math';

import 'package:flutter/material.dart';

import 'sabi_palette.dart';

/// A shaded twenty-sided gem, drawn in real 3D: rotated, lit from the top left
/// and sorted back to front. It is the app mark and the status light.
class GemPainter extends CustomPainter {
  GemPainter({
    required this.light,
    required this.deep,
    this.turn = .55,
    this.tilt = .42,
    this.glow = 0,
    this.wire = false,
  });

  final Color light;
  final Color deep;

  /// Rotation around the vertical and the horizontal axis, in radians.
  final double turn;
  final double tilt;
  final double glow;

  /// Hollow faces, for a computer nobody can reach.
  final bool wire;

  static final List<List<double>> _points = () {
    final g = (1 + sqrt(5)) / 2;
    final n = sqrt(1 + g * g);
    return [
      for (final p in [
        [-1.0, g, 0.0], [1.0, g, 0.0], [-1.0, -g, 0.0], [1.0, -g, 0.0], //
        [0.0, -1.0, g], [0.0, 1.0, g], [0.0, -1.0, -g], [0.0, 1.0, -g], //
        [g, 0.0, -1.0], [g, 0.0, 1.0], [-g, 0.0, -1.0], [-g, 0.0, 1.0], //
      ])
        [p[0] / n, p[1] / n, p[2] / n]
    ];
  }();

  static const _faces = [
    [0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], //
    [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], //
    [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], //
    [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1], //
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final full = size.shortestSide / 2;
    if (glow > 0) {
      canvas.drawCircle(
          c,
          full,
          Paint()
            ..shader = RadialGradient(colors: [
              light.withOpacity(.42 * glow),
              light.withOpacity(0),
            ]).createShader(Rect.fromCircle(center: c, radius: full)));
    }
    final r = full * (glow > 0 ? .72 : .97);
    final (sy, cy, sx, cx) = (sin(turn), cos(turn), sin(tilt), cos(tilt));
    final pts = [
      for (final p in _points)
        () {
          final x = p[0] * cy + p[2] * sy;
          final z = -p[0] * sy + p[2] * cy;
          return [x, p[1] * cx - z * sx, p[1] * sx + z * cx];
        }()
    ];
    Offset at(List<double> p) {
      final depth = 1 / (1 - p[2] * .18);
      return c + Offset(p[0], -p[1]) * r * depth * .9;
    }

    for (final f in _faces) {
      final (a, b, d) = (pts[f[0]], pts[f[1]], pts[f[2]]);
      final n = [
        (a[0] + b[0] + d[0]) / 3 / .795,
        (a[1] + b[1] + d[1]) / 3 / .795,
        (a[2] + b[2] + d[2]) / 3 / .795,
      ];
      // The solid is convex, so faces that look away are simply hidden.
      if (n[2] <= (wire ? -2 : .02)) continue;
      final path = Path()
        ..addPolygon([at(a), at(b), at(d)], true);
      if (wire) {
        canvas.drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeJoin = StrokeJoin.round
              ..strokeWidth = n[2] > 0 ? 1.8 : .8
              ..color = light.withOpacity(n[2] > 0 ? .95 : .3));
        continue;
      }
      final lit = (n[0] * -.45 + n[1] * .68 + n[2] * .58).clamp(0.0, 1.0);
      var color = Color.lerp(deep, light, .12 + lit * .88)!;
      if (lit > .86) {
        color = Color.lerp(color, Colors.white, (lit - .86) * 3.4)!;
      }
      canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = max(.6, r * .016)
            ..color = Color.lerp(color, Colors.white, .32)!);
    }
  }

  @override
  bool shouldRepaint(GemPainter old) =>
      old.turn != turn ||
      old.tilt != tilt ||
      old.light != light ||
      old.deep != deep ||
      old.glow != glow ||
      old.wire != wire;
}

/// The app mark.
class SabiMark extends StatelessWidget {
  const SabiMark({Key? key, this.size = 32}) : super(key: key);

  final double size;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          size: Size.square(size),
          painter: GemPainter(
              light: SabiColors.amber, deep: const Color(0xFFB3193F)),
        ),
      );
}

/// A gem that turns while [spinning], and once whenever the pointer enters.
class SabiGem extends StatefulWidget {
  const SabiGem({
    Key? key,
    required this.size,
    required this.light,
    required this.deep,
    this.spinning = false,
    this.wire = false,
    this.glow = 1,
  }) : super(key: key);

  final double size;
  final Color light;
  final Color deep;
  final bool spinning;
  final bool wire;
  final double glow;

  @override
  State<SabiGem> createState() => _SabiGemState();
}

class _SabiGemState extends State<SabiGem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turn =
      AnimationController(vsync: this, duration: const Duration(seconds: 5));

  bool get _still => MediaQuery.of(context).disableAnimations;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SabiGem old) {
    super.didUpdateWidget(old);
    if (old.spinning != widget.spinning) _sync();
  }

  void _sync() {
    if (widget.spinning && !_still) {
      if (!_turn.isAnimating) _turn.repeat();
    } else if (_turn.isAnimating) {
      _settle();
    }
  }

  // Finish the turn instead of jumping back.
  void _settle() => _turn.animateTo(1,
      duration: Duration(milliseconds: 500 + (1400 * (1 - _turn.value)).round()),
      curve: Curves.easeOutCubic);

  void _greet() {
    if (_turn.isAnimating || _still) return;
    _turn.value = 0;
    _settle();
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
        onEnter: (_) => _greet(),
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _turn,
            builder: (_, __) => CustomPaint(
              size: Size.square(widget.size),
              painter: GemPainter(
                light: widget.light,
                deep: widget.deep,
                turn: .55 + _turn.value * 2 * pi,
                tilt: .42 + sin(_turn.value * 2 * pi) * .22,
                glow: widget.glow,
                wire: widget.wire,
              ),
            ),
          ),
        ),
      );
}

/// Low-poly facets behind a device card. The colours follow the device ID.
class FacetDecoration extends Decoration {
  const FacetDecoration(this.seed, {this.borderRadius, this.colors});

  final String seed;
  final BorderRadius? borderRadius;

  /// Replaces the colours picked from [seed].
  final (Color, Color)? colors;

  int get hash {
    var h = 7;
    for (final c in seed.codeUnits) {
      h = (h * 31 + c) & 0xFFFFFF;
    }
    return h;
  }

  (Color, Color) get pair =>
      colors ?? SabiColors.facets[hash % SabiColors.facets.length];

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _FacetPainter(this);
}

class _FacetPainter extends BoxPainter {
  _FacetPainter(this.deco);

  final FacetDecoration deco;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final rect = offset & (configuration.size ?? Size.zero);
    if (rect.isEmpty) return;
    canvas.save();
    final radius = deco.borderRadius;
    if (radius != null) {
      canvas.clipRRect(radius.toRRect(rect));
    } else {
      canvas.clipRect(rect);
    }
    final (a, b) = deco.pair;
    canvas.drawRect(rect, Paint()..color = a);
    final random = Random(deco.hash);
    const cell = 46.0;
    final cols = (rect.width / cell).ceil() + 1;
    final rows = (rect.height / cell).ceil() + 1;
    final grid = [
      for (var y = 0; y <= rows; y++)
        [
          for (var x = 0; x <= cols; x++)
            rect.topLeft +
                Offset((x - .5 + (random.nextDouble() - .5) * .7) * cell,
                    (y - .5 + (random.nextDouble() - .5) * .7) * cell)
        ]
    ];
    void tri(Offset p, Offset q, Offset s) {
      final m = (p + q + s) / 3 - rect.topLeft;
      final t = (m.dx / rect.width * .45 + m.dy / rect.height * .55);
      final base = Color.lerp(a, b, t.clamp(0.0, 1.0))!;
      final lift = random.nextDouble();
      final color = lift > .5
          ? Color.lerp(base, Colors.white, (lift - .5) * .22)!
          : Color.lerp(base, Colors.black, (.5 - lift) * .28)!;
      final path = Path()..addPolygon([p, q, s], true);
      canvas.drawPath(path, Paint()..color = color);
      // Covers the hairline between neighbours.
      canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .6
            ..color = color);
    }

    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final (p, q, s, t) =
            (grid[y][x], grid[y][x + 1], grid[y + 1][x], grid[y + 1][x + 1]);
        if ((x + y).isEven) {
          tri(p, q, s);
          tri(q, t, s);
        } else {
          tri(p, q, t);
          tri(p, t, s);
        }
      }
    }
    canvas.restore();
  }
}
