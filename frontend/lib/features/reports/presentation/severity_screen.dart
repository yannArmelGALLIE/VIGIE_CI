import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/figures.dart';
import '../../../core/network/api_error.dart';
import '../../../core/design/stroke_icon.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/router/app_router.dart';
import '../../asc/application/asc_session.dart';
import '../../asc/offline/report_queue.dart';
import '../../citizen/application/citizen_session.dart';
import '../application/report_draft.dart';
import '../data/report_models.dart';
import '../data/report_repository.dart';
import '../data/severity_fallback.dart';
import 'widgets/note_field.dart';
import 'widgets/report_chrome.dart';

/// Planche 4 — « Signes de gravité, étape 2 ».
class SeverityScreen extends ConsumerStatefulWidget {
  const SeverityScreen({this.professional = false, super.key});

  final bool professional;

  @override
  ConsumerState<SeverityScreen> createState() => _SeverityScreenState();
}

class _SeverityScreenState extends ConsumerState<SeverityScreen> {
  /// Niveaux d'aperçu de la maquette : en attente, faible, modéré, élevé.
  static const _levels = <_PreviewLevel>[
    _PreviewLevel(
      label: 'En attente',
      foreground: VigieColors.slateAlt,
      background: VigieColors.pillNeutral,
      dot: VigieColors.slateFaint,
      position: 0,
    ),
    _PreviewLevel(
      label: 'Faible',
      foreground: VigieColors.green,
      background: VigieColors.greenSurfaceSoft,
      dot: VigieColors.greenLight,
      position: 0.166,
    ),
    _PreviewLevel(
      label: 'Modéré',
      foreground: VigieColors.orangeTextDeep,
      background: VigieColors.orangeSurfaceSoft,
      dot: VigieColors.orangeMid,
      position: 0.5,
    ),
    _PreviewLevel(
      label: 'Élevé',
      foreground: VigieColors.redText,
      background: VigieColors.redSurfaceAlt,
      dot: VigieColors.red,
      position: 0.833,
    ),
  ];

  bool _sending = false;
  bool _failed = false;
  String? _failure;

