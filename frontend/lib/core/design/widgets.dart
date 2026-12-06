import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'pulse.dart';
import 'stroke_icon.dart';
import 'tokens.dart';

/// Mot-logo « VIGIE CI » : vert avec « CI » en orange, suivi du tracé
/// cardiaque du logo. Les proportions du tracé sont celles du logotype :
/// une hauteur de 0,87 fois le corps du texte.
class VigieWordmark extends StatelessWidget {
  const VigieWordmark({required this.fontSize, this.pulse = true, super.key});

  final double fontSize;

  /// Le tracé peut être retiré là où la place manque.
  final bool pulse;

  @override
  Widget build(BuildContext context) {
    final text = Text.rich(
      TextSpan(
        children: const [
          TextSpan(text: 'VIGIE '),
          TextSpan(
            text: 'CI',
            style: TextStyle(color: VigieColors.orange),
          ),
        ],
        style: vigieText(
          family: VigieFonts.montserrat,
          size: fontSize,
          weight: FontWeight.w800,
          color: VigieColors.green,
          letterSpacing: -0.5,
        ),
      ),
    );
    if (!pulse) return text;

    return Semantics(
      label: 'VIGIE CI',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            text,
            SizedBox(width: 0.06 * fontSize),
            VigiePulse(height: 0.87 * fontSize),
          ],
        ),
      ),
    );
  }
}

/// Bouton principal : pilule à dégradé vert.
class VigieCta extends StatelessWidget {
  const VigieCta({
    required this.label,
    required this.onPressed,
    this.height = 58,
    this.fontSize = 18,
    this.fontFamily = VigieFonts.montserrat,
    this.fontWeight = FontWeight.w800,
    this.gradient = vigieCtaGradient,
    this.shadow,
    this.trailing,
    this.gap = 12,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final double fontSize;
  final String fontFamily;
  final FontWeight fontWeight;
  final Gradient gradient;
  final List<BoxShadow>? shadow;
  final Widget? trailing;
  final double gap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onPressed,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(999),
          boxShadow: shadow ?? VigieShadows.cta,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: vigieText(
                family: fontFamily,
                size: fontSize,
                weight: fontWeight,
                color: VigieColors.white,
              ),
            ),
            if (trailing != null) ...[SizedBox(width: gap), trailing!],
          ],
        ),
      ),
    ),
  );
}

/// Pastille circulaire du chevron des boutons « Continuer » des étapes.
class VigieCtaBadge extends StatelessWidget {
  const VigieCtaBadge({required this.paths, this.iconSize = 20, super.key});

  final String paths;
  final double iconSize;

  @override
  Widget build(BuildContext context) => Container(
    width: 36,
    height: 36,
    decoration: const BoxDecoration(
      color: Color(0x38FFFFFF),
      shape: BoxShape.circle,
    ),
    alignment: Alignment.center,
    child: StrokeIcon(
      paths,
      size: iconSize,
      color: VigieColors.white,
      strokeWidth: 2.8,
    ),
  );
}

/// Bouton rond blanc (retour, notifications).
class VigieRoundButton extends StatelessWidget {
  const VigieRoundButton({
    required this.paths,
    required this.onPressed,
    this.semanticLabel,
    this.size = 46,
    this.iconSize = 22,
    this.strokeWidth = 2.4,
    this.color = VigieColors.ink,
    this.shadow,
    super.key,
  });

  final String paths;
  final VoidCallback? onPressed;
  final String? semanticLabel;
  final double size;
  final double iconSize;
  final double strokeWidth;
  final Color color;
  final List<BoxShadow>? shadow;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semanticLabel,
    child: GestureDetector(
      onTap: onPressed,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: VigieColors.white,
          shape: BoxShape.circle,
          boxShadow: shadow ?? VigieShadows.chipStrong,
        ),
        alignment: Alignment.center,
        child: StrokeIcon(
          paths,
          size: iconSize,
          color: color,
          strokeWidth: strokeWidth,
        ),
      ),
    ),
  );
}

