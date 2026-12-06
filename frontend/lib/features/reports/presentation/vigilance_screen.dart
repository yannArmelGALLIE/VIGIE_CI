import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/api_config.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/router/app_router.dart';
import '../application/report_draft.dart';
import '../data/report_models.dart';
import 'widgets/vigilance_monitor.dart';
import 'widgets/vigilance_palette.dart';
import 'widgets/vigilance_parts.dart';
import 'widgets/vigilance_scene.dart';

/// Écran « Vigilance » : le résultat du signalement, tel que le serveur l'a
/// renvoyé.
///
/// L'application ne calcule ni le niveau, ni l'indice, ni les conduites à
/// tenir : elle affiche la réponse reçue, et rien d'autre.
class VigilanceScreen extends ConsumerStatefulWidget {
  const VigilanceScreen({
    required this.result,
    this.professional = false,
    super.key,
  });

  final ReportResult result;
  final bool professional;

  @override
  ConsumerState<VigilanceScreen> createState() => _VigilanceScreenState();
}

class _VigilanceScreenState extends ConsumerState<VigilanceScreen> {
  /// Heure d'affichage de la réponse : le contrat renvoie `created_at`, qui
  /// n'est pas encore lu par le client. Voir le README.
  final DateTime _sentAt = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final level = VigilancePalette.fromCode(widget.result.vigilanceLevel);
    if (level == null) {
      // Niveau hors contrat : rien n'est affiché plutôt qu'une invention.
      return const Scaffold(body: SizedBox.shrink());
    }
    final palette = VigilancePalette.of(level);
    final today = DateTime.now();

    return Scaffold(
      backgroundColor: palette.page,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const SentBanner(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const VigieWordmark(fontSize: 20, pulse: false),
                  Row(
                    children: [
                      Text(
                        '${today.day} ${vigilanceMonths[today.month - 1]}',
                        style: vigieText(
                          family: VigieFonts.app,
                          size: 16,
                          weight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        LucideIcons.calendarDays,
                        size: 20,
                        color: VigieColors.slate,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  children: [
                    VigilanceScene(level: level),
                    VigilanceMonitor(
                      level: level,
                      index: widget.result.vigilanceIndex,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Vigilance',
                      style: vigieText(
                        family: VigieFonts.app,
                        size: 17,
                        weight: FontWeight.w700,
                        color: VigieColors.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Semantics(
                      header: true,
                      label:
                          'Niveau de vigilance : '
                          '${palette.label.toLowerCase()}',
                      child: ExcludeSemantics(
                        child: Text(
                          palette.label,
                          style: vigieText(
                            family: VigieFonts.app,
                            size: 34,
                            weight: FontWeight.w800,
                            color: palette.accent,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _Disclaimer(professional: widget.professional),
                    const SizedBox(height: 20),
                    _Actions(
                      level: level,
                      palette: palette,
                      onCall: _call,
                      professional: widget.professional,
                    ),
                    const SizedBox(height: 22),
                    _Advice(
                      level: level,
                      palette: palette,
                      result: widget.result,
                    ),
                    if (widget.professional) ...[
                      const SizedBox(height: 18),
                      _Receipt(result: widget.result, sentAt: _sentAt),
                    ],
                  ],
                ),
              ),
            ),
            if (widget.professional)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Column(
                    children: [
                      VigieCta(
                        label: 'Voir mes signalements',
                        onPressed: () => AppRoutes.goAscReports(context),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () => _leave(),
                        child: const Text('Retour à l’accueil ASC'),
                      ),
                    ],
                  ),
                ),
              )
            else
              VigieHomeNav(
                onHome: _leave,
                onAssistant: () => AppRoutes.goAssistant(context),
                onReport: _leave,
                onAlerts: () => AppRoutes.goPrevention(context),
                onProfile: () => AppRoutes.goSettings(context),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _call() async {
    if (ApiConfig.emergencyNumber.isEmpty) return;
    await launchUrl(Uri(scheme: 'tel', path: ApiConfig.emergencyNumber));
  }

  /// Quitter l'écran remet le brouillon à zéro : le parcours est terminé.
  void _leave() {
    ref.read(reportDraftProvider.notifier).reset();
    if (widget.professional) {
      AppRoutes.goAscHome(context);
    } else {
      AppRoutes.goCitizenHome(context);
    }
  }
}

/// La mention obligatoire, affichée une seule fois, à tous les niveaux.
class _Disclaimer extends StatelessWidget {
  const _Disclaimer({required this.professional});

  final bool professional;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label:
        'Cet outil ne pose pas de diagnostic. Voir les règles d\'orientation',
    child: GestureDetector(
      onTap: () => professional
          ? AppRoutes.goAscRules(context)
          : AppRoutes.goRules(context),
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Cet outil ne pose pas de diagnostic',
            style: vigieText(
              family: VigieFonts.app,
              size: 14,
              weight: FontWeight.w500,
              color: VigieColors.slate,
            ),
          ),
          const SizedBox(width: 6),
          const Icon(LucideIcons.info, size: 16, color: VigieColors.slate),
        ],
      ),
    ),
  );
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.level,
    required this.palette,
    required this.onCall,
    required this.professional,
  });

  final bool professional;

  final VigilanceLevel level;
  final VigilancePalette palette;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (level == VigilanceLevel.high)
        ActionCircle(
          icon: LucideIcons.phone,
          label: 'Appeler les secours',
          background: const Color(0xFFD62828),
          foreground: Colors.white,
          onTap: onCall,
        )
      else
        ActionCircle(
          icon: LucideIcons.bell,
          label: 'Alertes de ma zone',
          background: palette.accent,
          foreground: Colors.white,
          onTap: () => professional
              ? AppRoutes.goAscPrevention(context)
              : AppRoutes.goPrevention(context),
        ),
      ActionCircle(
        icon: LucideIcons.heart,
        label: 'Prévention',
        background: Colors.white,
        foreground: palette.accent,
        onTap: () => professional
            ? AppRoutes.goAscPrevention(context)
            : AppRoutes.goPrevention(context),
      ),
      ActionCircle(
        icon: LucideIcons.bookOpenCheck,
        label: 'Règles',
        background: Colors.white,
        foreground: palette.accent,
        onTap: () => professional
            ? AppRoutes.goAscRules(context)
            : AppRoutes.goRules(context),
      ),
    ],
  );
}

