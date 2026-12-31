import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'sabi_gem.dart';
import 'sabi_palette.dart';
import 'sabi_strings.dart';

export 'sabi_gem.dart';
export 'sabi_palette.dart';
export 'sabi_strings.dart';

// Nothing in this file talks to Rust, so tests can draw it on any machine.

TextDirection sabiDirection(SabiStrings s) =>
    s.fa ? TextDirection.rtl : TextDirection.ltr;

/// Keeps the groups of an ID in order inside a Persian page.
TextDirection sabiTextDirection(String text) =>
    RegExp('[\\u0590-\\u08FF]').hasMatch(text)
        ? TextDirection.rtl
        : TextDirection.ltr;

/// A 3D emoji. Drawn from a picture, because Windows only has flat ones.
class SabiEmoji extends StatelessWidget {
  const SabiEmoji(this.emoji, {Key? key, this.size = 18}) : super(key: key);

  final String emoji;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Image.asset(
          asset,
          width: size * 1.3,
          height: size * 1.3,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => Text(emoji,
              textDirection: TextDirection.ltr,
              style: TextStyle(fontSize: size, height: 1.15)),
        ),
      );

  /// Named after the code points, without the "draw me in colour" mark.
  String get asset =>
      'assets/emoji/${emoji.runes.where((r) => r != 0xFE0F).map((r) => r.toRadixString(16)).join('-')}.png';
}

/// Something solid that stands [depth] above the page and sinks when pressed.
/// Works with the mouse, touch and the keyboard.
class SabiKey extends StatefulWidget {
  const SabiKey({
    Key? key,
    required this.child,
    this.onTap,
    this.onTapAt,
    this.tooltip,
    this.semanticLabel,
    this.face,
    this.hoverFace,
    this.edge,
    this.border,
    this.depth = 4,
    this.radius = 14,
    this.padding = EdgeInsets.zero,
    this.selected = false,
    this.hug = false,
  }) : super(key: key);

  final Widget child;
  final VoidCallback? onTap;

  /// Like [onTap], with the pointer position for menus.
  final void Function(Offset position)? onTapAt;
  final String? tooltip;
  final String? semanticLabel;
  final Color? face;
  final Color? hoverFace;
  final Color? edge;
  final Color? border;
  final double depth;
  final double radius;
  final EdgeInsetsGeometry padding;

  /// Stays down.
  final bool selected;

  /// Only as wide as [child].
  final bool hug;

  @override
  State<SabiKey> createState() => _SabiKeyState();
}

class _SabiKeyState extends State<SabiKey> {
  bool _hot = false;
  bool _focused = false;
  bool _down = false;
  Offset? _at;

  bool get _enabled => widget.onTap != null || widget.onTapAt != null;

  void _fire() {
    if (!_enabled) return;
    var at = _at;
    if (at == null) {
      final box = context.findRenderObject() as RenderBox;
      at = box.localToGlobal(box.size.bottomLeft(Offset.zero));
    }
    _at = null;
    widget.onTap?.call();
    widget.onTapAt?.call(at);
  }

  void _press(bool v) {
    if (mounted && _enabled && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    final face = widget.face ?? p.surface;
    final hover = widget.hoverFace ?? p.raised;
    final sunk = _down || widget.selected ? widget.depth * .75 : 0.0;
    Widget body = AnimatedContainer(
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      margin: EdgeInsets.only(top: sunk, bottom: widget.depth - sunk),
      padding: widget.padding,
      decoration: BoxDecoration(
        color: (_hot || _focused) && _enabled ? hover : face,
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(
            color: _focused ? p.coral : widget.border ?? p.line,
            width: _focused ? 1.6 : 1),
        boxShadow: [
          BoxShadow(
              color: widget.edge ?? p.edge,
              offset: Offset(0, widget.depth - sunk)),
        ],
      ),
      child: Center(widthFactor: widget.hug ? 1 : null, child: widget.child),
    );
    if (_enabled) {
      body = FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) => setState(() => _hot = v),
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent:
              CallbackAction<ActivateIntent>(onInvoke: (_) => _fire()),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            _at = d.globalPosition;
            _press(true);
          },
          onTapUp: (_) => _press(false),
          onTapCancel: () => _press(false),
          onTap: _fire,
          child: body,
        ),
      );
    }
    body = Semantics(
      button: _enabled,
      enabled: _enabled,
      selected: widget.selected,
      label: widget.semanticLabel ?? widget.tooltip,
      child: body,
    );
    final tip = widget.tooltip;
    return tip == null
        ? body
        : Tooltip(
            message: tip,
            waitDuration: const Duration(milliseconds: 350),
            excludeFromSemantics: true,
            child: body);
  }
}

