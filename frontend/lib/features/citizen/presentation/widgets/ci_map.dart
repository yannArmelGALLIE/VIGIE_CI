import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../../core/design/figures.dart';
import '../../../../core/design/tokens.dart';

/// Une ville de la carte de la planche 2, avec sa position dans le repère
/// 350 × 340 du dessin et les valeurs de démonstration de la maquette.
class MapCity {
  const MapCity({
    required this.name,
    required this.x,
    required this.y,
    required this.level,
    required this.reports,
    required this.labelX,
    required this.labelY,
    required this.labelAnchor,
  });

  final String name;
  final double x;
  final double y;

  /// 1 = faible, 2 = modéré (valeurs de démonstration de la maquette).
  final int level;
  final int reports;
  final double labelX;
  final double labelY;
  final TextAlign labelAnchor;

  static const all = <MapCity>[
    MapCity(
      name: 'Abidjan',
      x: 265,
      y: 177.1,
      level: 1,
      reports: 4,
      labelX: 267,
      labelY: 193.1,
      labelAnchor: TextAlign.center,
    ),
    MapCity(
      name: 'Yamoussoukro',
      x: 195.9,
      y: 147.5,
      level: 1,
      reports: 3,
      labelX: 185.9,
      labelY: 159.5,
      labelAnchor: TextAlign.end,
    ),
    MapCity(
      name: 'Bouaké',
      x: 199.2,
      y: 124.3,
      level: 2,
      reports: 11,
      labelX: 209.2,
      labelY: 121.3,
      labelAnchor: TextAlign.start,
    ),
    MapCity(
      name: 'Korhogo',
      x: 157.1,
      y: 83.4,
      level: 1,
      reports: 2,
      labelX: 167.1,
      labelY: 86.4,
      labelAnchor: TextAlign.start,
    ),
    MapCity(
      name: 'San-Pédro',
      x: 154.3,
      y: 206.9,
      level: 2,
      reports: 7,
      labelX: 144.3,
      labelY: 209.9,
      labelAnchor: TextAlign.end,
    ),
  ];
}

/// Carte de surveillance de l'accueil : fond dessiné, flux animés, marqueurs
/// pulsés, pastilles translucides et sélection d'une ville.
class CiMapSection extends StatefulWidget {
  const CiMapSection({super.key});

  @override
  State<CiMapSection> createState() => _CiMapSectionState();
}

