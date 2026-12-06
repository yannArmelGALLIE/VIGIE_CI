import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Rend une icône au trait en reprenant littéralement le tracé SVG de la
/// maquette, pour éviter toute approximation de forme.
class StrokeIcon extends StatelessWidget {
  const StrokeIcon(
    this.paths, {
    required this.size,
    required this.color,
    this.strokeWidth = 2,
    super.key,
  });

  final String paths;
  final double size;
  final Color color;
  final double strokeWidth;

  static String _hex(Color color) {
    final value = color.toARGB32() & 0xFFFFFF;
    return '#${value.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) => SvgPicture.string(
    '<svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" '
    'viewBox="0 0 24 24" fill="none" stroke="${_hex(color)}" '
    'stroke-width="$strokeWidth" stroke-linecap="round" '
    'stroke-linejoin="round">$paths</svg>',
    width: size,
    height: size,
  );
}

/// Tracés repris un à un des planches de la maquette.
abstract final class VigiePaths {
  static const chevronLeft = '<path d="m15 18-6-6 6-6"/>';
  static const chevronLeftAlt = '<path d="M15 18l-6-6 6-6"/>';
  static const chevronRight = '<path d="M9 18l6-6-6-6"/>';
  static const chevronDown = '<path d="m6 9 6 6 6-6"/>';
  static const arrowRightWide = '<path d="M5 12h14M13 6l6 6-6 6"/>';
  static const arrowRight = '<path d="M5 12h14"/><path d="m12 5 7 7-7 7"/>';
  static const search =
      '<circle cx="11" cy="11" r="7"/><path d="M21 21l-4.3-4.3"/>';
  static const lockSmall =
      '<rect x="5" y="11" width="14" height="10" rx="2"/>'
      '<path d="M8 11V7a4 4 0 0 1 8 0v4"/>';
  static const lockBadge =
      '<rect width="18" height="11" x="3" y="11" rx="2" ry="2"/>'
      '<path d="M7 11V7a5 5 0 0 1 10 0v4"/>';
  static const mapPin =
      '<path d="M20 10c0 4.993-5.539 10.193-7.399 11.799a1 1 0 0 1-1.202 0'
      'C9.539 20.193 4 14.993 4 10a8 8 0 0 1 16 0"/>'
      '<circle cx="12" cy="10" r="3"/>';
  static const mapPinSimple =
      '<path d="M12 21s-7-6.2-7-12a7 7 0 0 1 14 0c0 5.8-7 12-7 12z"/>'
      '<circle cx="12" cy="9" r="2.5"/>';
  static const bell =
      '<path d="M10.268 21a2 2 0 0 0 3.464 0"/>'
      '<path d="M3.262 15.326A1 1 0 0 0 4 17h16a1 1 0 0 0 .74-1.673'
      'C19.41 13.956 18 12.499 18 8A6 6 0 0 0 6 8c0 4.499-1.411 5.956-2.738 7.326"/>';
  static const bellAlt =
      '<path d="M18 8a6 6 0 0 0-12 0c0 7-3 9-3 9h18s-3-2-3-9"/>'
      '<path d="M13.7 21a2 2 0 0 1-3.4 0"/>';
  static const home =
      '<path d="M15 21v-8a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v8"/>'
      '<path d="M3 10a2 2 0 0 1 .709-1.528l7-5.999a2 2 0 0 1 2.582 0l7 5.999'
      'A2 2 0 0 1 21 10v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>';
  static const homeAlt =
      '<path d="M3 11l9-7 9 7v9a1 1 0 0 1-1 1h-5v-6h-6v6H4a1 1 0 0 1-1-1z"/>';
  static const chat =
      '<path d="M7.9 20A9 9 0 1 0 4 16.1L2 22Z"/><path d="M8 12h.01"/>'
      '<path d="M12 12h.01"/><path d="M16 12h.01"/>';
  static const plus = '<path d="M5 12h14"/><path d="M12 5v14"/>';
  static const minus = '<path d="M5 12h14"/>';
  static const plusCircle =
      '<circle cx="12" cy="12" r="9"/><path d="M12 8v8M8 12h8"/>';
  static const user =
      '<path d="M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2"/>'
      '<circle cx="12" cy="7" r="4"/>';
  static const gear =
      '<circle cx="12" cy="12" r="3"/>'
      '<path d="M12 2v3M12 19v3M4.2 4.2l2.1 2.1M17.7 17.7l2.1 2.1M2 12h3'
      'M19 12h3M4.2 19.8l2.1-2.1M17.7 6.3l2.1-2.1"/>';
  static const check = '<path d="M20 6 9 17l-5-5"/>';
  static const checkRound = '<path d="M5 12.5l4.5 4.5L19 7.5"/>';
  static const info =
      '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/>';
  static const infoSmall =
      '<circle cx="12" cy="12" r="9"/><path d="M12 16v-4M12 8h.01"/>';
  static const send = '<path d="m22 2-7 20-4-9-9-4Z"/><path d="M22 2 11 13"/>';
  static const phone =
      '<path d="M22 16.9v3a2 2 0 0 1-2.2 2 19.8 19.8 0 0 1-8.6-3.1 19.5 19.5 '
      '0 0 1-6-6A19.8 19.8 0 0 1 2.1 4.2 2 2 0 0 1 4.1 2h3a2 2 0 0 1 2 1.7c.1.9'
      '.4 1.8.7 2.7a2 2 0 0 1-.5 2.1L8 9.8a16 16 0 0 0 6 6l1.3-1.3a2 2 0 0 1 '
      '2.1-.4c.9.3 1.8.6 2.7.7a2 2 0 0 1 1.7 2z"/>';
  static const book =
      '<path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20V3H6.5A2.5 2.5 0 0 0 4 5.5z"/>'
      '<path d="M4 19.5A2.5 2.5 0 0 0 6.5 22H20v-5"/>';
  static const wifiOff =
      '<path d="M1 1l22 22M8.5 16.1a5 5 0 0 1 7 0M12 20h.01M5 12.5a10.9 10.9 '
      '0 0 1 5.2-2.4M16.7 11.1A10.9 10.9 0 0 1 19 12.5"/>';
  static const alertTriangle =
      '<path d="M12 9v4M12 17h.01"/>'
      '<path d="M10.3 3.9L1.8 18a2 2 0 0 0 1.7 3h17a2 2 0 0 0 1.7-3L13.7 3.9'
      'a2 2 0 0 0-3.4 0z"/>';
}