/// A square key with one emoji on it.
class SabiEmojiKey extends StatelessWidget {
  const SabiEmojiKey(this.emoji, this.label, this.onTap,
      {Key? key, this.size = 36, this.selected = false, this.text})
      : super(key: key);

  final String emoji;
  final String label;
  final VoidCallback onTap;
  final double size;
  final bool selected;

  /// Letters instead of an emoji.
  final String? text;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    return SizedBox(
      width: size,
      height: size + 3,
      child: SabiKey(
        onTap: onTap,
        tooltip: label,
        depth: 3,
        radius: size * .32,
        selected: selected,
        face: selected ? p.raised : null,
        border: selected ? p.coral : null,
        child: text == null
            ? SabiEmoji(emoji, size: size * .44)
            : Text(text!,
                style: TextStyle(
                    fontSize: size * .32,
                    height: 1.2,
                    fontWeight: FontWeight.w900,
                    color: p.text)),
      ),
    );
  }
}

class SabiButton extends StatelessWidget {
  const SabiButton({
    Key? key,
    required this.label,
    required this.onTap,
    this.emoji,
    this.filled = false,
    this.height = 44,
  }) : super(key: key);

  final String label;
  final VoidCallback? onTap;
  final String? emoji;
  final bool filled;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    return Opacity(
      opacity: onTap == null ? .5 : 1,
      child: SizedBox(
        height: height,
        child: SabiKey(
          onTap: onTap,
          semanticLabel: label,
          depth: filled ? 5 : 4,
          radius: height * .32,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          face: filled ? p.coral : null,
          hoverFace: filled ? Color.lerp(p.coral, Colors.white, .18) : null,
          edge: filled ? p.coralEdge : null,
          border: filled ? Color.lerp(p.coral, Colors.white, .3) : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (emoji != null) ...[
                SabiEmoji(emoji!, size: 16),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: ExcludeSemantics(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 14,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                          color: filled ? p.onCoral : p.text)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A card that leans towards the pointer.
class SabiTilt extends StatefulWidget {
  const SabiTilt({Key? key, required this.child, this.strength = .16})
      : super(key: key);

  final Widget child;
  final double strength;

  @override
  State<SabiTilt> createState() => _SabiTiltState();
}

class _SabiTiltState extends State<SabiTilt> {
  Offset _lean = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.of(context).disableAnimations;
    return MouseRegion(
      onHover: (e) {
        final size = context.size;
        if (still || size == null || size.isEmpty) return;
        final next = Offset(
            (e.localPosition.dx / size.width - .5).clamp(-.5, .5),
            (e.localPosition.dy / size.height - .5).clamp(-.5, .5));
        if ((next - _lean).distance > .03) setState(() => _lean = next);
      },
      onExit: (_) => setState(() => _lean = Offset.zero),
      child: TweenAnimationBuilder<Offset>(
        tween: Tween(end: _lean),
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        child: widget.child,
        builder: (_, v, child) => Transform(
          alignment: Alignment.center,
          transform: v == Offset.zero
              ? Matrix4.identity()
              : (Matrix4.identity()
                ..setEntry(3, 2, .0012)
                ..rotateX(-v.dy * widget.strength * 2)
                ..rotateY(v.dx * widget.strength * 2)),
          child: child,
        ),
      ),
    );
  }
}

/// A slab: a panel with a visible lower edge.
class SabiSlab extends StatelessWidget {
  const SabiSlab({
    Key? key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.depth = 6,
    this.accent,
  }) : super(key: key);

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double depth;

  /// Tints the top left corner.
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    return Container(
      margin: EdgeInsets.only(bottom: depth),
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart
              .resolve(Directionality.of(context)),
          end: AlignmentDirectional.bottomEnd
              .resolve(Directionality.of(context)),
          colors: [
            Color.alphaBlend((accent ?? p.surface).withOpacity(.20), p.surface),
            p.surface,
            p.surface,
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.line),
        boxShadow: [
          BoxShadow(color: p.edge, offset: Offset(0, depth)),
          BoxShadow(
              color: Colors.black.withOpacity(p.dark ? .35 : .08),
              offset: Offset(0, depth + 8),
              blurRadius: 18),
        ],
      ),
      child: child,
    );
  }
}

class SabiDockItem {
  const SabiDockItem(this.emoji, this.label, this.onTap,
      {this.selected = false, this.text});

  final String emoji;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final String? text;
}

/// The slim bar at the leading edge of the window.
class SabiDock extends StatelessWidget {
  const SabiDock({Key? key, required this.items, required this.tail})
      : super(key: key);

  static const width = 68.0;

  final List<SabiDockItem> items;
  final List<SabiDockItem> tail;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    Widget key(SabiDockItem i) => Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: SabiEmojiKey(i.emoji, i.label, i.onTap,
              size: 42, selected: i.selected, text: i.text),
        );
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: p.dock,
        border: BorderDirectional(end: BorderSide(color: p.line)),
      ),
      child: CustomScrollView(slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Column(children: [
            const SizedBox(height: 14),
            const Tooltip(message: 'SABIDESK', child: SabiMark(size: 42)),
            const SizedBox(height: 16),
            for (final i in items) key(i),
            const Spacer(),
            for (final i in tail) key(i),
            const SizedBox(height: 5),
          ]),
        ),
      ]),
    );
  }
}