class _Advice extends StatelessWidget {
  const _Advice({
    required this.level,
    required this.palette,
    required this.result,
  });

  final VigilanceLevel level;
  final VigilancePalette palette;
  final ReportResult result;

  /// Niveau élevé : les deux conduites imposées par le cahier des charges.
  /// Autres niveaux : le texte renvoyé par le serveur.
  List<(String, String)> get _cards => level == VigilanceLevel.high
      ? const [
          (
            'Rendez-vous au centre de santé',
            'Sans attendre, au centre de santé le plus proche.',
          ),
          (
            'Ou appelez les secours',
            'Si vous ne pouvez pas vous déplacer ou si l\'état s\'aggrave.',
          ),
        ]
      : [
          ('Conduite à tenir', result.orientationMessage),
          (
            'Suivre les conseils de votre zone',
            'Les messages de prévention publiés pour votre localité.',
          ),
        ];

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Text(
          'Que faire maintenant · aujourd\'hui',
          style: vigieText(
            family: VigieFonts.app,
            size: 16,
            weight: FontWeight.w700,
          ),
        ),
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 170,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          itemCount: _cards.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (context, index) => AdviceCard(
            index: index + 1,
            title: _cards[index].$1,
            text: _cards[index].$2,
            accent: palette.accent,
            border: palette.cardBorder,
          ),
        ),
      ),
    ],
  );
}

/// Reçu de transmission de l'agent : référence et heure d'envoi.
class _Receipt extends StatelessWidget {
  const _Receipt({required this.result, required this.sentAt});

  final ReportResult result;
  final DateTime sentAt;

  @override
  Widget build(BuildContext context) {
    final at = sentAt.toLocal();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: VigieColors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: VigieShadows.chip,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SIGNALEMENT TRANSMIS',
              style: vigieText(
                family: VigieFonts.app,
                size: 11,
                weight: FontWeight.w800,
                color: VigieColors.slate,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 8),
            _ReceiptLine(label: 'Référence', value: result.id),
            _ReceiptLine(
              label: 'Transmis le',
              value:
                  '${at.day}/${at.month}/${at.year} à '
                  '${at.hour.toString().padLeft(2, '0')}h'
                  '${at.minute.toString().padLeft(2, '0')}',
              last: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReceiptLine extends StatelessWidget {
  const _ReceiptLine({
    required this.label,
    required this.value,
    this.last = false,
  });

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: last ? 0 : 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: vigieText(
              family: VigieFonts.app,
              size: 13,
              weight: FontWeight.w600,
              color: VigieColors.slate,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: vigieText(
              family: VigieFonts.app,
              size: 13.5,
              weight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}