/// Encart d'information bleu. `bordered` reproduit la variante des planches
/// 5 et 7, sans bordure celle de la planche 4.
class VigieNote extends StatelessWidget {
  const VigieNote({
    required this.strong,
    required this.text,
    this.bordered = true,
    super.key,
  });

  final String strong;
  final String text;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    final style = vigieText(
      family: VigieFonts.montserrat,
      size: bordered ? 14 : 13.5,
      weight: FontWeight.w600,
      color: VigieColors.ink,
      height: bordered ? 1.4 : 1.45,
    );
    return Container(
      padding: EdgeInsets.all(bordered ? 14 : 16),
      decoration: BoxDecoration(
        color: bordered ? VigieColors.blueNoteAlt : VigieColors.blueNote,
        borderRadius: BorderRadius.circular(bordered ? 16 : 22),
        border: bordered ? Border.all(color: VigieColors.blueNoteBorder) : null,
      ),
      child: Row(
        crossAxisAlignment: bordered
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: bordered ? 1 : 0),
            child: StrokeIcon(
              bordered ? VigiePaths.infoSmall : VigiePaths.info,
              size: bordered ? 20 : 22,
              color: VigieColors.blue,
              strokeWidth: 2.2,
            ),
          ),
          SizedBox(width: bordered ? 10 : 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: strong,
                    style: style.copyWith(fontWeight: FontWeight.w800),
                  ),
                  TextSpan(text: text),
                ],
                style: style,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bandeau d'erreur rouge des étapes 1 et 2.
class VigieAlertBanner extends StatelessWidget {
  const VigieAlertBanner({
    required this.child,
    this.compact = false,
    super.key,
  });

  final Widget child;
  final bool compact;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: VigieColors.redSurface,
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );
}

/// Onglets de navigation des planches 6 et 8 (4 entrées).
enum VigieTab { home, report, prevention, settings }

class VigieBottomNav extends StatelessWidget {
  const VigieBottomNav({
    required this.current,
    required this.onSelect,
    super.key,
  });

  final VigieTab current;
  final ValueChanged<VigieTab> onSelect;

