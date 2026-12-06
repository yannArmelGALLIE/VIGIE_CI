import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/stroke_icon.dart';
import '../../../core/text/search_text.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/router/app_router.dart';
import '../application/citizen_session.dart';
import '../data/locality.dart';
import '../data/locality_repository.dart';

/// Planche 1 — « Choix de la localité ».
class LocalitySelectionScreen extends ConsumerStatefulWidget {
  const LocalitySelectionScreen({super.key});

  @override
  ConsumerState<LocalitySelectionScreen> createState() =>
      _LocalitySelectionScreenState();
}

class _LocalitySelectionScreenState
    extends ConsumerState<LocalitySelectionScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _pickedId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _continue(List<Locality> localities) {
    final picked = localities.where((item) => item.id == _pickedId).firstOrNull;
    if (picked == null) return;
    ref.read(selectedLocalityProvider.notifier).select(picked);
    AppRoutes.goCitizenHome(context);
  }

  @override
  Widget build(BuildContext context) {
    final localities = ref.watch(localitiesProvider);
    final districts = ref.watch(districtNamesProvider);
    final selected = ref.watch(selectedLocalityProvider);
    _pickedId ??= selected?.id;

    final all = localities.value ?? const <Locality>[];
    // On cherche sur la ville et sur sa région, sans tenir compte des
    // accents ni de la casse.
    final needle = normalizeForSearch(_query);
    final filtered = needle.isEmpty
        ? all
        : all
              .where(
                (item) =>
                    normalizeForSearch(item.name).contains(needle) ||
                    normalizeForSearch(
                      districts.value?[item.districtId] ?? '',
                    ).contains(needle),
              )
              .toList(growable: false);

    return Scaffold(
      backgroundColor: VigieColors.white,
      body: Stack(
        children: [
          Positioned(
            top: -140,
            left: -120,
            child: Container(
              width: 340,
              height: 340,
              decoration: const BoxDecoration(
                color: VigieColors.greenHalo,
                shape: BoxShape.circle,
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(
                    top: 28,
                    left: 24,
                    right: 24,
                    bottom: 8,
                  ),
                  child: Column(children: [const VigieWordmark(fontSize: 26)]),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        Text(
                          'Où habitez-vous ?',
                          style: vigieText(
                            family: VigieFonts.montserrat,
                            size: 24,
                            weight: FontWeight.w800,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Choisissez votre localité pour recevoir les '
                          'messages de prévention de votre zone.',
                          style: vigieText(
                            family: VigieFonts.montserrat,
                            size: 14,
                            weight: FontWeight.w500,
                            color: VigieColors.slate,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _SearchField(
                          controller: _searchController,
                          onChanged: (value) => setState(() => _query = value),
                        ),
                        const SizedBox(height: 14),
                        Expanded(
                          child: localities.when(
                            loading: () => const _ListStatus(
                              message: 'Chargement des localités…',
                            ),
                            error: (error, _) => _ListStatus(
                              message: error is FormatException
                                  ? 'Les données des localités reçues ne sont '
                                        'pas valides.'
                                  : 'Impossible de charger les localités. '
                                        'Vérifiez la connexion puis réessayez.',
                              detail: error is ApiException
                                  ? error.message
                                  : null,
                              onRetry: () => ref.invalidate(localitiesProvider),
                            ),
                            data: (items) => items.isEmpty
                                ? const _ListStatus(
                                    message:
                                        'Aucune localité disponible pour le '
                                        'moment.',
                                  )
                                : filtered.isEmpty
                                ? _ListStatus(
                                    message:
                                        'Aucune localité ne correspond à '
                                        '« $_query ».',
                                  )
                                : ListView.separated(
                                    padding: EdgeInsets.zero,
                                    itemCount: filtered.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 8),
                                    itemBuilder: (context, index) {
                                      final locality = filtered[index];
                                      return _LocalityTile(
                                        name: locality.name,
                                        region:
                                            districts.value?[locality
                                                .districtId] ??
                                            '',
                                        selected: locality.id == _pickedId,
                                        onTap: () => setState(
                                          () => _pickedId = locality.id,
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  decoration: const BoxDecoration(
                    color: VigieColors.white,
                    border: Border(
                      top: BorderSide(color: VigieColors.borderSoft),
                    ),
                  ),
                  padding: const EdgeInsets.only(
                    top: 14,
                    left: 24,
                    right: 24,
                    bottom: 28,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const StrokeIcon(
                            VigiePaths.lockSmall,
                            size: 14,
                            color: VigieColors.slate,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Votre position GPS n\'est jamais utilisée.',
                            style: vigieText(
                              family: VigieFonts.montserrat,
                              size: 12,
                              weight: FontWeight.w600,
                              color: VigieColors.slate,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      VigieCta(
                        label: 'Continuer',
                        onPressed: () => _continue(all),
                        trailing: const StrokeIcon(
                          VigiePaths.arrowRightWide,
                          size: 22,
                          color: VigieColors.white,
                          strokeWidth: 2.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    height: 52,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: VigieColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: VigieColors.borderMid, width: 1.5),
    ),
    child: Row(
      children: [
        const StrokeIcon(VigiePaths.search, size: 20, color: VigieColors.slate),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            style: vigieText(
              family: VigieFonts.montserrat,
              size: 15,
              weight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              hintText: 'Rechercher une localité',
              hintStyle: vigieText(
                family: VigieFonts.montserrat,
                size: 15,
                weight: FontWeight.w500,
                color: VigieColors.slate,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _LocalityTile extends StatelessWidget {
  const _LocalityTile({
    required this.name,
    required this.region,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String region;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    selected: selected,
    button: true,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? VigieColors.greenSurface : VigieColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? VigieColors.greenAccent : VigieColors.border,
            width: selected ? 2 : 1.5,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    name,
                    style: vigieText(
                      family: VigieFonts.montserrat,
                      size: 15,
                      weight: FontWeight.w700,
                    ),
                  ),
                  if (region.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      region,
                      style: vigieText(
                        family: VigieFonts.montserrat,
                        size: 12,
                        weight: FontWeight.w500,
                        color: VigieColors.slate,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? VigieColors.greenAccent
                      : const Color(0xFFB8C4BC),
                  width: 2,
                ),
              ),
              alignment: Alignment.center,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected
                      ? VigieColors.greenAccent
                      : Colors.transparent,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// États de chargement et d'erreur : la liste de la maquette suppose les
/// données déjà présentes, le service peut cependant être indisponible.
class _ListStatus extends StatelessWidget {
  const _ListStatus({required this.message, this.detail, this.onRetry});

  final String message;
  final String? detail;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        message,
        style: vigieText(
          family: VigieFonts.montserrat,
          size: 14,
          weight: FontWeight.w600,
          color: VigieColors.slate,
          height: 1.45,
        ),
      ),
      if (detail != null) ...[
        const SizedBox(height: 4),
        Text(
          detail!,
          style: vigieText(
            family: VigieFonts.montserrat,
            size: 12,
            weight: FontWeight.w500,
            color: VigieColors.slateAlt,
          ),
        ),
      ],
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
                family: VigieFonts.montserrat,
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
