import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'sabi_palette.dart';
import 'sabi_strings.dart';

export 'sabi_palette.dart';
export 'sabi_strings.dart';

// Nothing in this file talks to Rust, so tests can draw it on any machine.

/// Eight-pointed khatam star: two squares, one turned by 45 degrees.
Path khatamStar(Offset c, double radius, {double turn = 0}) {
  final inner = radius * cos(pi / 4) / cos(pi / 8);
  final path = Path();
  for (var i = 0; i < 16; i++) {
    final r = i.isEven ? radius : inner;
    final a = turn + i * pi / 8;
    final p = c + Offset(cos(a) * r, sin(a) * r);
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

void paintLattice(Canvas canvas, Rect rect, double radius, Paint paint) {
  final pitch = radius * 2;
  final path = Path();
  for (var y = rect.top; y < rect.bottom + pitch; y += pitch) {
    for (var x = rect.left; x < rect.right + pitch; x += pitch) {
      path.addPath(khatamStar(Offset(x, y), radius), Offset.zero);
    }
  }
  canvas
    ..save()
    ..clipRect(rect)
    ..drawPath(path, paint)
    ..restore();
}

/// Star-and-cross tiling that fades away from one side.
class LatticePainter extends CustomPainter {
  const LatticePainter({
    required this.color,
    this.radius = 30,
    this.strength = 0.22,
    this.begin = Alignment.topCenter,
    this.end = Alignment.bottomCenter,
  });

  final Color color;
  final double radius;
  final double strength;
  final Alignment begin;
  final Alignment end;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    paintLattice(
        canvas,
        rect,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = LinearGradient(begin: begin, end: end, colors: [
            color.withOpacity(strength),
            color.withOpacity(0),
          ]).createShader(rect));
  }

  @override
  bool shouldRepaint(LatticePainter old) =>
      old.color != color || old.radius != radius || old.strength != strength;
}

/// Glazed tile behind a device card. Its colour follows the device ID.
class GlazeDecoration extends Decoration {
  const GlazeDecoration(this.seed, {this.borderRadius});

  final String seed;
  final BorderRadius? borderRadius;

  Color get color {
    var hash = 0;
    for (final c in seed.codeUnits) {
      hash = (hash * 31 + c) & 0xFFFFFF;
    }
    return SabiColors.glazes[hash % SabiColors.glazes.length];
  }

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _GlazePainter(this);
}

class _GlazePainter extends BoxPainter {
  _GlazePainter(this.glaze);

  final GlazeDecoration glaze;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final rect = offset & (configuration.size ?? Size.zero);
    canvas.save();
    final radius = glaze.borderRadius;
    if (radius != null) canvas.clipRRect(radius.toRRect(rect));
    canvas.drawRect(rect, Paint()..color = glaze.color);
    paintLattice(
        canvas,
        rect,
        22,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withOpacity(0.11));
    canvas.restore();
  }
}

/// The app mark: a turquoise star with a saffron heart.
class SabiMark extends StatelessWidget {
  const SabiMark({Key? key, this.size = 32}) : super(key: key);

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _MarkPainter());
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawPath(
        khatamStar(c, r),
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF3FE3CE),
                Color(0xFF0C8F85),
              ]).createShader(Offset.zero & size));
    canvas.drawPath(
        khatamStar(c, r * .66), Paint()..color = SabiColors.inkDeep);
    canvas.drawPath(
        khatamStar(c, r * .42), Paint()..color = SabiColors.saffron);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => false;
}

enum SabiStatus { online, connecting, offline, stopped }

/// Shows at a glance whether this computer can be reached. It only moves
/// while the app is still trying, so an idle window costs nothing.
class StatusStar extends StatefulWidget {
  const StatusStar({Key? key, required this.status, this.size = 128})
      : super(key: key);

  final SabiStatus status;
  final double size;

  @override
  State<StatusStar> createState() => _StatusStarState();
}