enum SabiStatus { online, connecting, offline, stopped }

/// Digits of the ID as keycaps. Tapping copies.
class SabiKeycaps extends StatelessWidget {
  const SabiKeycaps(
      {Key? key, required this.text, required this.label, required this.onTap})
      : super(key: key);

  final String text;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    final shown = text.isEmpty ? '···' : text;
    return Semantics(
      button: true,
      label: '$label $text',
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        waitDuration: const Duration(milliseconds: 350),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: onTap,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart
                  .resolve(Directionality.of(context)),
              child: Row(
                textDirection: TextDirection.ltr,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final c in shown.split(''))
                    if (c == ' ')
                      const SizedBox(width: 9)
                    else
                      Container(
                        width: 33,
                        height: 42,
                        margin: const EdgeInsets.fromLTRB(2, 0, 2, 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: p.dark
                                ? const [Color(0xFF34406E), Color(0xFF222B50)]
                                : const [Colors.white, Color(0xFFECEBF7)],
                          ),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                              color: p.dark
                                  ? const Color(0xFF46548A)
                                  : p.line),
                          boxShadow: [
                            BoxShadow(
                                color: p.dark
                                    ? const Color(0xFF0A0F22)
                                    : p.edge,
                                offset: const Offset(0, 5)),
                          ],
                        ),
                        child: Text(c,
                            style: TextStyle(
                                fontSize: 23,
                                height: 1.2,
                                fontWeight: FontWeight.w900,
                                color: p.text)),
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Who this computer is, and whether it can be reached.
class ThisComputerCard extends StatelessWidget {
  const ThisComputerCard({
    Key? key,
    required this.strings,
    required this.id,
    required this.password,
    required this.status,
    required this.since,
    required this.onCopyId,
    required this.onCopyInvite,
    required this.onStartService,
    this.onCopyPassword,
    this.onNewPassword,
    this.onPasswordSettings,
  }) : super(key: key);

  final SabiStrings strings;
  final String id;
  final String password;
  final SabiStatus status;

