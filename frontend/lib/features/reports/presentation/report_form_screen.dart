import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/figures.dart';
import '../../../core/design/stroke_icon.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/router/app_router.dart';
import '../../citizen/application/citizen_session.dart';
import '../../citizen/data/locality_repository.dart';
import '../../map/data/map_repository.dart';
import '../application/report_draft.dart';
import '../data/report_models.dart';
import '../data/report_repository.dart';
import 'widgets/note_field.dart';
import 'widgets/report_chrome.dart';

/// Planche 3 — « Signaler un cas, étape 1 ».
class ReportFormScreen extends ConsumerWidget {
  const ReportFormScreen({this.professional = false, super.key});

  final bool professional;

  void _continue(BuildContext context, WidgetRef ref) {
    final draft = ref.read(reportDraftProvider);
    if (draft.stepOneValid) {
      if (professional) {
        AppRoutes.goAscSeverity(context);
      } else {
        AppRoutes.goSeverity(context);
      }
      return;
    }
    ref.read(reportDraftProvider.notifier).markStepOneChecked();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locality = ref.watch(selectedLocalityProvider);
    if (locality == null) {
      // Le citoyen est renvoyé au choix de localité par le routeur ; l'agent,
      // lui, dépend du référentiel : on le lui dit plutôt que d'afficher un
      // écran vide.
      if (!professional) return const SizedBox.shrink();
      return Scaffold(
        backgroundColor: VigieColors.surface,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Localité indisponible',
                  textAlign: TextAlign.center,
                  style: vigieText(
                    family: VigieFonts.app,
                    size: 18,
                    weight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Votre zone d\'affectation n\'a pas pu être chargée. '
                  'Vérifiez la connexion, puis réessayez.',
                  textAlign: TextAlign.center,
                  style: vigieText(
                    family: VigieFonts.app,
                    size: 14,
                    weight: FontWeight.w500,
                    color: VigieColors.slate,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: 220,
                  child: VigieCta(
                    label: 'Retour',
                    height: 52,
                    onPressed: () => AppRoutes.goAscHome(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final draft = ref.watch(reportDraftProvider);
    final notifier = ref.read(reportDraftProvider.notifier);
    final syndromes = ref.watch(syndromesProvider);
    final districts = ref.watch(districtNamesProvider);
    // Position de la localité, pour centrer la carte de la question 3.
    final mapped = ref
        .watch(mapLocalitiesProvider)
        .value
        ?.where((item) => item.name == locality.name)
        .firstOrNull;
    final region = districts.value?[locality.districtId];
    final showError = draft.stepOneChecked && !draft.stepOneValid;

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFF3E8),
              Color(0xFFFFF8F2),
              Color(0xFFF6FAF7),
              Color(0xFFF4F8F6),
            ],
            stops: [0, 0.18, 0.60, 1],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -120,
              right: -110,
              child: IgnorePointer(
                child: Container(
                  width: 320,
                  height: 320,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Color(0x61FFBE82), Color(0x00FFBE82)],
                      stops: [0, 0.7],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(bottom: 130),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(
                              top: 22,
                              left: 20,
                              right: 20,
                              bottom: 8,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    VigieRoundButton(
                                      paths: VigiePaths.chevronLeft,
                                      semanticLabel: 'Retour à l\'accueil',
                                      onPressed: () => professional
                                          ? AppRoutes.goAscHome(context)
                                          : AppRoutes.goCitizenHome(context),
                                    ),
                                    professional
                                        ? const _ProfessionalPill()
                                        : const _AnonymousPill(),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  'Racontez-nous\nce qui se passe',
                                  style: vigieText(
                                    family: VigieFonts.nunito,
                                    size: 28,
                                    weight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Quelques touches suffisent. '
                                  'Moins d\'une minute.',
                                  style: vigieText(
                                    family: VigieFonts.nunito,
                                    size: 15,
                                    weight: FontWeight.w600,
                                    color: VigieColors.slateAlt,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                ReportStepsCard(
                                  answered: draft.answeredCount,
                                  total: 6,
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(
                              top: 10,
                              left: 20,
                              right: 20,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _QuestionCard(
                                  index: '1',
                                  badgeColor: const Color(0xFFFFE9D6),
                                  badgeInk: VigieColors.orangeText,
                                  title: 'Quels signes voyez-vous ?',
                                  invalid:
                                      draft.stepOneChecked &&
                                      draft.syndrome == null,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      syndromes.when(
                                        loading: () => const _CardStatus(
                                          message: 'Chargement du formulaire…',
                                        ),
                                        error: (error, _) => _CardStatus(
                                          message:
                                              'Impossible de charger le '
                                              'formulaire. Réessayez.',
                                          onRetry: () =>
                                              ref.invalidate(syndromesProvider),
                                        ),
                                        data: (items) => items.isEmpty
                                            ? const _CardStatus(
                                                message:
                                                    'Aucun syndrome actif '
                                                    'n\'est disponible.',
                                              )
                                            : _SyndromeGrid(
                                                syndromes: items,
                                                selected: draft.syndrome,
                                                onSelect:
                                                    notifier.selectSyndrome,
                                              ),
                                      ),
                                      // Une fois le signe choisi, le citoyen
                                      // peut le décrire avec ses mots.
                                      if (draft.syndrome != null) ...[
                                        const SizedBox(height: 14),
                                        Text(
                                          'Décrivez ce que vous voyez '
                                          '(facultatif)',
                                          style: vigieText(
                                            family: VigieFonts.nunito,
                                            size: 14,
                                            weight: FontWeight.w800,
                                            color: VigieColors.inkSoft,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        NoteField(
                                          value: draft.note,
                                          onChanged: notifier.writeNote,
                                          minLines: 2,
                                          hint:
                                              'Par exemple : boutons sur les '
                                              'mains depuis deux jours…',
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _QuestionCard(
                                  index: '2',
                                  badgeColor: VigieColors.blueSurface,
                                  badgeInk: VigieColors.blue,
                                  title: 'Depuis quand ?',
                                  invalid:
                                      draft.stepOneChecked &&
                                      !draft.onsetAnswered,
                                  child: _OnsetPicker(
                                    draft: draft,
                                    onSelect: notifier.selectOnset,
                                    onPickDate: notifier.selectCustomDate,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _QuestionCard(
                                  index: '3',
                                  badgeColor: VigieColors.greenSurfaceSoft,
                                  badgeInk: VigieColors.green,
                                  title: 'Où êtes-vous ?',
                                  child: _LocalityCard(
                                    center: mapped == null
                                        ? null
                                        : LatLng(
                                            mapped.latitude,
                                            mapped.longitude,
                                          ),
                                    name: region == null || region.isEmpty
                                        ? locality.name
                                        : '${locality.name}, $region',
                                    onTap: professional
                                        ? null
                                        : () => AppRoutes.goLocality(context),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _QuestionCard(
                                  index: '4',
                                  badgeColor: VigieColors.purpleSurface,
                                  badgeInk: VigieColors.purple,
                                  title: 'Qui est malade ?',
                                  invalid:
                                      draft.stepOneChecked &&
                                      draft.ages.isEmpty,
                                  child: _AgeGrid(
                                    selected: draft.ages,
                                    onToggle: notifier.toggleAge,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _QuestionCard(
                                  index: '5',
                                  badgeColor: VigieColors.pinkSurface,
                                  badgeInk: VigieColors.pink,
                                  title: 'Cette personne est…',
                                  invalid:
                                      draft.stepOneChecked && draft.sex == null,
                                  child: _SexGrid(
                                    selected: draft.sex,
                                    onSelect: notifier.selectSex,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _QuestionCard(
                                  index: '6',
                                  badgeColor: VigieColors.tealSurface,
                                  badgeInk: VigieColors.teal,
                                  title:
                                      'Combien de personnes de la maison ont '
                                      'les mêmes signes ?',
                                  titleAlignTop: true,
                                  child: _HouseholdCounter(
                                    count: draft.householdCount,
                                    onMinus: notifier.decrement,
                                    onPlus: notifier.increment,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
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
                    colors: [Color(0x00F4F8F6), Color(0xFFF4F8F6)],
                    stops: [0, 0.45],
                  ),
                ),
                child: Column(
                  children: [
                    if (showError)
                      VigieAlertBanner(
                        child: Text(
                          'Il manque : ${draft.missing.join(', ')}',
                          textAlign: TextAlign.center,
                          style: vigieText(
                            family: VigieFonts.nunito,
                            size: 14,
                            weight: FontWeight.w700,
                            color: VigieColors.redText,
                          ),
                        ),
                      ),
                    VigieCta(
                      label: 'Continuer',
                      onPressed: () => _continue(context, ref),
                      height: 64,
                      fontSize: 19,
                      fontFamily: VigieFonts.app,
                      fontWeight: FontWeight.w900,
                      gradient: vigieCtaGradientBright,
                      shadow: VigieShadows.ctaTall,
                      trailing: const VigieCtaBadge(
                        paths: VigiePaths.arrowRight,
                      ),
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

class _AnonymousPill extends StatelessWidget {
  const _AnonymousPill();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: VigieColors.white,
      borderRadius: BorderRadius.circular(999),
      boxShadow: vigieShadow(6, 16, const Color(0x0F13254B)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const StrokeIcon(
          VigiePaths.lockBadge,
          size: 14,
          color: VigieColors.green,
          strokeWidth: 2.4,
        ),
        const SizedBox(width: 6),
        Text(
          'Anonyme',
          style: vigieText(
            family: VigieFonts.nunito,
            size: 12.5,
            weight: FontWeight.w800,
            color: VigieColors.green,
          ),
        ),
      ],
    ),
  );
}

class _ProfessionalPill extends StatelessWidget {
  const _ProfessionalPill();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: VigieColors.blueSurface,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(LucideIcons.idCard, size: 14, color: VigieColors.blue),
        const SizedBox(width: 6),
        Text(
          'Signalement ASC',
          style: vigieText(
            family: VigieFonts.nunito,
            size: 12.5,
            weight: FontWeight.w800,
            color: VigieColors.blue,
          ),
        ),
      ],
    ),
  );
}

/// Carte blanche d'une question, avec sa bordure rouge quand la réponse
/// manque après un appui sur « Continuer ».
class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.index,
    required this.badgeColor,
    required this.badgeInk,
    required this.title,
    required this.child,
    this.invalid = false,
    this.titleAlignTop = false,
  });

  final String index;
  final Color badgeColor;
  final Color badgeInk;
  final String title;
  final Widget child;
  final bool invalid;
  final bool titleAlignTop;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: VigieColors.white,
      borderRadius: BorderRadius.circular(28),
      boxShadow: VigieShadows.card,
      border: Border.all(
        color: invalid ? VigieColors.redBorder : Colors.transparent,
        width: 2,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: titleAlignTop
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: badgeColor,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                index,
                style: vigieText(
                  family: VigieFonts.nunito,
                  size: 14,
                  weight: FontWeight.w900,
                  color: badgeInk,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: titleAlignTop ? 3 : 0),
                child: Text(
                  title,
                  style: vigieText(
                    family: VigieFonts.nunito,
                    size: 18,
                    weight: FontWeight.w900,
                    height: titleAlignTop ? 1.25 : null,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        child,
      ],
    ),
  );
}

class _SyndromeGrid extends StatelessWidget {
  const _SyndromeGrid({
    required this.syndromes,
    required this.selected,
    required this.onSelect,
  });

  final List<Syndrome> syndromes;
  final Syndrome? selected;
  final ValueChanged<Syndrome> onSelect;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var row = 0; row < (syndromes.length + 1) ~/ 2; row++) ...[
        if (row > 0) const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var column = 0; column < 2; column++) ...[
                if (column > 0) const SizedBox(width: 12),
                Expanded(
                  child: row * 2 + column < syndromes.length
                      ? _SyndromeTile(
                          syndrome: syndromes[row * 2 + column],
                          figure: SyndromeFigure.forCode(
                            syndromes[row * 2 + column].code,
                            row * 2 + column,
                          ),
                          selected:
                              selected?.id == syndromes[row * 2 + column].id,
                          onTap: () => onSelect(syndromes[row * 2 + column]),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      ],
    ],
  );
}

class _SyndromeTile extends StatelessWidget {
  const _SyndromeTile({
    required this.syndrome,
    required this.figure,
    required this.selected,
    required this.onTap,
  });

  final Syndrome syndrome;
  final SyndromeFigure figure;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: const BoxConstraints(minHeight: 150),
        padding: const EdgeInsets.only(
          top: 16,
          left: 10,
          right: 10,
          bottom: 14,
        ),
        decoration: BoxDecoration(
          color: selected ? VigieColors.greenSurfaceFaint : VigieColors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? VigieColors.greenAccent : VigieColors.borderSoft,
            width: 2,
          ),
          boxShadow: selected ? VigieShadows.tileOn : VigieShadows.tile,
        ),
        child: Stack(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (figure.image != null)
                  VigieFigure.disc(figure.image!, 76)
                else if (figure.icon != null)
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: figure.bubble,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: StrokeIcon(
                      figure.icon!,
                      size: 32,
                      color: VigieColors.slate,
                      strokeWidth: 2.4,
                    ),
                  )
                else
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: figure.bubble,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: VigieFigure.asset(
                      figure.asset,
                      width: 56,
                      height: 56,
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  syndrome.name,
                  textAlign: TextAlign.center,
                  style: vigieText(
                    family: VigieFonts.nunito,
                    size: 15,
                    weight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
              ],
            ),
            if (selected)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  width: 24,
                  height: 24,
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
              ),
          ],
        ),
      ),
    ),
  );
}

class _OnsetPicker extends StatelessWidget {
  const _OnsetPicker({
    required this.draft,
    required this.onSelect,
    required this.onPickDate,
  });

  final ReportDraftState draft;
  final ValueChanged<OnsetChoice> onSelect;
  final ValueChanged<DateTime> onPickDate;

  static String _format(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _pick(BuildContext context) async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate:
          draft.customDate ?? DateTime(today.year, today.month, today.day),
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year, today.month, today.day),
      locale: const Locale('fr'),
    );
    if (picked != null) onPickDate(picked);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          for (final choice in OnsetChoice.values) ...[
            if (choice != OnsetChoice.values.first) const SizedBox(width: 10),
            Expanded(
              child: _OnsetChip(
                label: choice.label,
                selected: draft.onset == choice,
                onTap: () => onSelect(choice),
              ),
            ),
          ],
        ],
      ),
      if (draft.onset == OnsetChoice.other) ...[
        const SizedBox(height: 16),
        Text(
          'Choisissez le jour',
          style: vigieText(
            family: VigieFonts.nunito,
            size: 13,
            weight: FontWeight.w700,
            color: VigieColors.slateAlt,
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => _pick(context),
          child: Container(
            height: 52,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: VigieColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: VigieColors.border, width: 2),
            ),
            child: Text(
              draft.customDate == null
                  ? 'jj/mm/aaaa'
                  : _format(draft.customDate!),
              style: vigieText(
                family: VigieFonts.nunito,
                size: 16,
                weight: FontWeight.w700,
                color: draft.customDate == null
                    ? VigieColors.slateMuted
                    : VigieColors.ink,
              ),
            ),
          ),
        ),
      ],
    ],
  );
}

class _OnsetChip extends StatelessWidget {
  const _OnsetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: const BoxConstraints(minHeight: 84),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? VigieColors.blueSurface : VigieColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? VigieColors.blueMid : VigieColors.borderSoft,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            VigieFigure.dateChipIcon(selected: selected),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: vigieText(
                family: VigieFonts.nunito,
                size: 14,
                weight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _LocalityCard extends StatelessWidget {
  const _LocalityCard({required this.name, required this.onTap, this.center});

  final String name;

  /// Nul pour un agent : sa zone vient de son compte, il ne la choisit pas,
  /// et surtout la carte ne doit pas le renvoyer dans l'espace citoyen.
  final VoidCallback? onTap;

  /// Position de la localité ; sans elle, la carte montre le pays.
  final LatLng? center;

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: onTap == null
        ? 'Zone d\'affectation : $name'
        : 'Changer de localité, actuellement $name',
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          color: VigieColors.white,
          borderRadius: BorderRadius.circular(22),
        ),
        // Bordure peinte par-dessus : sinon la carte, qui remplit toute la
        // boîte, la recouvrait et le liseré vert ne se voyait pas.
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: VigieColors.greenAccent, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Stack(
              children: [
                SizedBox(
                  height: 132,
                  width: double.infinity,
                  // Vraie carte, figée : le geste revient à la carte-bouton,
                  // qui mène au choix de la localité.
                  child: IgnorePointer(
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: center ?? const LatLng(7.54, -5.55),
                        initialZoom: center == null ? 5.6 : 11.5,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.none,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'ci.sante.vigie_ci',
                        ),
                        if (center != null)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: center!,
                                width: 34,
                                height: 34,
                                child: const StrokeIcon(
                                  VigiePaths.mapPin,
                                  size: 34,
                                  color: VigieColors.orange,
                                  strokeWidth: 2.4,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                // La carte est cliquable : on le dit, et on dit où elle mène.
                Positioned(
                  left: 10,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xF2FFFFFF),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: VigieShadows.chip,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const StrokeIcon(
                          VigiePaths.mapPin,
                          size: 14,
                          color: VigieColors.orange,
                          strokeWidth: 2.2,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          onTap == null
                              ? 'Votre zone d\'affectation'
                              : 'Touchez pour changer de localité',
                          style: vigieText(
                            family: VigieFonts.nunito,
                            size: 12,
                            weight: FontWeight.w800,
                            color: VigieColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Container(
              color: VigieColors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: vigieText(
                            family: VigieFonts.nunito,
                            size: 17,
                            weight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: onTap == null
                          ? VigieColors.chipNeutral
                          : VigieColors.greenSurfaceSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      onTap == null ? 'Imposée' : 'Modifier',
                      style: vigieText(
                        family: VigieFonts.nunito,
                        size: 13,
                        weight: FontWeight.w800,
                        color: onTap == null
                            ? VigieColors.slate
                            : VigieColors.green,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AgeGrid extends StatelessWidget {
  const _AgeGrid({required this.selected, required this.onToggle});

  final Set<AgeBucket> selected;
  final ValueChanged<AgeBucket> onToggle;

  /// Six tranches : deux rangées de trois, sinon les tuiles seraient trop
  /// étroites pour l'illustration et le libellé.
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var row = 0; row * 3 < AgeBucket.all.length; row++) ...[
        if (row != 0) const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var column = 0; column < 3; column++) ...[
                if (column != 0) const SizedBox(width: 8),
                Expanded(
                  child: row * 3 + column < AgeBucket.all.length
                      ? _AgeTile(
                          bucket: AgeBucket.all[row * 3 + column],
                          selected: selected.contains(
                            AgeBucket.all[row * 3 + column],
                          ),
                          onTap: () =>
                              onToggle(AgeBucket.all[row * 3 + column]),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      ],
    ],
  );
}

class _AgeTile extends StatelessWidget {
  const _AgeTile({
    required this.bucket,
    required this.selected,
    required this.onTap,
  });

  final AgeBucket bucket;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? VigieColors.greenSurfaceFaint : VigieColors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? VigieColors.greenAccent : VigieColors.borderSoft,
            width: 2,
          ),
          boxShadow: selected ? VigieShadows.tileOn : VigieShadows.tile,
        ),
        child: Column(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: bucket.bubble,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: VigieFigure.ageAvatar(bucket),
            ),
            const SizedBox(height: 10),
            Text(
              bucket.label,
              textAlign: TextAlign.center,
              style: vigieText(
                family: VigieFonts.nunito,
                size: 14,
                weight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              bucket.range,
              textAlign: TextAlign.center,
              style: vigieText(
                family: VigieFonts.nunito,
                size: 11.5,
                weight: FontWeight.w700,
                color: VigieColors.slateAlt,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SexGrid extends StatelessWidget {
  const _SexGrid({required this.selected, required this.onSelect});

  final SexOption? selected;
  final ValueChanged<SexOption> onSelect;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final option in SexOption.all) ...[
          if (option != SexOption.all.first) const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              button: true,
              selected: selected?.id == option.id,
              child: GestureDetector(
                onTap: () => onSelect(option),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 68),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: selected?.id == option.id
                        ? option.tint
                        : VigieColors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected?.id == option.id
                          ? option.color
                          : VigieColors.borderSoft,
                      width: 2,
                    ),
                  ),
                  // Trois choix depuis que le service attend « unspecified » :
                  // l'avatar passe au-dessus du libellé, sinon le texte se
                  // casse lettre par lettre.
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      VigieFigure.sexAvatar(option),
                      const SizedBox(height: 8),
                      Text(
                        option.label,
                        textAlign: TextAlign.center,
                        style: vigieText(
                          family: VigieFonts.nunito,
                          size: 14.5,
                          weight: FontWeight.w800,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class _HouseholdCounter extends StatelessWidget {
  const _HouseholdCounter({
    required this.count,
    required this.onMinus,
    required this.onPlus,
  });

  final int count;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      // Illustration fournie par l'équipe ; le nombre choisi reste lisible
      // dans le compteur juste en dessous.
      ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: AspectRatio(
          aspectRatio: 954 / 272,
          child: Image.asset(
            'assets/images/illu_foyer.jpg',
            fit: BoxFit.cover,
            semanticLabel: 'Une maison et les personnes qui y vivent',
          ),
        ),
      ),
      const SizedBox(height: 14),
      Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: VigieColors.surfaceAlt,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Semantics(
              button: true,
              label: 'Une personne de moins',
              child: GestureDetector(
                onTap: onMinus,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: VigieColors.white,
                    shape: BoxShape.circle,
                    boxShadow: vigieShadow(6, 14, const Color(0x1413254B)),
                  ),
                  alignment: Alignment.center,
                  child: const StrokeIcon(
                    VigiePaths.minus,
                    size: 22,
                    color: VigieColors.green,
                    strokeWidth: 3,
                  ),
                ),
              ),
            ),
            Column(
              children: [
                Text(
                  '$count',
                  style: vigieText(
                    family: VigieFonts.nunito,
                    size: 30,
                    weight: FontWeight.w900,
                    height: 1,
                  ),
                ),
                Text(
                  count > 1 ? 'personnes' : 'personne',
                  style: vigieText(
                    family: VigieFonts.nunito,
                    size: 12.5,
                    weight: FontWeight.w700,
                    color: VigieColors.slateAlt,
                  ),
                ),
              ],
            ),
            Semantics(
              button: true,
              label: 'Une personne de plus',
              child: GestureDetector(
                onTap: onPlus,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: vigieCtaGradient,
                    shape: BoxShape.circle,
                    boxShadow: vigieShadow(6, 14, const Color(0x4D178A3A)),
                  ),
                  alignment: Alignment.center,
                  child: const StrokeIcon(
                    VigiePaths.plus,
                    size: 22,
                    color: VigieColors.white,
                    strokeWidth: 3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _CardStatus extends StatelessWidget {
  const _CardStatus({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        message,
        style: vigieText(
          family: VigieFonts.nunito,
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
                family: VigieFonts.nunito,
                size: 14,
                weight: FontWeight.w800,
                color: VigieColors.green,
              ),
            ),
          ),
        ),
      ],
    ],
  );
}