  /// Envoie le signalement puis ouvre l'écran de vigilance avec la réponse.
  Future<void> _submit(List<OrientationQuestion> questions) async {
    final draft = ref.read(reportDraftProvider);
    final locality = ref.read(selectedLocalityProvider);
    final syndrome = draft.syndrome;
    final onsetDate = draft.onsetDate;
    final age = ReportDraft.apiAge(draft.ages);
    final sex = draft.sex;
    if (locality == null ||
        syndrome == null ||
        onsetDate == null ||
        age == null ||
        sex == null) {
      return;
    }

    setState(() {
      _sending = true;
      _failed = false;
    });

    final payload = ReportRequest(
      syndromeId: syndrome.id,
      localityId: locality.id,
      onsetDate:
          '${onsetDate.year.toString().padLeft(4, '0')}-'
          '${onsetDate.month.toString().padLeft(2, '0')}-'
          '${onsetDate.day.toString().padLeft(2, '0')}',
      ageGroup: age.apiValue,
      sex: sex.apiValue,
      householdCount: draft.householdCount,
      severityAnswers: {
        for (final question in questions)
          if (draft.severity.containsKey(question.key))
            question.key: draft.severity[question.key]!,
      },
    ).toJson();

    try {
      final result = await ref
          .read(reportRepositoryProvider)
          .submitPayload(payload, authenticated: widget.professional);
      if (!mounted) return;
      if (widget.professional) {
        AppRoutes.goAscVigilance(context, result);
      } else {
        AppRoutes.goVigilance(context, result);
      }
    } on Object catch (error) {
      // Le signalement est gardé sur l'appareil chaque fois qu'un nouvel
      // essai a une chance d'aboutir : pas de réseau, service momentanément
      // indisponible (503), trop de requêtes (429), délai dépassé (408).
      // Le contrat garantit qu'un 503 n'insère rien, donc réessayer ne crée
      // pas de doublon — et la clé d'idempotence couvre le reste.
      //
      // Un refus de fond, lui, reste une erreur à corriger : on ne met pas
      // en file ce que le serveur a déjà rejeté sur le fond (422, 403…).
      final status = ApiError.statusOf(error);
      final retryable =
          status == null || status == 503 || status == 429 || status == 408;
      final user = ref.read(ascSessionProvider).user;
      if (widget.professional && retryable && user != null) {
        await ref
            .read(reportQueueProvider.notifier)
            .enqueue(
              payload: payload,
              ownerId: user.id,
              ownerUsername: user.username,
            );
        if (!mounted) return;
        AppRoutes.goAscSaved(context);
        return;
      }
      if (!mounted) return;
      setState(() {
        _sending = false;
        _failed = true;
        _failure = ApiError.submitFailure(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(reportDraftProvider);
    final notifier = ref.read(reportDraftProvider.notifier);
    final rules = ref.watch(orientationRulesProvider);
    // Le service attache des `syndrome_codes` à chaque question : on ne pose
    // que celles du syndrome choisi, et on envoie toutes leurs clés.
    // Le service reste la référence. Quand il ne publie aucune question —
    // son mode `pending_validation` en renvoie zéro — on pose celles du
    // cahier des charges, sinon l'étape serait vide et le parcours
    // s'arrêterait là. Le niveau, lui, reste décidé par le serveur.
    final published = rules.value?.questionsFor(draft.syndrome?.code) ?? const [];
    final questions = published.isEmpty
        ? kFallbackSeverityQuestions
        : published;
    final answered = draft.answeredSeverity(questions);
    final left = questions.length - answered;
    final level = _levels[draft.previewLevel(questions)];

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF6EE), Color(0xFFF4FAF6), Color(0xFFF7F8FC)],
            stops: [0, 0.24, 1],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -140,
              left: -120,
              child: IgnorePointer(
                child: Container(
                  width: 360,
                  height: 360,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Color(0x2E3FBF5C), Color(0x003FBF5C)],
                      stops: [0, 0.7],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 150),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(
                        top: 22,
                        left: 20,
                        right: 20,
                        bottom: 6,
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              VigieRoundButton(
                                paths: VigiePaths.chevronLeft,
                                semanticLabel: 'Retour à l\'étape 1',
                                onPressed: () => widget.professional
                                    ? AppRoutes.goAscReport(context)
                                    : AppRoutes.goReport(context),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(child: SeverityStepIndicator()),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _SeverityHero(count: questions.length),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        top: 12,
                        left: 20,
                        right: 20,
                      ),
                      child: Column(
                        children: [
                          _LevelCard(
                            level: level,
                            answered: answered,
                            total: questions.length,
                            showMarker: draft.previewLevel(questions) > 0,
                          ),
                          const SizedBox(height: 14),
                          ...rules.when(
                            loading: () => [
                              const _SeverityPlaceholder(
                                message: 'Chargement des questions…',
                              ),
                            ],
                            error: (error, _) => [
                              _SeverityPlaceholder(
                                message:
                                    'Impossible de charger les questions. '
                                    'Réessayez.',
                                onRetry: () =>
                                    ref.invalidate(orientationRulesProvider),
                              ),
                            ],
                            data: (value) => [
                                    for (
                                      var i = 0;
                                      i < questions.length;
                                      i++
                                    ) ...[
                                      if (i > 0) const SizedBox(height: 14),
                                      _SeverityQuestionCard(
                                        question: questions[i],
                                        figure: SeverityFigure.at(i),
                                        answer: draft.severity[questions[i].key],
                                        invalid:
                                            draft.stepTwoChecked &&
                                            !draft.severity.containsKey(
                                              questions[i].key,
                                            ),
                                        onAnswer: (yes) =>
                                            notifier.answerSeverity(
                                              questions[i].key,
                                              yes,
                                            ),
                                      ),
                                    ],
                                  ],
                          ),
                          const SizedBox(height: 14),
                          _NoteCard(
                            value: draft.note,
                            onChanged: notifier.writeNote,
                          ),
                          const SizedBox(height: 14),
                          const VigieNote(
                            strong: 'Cet outil ne pose pas de diagnostic.',
                            text: ' Il vous aide à savoir quoi faire.',
                            bordered: false,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.only(
                  top: 40,
                  left: 20,
                  right: 20,
                  bottom: 26,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00F7F8FC), Color(0xFFF7F8FC)],
                    stops: [0, 0.45],
                  ),
                ),
                child: Column(
                  children: [
                    if (draft.stepTwoChecked && left > 0 && !_sending)
                      VigieAlertBanner(
                        child: Text(
                          'Répondez aux $left question(s) restante(s).',
                          textAlign: TextAlign.center,
                          style: vigieText(
                            family: VigieFonts.jakarta,
                            size: 14,
                            weight: FontWeight.w700,
                            color: VigieColors.redText,
                          ),
                        ),
                      ),
                    if (_failed)
                      VigieAlertBanner(
                        child: Text(
                          _failure ??
                              'Pas de connexion. Rien n\'est perdu : réessayez.',
                          textAlign: TextAlign.center,
                          style: vigieText(
                            family: VigieFonts.app,
                            size: 13.5,
                            weight: FontWeight.w700,
                            color: VigieColors.redTextDeep,
                          ),
                        ),
                      ),
                    VigieCta(
                      label: _sending
                          ? 'Envoi en cours…'
                          : _failed
                          ? 'Réessayer'
                          : 'Voir mon conseil',
                      height: 64,
                      fontSize: 18,
                      fontFamily: VigieFonts.app,
                      fontWeight: FontWeight.w800,
                      gradient: vigieCtaGradientBright,
                      shadow: VigieShadows.ctaTall,
                      trailing: const VigieCtaBadge(
                        paths: VigiePaths.send,
                        iconSize: 18,
                      ),
                      onPressed: () {
                        if (questions.isNotEmpty && left == 0) {
                          _submit(questions);
                        } else {
                          notifier.markStepTwoChecked();
                        }
                      },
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
}

class _PreviewLevel {
  const _PreviewLevel({
    required this.label,
    required this.foreground,
    required this.background,
    required this.dot,
    required this.position,
  });

  final String label;
  final Color foreground;
  final Color background;
  final Color dot;
  final double position;
}

/// En-tête illustré avec le cœur qui bat.
class _SeverityHero extends StatefulWidget {
  const _SeverityHero({required this.count});

  /// Nombre de questions réellement posées : il dépend du syndrome choisi et
  /// de ce que le service renvoie, il n'est donc pas écrit en dur.
  final int count;

  @override
  State<_SeverityHero> createState() => _SeverityHeroState();
}

class _SeverityHeroState extends State<_SeverityHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    constraints: const BoxConstraints(minHeight: 168),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment(-0.9, -1),
        end: Alignment(0.9, 1),
        colors: [Color(0xFFFFE9DA), Color(0xFFFFF4EC), Color(0xFFE3F6E9)],
        stops: [0, 0.45, 1],
      ),
      borderRadius: BorderRadius.circular(32),
      boxShadow: vigieShadow(16, 36, const Color(0x1FF39200)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          right: -16,
          top: -10,
          child: SizedBox(
            width: 150,
            height: 150,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) => Transform.scale(
                scale: 1 + 0.04 * _controller.value,
                child: child,
              ),
              child: VigieFigure.disc('assets/images/gravite_coeur.jpg', 150),
            ),
          ),
        ),
        SizedBox(
          width: 188,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: VigieColors.white.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Étape 2 · Gravité',
                  style: vigieText(
                    family: VigieFonts.jakarta,
                    size: 11.5,
                    weight: FontWeight.w700,
                    color: VigieColors.orangeText,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Comment va la personne ?',
                style: vigieText(
                  family: VigieFonts.jakarta,
                  size: 22,
                  weight: FontWeight.w800,
                  letterSpacing: -0.5,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.count <= 1
                    ? 'Une question simple pour vous orienter.'
                    : '${widget.count} questions simples pour vous orienter.',
                style: vigieText(
                  family: VigieFonts.jakarta,
                  size: 13.5,
                  weight: FontWeight.w500,
                  color: VigieColors.slate,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.level,
    required this.answered,
    required this.total,
    required this.showMarker,
  });

  final _PreviewLevel level;
  final int answered;
  final int total;
  final bool showMarker;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: VigieColors.white,
      borderRadius: BorderRadius.circular(28),
      boxShadow: VigieShadows.card,
    ),
    child: Semantics(
      liveRegion: true,
      label: 'Indicateur de niveau',
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: level.dot,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: level.background, spreadRadius: 4),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Niveau de vigilance',
                    style: vigieText(
                      family: VigieFonts.jakarta,
                      size: 13,
                      weight: FontWeight.w700,
                      color: VigieColors.slateAlt,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: level.background,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  level.label,
                  style: vigieText(
                    family: VigieFonts.jakarta,
                    size: 14,
                    weight: FontWeight.w800,
                    color: level.foreground,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) => SizedBox(
              height: 32,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    top: 6,
                    left: 0,
                    right: 0,
                    child: Row(
                      children: [
                        for (final gradient in const [
                          [Color(0xFF8BE0A8), VigieColors.greenLight],
                          [Color(0xFFFFD38A), VigieColors.orangeMid],
                          [Color(0xFFFF9F8F), VigieColors.red],
                        ]) ...[
                          if (gradient[0] != const Color(0xFF8BE0A8))
                            const SizedBox(width: 6),
                          Expanded(
                            child: Container(
                              height: 10,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: gradient),
                                borderRadius: BorderRadius.circular(99),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (showMarker)
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.easeOutCubic,
                      top: 0,
                      left: constraints.maxWidth * level.position - 11,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: VigieColors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: level.dot, width: 4),
                          boxShadow: vigieShadow(
                            4,
                            10,
                            const Color(0x3313254B),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              for (final label in const ['Faible', 'Modéré', 'Élevé'])
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: vigieText(
                      family: VigieFonts.jakarta,
                      size: 11.5,
                      weight: FontWeight.w700,
                      color: VigieColors.slateAlt,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: VigieColors.borderSoft),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '$answered / $total réponses',
                  style: vigieText(
                    family: VigieFonts.jakarta,
                    size: 12,
                    weight: FontWeight.w600,
                    color: VigieColors.slateAlt,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _SeverityQuestionCard extends StatelessWidget {
  const _SeverityQuestionCard({
    required this.question,
    required this.figure,
    required this.answer,
    required this.invalid,
    required this.onAnswer,
  });

  final OrientationQuestion question;
  final SeverityFigure figure;
  final bool? answer;
  final bool invalid;
  final ValueChanged<bool> onAnswer;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: VigieColors.white,
      borderRadius: BorderRadius.circular(28),
      boxShadow: VigieShadows.card,
      border: Border.all(
        width: 2,
        color: invalid
            ? VigieColors.redBorder
            : answer != null
            ? VigieColors.greenSurfaceSoft
            : Colors.transparent,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (figure.image != null)
              VigieFigure.disc(figure.image!, 60)
            else
              // Rond comme les illustrations fournies, pour que les quatre
              // questions aient la même silhouette.
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: figure.bubble,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: VigieFigure.asset(figure.asset, width: 34, height: 34),
              ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    figure.tag.toUpperCase(),
                    style: vigieText(
                      family: VigieFonts.jakarta,
                      size: 12,
                      weight: FontWeight.w800,
                      color: figure.tagColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    question.label,
                    style: vigieText(
                      family: VigieFonts.jakarta,
                      size: 16,
                      weight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _AnswerPill(
                label: 'Oui',
                selected: answer == true,
                gradient: vigieYesGradient,
                borderColor: VigieColors.orangeDeep,
                shadow: vigieShadow(8, 18, const Color(0x47F08700)),
                onTap: () => onAnswer(true),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _AnswerPill(
                label: 'Non',
                selected: answer == false,
                gradient: vigieCtaGradientBright,
                borderColor: VigieColors.greenMid,
                shadow: vigieShadow(8, 18, const Color(0x40178A3A)),
                onTap: () => onAnswer(false),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _AnswerPill extends StatelessWidget {
  const _AnswerPill({
    required this.label,
    required this.selected,
    required this.gradient,
    required this.borderColor,
    required this.shadow,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Gradient gradient;
  final Color borderColor;
  final List<BoxShadow> shadow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          gradient: selected ? gradient : null,
          color: selected ? null : VigieColors.surfaceSoft,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? borderColor : VigieColors.borderNeutral,
            width: 2,
          ),
          boxShadow: selected ? shadow : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (selected) ...[
              const StrokeIcon(
                VigiePaths.check,
                size: 16,
                color: VigieColors.white,
                strokeWidth: 3.2,
              ),
              const SizedBox(width: 8),
            ],
            Text(
              label,
              style: vigieText(
                family: VigieFonts.jakarta,
                size: 16,
                weight: FontWeight.w800,
                color: selected ? VigieColors.white : VigieColors.ink,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SeverityPlaceholder extends StatelessWidget {
  const _SeverityPlaceholder({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: VigieColors.white,
      borderRadius: BorderRadius.circular(28),
      boxShadow: VigieShadows.card,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message,
          style: vigieText(
            family: VigieFonts.jakarta,
            size: 14,
            weight: FontWeight.w700,
            color: VigieColors.slateAlt,
            height: 1.4,
          ),
        ),
        if (onRetry != null) ...[
          const SizedBox(height: 12),
          GestureDetector(
            onTap: onRetry,
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: VigieColors.greenSurfaceSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Réessayer',
                style: vigieText(
                  family: VigieFonts.jakarta,
                  size: 14,
                  weight: FontWeight.w800,
                  color: VigieColors.green,
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

/// Place pour décrire un signe que les questions ne couvrent pas.
///
/// Le texte reste dans l'appareil : le contrat `POST /reports` ne prévoit
/// aucun champ libre.
class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: VigieColors.white,
      borderRadius: BorderRadius.circular(26),
      boxShadow: VigieShadows.card,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Autre chose à signaler ?',
          style: vigieText(
            family: VigieFonts.jakarta,
            size: 17,
            weight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Décrivez avec vos mots les signes qui ne sont pas dans la liste. '
          'C\'est facultatif.',
          style: vigieText(
            family: VigieFonts.jakarta,
            size: 13.5,
            weight: FontWeight.w500,
            color: VigieColors.slateAlt,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        NoteField(
          value: value,
          onChanged: onChanged,
          hint: 'Par exemple : boutons sur les mains depuis deux jours…',
        ),
      ],
    ),
  );
}