class _CiMapSectionState extends State<CiMapSection>
    with SingleTickerProviderStateMixin {
  static const _designWidth = 350.0;
  static const _designHeight = 340.0;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  MapCity _selected = MapCity.all.first;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = (constraints.maxWidth - 8) / _designWidth;
      final height = _designHeight * scale;
      return Container(
        height: height,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment(-0.74, -1),
            end: Alignment(0.74, 1),
            colors: [Color(0xFFE4F6EA), Color(0xFFF6FBF7), Color(0xFFFFF1E2)],
            stops: [0, 0.55, 1],
          ),
          borderRadius: BorderRadius.circular(32),
          boxShadow: VigieShadows.map,
        ),
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          label: 'Carte de surveillance sanitaire',
          child: Stack(
            children: [
              Positioned.fill(child: _GridOverlay(step: 24 * scale)),
              Positioned(
                left: 4 * scale,
                top: 0,
                child: SizedBox(
                  width: _designWidth * scale,
                  height: height,
                  child: Transform.scale(
                    scale: scale,
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: _designWidth,
                      height: _designHeight,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: VigieFigure.asset(
                              'map_ci',
                              width: _designWidth,
                              height: _designHeight,
                            ),
                          ),
                          Positioned.fill(
                            child: AnimatedBuilder(
                              animation: _controller,
                              builder: (context, _) => CustomPaint(
                                painter: _MapOverlayPainter(
                                  elapsed:
                                      _controller.value *
                                      _controller.duration!.inMilliseconds /
                                      1000,
                                  selected: _selected,
                                ),
                              ),
                            ),
                          ),
                          for (final city in MapCity.all)
                            _CityLabel(city: city),
                          for (final city in MapCity.all)
                            Positioned(
                              left: city.x - 22,
                              top: city.y - 22,
                              child: Semantics(
                                button: true,
                                selected: city == _selected,
                                label: 'Voir ${city.name}',
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => setState(() => _selected = city),
                                  child: const SizedBox(width: 44, height: 44),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 14,
                top: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _LivePill(),
                    const SizedBox(height: 6),
                    // Nombre de villes présentes sur la carte de démonstration.
                    _StatPill(
                      value: '${MapCity.all.length}',
                      label: 'zones couvertes',
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 14,
                top: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _StatPill(
                      value: '${_selected.reports}',
                      label: 'signalements · 7 j',
                    ),
                    const SizedBox(height: 6),
                    const _StatPill(value: '0', label: 'foyer confirmé'),
                  ],
                ),
              ),
              Positioned(
                left: 14,
                bottom: 14,
                child: _RiskCard(city: _selected),
              ),
              Positioned(
                right: 16,
                bottom: 16,
                child: Text(
                  'Touchez une ville',
                  style: vigieText(
                    family: VigieFonts.inter,
                    size: 10,
                    weight: FontWeight.w600,
                    color: VigieColors.slateAlt,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Quadrillage estompé au centre, comme le masque radial de la maquette.
class _GridOverlay extends StatelessWidget {
  const _GridOverlay({required this.step});

  final double step;

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (bounds) => const RadialGradient(
      center: Alignment.center,
      radius: 0.78,
      colors: [Colors.black, Colors.black, Colors.transparent],
      stops: [0, 0.45, 1],
    ).createShader(bounds),
    child: CustomPaint(painter: _GridPainter(step: step)),
  );
}

class _GridPainter extends CustomPainter {
  const _GridPainter({required this.step});

  final double step;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x0F157A35)
      ..strokeWidth = 1;
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => oldDelegate.step != step;
}

/// Liens animés entre les villes, marqueurs pulsés et repère de sélection.
class _MapOverlayPainter extends CustomPainter {
  const _MapOverlayPainter({required this.elapsed, required this.selected});

  final double elapsed;
  final MapCity selected;

  static final _links = <(Offset, Offset, Offset, double)>[
    (
      const Offset(157.1, 83.4),
      const Offset(178.1, 85.8),
      const Offset(199.2, 124.3),
      1.10,
    ),
    (
      const Offset(199.2, 124.3),
      const Offset(197.6, 125.9),
      const Offset(195.9, 147.5),
      1.25,
    ),
    (
      const Offset(195.9, 147.5),
      const Offset(230.4, 142.3),
      const Offset(265.0, 177.1),
      1.40,
    ),
    (
      const Offset(154.3, 206.9),
      const Offset(209.7, 172.0),
      const Offset(265.0, 177.1),
      1.55,
    ),
    (
      const Offset(199.2, 124.3),
      const Offset(232.1, 122.7),
      const Offset(265.0, 177.1),
      1.70,
    ),
    (
      const Offset(195.9, 147.5),
      const Offset(175.1, 161.2),
      const Offset(154.3, 206.9),
      1.85,
    ),
  ];

  static Path _quad((Offset, Offset, Offset, double) link) => Path()
    ..moveTo(link.$1.dx, link.$1.dy)
    ..quadraticBezierTo(link.$2.dx, link.$2.dy, link.$3.dx, link.$3.dy);

  static Path _dash(Path source, double dash, double gap, double offset) {
    final result = Path();
    final period = dash + gap;
    for (final metric in source.computeMetrics()) {
      var distance = -(offset % period);
      while (distance < metric.length) {
        final start = distance < 0 ? 0.0 : distance;
        final end = distance + dash;
        if (end > 0) {
          result.addPath(
            metric.extractPath(start, end.clamp(0, metric.length)),
            Offset.zero,
          );
        }
        distance += period;
      }
    }
    return result;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Flux de données : tirets qui défilent le long des liaisons.
    for (final link in _links) {
      final path = _quad(link);
      final progress = (elapsed % link.$4) / link.$4;
      final dashed = _dash(path, 2.5, 4, progress * 13);
      canvas.drawPath(
        dashed,
        Paint()
          ..color = VigieColors.white
          ..strokeWidth = 1.1
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
    }

    // Points en déplacement sur trois liaisons.
    const dotPaths = <(int, double)>[(2, 2.3), (0, 2.9), (3, 3.5)];
    for (final (index, duration) in dotPaths) {
      final metric = _quad(_links[index]).computeMetrics().first;
      final tangent = metric.getTangentForOffset(
        (elapsed % duration) / duration * metric.length,
      );
      if (tangent != null) {
        canvas.drawCircle(
          tangent.position,
          2,
          Paint()..color = VigieColors.white,
        );
      }
    }

    // Anneaux pulsés des marqueurs (départs décalés de 0,45 s).
    for (var i = 0; i < MapCity.all.length; i++) {
      final city = MapCity.all[i];
      final begin = 0.45 * i;
      final phase = ((elapsed - begin) % 2.4) / 2.4;
      if (phase < 0) continue;
      final rx = ui.lerpDouble(4, 17, phase)!;
      final ry = ui.lerpDouble(2.2, 9.4, phase)!;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(city.x, city.y),
          width: rx * 2,
          height: ry * 2,
        ),
        Paint()
          ..color = VigieColors.white.withValues(alpha: 1 - phase)
          ..strokeWidth = 1.3
          ..style = PaintingStyle.stroke,
      );
    }

    // Repère de la ville sélectionnée.
    final beam = Rect.fromLTWH(selected.x - 1, selected.y - 34, 2, 34);
    canvas.drawRect(
      beam,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Color(0xE6F39200), Color(0x00F39200)],
        ).createShader(beam),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(selected.x, selected.y),
        width: 26,
        height: 14,
      ),
      Paint()
        ..color = VigieColors.orange
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke,
    );
    final target = Offset(selected.x, selected.y - 34);
    canvas.drawCircle(target, 3.4, Paint()..color = VigieColors.orange);
    canvas.drawCircle(
      target,
      3.4,
      Paint()
        ..color = VigieColors.white
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_MapOverlayPainter oldDelegate) =>
      oldDelegate.elapsed != elapsed || oldDelegate.selected != selected;
}

/// Nom de ville avec contour blanc, comme `paint-order="stroke"`.
class _CityLabel extends StatelessWidget {
  const _CityLabel({required this.city});

  final MapCity city;

  @override
  Widget build(BuildContext context) {
    final base = vigieText(
      family: VigieFonts.inter,
      size: 9.5,
      weight: FontWeight.w700,
      color: VigieColors.ink,
      height: 1,
    );
    final label = Stack(
      children: [
        Text(
          city.name,
          style: base.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3.2
              ..strokeJoin = StrokeJoin.round
              ..color = VigieColors.white,
          ),
        ),
        Text(city.name, style: base),
      ],
    );

    return Positioned(
      left: city.labelAnchor == TextAlign.start ? city.labelX : null,
      right: city.labelAnchor == TextAlign.end ? 350 - city.labelX : null,
      top: city.labelY - 9.5,
      child: city.labelAnchor == TextAlign.center
          ? Transform.translate(
              offset: const Offset(0, 0),
              child: UnconstrainedBox(child: label),
            )
          : label,
    );
  }
}

/// Pastille « En direct » avec le point qui pulse.
class _LivePill extends StatefulWidget {
  const _LivePill();

  @override
  State<_LivePill> createState() => _LivePillState();
}

class _LivePillState extends State<_LivePill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Glass(
    borderRadius: 999,
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    child: Row(
      children: [
        SizedBox(
          width: 8,
          height: 8,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => Transform.scale(
                  scale: ui.lerpDouble(1, 2.6, _controller.value)!,
                  child: Container(
                    decoration: BoxDecoration(
                      color: VigieColors.greenLight.withValues(
                        alpha: 0.8 * (1 - _controller.value),
                      ),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
              Container(
                decoration: const BoxDecoration(
                  color: VigieColors.greenLight,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 7),
        Text(
          'En direct',
          style: vigieText(
            family: VigieFonts.inter,
            size: 11.5,
            weight: FontWeight.w700,
            color: VigieColors.green,
          ),
        ),
      ],
    ),
  );
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => _Glass(
    borderRadius: 14,
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          value,
          style: vigieText(
            family: VigieFonts.montserrat,
            size: 16,
            weight: FontWeight.w800,
            color: VigieColors.ink,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: vigieText(
            family: VigieFonts.inter,
            size: 11.5,
            weight: FontWeight.w600,
            color: VigieColors.slate,
          ),
        ),
      ],
    ),
  );
}

class _RiskCard extends StatelessWidget {
  const _RiskCard({required this.city});

  final MapCity city;

  @override
  Widget build(BuildContext context) {
    final low = city.level == 1;
    final color = low ? VigieColors.green : const Color(0xFFB45309);
    final fill = low ? VigieColors.greenLight : VigieColors.orangeMid;
    return _Glass(
      borderRadius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: SizedBox(
        width: 144,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Niveau de risque · ${city.name}',
              style: vigieText(
                family: VigieFonts.inter,
                size: 11,
                weight: FontWeight.w600,
                color: VigieColors.slateAlt,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              low ? 'Faible' : 'Modéré',
              style: vigieText(
                family: VigieFonts.montserrat,
                size: 24,
                weight: FontWeight.w800,
                color: color,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 1; i <= 3; i++) ...[
                  if (i > 1) const SizedBox(width: 4),
                  Expanded(
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: i <= city.level ? fill : const Color(0x1A13254B),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Surface translucide des pastilles de la carte.
class _Glass extends StatelessWidget {
  const _Glass({
    required this.child,
    required this.borderRadius,
    required this.padding,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(borderRadius),
    child: BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 7, sigmaY: 7),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: VigieColors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(color: VigieColors.white.withValues(alpha: 0.95)),
          boxShadow: VigieShadows.glass,
        ),
        child: child,
      ),
    ),
  );
}