  /// When [status] last changed.
  final DateTime since;
  final VoidCallback onCopyId;
  final VoidCallback onCopyInvite;
  final VoidCallback onStartService;
  final VoidCallback? onCopyPassword;
  final VoidCallback? onNewPassword;
  final VoidCallback? onPasswordSettings;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    final (light, deep) = switch (status) {
      SabiStatus.online => (SabiColors.mint, const Color(0xFF06566B)),
      SabiStatus.connecting ||
      SabiStatus.offline =>
        (SabiColors.amber, const Color(0xFF8E3412)),
      SabiStatus.stopped => (p.danger, const Color(0xFF5A1030)),
    };
    Widget gem(double size) => SabiGem(
          size: size,
          light: light,
          deep: deep,
          wire: status == SabiStatus.stopped,
          spinning: status == SabiStatus.connecting ||
              status == SabiStatus.offline,
        );
    return SabiSlab(
      accent: light,
      child: LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 440;
        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (wide)
              Text(strings.yourId,
                  style: TextStyle(fontSize: 13, height: 1.4, color: p.muted))
            else
              Row(children: [
                gem(54),
                const SizedBox(width: 10),
                Expanded(
                    child: _StatusText(
                        strings: strings,
                        status: status,
                        since: since,
                        start: true)),
              ]),
            SabiKeycaps(text: id, label: strings.copyId, onTap: onCopyId),
            _password(p),
            if (status == SabiStatus.stopped)
              SizedBox(
                width: double.infinity,
                child: SabiButton(
                    label: strings.startService,
                    emoji: '🔋',
                    filled: true,
                    onTap: onStartService),
              )
            else
              SizedBox(
                width: double.infinity,
                child: SabiButton(
                    label: strings.copyInvite,
                    emoji: '💌',
                    onTap: onCopyInvite),
              ),
          ],
        );
        if (!wide) return details;
        return Row(children: [
          SizedBox(
            width: 138,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                gem(126),
                const SizedBox(height: 2),
                _StatusText(strings: strings, status: status, since: since),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(child: details),
        ]);
      }),
    );
  }

  Widget _password(SabiPalette p) => Container(
        height: 44,
        padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 5, 0),
        decoration: BoxDecoration(
          color: p.page.withOpacity(p.dark ? .75 : 1),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: p.line),
        ),
        child: Row(children: [
          Tooltip(
              message: strings.password, child: const SabiEmoji('🔑', size: 15)),
          const SizedBox(width: 8),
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
                    fontSize: 18,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: p.amber,
                  ),
                ),
              ),
            ),
          ),
          if (onNewPassword != null)
            _tool('🎲', strings.newPassword, onNewPassword!),
          if (onCopyPassword != null)
            _tool('📋', strings.copyPassword, onCopyPassword!),
          if (onPasswordSettings != null)
            _tool('✏️', strings.passwordSettings, onPasswordSettings!),
        ]),
      );

  Widget _tool(String emoji, String label, VoidCallback onTap) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 5),
        child: SabiEmojiKey(emoji, label, onTap, size: 30),
      );
}

class _StatusText extends StatefulWidget {
  const _StatusText(
      {required this.strings,
      required this.status,
      required this.since,
      this.start = false});

  final SabiStrings strings;
  final SabiStatus status;
  final DateTime since;
  final bool start;

  @override
  State<_StatusText> createState() => _StatusTextState();
}

class _StatusTextState extends State<_StatusText> {
  Timer? _timer;
  String _shown = '';

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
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
    _timer?.cancel();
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
    final align = widget.start ? TextAlign.start : TextAlign.center;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: widget.start
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(title,
              maxLines: 1,
              style: TextStyle(
                  fontSize: 17,
                  height: 1.35,
                  fontWeight: FontWeight.w900,
                  color: p.text)),
        ),
        Text(hint,
            textAlign: align,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, height: 1.45, color: p.muted)),
      ],
    );
  }
}

class SabiAction {
  const SabiAction(this.emoji, this.label, this.onTap);

  final String emoji;
  final String label;

  /// Gets the pointer position, for actions that open a menu there.
  final void Function(Offset position) onTap;
}

/// Pick a computer and what to do with it.
class ConnectDeck extends StatelessWidget {
  const ConnectDeck({
    Key? key,
    required this.strings,
    required this.field,
    required this.onConnect,
    required this.onPaste,
    required this.actions,
    this.onSave,
  }) : super(key: key);

