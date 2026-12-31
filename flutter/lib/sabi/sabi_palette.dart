import 'package:flutter/material.dart';

/// SABIDESK colours: glazed turquoise and saffron on deep ink, taken from
/// Kashan star-and-cross tiles.
class SabiColors {
  SabiColors._();

  static const accent = Color(0xFF0E9C90);
  static const turquoise = Color(0xFF19C9B5);
  static const saffron = Color(0xFFF2B63C);
  static const pomegranate = Color(0xFFE5675B);

  static const inkDeep = Color(0xFF06181A);
  static const ink = Color(0xFF0A1F22);
  static const inkRaised = Color(0xFF0F2B2F);
  static const inkLine = Color(0xFF1E474B);

  static const porcelain = Color(0xFFF3F9F7);
  static const porcelainRaised = Color(0xFFE4F0ED);
  static const porcelainLine = Color(0xFFC9DDD9);

  /// Glazes behind the device cards. All dark enough for white text.
  static const glazes = <Color>[
    Color(0xFF0E6A66),
    Color(0xFF1D4F7C),
    Color(0xFF85560F),
    Color(0xFF7B2F3C),
    Color(0xFF37683C),
    Color(0xFF54468A),
  ];
}

class SabiPalette {
  const SabiPalette({
    required this.panelTop,
    required this.panelBottom,
    required this.page,
    required this.surface,
    required this.raised,
    required this.line,
    required this.text,
    required this.muted,
    required this.turquoise,
    required this.onTurquoise,
    required this.saffron,
    required this.danger,
    required this.lattice,
  });

  final Color panelTop;
  final Color panelBottom;
  final Color page;
  final Color surface;
  final Color raised;
  final Color line;
  final Color text;
  final Color muted;
  final Color turquoise;
  final Color onTurquoise;
  final Color saffron;
  final Color danger;
  final Color lattice;

  static const dark = SabiPalette(
    panelTop: Color(0xFF0D3337),
    panelBottom: SabiColors.inkDeep,
    page: SabiColors.ink,
    surface: SabiColors.inkRaised,
    raised: Color(0xFF16393D),
    line: SabiColors.inkLine,
    text: Color(0xFFEAF6F3),
    muted: Color(0xFF93B4B1),
    turquoise: SabiColors.turquoise,
    onTurquoise: Color(0xFF04211F),
    saffron: SabiColors.saffron,
    danger: SabiColors.pomegranate,
    lattice: Color(0xFF5FE0D0),
  );

  static const light = SabiPalette(
    panelTop: Color(0xFFCFE8E3),
    panelBottom: Color(0xFFEDF6F4),
    page: SabiColors.porcelain,
    surface: Colors.white,
    raised: SabiColors.porcelainRaised,
    line: SabiColors.porcelainLine,
    text: Color(0xFF0C2B2B),
    muted: Color(0xFF50706E),
    turquoise: Color(0xFF0A857A),
    onTurquoise: Colors.white,
    saffron: Color(0xFF9A6200),
    danger: Color(0xFFB93C31),
    lattice: Color(0xFF0A857A),
  );

  static SabiPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}