class _StatusStarState extends State<StatusStar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turn =
      AnimationController(vsync: this, duration: const Duration(seconds: 6));

  bool get _searching =>
      widget.status == SabiStatus.connecting ||
      widget.status == SabiStatus.offline;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(StatusStar old) {
    super.didUpdateWidget(old);
    if (old.status != widget.status) _sync();
  }

  void _sync() {
    if (_searching && !MediaQuery.of(context).disableAnimations) {
      if (!_turn.isAnimating) _turn.repeat();
    } else if (_turn.isAnimating) {
      // Settle on the nearest symmetric position instead of jumping.
      final target = (_turn.value * 8).ceil() / 8;
      _turn.animateTo(target.clamp(0.0, 1.0),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    final color = switch (widget.status) {
      SabiStatus.online => p.turquoise,
      SabiStatus.connecting || SabiStatus.offline => p.saffron,
      SabiStatus.stopped => p.danger,
    };
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _turn,
        builder: (_, __) => CustomPaint(
          size: Size.square(widget.size),
          painter: _StatusPainter(
            color: color,
            hollow: p.panelTop,
            turn: _turn.value * 2 * pi,
            filled: widget.status == SabiStatus.online,
          ),
        ),
      ),
    );
  }
}

class _StatusPainter extends CustomPainter {
  _StatusPainter({
    required this.color,
    required this.hollow,
    required this.turn,
    required this.filled,
  });

  final Color color;
  final Color hollow;
  final double turn;
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    Paint line(double opacity, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = width
      ..color = color.withOpacity(opacity);

    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            color.withOpacity(filled ? .34 : .18),
            color.withOpacity(0),
          ]).createShader(Rect.fromCircle(center: c, radius: r)));
    canvas.drawPath(khatamStar(c, r * .97, turn: turn), line(.32, 1));
    canvas.drawPath(khatamStar(c, r * .80, turn: -turn), line(.62, 1.4));
    final core = khatamStar(c, r * .58);
    if (filled) {
      canvas.drawPath(core, Paint()..color = color);
      canvas.drawPath(khatamStar(c, r * .40), Paint()..color = hollow);
      canvas.drawPath(khatamStar(c, r * .24), Paint()..color = color);
    } else {
      canvas.drawPath(core, line(1, 2));
      canvas.drawPath(khatamStar(c, r * .24), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_StatusPainter old) =>
      old.turn != turn || old.color != color || old.filled != filled;
}

class _IconAction extends StatelessWidget {
  const _IconAction(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    return IconButton(
      onPressed: onTap,
      tooltip: label,
      icon: Icon(icon),
      iconSize: 18,
      color: p.muted,
      hoverColor: p.turquoise.withOpacity(.14),
      splashRadius: 18,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 34, height: 34),
    );
  }
}

/// Left side of the home page: who this computer is, and is it reachable.
class IdentityPanel extends StatelessWidget {
  const IdentityPanel({
    Key? key,
    required this.strings,
    required this.id,
    required this.password,
    required this.status,
    required this.since,
    required this.onCopyId,
    required this.onCopyInvite,
    required this.onSettings,
    required this.onStartService,
    this.onCopyPassword,
    this.onNewPassword,
    this.onPasswordSettings,
    this.notice,
    this.footer,
  }) : super(key: key);

  static const width = 296.0;

  final SabiStrings strings;
  final String id;
  final String password;
  final SabiStatus status;