  final SabiStrings strings;
  final Widget field;
  final VoidCallback onConnect;
  final VoidCallback onPaste;
  final VoidCallback? onSave;
  final List<SabiAction> actions;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    return SabiSlab(
      accent: p.coral,
      child: LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 440;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(strings.connectTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: wide ? 20 : 17,
                    height: 1.4,
                    fontWeight: FontWeight.w900,
                    color: p.text)),
            Container(
              height: 54,
              padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 8, 0),
              decoration: BoxDecoration(
                color: p.page.withOpacity(p.dark ? .75 : 1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.coral.withOpacity(.65), width: 1.4),
              ),
              child: Row(children: [
                Expanded(child: field),
                SabiEmojiKey('📥', strings.pasteAndConnect, onPaste, size: 34),
                if (onSave != null) ...[
                  const SizedBox(width: 6),
                  SabiEmojiKey('⭐', strings.save, onSave!, size: 34),
                ],
              ]),
            ),
            SabiButton(
                label: strings.connect,
                emoji: '🚀',
                filled: true,
                height: 50,
                onTap: onConnect),
            SizedBox(
              height: wide ? 58 : 42,
              child: Row(children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 7),
                  Expanded(child: _tile(p, actions[i], wide)),
                ],
              ]),
            ),
          ],
        );
      }),
    );
  }

  Widget _tile(SabiPalette p, SabiAction a, bool wide) => SabiKey(
        onTapAt: a.onTap,
        tooltip: a.label,
        depth: 4,
        radius: 13,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: wide
            ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                SabiEmoji(a.emoji, size: 17),
                const SizedBox(height: 2),
                ExcludeSemantics(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(a.label,
                        maxLines: 1,
                        style: TextStyle(
                            fontSize: 12, height: 1.35, color: p.text)),
                  ),
                ),
              ])
            : SabiEmoji(a.emoji, size: 17),
      );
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
      padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 10, 8),
      decoration: BoxDecoration(
        color: Color.alphaBlend(p.amber.withOpacity(.12), p.surface),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.amber.withOpacity(.5)),
      ),
      child: Row(children: [
        const SabiEmoji('💡', size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title.isNotEmpty)
                Text(title,
                    style: TextStyle(
                        fontSize: 13.5,
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                        color: p.text)),
              if (body.isNotEmpty)
                Text(body,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style:
                        TextStyle(fontSize: 12, height: 1.5, color: p.muted)),
            ],
          ),
        ),
        if (help != null && onHelp != null) ...[
          const SizedBox(width: 10),
          SabiButton(label: help!, onTap: onHelp, height: 38),
        ],
        if (button.isNotEmpty && onTap != null) ...[
          const SizedBox(width: 10),
          SabiButton(label: button, onTap: onTap, filled: true, height: 40),
        ],
        if (onClose != null) ...[
          const SizedBox(width: 4),
          IconButton(
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            iconSize: 16,
            color: p.muted,
            splashRadius: 14,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
          ),
        ],
      ]),
    );
  }
}

enum SabiServer { own, public, iran, custom }

String sabiServerName(SabiStrings s, SabiServer v) => switch (v) {
      SabiServer.own => s.ownServer,
      SabiServer.public => s.publicServer,
      SabiServer.iran => s.iranServer,
      SabiServer.custom => s.customServer,
    };

/// Windows has no flag emoji, so this one is drawn.
class SabiIranFlag extends StatelessWidget {
  const SabiIranFlag({Key? key, this.width = 21}) : super(key: key);

  final double width;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: SizedBox(
          width: width,
          height: width * .66,
          child: Column(children: const [
            Expanded(child: ColoredBox(color: Color(0xFF239F40), child: _Fill())),
            Expanded(child: ColoredBox(color: Colors.white, child: _Fill())),
            Expanded(child: ColoredBox(color: Color(0xFFDA0000), child: _Fill())),
          ]),
        ),
      );
}

class _Fill extends StatelessWidget {
  const _Fill();

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

/// Own or public server, and one tick that switches to the Iran server.
class SabiServerPicker extends StatelessWidget {
  const SabiServerPicker({
    Key? key,
    required this.strings,
    required this.server,
    required this.onPick,
    required this.onIran,
    this.enabled = true,
  }) : super(key: key);

  final SabiStrings strings;
  final SabiServer server;
  final ValueChanged<SabiServer> onPick;
  final ValueChanged<bool> onIran;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    final iran = server == SabiServer.iran;
    Widget choice(SabiServer v, String emoji) => SizedBox(
          height: 34,
          child: SabiKey(
            onTap: enabled ? () => onPick(v) : null,
            semanticLabel: sabiServerName(strings, v),
            hug: true,
            selected: server == v,
            depth: 3,
            radius: 11,
            face: server == v ? p.raised : null,
            border: server == v ? p.mint : null,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              SabiEmoji(emoji, size: 13),
              const SizedBox(width: 7),
              ExcludeSemantics(
                child: Text(sabiServerName(strings, v),
                    style: TextStyle(fontSize: 12.5, height: 1.4, color: p.text)),
              ),
            ]),
          ),
        );
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        choice(SabiServer.own, '🏠'),
        choice(SabiServer.public, '🌍'),
        if (server == SabiServer.custom) choice(SabiServer.custom, '🧩'),
        SizedBox(
          height: 34,
          child: Tooltip(
            message: strings.iranHint,
            waitDuration: const Duration(milliseconds: 350),
            child: SabiKey(
              onTap: enabled ? () => onIran(!iran) : null,
              semanticLabel: strings.iranServer,
              hug: true,
              selected: iran,
              depth: 3,
              radius: 11,
              face: iran ? p.raised : null,
              border: iran ? p.mint : null,
              padding: const EdgeInsets.symmetric(horizontal: 11),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  width: 17,
                  height: 17,
                  decoration: BoxDecoration(
                    color: iran ? p.mint : Colors.transparent,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                        color: iran ? p.mint : p.muted, width: 1.5),
                  ),
                  child: iran
                      ? Icon(Icons.check_rounded,
                          size: 13,
                          color: p.dark ? SabiColors.inkDeep : Colors.white)
                      : null,
                ),
                const SizedBox(width: 8),
                const SabiIranFlag(),
                const SizedBox(width: 7),
                ExcludeSemantics(
                  child: Text(strings.iranServer,
                      style: TextStyle(
                          fontSize: 12.5, height: 1.4, color: p.text)),
                ),
              ]),
            ),
          ),
        ),
      ],
    );
  }
}

