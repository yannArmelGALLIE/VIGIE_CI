import 'package:material_ui/material_ui.dart';

import '../../../../core/design/stroke_icon.dart';
import '../../../../core/design/tokens.dart';

/// Carte de progression de l'étape 1 : les trois étapes du parcours et le
/// compteur de réponses.
class ReportStepsCard extends StatelessWidget {
  const ReportStepsCard({
    required this.answered,
    required this.total,
    super.key,
  });

  final int answered;
  final int total;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: VigieColors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: VigieShadows.softCard,
    ),
    child: Semantics(
      label: 'Progression',
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Step(
                index: '1',
                label: 'Signes',
                state: _StepState.current,
              ),
              const _Connector(progress: 0.4),
              const _Step(
                index: '2',
                label: 'Gravité',
                state: _StepState.upcoming,
              ),
              const _Connector(progress: 0),
              const _Step(
                index: '3',
                label: 'Conseil',
                state: _StepState.upcoming,
                showCheck: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: Container(
                    height: 8,
                    color: VigieColors.trackNeutral,
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: total == 0 ? 0 : answered / total,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              VigieColors.greenLight,
                              VigieColors.orange,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$answered / $total réponses',
                style: vigieText(
                  family: VigieFonts.nunito,
                  size: 12.5,
                  weight: FontWeight.w800,
                  color: VigieColors.green,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

enum _StepState { current, upcoming }

class _Step extends StatelessWidget {
  const _Step({
    required this.index,
    required this.label,
    required this.state,
    this.showCheck = false,
  });

  final String index;
  final String label;
  final _StepState state;
  final bool showCheck;

  @override
  Widget build(BuildContext context) {
    final current = state == _StepState.current;
    return SizedBox(
      width: 76,
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: current ? null : VigieColors.chipNeutral,
              gradient: current ? vigieCtaGradient : null,
              boxShadow: current
                  ? [const BoxShadow(color: Color(0x2E3FBF5C), spreadRadius: 6)]
                  : null,
            ),
            alignment: Alignment.center,
            child: showCheck
                ? const StrokeIcon(
                    VigiePaths.check,
                    size: 16,
                    color: VigieColors.slateMuted,
                    strokeWidth: 2.4,
                  )
                : Text(
                    index,
                    style: vigieText(
                      family: VigieFonts.nunito,
                      size: 15,
                      weight: FontWeight.w900,
                      color: current
                          ? VigieColors.white
                          : VigieColors.slateMuted,
                    ),
                  ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: vigieText(
              family: VigieFonts.nunito,
              size: 12,
              weight: current ? FontWeight.w800 : FontWeight.w700,
              color: current ? VigieColors.green : VigieColors.slateAlt,
            ),
          ),
        ],
      ),
    );
  }
}

class _Connector extends StatelessWidget {
  const _Connector({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Padding(
      padding: const EdgeInsets.only(top: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: Container(
          height: 4,
          color: VigieColors.borderNeutral,
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: progress,
            child: const ColoredBox(color: VigieColors.greenLight),
          ),
        ),
      ),
    ),
  );
}

/// Fil d'étapes compact de l'étape 2 (planche 4).
class SeverityStepIndicator extends StatelessWidget {
  const SeverityStepIndicator({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Étape 2 sur 3',
    child: Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            color: VigieColors.greenAccent,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const StrokeIcon(
            VigiePaths.check,
            size: 14,
            color: VigieColors.white,
            strokeWidth: 3.2,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Container(
            height: 4,
            decoration: BoxDecoration(
              color: VigieColors.greenAccent,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: vigieCtaGradient,
            boxShadow: const [
              BoxShadow(color: Color(0x333FBF5C), spreadRadius: 5),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            '2',
            style: vigieText(
              family: VigieFonts.jakarta,
              size: 13,
              weight: FontWeight.w800,
              color: VigieColors.white,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Container(
            height: 4,
            decoration: BoxDecoration(
              color: VigieColors.borderNeutral,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            color: VigieColors.dividerNeutral,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            '3',
            style: vigieText(
              family: VigieFonts.jakarta,
              size: 13,
              weight: FontWeight.w800,
              color: VigieColors.slateMuted,
            ),
          ),
        ),
      ],
    ),
  );
}
