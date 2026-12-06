import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/stroke_icon.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/router/app_router.dart';
import '../../asc/presentation/widgets/asc_chrome.dart';
import '../../citizen/application/citizen_session.dart';
import '../data/map_models.dart';
import '../data/map_repository.dart';
import 'map_vigilance.dart';
import 'widgets/geojson_borders.dart';
import 'widgets/locality_sheet.dart';
import 'widgets/map_legend.dart';

/// Carte citoyenne : fond OpenStreetMap, frontières administratives
/// facultatives et couche de vigilance publiée par le service.
///
/// La carte ne montre que des données agrégées et validées : jamais un
/// signalement, jamais une alerte en attente, jamais la position de
/// l'utilisateur.
class CitizenMapScreen extends ConsumerStatefulWidget {
  const CitizenMapScreen({this.professional = false, super.key});

  /// Ouvert depuis l'espace agent : la navigation reste dans cet espace.
  final bool professional;

  @override
  ConsumerState<CitizenMapScreen> createState() => _CitizenMapScreenState();
}

class _CitizenMapScreenState extends ConsumerState<CitizenMapScreen> {
  final _controller = MapController();
  final _search = TextEditingController();

  MapLocalityHealth? _selected;
  List<Polygon> _borders = const [];
  bool _bordersRequested = false;
  String _query = '';

  /// Cadrage initial sur la Côte d'Ivoire.
  static const _center = LatLng(7.54, -5.55);
  static const _zoom = 6.1;
  static final _bounds = LatLngBounds(
    const LatLng(3.9, -9.1),
    const LatLng(11.2, -2.2),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bordersRequested) return;
    _bordersRequested = true;
    GeoJsonBorders.load(DefaultAssetBundle.of(context)).then((polygons) {
      if (mounted && polygons.isNotEmpty) {
        setState(() => _borders = polygons);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _search.dispose();
    super.dispose();
  }

  void _select(MapLocalityHealth locality, {double zoom = 8.5}) {
    setState(() {
      _selected = locality;
      _query = '';
      _search.clear();
    });
    FocusScope.of(context).unfocus();
    _controller.move(LatLng(locality.latitude, locality.longitude), zoom);
  }

  void _recenter() {
    setState(() => _selected = null);
    _controller.move(_center, _zoom);
  }

  @override
  Widget build(BuildContext context) {
    final localities = ref.watch(mapLocalitiesProvider);
    final items = localities.value ?? const <MapLocalityHealth>[];
    final session = ref.watch(selectedLocalityProvider);
    final matches = _query.isEmpty
        ? const <MapLocalityHealth>[]
        : items
              .where(
                (item) =>
                    item.name.toLowerCase().contains(_query.toLowerCase()),
              )
              .take(5)
              .toList(growable: false);

    return Scaffold(
      backgroundColor: VigieColors.surface,
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _controller,
                  options: MapOptions(
                    initialCenter: _center,
                    initialZoom: _zoom,
                    minZoom: 5,
                    maxZoom: 12,
                    cameraConstraint: CameraConstraint.containCenter(
                      bounds: _bounds,
                    ),
                    onTap: (_, _) => setState(() => _selected = null),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'ci.sante.vigie_ci',
                      maxNativeZoom: 19,
                    ),
                    if (_borders.isNotEmpty) PolygonLayer(polygons: _borders),
                    MarkerLayer(
                      markers: [
                        for (final locality in items)
                          Marker(
                            point: LatLng(
                              locality.latitude,
                              locality.longitude,
                            ),
                            width: 116,
                            height: 52,
                            alignment: Alignment.topCenter,
                            child: _LocalityMarker(
                              locality: locality,
                              selected: _selected?.id == locality.id,
                              onTap: () => _select(locality),
                            ),
                          ),
                      ],
                    ),
                    // OpenStreetMap impose une attribution visible.
                    SimpleAttributionLayer(
                      backgroundColor: const Color(0xCCFFFFFF),
                      builder: (context) => Text(
                        '© OpenStreetMap',
                        style: vigieText(
                          family: VigieFonts.montserrat,
                          size: 10,
                          weight: FontWeight.w600,
                          color: VigieColors.slate,
                        ),
                      ),
                    ),
                  ],
                ),
                SafeArea(
                  bottom: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                        child: Row(
                          children: [
                            VigieRoundButton(
                              paths: VigiePaths.chevronLeft,
                              semanticLabel: 'Retour à l\'accueil',
                              onPressed: () => widget.professional
                                  ? AppRoutes.goAscHome(context)
                                  : AppRoutes.goCitizenHome(context),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _SearchField(
                                controller: _search,
                                onChanged: (value) =>
                                    setState(() => _query = value),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (matches.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(70, 8, 16, 0),
                          child: _SearchResults(
                            matches: matches,
                            onSelect: _select,
                          ),
                        ),
                      _StateBanner(
                        state: localities,
                        onRetry: () => ref.invalidate(mapLocalitiesProvider),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 16,
                  bottom: _selected == null ? 24 : 0,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 180),
                    opacity: _selected == null ? 1 : 0,
                    child: MapLegend(
                      published:
                          localities.value?.any((item) => item.published) ??
                          false,
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  bottom: _selected == null ? 24 : 0,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 180),
                    opacity: _selected == null ? 1 : 0,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (session != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _MapButton(
                              paths: VigiePaths.mapPinSimple,
                              label: 'Centrer sur ${session.name}',
                              onPressed: () {
                                final match = items
                                    .where((item) => item.name == session.name)
                                    .firstOrNull;
                                if (match != null) _select(match);
                              },
                            ),
                          ),
                        _MapButton(
                          paths: VigiePaths.home,
                          label: 'Revoir toute la Côte d\'Ivoire',
                          onPressed: _recenter,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_selected != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: LocalitySheet(
                      locality: _selected!,
                      onClose: () => setState(() => _selected = null),
                      onPrevention: () => widget.professional
                          ? AppRoutes.goAscPrevention(context)
                          : AppRoutes.goPrevention(context),
                    ),
                  ),
              ],
            ),
          ),
          if (widget.professional)
            AscNav(
              current: AscTab.map,
              onSelect: (tab) => AppRoutes.goAscTab(context, tab),
            ),
        ],
      ),
    );
  }
}