/// The bottom line: which server, and who is signed in.
class SabiFooter extends StatelessWidget {
  const SabiFooter({
    Key? key,
    required this.strings,
    required this.picker,
    this.account = '',
    this.onAccount,
  }) : super(key: key);

  final SabiStrings strings;
  final Widget picker;
  final String account;
  final VoidCallback? onAccount;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.dock,
        border: Border(top: BorderSide(color: p.line)),
      ),
      padding: const EdgeInsets.fromLTRB(18, 7, 18, 6),
      child: Row(children: [
        Expanded(child: picker),
        if (onAccount != null)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 190),
            child: SizedBox(
              height: 34,
              child: SabiKey(
                onTap: onAccount,
                semanticLabel: account.isEmpty ? strings.signIn : account,
                hug: true,
                depth: 3,
                radius: 11,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  SabiEmoji(account.isEmpty ? '🙂' : '😎', size: 13),
                  const SizedBox(width: 7),
                  Flexible(
                    child: ExcludeSemantics(
                      child: Text(account.isEmpty ? strings.signIn : account,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 12.5, height: 1.4, color: p.text)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Places the parts of the home page.
class SabiHomeLayout extends StatelessWidget {
  const SabiHomeLayout({
    Key? key,
    required this.strings,
    this.computer,
    required this.connect,
    required this.devices,
    required this.footer,
    this.notice,
  }) : super(key: key);

  final SabiStrings strings;

  /// Missing when this app only connects to others.
  final Widget? computer;
  final Widget connect;
  final Widget devices;
  final Widget footer;
  /// Brings its own space above.
  final Widget? notice;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final tall = box.maxHeight >= 640;
        final gap = box.maxWidth >= 900 ? 18.0 : 12.0;
        return Column(children: [
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(gap, gap, gap, 0),
              child: Column(children: [
                SizedBox(
                  height: tall ? 268 : 246,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (computer != null) ...[
                        Expanded(child: computer!),
                        SizedBox(width: gap),
                      ],
                      Expanded(child: connect),
                    ],
                  ),
                ),
                if (notice != null) notice!,
                const SizedBox(height: 14),
                Expanded(child: devices),
              ]),
            ),
          ),
          footer,
        ]);
      });
}

/// One tab above the device grid.
class SabiTabChip extends StatelessWidget {
  const SabiTabChip({
    Key? key,
    required this.emoji,
    required this.label,
    required this.selected,
    required this.onTap,
    this.compact = false,
  }) : super(key: key);

  final String emoji;
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    return SizedBox(
      height: 37,
      child: SabiKey(
        onTap: onTap,
        tooltip: compact && !selected ? label : null,
        semanticLabel: label,
        hug: true,
        selected: selected,
        depth: 3,
        radius: 12,
        face: selected ? p.coral : null,
        hoverFace: selected ? p.coral : null,
        edge: selected ? p.coralEdge : null,
        border: selected ? p.coral : null,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          SabiEmoji(emoji, size: 14),
          if (!compact || selected) ...[
            const SizedBox(width: 7),
            ExcludeSemantics(
              child: Text(label,
                  style: TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? p.onCoral : p.text)),
            ),
          ],
        ]),
      ),
    );
  }
}

/// The body of a device card: facets, a raised platform tile and the name.
class SabiDeviceFace extends StatelessWidget {
  const SabiDeviceFace({
    Key? key,
    required this.seed,
    required this.platform,
    required this.title,
    required this.online,
    this.subtitle = '',
    this.note = '',
    this.trailing,
    this.locked = false,
  }) : super(key: key);

