import 'package:flutter/material.dart';

/// SABIDESK colours: ink blue, persimmon, mint and amber.
class SabiColors {
  SabiColors._();

  /// Dark enough for white text.
  static const accent = Color(0xFFDB4724);
  static const coral = Color(0xFFFF7452);
  static const mint = Color(0xFF3DF5C4);
  static const amber = Color(0xFFFFC24B);
  static const danger = Color(0xFFFF5D7A);

  static const inkDeep = Color(0xFF070B17);
  static const ink = Color(0xFF0C1224);
  static const inkRaised = Color(0xFF151D36);
  static const inkHover = Color(0xFF1E2848);
  static const inkLine = Color(0xFF2A365C);

  static const paper = Color(0xFFF1F0F7);
  static const paperRaised = Color(0xFFE7E6F2);
  static const paperLine = Color(0xFFD3D2E4);

  /// Two-colour facets behind the device cards, all fit for white text.
  static const facets = <(Color, Color)>[
    (Color(0xFFC43E3A), Color(0xFF6A1B4D)),
    (Color(0xFF2B62D9), Color(0xFF2A1F7A)),
    (Color(0xFF0B8174), Color(0xFF123B6B)),
    (Color(0xFF8A3FD1), Color(0xFF3A1A78)),
    (Color(0xFFB4570F), Color(0xFF6E1F3B)),
    (Color(0xFF1C7FA6), Color(0xFF2B2A7C)),
  ];
}

class SabiPalette {
  const SabiPalette({
    required this.dark,
    required this.page,
    required this.dock,
    required this.surface,
    required this.raised,
    required this.edge,
    required this.line,
    required this.text,
    required this.muted,
    required this.coral,
    required this.coralEdge,
    required this.onCoral,
    required this.mint,
    required this.amber,
    required this.danger,
  });

  final bool dark;
  final Color page;
  final Color dock;
  final Color surface;
  final Color raised;

  /// The visible side of anything that stands up from the page.
  final Color edge;
  final Color line;
  final Color text;
  final Color muted;
  final Color coral;
  final Color coralEdge;
  final Color onCoral;
  final Color mint;
  final Color amber;
  final Color danger;

  static const night = SabiPalette(
    dark: true,
    page: SabiColors.ink,
    dock: SabiColors.inkDeep,
    surface: SabiColors.inkRaised,
    raised: SabiColors.inkHover,
    edge: Color(0xFF050812),
    line: SabiColors.inkLine,
    text: Color(0xFFF0F2FF),
    muted: Color(0xFF9CA7CC),
    coral: SabiColors.coral,
    coralEdge: Color(0xFFA33013),
    onCoral: Color(0xFF240A02),
    mint: SabiColors.mint,
    amber: SabiColors.amber,
    danger: SabiColors.danger,
  );

  static const day = SabiPalette(
    dark: false,
    page: SabiColors.paper,
    dock: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    raised: SabiColors.paperRaised,
    edge: Color(0xFFC4C2DB),
    line: SabiColors.paperLine,
    text: Color(0xFF171B35),
    muted: Color(0xFF5B6088),
    coral: SabiColors.accent,
    coralEdge: Color(0xFF8C260C),
    onCoral: Colors.white,
    mint: Color(0xFF00806A),
    amber: Color(0xFF9A5B00),
    danger: Color(0xFFC0264A),
  );

  static SabiPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? night : day;
}