  /// When [status] last changed.
  final DateTime since;
  final VoidCallback onCopyId;
  final VoidCallback onCopyInvite;
  final VoidCallback onSettings;
  final VoidCallback onStartService;
  final VoidCallback? onCopyPassword;
  final VoidCallback? onNewPassword;
  final VoidCallback? onPasswordSettings;
  final Widget? notice;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    return Directionality(
      textDirection: strings.fa ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [p.panelTop, p.panelBottom],
          ),
        ),
        child: Stack(children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: LatticePainter(color: p.lattice)),
            ),
          ),
          CustomScrollView(slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(p),
                    const SizedBox(height: 14),
                    Center(child: StatusStar(status: status)),
                    const SizedBox(height: 10),
                    _StatusText(strings: strings, status: status, since: since),
                    if (status == SabiStatus.stopped) ...[
                      const SizedBox(height: 10),
                      Center(
                        child: SabiButton(
                            label: strings.startService, onTap: onStartService),
                      ),
                    ],
                    const SizedBox(height: 20),
                    _idBlock(p),
                    const SizedBox(height: 14),
                    _passwordBlock(p),
                    const SizedBox(height: 14),
                    SabiButton(
                      label: strings.copyInvite,
                      icon: Icons.content_copy_rounded,
                      onTap: onCopyInvite,
                    ),
                    if (notice != null) ...[
                      const SizedBox(height: 14),
                      notice!,
                    ],
                    const Spacer(),
                    if (footer != null) ...[
                      const SizedBox(height: 12),
                      Center(child: footer!),
                    ],
                  ],
                ),
              ),
            ),
          ]),
        ]),
      ),
    );
  }

  Widget _header(SabiPalette p) => Row(children: [
        const SabiMark(size: 30),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'SABIDESK',
            textDirection: TextDirection.ltr,
            textAlign: strings.fa ? TextAlign.right : TextAlign.left,
            style: TextStyle(
              fontSize: 18,
              height: 1.1,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.6,
              color: p.text,
            ),
          ),
        ),
        _IconAction(Icons.tune_rounded, strings.settings, onSettings),
      ]);

  Widget _label(SabiPalette p, String text) => Text(text,
      style: TextStyle(fontSize: 12.5, height: 1.4, color: p.muted));

  Widget _idBlock(SabiPalette p) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(p, strings.yourId),
          Row(children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SelectableText(
                    id.isEmpty ? '···' : id,
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 31,
                      height: 1.35,
                      fontWeight: FontWeight.w900,
                      color: p.text,
                    ),
                  ),
                ),
              ),
            ),
            _IconAction(Icons.content_copy_rounded, strings.copyId, onCopyId),
          ]),
        ],
      );

  Widget _passwordBlock(SabiPalette p) => Container(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 6, 8),
        decoration: BoxDecoration(
          color: p.surface.withOpacity(.78),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label(p, strings.password),
            Row(children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SelectableText(
                      password.isEmpty ? '···' : password,
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 20,
                        height: 1.4,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: p.saffron,
                      ),
                    ),
                  ),
                ),
              ),
              if (onNewPassword != null)
                _IconAction(
                    Icons.autorenew_rounded, strings.newPassword, onNewPassword!),
              if (onCopyPassword != null)
                _IconAction(Icons.content_copy_rounded, strings.copyPassword,
                    onCopyPassword!),
              if (onPasswordSettings != null)
                _IconAction(Icons.edit_rounded, strings.passwordSettings,
                    onPasswordSettings!),
            ]),
          ],
        ),
      );
}

class _StatusText extends StatefulWidget {
  const _StatusText(
      {required this.strings, required this.status, required this.since});

  final SabiStrings strings;
  final SabiStatus status;
  final DateTime since;

  @override
  State<_StatusText> createState() => _StatusTextState();
}

class _StatusTextState extends State<_StatusText> {
  late final Timer _timer =
      Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  String _shown = '';

  @override
  void initState() {
    super.initState();
    _timer.isActive;
  }

  String get _time {
    final d = DateTime.now().difference(widget.since);
    return widget.strings.duration(d.isNegative ? Duration.zero : d);
  }

  void _tick() {
    if (mounted && _time != _shown) setState(() {});
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    final s = widget.strings;
    _shown = _time;
    final (title, hint) = switch (widget.status) {
      SabiStatus.online => (s.online, s.onlineFor(_shown)),
      SabiStatus.connecting => (s.connecting, s.retryingFor(_shown)),
      SabiStatus.offline => (s.offline, s.retryingFor(_shown)),
      SabiStatus.stopped => (s.stopped, s.stoppedHint),
    };
    return Column(children: [
      Text(title,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 19,
              height: 1.4,
              fontWeight: FontWeight.w700,
              color: p.text)),
      Text(hint,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, height: 1.5, color: p.muted)),
    ]);
  }
}

class SabiButton extends StatelessWidget {
  const SabiButton({
    Key? key,
    required this.label,
    required this.onTap,
    this.icon,
    this.filled = false,
    this.height = 42,
  }) : super(key: key);

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool filled;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    final fg = filled ? p.onTurquoise : p.text;
    return SizedBox(
      height: height,
      child: TextButton(
        onPressed: onTap,
        style: ButtonStyle(
          padding: const MaterialStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 18)),
          foregroundColor: MaterialStatePropertyAll(fg),
          backgroundColor: MaterialStateProperty.resolveWith((states) {
            final hot = states.contains(MaterialState.hovered) ||
                states.contains(MaterialState.focused);
            if (filled) {
              return hot
                  ? Color.lerp(p.turquoise, Colors.white, .16)
                  : p.turquoise;
            }
            return hot ? p.raised : p.surface;
          }),
          side: MaterialStateProperty.resolveWith((states) => filled
              ? BorderSide.none
              : BorderSide(
                  color: states.contains(MaterialState.focused)
                      ? p.turquoise
                      : p.line)),
          shape: MaterialStatePropertyAll(RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(height * .3))),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 17, color: filled ? fg : p.turquoise),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 14,
                      height: 1.3,
                      fontWeight: filled ? FontWeight.w700 : FontWeight.w500,
                      color: fg)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Something that needs the user, such as installing or a service error.