  static const _items = <VigieTab, (String, String)>{
    VigieTab.home: (VigiePaths.homeAlt, 'Accueil'),
    VigieTab.report: (VigiePaths.plusCircle, 'Signaler'),
    VigieTab.prevention: (VigiePaths.bellAlt, 'Prévention'),
    VigieTab.settings: (VigiePaths.gear, 'Paramètres'),
  };

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: VigieColors.white,
      border: Border(top: BorderSide(color: VigieColors.border)),
    ),
    padding: const EdgeInsets.only(left: 8, right: 8, top: 8, bottom: 20),
    child: Row(
      children: _items.entries
          .map((entry) {
            final active = entry.key == current;
            final (paths, label) = entry.value;
            return Expanded(
              child: Semantics(
                button: true,
                selected: active,
                child: GestureDetector(
                  onTap: () => onSelect(entry.key),
                  behavior: HitTestBehavior.opaque,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        StrokeIcon(
                          paths,
                          size: 24,
                          color: active ? VigieColors.green : VigieColors.slate,
                          strokeWidth: active ? 2.2 : 2,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          label,
                          style: vigieText(
                            family: VigieFonts.montserrat,
                            size: 11,
                            weight: active ? FontWeight.w800 : FontWeight.w600,
                            color: active
                                ? VigieColors.green
                                : VigieColors.slate,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          })
          .toList(growable: false),
    ),
  );
}

/// Entrées de la barre citoyenne.
enum VigieHomeTab { home, assistant, alerts, profile }

/// Barre translucide à 5 entrées de la planche 2, avec le bouton central
/// surélevé.
class VigieHomeNav extends StatelessWidget {
  const VigieHomeNav({
    required this.onHome,
    required this.onAssistant,
    required this.onReport,
    required this.onAlerts,
    required this.onProfile,
    this.current = VigieHomeTab.home,
    this.alerts = 0,
    super.key,
  });

  /// Nombre de messages non lus : la pastille ne s'allume que s'il y en a.
  final int alerts;

  /// Onglet affiché, pour que la barre montre où l'on se trouve.
  final VigieHomeTab current;

  final VoidCallback onHome;
  final VoidCallback onAssistant;
  final VoidCallback onReport;
  final VoidCallback onAlerts;
  final VoidCallback onProfile;

  Widget _item({
    required String paths,
    required String label,
    required VoidCallback onTap,
    required bool active,
    bool badge = false,
    String? semanticLabel,
  }) => Expanded(
    child: Semantics(
      button: true,
      selected: active,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  StrokeIcon(
                    paths,
                    size: 22,
                    color: active ? VigieColors.green : VigieColors.slateAlt,
                    strokeWidth: active ? 2.2 : 2,
                  ),
                  if (badge)
                    Positioned(
                      top: -2,
                      right: -3,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: VigieColors.greenLight,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: VigieColors.white,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: vigieText(
                  family: VigieFonts.inter,
                  size: 11,
                  weight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? VigieColors.green : VigieColors.slateAlt,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 12, right: 12, bottom: 14),
    // Le bouton rond dépasse de la barre : il est peint par-dessus le
    // ClipRRect, sinon le flou arrière le rognerait.
    child: Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 9, sigmaY: 9),
            child: Container(
              decoration: BoxDecoration(
                color: VigieColors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(28),
                boxShadow: VigieShadows.nav,
              ),
              padding: const EdgeInsets.only(
                left: 6,
                right: 6,
                top: 8,
                bottom: 10,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _item(
                    paths: VigiePaths.home,
                    label: 'Accueil',
                    onTap: onHome,
                    active: current == VigieHomeTab.home,
                  ),
                  _item(
                    paths: VigiePaths.chat,
                    label: 'Assistant',
                    onTap: onAssistant,
                    active: current == VigieHomeTab.assistant,
                    semanticLabel: 'Assistant VIGIE : questions sur la santé et les rumeurs',
                  ),
                  Expanded(
                    child: Semantics(
                      button: true,
                      label: 'Signaler un cas',
                      child: GestureDetector(
                        onTap: onReport,
                        behavior: HitTestBehavior.opaque,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Place du bouton rond, peint plus haut dans la pile.
                            const SizedBox(height: 32),
                            Text(
                              'Signaler',
                              style: vigieText(
                                family: VigieFonts.inter,
                                size: 11,
                                weight: FontWeight.w700,
                                color: VigieColors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _item(
                    paths: VigiePaths.bell,
                    label: 'Alertes',
                    onTap: onAlerts,
                    active: current == VigieHomeTab.alerts,
                    badge: alerts > 0,
                    semanticLabel: alerts > 0
                        ? 'Alertes, $alerts nouveau message'
                        : 'Alertes',
                  ),
                  _item(
                    paths: VigiePaths.user,
                    label: 'Profil',
                    onTap: onProfile,
                    active: current == VigieHomeTab.profile,
                  ),
                ],
              ),
            ),
          ),
        ),
        // Bouton rond, 56 × 56, qui dépasse de 28 au-dessus de la barre.
        Positioned(
          top: -28,
          child: Semantics(
            button: true,
            label: 'Signaler un cas',
            child: GestureDetector(
              onTap: onReport,
              behavior: HitTestBehavior.opaque,
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: vigieCtaGradient,
                  shape: BoxShape.circle,
                  border: Border.all(color: VigieColors.white, width: 4),
                  boxShadow: vigieShadow(6, 20, const Color(0x592F9E44)),
                ),
                alignment: Alignment.center,
                child: const StrokeIcon(
                  VigiePaths.plus,
                  size: 22,
                  color: VigieColors.white,
                  strokeWidth: 2.6,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
