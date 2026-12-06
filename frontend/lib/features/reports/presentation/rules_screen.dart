import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/stroke_icon.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../data/report_models.dart';
import '../data/report_repository.dart';

/// Planche 7 — « Règles d'orientation ».
class RulesScreen extends ConsumerWidget {
  const RulesScreen({super.key});

  /// Ordre et couleurs des trois niveaux, comme sur la planche.
  static const _levels = <(String, String, Color, Color)>[
    ('low', 'Faible', Color(0xFF1F7A3A), VigieColors.white),
    (
      'moderate',
      'Modéré',
      VigieColors.orangeSurface,
      VigieColors.orangeTextDark,
    ),
    ('high', 'Élevé', VigieColors.redDeep, VigieColors.white),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(orientationRulesProvider);
    final value = rules.value;

    return Scaffold(
      backgroundColor: VigieColors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(
                top: 18,
                left: 20,
                right: 20,
                bottom: 12,
              ),
              decoration: const BoxDecoration(
                color: VigieColors.white,
                border: Border(bottom: BorderSide(color: VigieColors.border)),
              ),
              child: Row(
                children: [
                  Transform.translate(
                    offset: const Offset(-10, 0),
                    child: Semantics(
                      button: true,
                      label: 'Retour',
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).maybePop(),
                        behavior: HitTestBehavior.opaque,
                        child: const SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child: StrokeIcon(
                              VigiePaths.chevronLeftAlt,
                              size: 24,
                              color: VigieColors.ink,
                              strokeWidth: 2.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Règles d\'orientation',
                      style: vigieText(
                        family: VigieFonts.montserrat,
                        size: 19,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(
                  top: 16,
                  left: 20,
                  right: 20,
                  bottom: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Votre niveau de vigilance dépend de vos réponses aux '
                      'questions sur les signes de gravité. Voici les règles '
                      'appliquées.',
                      style: vigieText(
                        family: VigieFonts.montserrat,
                        size: 14,
                        weight: FontWeight.w500,
                        color: VigieColors.inkSoft,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final (code, fallbackLabel, background, foreground)
                        in _levels) ...[
                      _LevelArticle(
                        label: _labelFor(value, code) ?? fallbackLabel,
                        background: background,
                        foreground: foreground,
                        rule: _ruleFor(value, code),
                        todo: _todoFor(value, code),
                      ),
                      const SizedBox(height: 12),
                    ],
                    const VigieNote(
                      strong: 'Cet outil ne pose pas de diagnostic',
                      text: ' et ne recommande aucun médicament.',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String? _labelFor(OrientationRules? rules, String code) => rules
      ?.levels
      .where((level) => level.code == code)
      .map((level) => level.label)
      .firstOrNull;

  /// « Quand ? » : description des règles du niveau, fournie par le serveur.
  static String _ruleFor(OrientationRules? rules, String code) {
    final matching = rules?.rulesFor(code) ?? const [];
    if (matching.isEmpty) return '[Règle fournie par le backend]';
    return matching.map((rule) => rule.description).join('\n');
  }

  /// « Que faire ? » : consigne du niveau, fournie par le serveur.
  static String _todoFor(OrientationRules? rules, String code) {
    final level = rules?.levels
        .where((item) => item.code == code)
        .map((item) => item.message)
        .firstOrNull;
    return level ?? '[Conduite fournie par le backend]';
  }
}

class _LevelArticle extends StatelessWidget {
  const _LevelArticle({
    required this.label,
    required this.background,
    required this.foreground,
    required this.rule,
    required this.todo,
  });

  final String label;
  final Color background;
  final Color foreground;
  final String rule;
  final String todo;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: VigieColors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: VigieColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: vigieText(
              family: VigieFonts.montserrat,
              size: 13,
              weight: FontWeight.w800,
              color: foreground,
            ),
          ),
        ),
        const SizedBox(height: 8),
        _Field(title: 'QUAND ?', value: rule),
        const SizedBox(height: 8),
        _Field(title: 'QUE FAIRE ?', value: todo),
      ],
    ),
  );
}

class _Field extends StatelessWidget {
  const _Field({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: vigieText(
          family: VigieFonts.montserrat,
          size: 12,
          weight: FontWeight.w700,
          color: VigieColors.slate,
          letterSpacing: 0.4,
        ),
      ),
      const SizedBox(height: 2),
      Text(
        value,
        style: vigieText(
          family: VigieFonts.montserrat,
          size: 14,
          weight: FontWeight.w600,
          height: 1.4,
        ),
      ),
    ],
  );
}