class SabiNotice extends StatelessWidget {
  const SabiNotice({
    Key? key,
    this.title = '',
    this.body = '',
    this.button = '',
    this.onTap,
    this.help,
    this.onHelp,
    this.onClose,
  }) : super(key: key);

  final String title;
  final String body;
  final String button;
  final VoidCallback? onTap;
  final String? help;
  final VoidCallback? onHelp;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(p.saffron.withOpacity(.12), p.surface),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.saffron.withOpacity(.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title.isNotEmpty || onClose != null)
            Row(children: [
              Expanded(
                child: Text(title,
                    style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                        color: p.text)),
              ),
              if (onClose != null)
                IconButton(
                  onPressed: onClose,
                  icon: const Icon(Icons.close_rounded),
                  iconSize: 16,
                  color: p.muted,
                  splashRadius: 14,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints.tightFor(width: 28, height: 24),
                ),
            ]),
          if (body.isNotEmpty)
            Text(body,
                style: TextStyle(fontSize: 12.5, height: 1.65, color: p.text)),
          if (button.isNotEmpty && onTap != null) ...[
            const SizedBox(height: 10),
            SabiButton(label: button, onTap: onTap!, filled: true, height: 38),
          ],
          if (help != null && onHelp != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                  onPressed: onHelp,
                  child: Text(help!,
                      style: TextStyle(fontSize: 12.5, color: p.turquoise))),
            ),
        ],
      ),
    );
  }
}

class SabiAction {
  const SabiAction(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;

  /// Gets the pointer position, for actions that open a menu there.
  final void Function(Offset position) onTap;
}

/// Top of the right side: pick a computer and what to do with it.
class ConnectDeck extends StatelessWidget {
  const ConnectDeck({
    Key? key,
    required this.strings,
    required this.field,
    required this.onConnect,
    required this.onPaste,
    required this.actions,
  }) : super(key: key);

  final SabiStrings strings;
  final Widget field;
  final VoidCallback onConnect;
  final VoidCallback onPaste;
  final List<SabiAction> actions;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    return Directionality(
      textDirection: strings.fa ? TextDirection.rtl : TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            strings.connectTitle,
            style: TextStyle(
                fontSize: 23,
                height: 1.4,
                fontWeight: FontWeight.w900,
                color: p.text),
          ),
          const SizedBox(height: 12),
          Container(
            height: 62,
            padding: const EdgeInsetsDirectional.fromSTEB(6, 7, 7, 7),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.turquoise.withOpacity(.55)),
            ),
            child: Row(children: [
              Expanded(child: field),
              _IconAction(Icons.content_paste_go_rounded,
                  strings.pasteAndConnect, onPaste),
              const SizedBox(width: 8),
              SizedBox(
                width: 132,
                child: SabiButton(
                    label: strings.connect,
                    onTap: onConnect,
                    filled: true,
                    height: 46),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(builder: (context, box) {
            final stacked = box.maxWidth < 700;
            return Row(children: [
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0) SizedBox(width: stacked ? 8 : 10),
                Expanded(child: _ActionTile(actions[i], stacked: stacked)),
              ],
            ]);
          }),
        ],
      ),
    );
  }
}

class _ActionTile extends StatefulWidget {
  const _ActionTile(this.action, {this.stacked = false});

  final SabiAction action;
  final bool stacked;

  @override
  State<_ActionTile> createState() => _ActionTileState();
}

class _ActionTileState extends State<_ActionTile> {
  bool _hot = false;
  Offset _at = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onHover: (v) => setState(() => _hot = v),
        onFocusChange: (v) => setState(() => _hot = v),
        onTapDown: (d) => _at = d.globalPosition,
        onTap: () {
          if (_at == Offset.zero) {
            final box = context.findRenderObject() as RenderBox;
            _at = box.localToGlobal(box.size.bottomLeft(Offset.zero));
          }
          widget.action.onTap(_at);
          _at = Offset.zero;
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          height: widget.stacked ? 62 : 48,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: _hot ? p.raised : p.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _hot ? p.turquoise : p.line),
          ),
          child: Flex(
            direction: widget.stacked ? Axis.vertical : Axis.horizontal,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.action.icon, size: 19, color: p.turquoise),
              SizedBox(width: 8, height: widget.stacked ? 4 : 0),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(widget.action.label,
                      maxLines: 1,
                      style: TextStyle(
                          fontSize: widget.stacked ? 12.5 : 13.5,
                          height: 1.4,
                          color: p.text)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