  final String seed;
  final Widget platform;
  final String title;
  final String subtitle;
  final String note;
  final bool online;
  final Widget? trailing;

  /// A password is saved for this computer.
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final deco = FacetDecoration(seed, borderRadius: BorderRadius.circular(20));
    final deep = Color.lerp(deco.pair.$2, Colors.black, .45)!;
    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: deep, offset: const Offset(0, 5))],
      ),
      child: DecoratedBox(
        decoration: deco,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 6, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 50,
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.20),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withOpacity(.35)),
                    boxShadow: [
                      BoxShadow(
                          color: deep.withOpacity(.7),
                          offset: const Offset(0, 4)),
                    ],
                  ),
                  child: platform,
                ),
                const Spacer(),
                if (locked)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: SabiEmoji('🔑', size: 12),
                  ),
                SabiOnlineDot(online: online, margin: 6),
              ]),
              const Spacer(),
              Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 1,
                          textDirection: sabiTextDirection(title),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15,
                              height: 1.35,
                              fontWeight: FontWeight.w700,
                              color: Colors.white)),
                      if (subtitle.isNotEmpty)
                        Text(subtitle,
                            maxLines: 1,
                            textDirection: sabiTextDirection(subtitle),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 11.5,
                                height: 1.35,
                                color: Colors.white.withOpacity(.82))),
                      if (note.isNotEmpty)
                        Text(note,
                            maxLines: 1,
                            textDirection: sabiTextDirection(note),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 10.5,
                                height: 1.35,
                                color: Colors.white.withOpacity(.7))),
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class SabiOnlineDot extends StatelessWidget {
  const SabiOnlineDot({Key? key, required this.online, this.margin = 0})
      : super(key: key);

  final bool online;
  final double margin;

  @override
  Widget build(BuildContext context) => Container(
        width: 11,
        height: 11,
        margin: EdgeInsets.all(margin),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: online ? SabiColors.mint : Colors.white.withOpacity(.28),
          border: Border.all(color: Colors.black.withOpacity(.35), width: 1.5),
          boxShadow: online
              ? [
                  BoxShadow(
                      color: SabiColors.mint.withOpacity(.75), blurRadius: 9)
                ]
              : null,
        ),
      );
}

/// What an empty list says.
class SabiEmpty extends StatelessWidget {
  const SabiEmpty({
    Key? key,
    required this.emoji,
    required this.text,
    required this.direction,
    this.button,
    this.onTap,
  }) : super(key: key);

  final String emoji;
  final String text;
  final TextDirection direction;
  final String? button;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SabiEmoji(emoji, size: 40),
            const SizedBox(height: 8),
            // The direction keeps a Persian full stop at the end of its line.
            Text(text,
                textAlign: TextAlign.center,
                textDirection: direction,
                style: TextStyle(fontSize: 13.5, height: 1.7, color: p.muted)),
            if (button != null) ...[
              const SizedBox(height: 12),
              SabiButton(label: button!, onTap: onTap, filled: true),
            ],
          ]),
        ),
      ),
    );
  }
}

/// One choice in the installer or the settings that is on or off.
class SabiSwitchTile extends StatelessWidget {
  const SabiSwitchTile({
    Key? key,
    required this.emoji,
    required this.label,
    required this.value,
    required this.onChanged,
  }) : super(key: key);

  final String emoji;
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    return SizedBox(
      height: 72,
      child: SabiKey(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        semanticLabel: label,
        selected: value,
        depth: 4,
        radius: 16,
        face: value ? p.raised : null,
        border: value ? p.mint : null,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            SabiEmoji(emoji, size: 18),
            const SizedBox(width: 6),
            Icon(
                value
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 15,
                color: value ? p.mint : p.muted),
          ]),
          const SizedBox(height: 3),
          ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  maxLines: 1,
                  style:
                      TextStyle(fontSize: 12.5, height: 1.4, color: p.text)),
            ),
          ),
        ]),
      ),
    );
  }
}

/// The installer window.
class SabiSetupView extends StatelessWidget {
  const SabiSetupView({
    Key? key,
    required this.strings,
    required this.path,
    required this.busy,
    required this.enabled,
    required this.options,
    required this.onChangePath,
    required this.onInstall,
    required this.onCancel,
    required this.onLicence,
    this.onPortable,
    this.warning,
  }) : super(key: key);

  final SabiStrings strings;
  final String path;
  final bool busy;
  final bool enabled;