class _LocalityMarker extends StatelessWidget {
  const _LocalityMarker({
    required this.locality,
    required this.selected,
    required this.onTap,
  });

  final MapLocalityHealth locality;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = MapVigilance.of(locality);
    return Semantics(
      button: true,
      selected: selected,
      label: '${locality.name}, ${MapVigilance.label(locality)}',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: selected ? 24 : 18,
              height: selected ? 24 : 18,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: VigieColors.white, width: 3),
                boxShadow: vigieShadow(4, 10, const Color(0x3313254B)),
              ),
            ),
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xF2FFFFFF),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                locality.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: vigieText(
                  family: VigieFonts.montserrat,
                  size: 11,
                  weight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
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
    height: 48,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: VigieColors.white,
      borderRadius: BorderRadius.circular(999),
      boxShadow: VigieShadows.chip,
    ),
    child: Row(
      children: [
        const StrokeIcon(
          VigiePaths.search,
          size: 18,
          color: VigieColors.slate,
          strokeWidth: 2.2,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            style: vigieText(
              family: VigieFonts.montserrat,
              size: 15,
              weight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: 'Rechercher une ville',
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

class _SearchResults extends StatelessWidget {
  const _SearchResults({required this.matches, required this.onSelect});

  final List<MapLocalityHealth> matches;
  final ValueChanged<MapLocalityHealth> onSelect;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: VigieColors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: VigieShadows.card,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final locality in matches)
          Semantics(
            button: true,
            child: GestureDetector(
              onTap: () => onSelect(locality),
              behavior: HitTestBehavior.opaque,
              child: Container(
                constraints: const BoxConstraints(minHeight: 46),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: MapVigilance.of(locality),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        locality.name,
                        style: vigieText(
                          family: VigieFonts.montserrat,
                          size: 15,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.paths,
    required this.label,
    required this.onPressed,
  });

  final String paths;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: VigieColors.white,
          shape: BoxShape.circle,
          boxShadow: VigieShadows.chip,
        ),
        alignment: Alignment.center,
        child: StrokeIcon(
          paths,
          size: 20,
          color: VigieColors.green,
          strokeWidth: 2.2,
        ),
      ),
    ),
  );
}

/// Chargement, erreur et absence de données, au-dessus de la carte.
class _StateBanner extends StatelessWidget {
  const _StateBanner({required this.state, required this.onRetry});

  final AsyncValue<List<MapLocalityHealth>> state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final error = state.error;
    final items = state.value;

    if (state.isLoading && items == null) {
      return const _Banner(
        icon: VigiePaths.infoSmall,
        text: 'Chargement de la carte sanitaire…',
      );
    }
    if (error != null) {
      return _Banner(
        icon: error is MapAccessDenied
            ? VigiePaths.lockSmall
            : error is MapNotPublished
            ? VigiePaths.infoSmall
            : error is FormatException
            ? VigiePaths.alertTriangle
            : VigiePaths.wifiOff,
        text: switch (error) {
          MapAccessDenied() => 'Cette carte n\'est pas ouverte à votre compte.',
          MapNotPublished() =>
            'Le service ne publie pas encore les niveaux par localité.',
          FormatException() => 'Les données reçues ne sont pas valides.',
          _ => 'Carte sanitaire indisponible. Vérifiez la connexion.',
        },
        onRetry: error is MapAccessDenied || error is MapNotPublished
            ? null
            : onRetry,
      );
    }
    if (items != null && items.isEmpty) {
      return const _Banner(
        icon: VigiePaths.infoSmall,
        text: 'Aucune information sanitaire disponible pour le moment.',
      );
    }
    return const SizedBox.shrink();
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.icon, required this.text, this.onRetry});

  final String icon;
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: VigieColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: VigieShadows.chip,
      ),
      child: Row(
        children: [
          StrokeIcon(
            icon,
            size: 18,
            color: VigieColors.slate,
            strokeWidth: 2.2,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: vigieText(
                family: VigieFonts.montserrat,
                size: 13,
                weight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(width: 10),
            Semantics(
              button: true,
              child: GestureDetector(
                onTap: onRetry,
                behavior: HitTestBehavior.opaque,
                child: Text(
                  'Réessayer',
                  style: vigieText(
                    family: VigieFonts.montserrat,
                    size: 13,
                    weight: FontWeight.w800,
                    color: VigieColors.green,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}
