import 'package:dio/dio.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import 'app_environment.dart';

/// Réglage « Connexion au service », présent dans les deux espaces.
///
/// Il permet de passer de la simulation aux services réels **sans
/// recompiler** : utile le jour de la démonstration, quand le jury demande à
/// voir l'application branchée pour de vrai.
///
/// Changer d'environnement recrée toute l'application : la session en cours
/// est fermée, pour qu'aucune donnée de démonstration ne se mélange aux
/// données du service.
class ServerSettingsCard extends StatefulWidget {
  const ServerSettingsCard({super.key});

  @override
  State<ServerSettingsCard> createState() => _ServerSettingsCardState();
}

class _ServerSettingsCardState extends State<ServerSettingsCard> {
  late AppEnvironment _draft = appEnvironment.value;
  late final _auth = TextEditingController(text: _draft.authBaseUrl);
  late final _surveillance = TextEditingController(
    text: _draft.surveillanceBaseUrl,
  );

  bool _testing = false;
  String? _authResult;
  String? _surveillanceResult;

  @override
  void dispose() {
    _auth.dispose();
    _surveillance.dispose();
    super.dispose();
  }

  /// Vérifie que chaque service répond, avant de basculer dessus.
  Future<void> _test() async {
    setState(() {
      _testing = true;
      _authResult = null;
      _surveillanceResult = null;
    });

    final results = await Future.wait([
      _ping(_auth.text.trim(), 'syndromes'),
      _ping(_surveillance.text.trim(), 'orientation/rules'),
    ]);

    if (!mounted) return;
    setState(() {
      _testing = false;
      _authResult = results[0];
      _surveillanceResult = results[1];
    });
  }

  static Future<String> _ping(String baseUrl, String path) async {
    if (baseUrl.isEmpty) return 'Adresse vide';
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl.endsWith('/') ? baseUrl : '$baseUrl/',
        connectTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 6),
      ),
    );
    try {
      final response = await dio.get<dynamic>(path);
      return 'Répond (${response.statusCode})';
    } on DioException catch (exception) {
      final code = exception.response?.statusCode;
      return code == null
          ? 'Injoignable : vérifiez l\'adresse et le réseau'
          : 'Réponse $code';
    } on Object {
      return 'Injoignable';
    } finally {
      dio.close(force: true);
    }
  }

  void _apply() {
    // Dernière action : l'application repart de l'écran d'ouverture.
    appEnvironment.value = _draft.copyWith(
      authBaseUrl: _auth.text.trim(),
      surveillanceBaseUrl: _surveillance.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pending =
        _draft != appEnvironment.value ||
        _auth.text.trim() != appEnvironment.value.authBaseUrl ||
        _surveillance.text.trim() != appEnvironment.value.surveillanceBaseUrl;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: VigieColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: VigieShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.server, size: 19, color: VigieColors.blue),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Connexion au service',
                  style: vigieText(
                    family: VigieFonts.app,
                    size: 16,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Choice(
            label: 'Démonstration',
            detail: 'Données fictives, aucune requête réseau.',
            selected: _draft.demo,
            onTap: () => setState(() => _draft = _draft.copyWith(demo: true)),
          ),
          const SizedBox(height: 8),
          _Choice(
            label: 'Services réels',
            detail: 'Auth et Surveillance, sur le réseau local.',
            selected: !_draft.demo,
            onTap: () => setState(() => _draft = _draft.copyWith(demo: false)),
          ),
          if (!_draft.demo) ...[
            const SizedBox(height: 14),
            _Field(
              label: 'Auth',
              controller: _auth,
              result: _authResult,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 10),
            _Field(
              label: 'Surveillance',
              controller: _surveillance,
              result: _surveillanceResult,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 10),
            Text(
              'Depuis un téléphone, « localhost » désigne le téléphone '
              'lui-même : utilisez l\'adresse du poste sur le réseau.',
              style: vigieText(
                family: VigieFonts.app,
                size: 12,
                weight: FontWeight.w500,
                color: VigieColors.slateAlt,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            _Button(
              label: _testing ? 'Test en cours…' : 'Tester la connexion',
              filled: false,
              onTap: _testing ? null : _test,
            ),
          ],
          const SizedBox(height: 10),
          _Button(
            label: _draft.demo
                ? 'Passer en démonstration'
                : 'Se brancher sur les services',
            filled: true,
            onTap: pending ? _apply : null,
          ),
          if (pending) ...[
            const SizedBox(height: 8),
            Text(
              'L\'application redémarre sur l\'écran d\'ouverture et la '
              'session en cours est fermée.',
              style: vigieText(
                family: VigieFonts.app,
                size: 12,
                weight: FontWeight.w500,
                color: VigieColors.slateAlt,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.detail,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    inMutuallyExclusiveGroup: true,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? VigieColors.greenSurfaceFaint : VigieColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? VigieColors.green : VigieColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? LucideIcons.circleCheck : LucideIcons.circle,
              size: 18,
              color: selected ? VigieColors.green : VigieColors.slateFaint,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: vigieText(
                      family: VigieFonts.app,
                      size: 14.5,
                      weight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    detail,
                    style: vigieText(
                      family: VigieFonts.app,
                      size: 12,
                      weight: FontWeight.w500,
                      color: VigieColors.slate,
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

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    required this.result,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? result;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: vigieText(
          family: VigieFonts.app,
          size: 12.5,
          weight: FontWeight.w700,
          color: VigieColors.slate,
        ),
      ),
      const SizedBox(height: 4),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: VigieColors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: VigieColors.border),
        ),
        child: TextField(
          controller: controller,
          onChanged: (_) => onChanged(),
          keyboardType: TextInputType.url,
          autocorrect: false,
          style: vigieText(
            family: VigieFonts.app,
            size: 13.5,
            weight: FontWeight.w600,
          ),
          decoration: const InputDecoration(
            isDense: true,
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 12),
            hintText: 'http://192.168.0.10:8001/api/v1',
          ),
        ),
      ),
      if (result != null) ...[
        const SizedBox(height: 4),
        Text(
          result!,
          style: vigieText(
            family: VigieFonts.app,
            size: 12,
            weight: FontWeight.w700,
            color: result!.startsWith('Répond')
                ? VigieColors.green
                : VigieColors.redText,
          ),
        ),
      ],
    ],
  );
}

class _Button extends StatelessWidget {
  const _Button({
    required this.label,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final bool filled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: double.infinity,
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: !enabled
                ? VigieColors.neutralSurface
                : filled
                ? VigieColors.green
                : VigieColors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: enabled && !filled
                  ? VigieColors.green
                  : Colors.transparent,
            ),
          ),
          child: Text(
            label,
            style: vigieText(
              family: VigieFonts.app,
              size: 14.5,
              weight: FontWeight.w800,
              color: !enabled
                  ? VigieColors.slateFaint
                  : filled
                  ? VigieColors.white
                  : VigieColors.green,
            ),
          ),
        ),
      ),
    );
  }
}