  /// Emoji, label, value and setter.
  final List<(String, String, bool, ValueChanged<bool>)> options;
  final VoidCallback onChangePath;
  final VoidCallback onInstall;
  final VoidCallback? onCancel;
  final VoidCallback onLicence;
  final VoidCallback? onPortable;
  final Widget? warning;

  @override
  Widget build(BuildContext context) {
    final p = SabiPalette.of(context);
    return Directionality(
      textDirection: sabiDirection(strings),
      child: LayoutBuilder(builder: (context, box) {
        final hero = box.maxWidth >= 640;
        return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (hero) SizedBox(width: min(290, box.maxWidth * .38), child: _hero(p)),
          Expanded(child: _form(context, p)),
        ]);
      }),
    );
  }

  Widget _hero(SabiPalette p) => DecoratedBox(
        decoration: const FacetDecoration('SABIDESK setup',
            colors: (Color(0xFF38206E), Color(0xFF0B1030))),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(children: [
            const Spacer(),
            SabiGem(
              size: 190,
              light: SabiColors.amber,
              deep: const Color(0xFFB3193F),
              spinning: busy,
            ),
            const SizedBox(height: 6),
            const Text('SABIDESK',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                    fontSize: 27,
                    height: 1.3,
                    letterSpacing: 2.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white)),
            const Spacer(),
            for (final (emoji, text) in strings.setupPoints)
              Padding(
                padding: const EdgeInsets.only(top: 9),
                child: Row(children: [
                  SabiEmoji(emoji, size: 16),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(text,
                        style: const TextStyle(
                            fontSize: 13, height: 1.4, color: Colors.white)),
                  ),
                ]),
              ),
          ]),
        ),
      );

  Widget _form(BuildContext context, SabiPalette p) => CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(strings.setupTitle,
                      style: TextStyle(
                          fontSize: 25,
                          height: 1.4,
                          fontWeight: FontWeight.w900,
                          color: p.text)),
                  Text(strings.setupBody,
                      style: TextStyle(
                          fontSize: 13.5, height: 1.6, color: p.muted)),
                  const SizedBox(height: 18),
                  Text(strings.setupFolder,
                      style: TextStyle(
                          fontSize: 12.5, height: 1.5, color: p.muted)),
                  const SizedBox(height: 5),
                  Row(children: [
                    Expanded(
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.centerLeft,
                        decoration: BoxDecoration(
                          color: p.dock,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: p.line),
                        ),
                        child: Text(path,
                            textDirection: TextDirection.ltr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 13, height: 1.3, color: p.text)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SabiButton(
                        label: strings.setupChange,
                        emoji: '📁',
                        onTap: enabled ? onChangePath : null),
                  ]),
                  if (warning != null) warning!,
                  const SizedBox(height: 16),
                  Row(children: [
                    for (var i = 0; i < options.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(
                        child: SabiSwitchTile(
                          emoji: options[i].$1,
                          label: options[i].$2,
                          value: options[i].$3,
                          onChanged: enabled ? options[i].$4 : null,
                        ),
                      ),
                    ],
                  ]),
                  const SizedBox(height: 14),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: onLicence,
                      style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const SabiEmoji('📜', size: 14),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(strings.setupLicence,
                              style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.4,
                                  decoration: TextDecoration.underline,
                                  color: p.muted)),
                        ),
                      ]),
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(height: 10),
                  // Not Offstage: a hidden bar would keep repainting.
                  SizedBox(
                    height: 5,
                    child: busy
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                                color: p.coral, backgroundColor: p.line))
                        : null,
                  ),
                  const SizedBox(height: 10),
                  SabiButton(
                      label: busy ? strings.setupBusy : strings.setupGo,
                      emoji: '🚀',
                      filled: true,
                      height: 54,
                      onTap: enabled ? onInstall : null),
                  const SizedBox(height: 8),
                  Row(children: [
                    if (onPortable != null) ...[
                      Expanded(
                        child: SabiButton(
                            label: strings.setupPortable,
                            onTap: enabled ? onPortable : null),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: SabiButton(
                          label: strings.cancel,
                          onTap: onCancel),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ],
      );
}

/// Margins that follow the reading direction: left is where a line starts.
extension SabiMargin on Widget {
  Widget lineMargin(
          {double left = 0, double top = 0, double right = 0, double bottom = 0}) =>
      Container(
          margin: EdgeInsetsDirectional.only(
              start: left, top: top, end: right, bottom: bottom),
          child: this);
}
