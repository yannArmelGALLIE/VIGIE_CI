import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/server_settings_card.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets.dart';
import '../../../core/design/stroke_icon.dart';
import '../../../core/router/app_router.dart';
import '../../citizen/application/citizen_session.dart';
import '../../citizen/data/locality_repository.dart';
import '../../reports/application/report_draft.dart';
import '../application/asc_session.dart';
import '../offline/report_queue.dart';

/// Connexion professionnelle.
///
/// Les comptes sont créés par les responsables autorisés : l'application
/// n'offre ni inscription ni réinitialisation. Le mot de passe n'est ni
/// journalisé ni conservé ; seul le jeton renvoyé par le serveur est gardé,
/// en mémoire.
class AscLoginScreen extends ConsumerStatefulWidget {
  const AscLoginScreen({super.key});

  @override
  ConsumerState<AscLoginScreen> createState() => _AscLoginScreenState();
}

class _AscLoginScreenState extends ConsumerState<AscLoginScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _hidden = true;
  String? _localError;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final username = _username.text.trim();
    final password = _password.text;
    if (username.isEmpty || password.isEmpty) {
      setState(
        () => _localError =
            'Renseignez votre identifiant et votre mot de '
            'passe.',
      );
      return;
    }
    setState(() => _localError = null);
    FocusScope.of(context).unfocus();

    final opened = await ref
        .read(ascSessionProvider.notifier)
        .login(username: username, password: password);
    if (!mounted || !opened) return;
    ref.read(reportDraftProvider.notifier).reset();
    // La session est de nouveau valide : ce qui attendait sur l'appareil
    // peut partir.
    unawaited(ref.read(reportQueueProvider.notifier).flush());
    final user = ref.read(ascSessionProvider).user;
    if (user?.localityId != null) {
      try {
        final localities = await ref.read(localitiesProvider.future);
        final locality = localities
            .where((item) => item.id == user!.localityId)
            .firstOrNull;
        if (locality != null) {
          ref.read(selectedLocalityProvider.notifier).select(locality);
        }
      } catch (_) {
        // Le formulaire professionnel reste sur l'identifiant serveur si le
        // référentiel de localité est indisponible.
      }
    }
    if (!mounted) return;
    AppRoutes.goAscHome(context);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(ascSessionProvider);
    final error = _localError ?? session.error;

    return Scaffold(
      backgroundColor: VigieColors.surface,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  VigieRoundButton(
                    paths: VigiePaths.chevronLeft,
                    semanticLabel: 'Revenir au choix de l\'espace',
                    onPressed: () => AppRoutes.goSpaceChoice(context),
                  ),
                  const Spacer(),
                  const VigieWordmark(fontSize: 20),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                'Connexion Agent de Santé Communautaire',
                style: vigieText(
                  family: VigieFonts.app,
                  size: 24,
                  weight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Accédez à votre espace professionnel.',
                style: vigieText(
                  family: VigieFonts.app,
                  size: 15,
                  weight: FontWeight.w500,
                  color: VigieColors.slate,
                ),
              ),
              const SizedBox(height: 24),
              _Field(
                label: 'Identifiant professionnel',
                controller: _username,
                hint: 'ex. asc_bouake_01',
                icon: LucideIcons.idCard,
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 14),
              _Field(
                label: 'Mot de passe',
                controller: _password,
                hint: '••••••••',
                icon: LucideIcons.shieldCheck,
                obscure: _hidden,
                onSubmitted: (_) => _submit(),
                trailing: Semantics(
                  button: true,
                  label: _hidden
                      ? 'Afficher le mot de passe'
                      : 'Masquer le mot de passe',
                  child: GestureDetector(
                    onTap: () => setState(() => _hidden = !_hidden),
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        _hidden ? LucideIcons.eye : LucideIcons.eyeOff,
                        size: 20,
                        color: VigieColors.slate,
                      ),
                    ),
                  ),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 14),
                VigieAlertBanner(
                  child: Text(
                    error,
                    textAlign: TextAlign.center,
                    style: vigieText(
                      family: VigieFonts.app,
                      size: 13.5,
                      weight: FontWeight.w700,
                      color: VigieColors.redTextDeep,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              VigieCta(
                label: session.busy ? 'Connexion…' : 'Se connecter',
                onPressed: session.busy ? () {} : _submit,
                height: 58,
                fontSize: 17,
              ),
              const SizedBox(height: 18),
              const VigieNote(
                strong: 'Comptes fournis par votre encadrement',
                text: ' : l\'application ne crée pas de compte.',
              ),
              const SizedBox(height: 14),
              const _EnvironmentNote(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.controller,
    required this.hint,
    required this.icon,
    required this.onSubmitted,
    this.obscure = false,
    this.trailing,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final ValueChanged<String> onSubmitted;
  final bool obscure;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: vigieText(
          family: VigieFonts.app,
          size: 13.5,
          weight: FontWeight.w700,
          color: VigieColors.inkSoft,
        ),
      ),
      const SizedBox(height: 6),
      Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: VigieColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: VigieColors.borderMid, width: 1.5),
        ),
        child: Row(
          children: [
            Icon(icon, size: 19, color: VigieColors.slate),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: controller,
                obscureText: obscure,
                autocorrect: false,
                enableSuggestions: false,
                onSubmitted: onSubmitted,
                textInputAction: TextInputAction.done,
                style: vigieText(
                  family: VigieFonts.app,
                  size: 15.5,
                  weight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: hint,
                  hintStyle: vigieText(
                    family: VigieFonts.app,
                    size: 15.5,
                    weight: FontWeight.w500,
                    color: VigieColors.slateAlt,
                  ),
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    ],
  );
}


/// Dit à quoi l'écran de connexion est branché.
///
/// Sans cela, un identifiant réel saisi en mode simulation est refusé par la
/// simulation elle-même, et le message « identifiant ou mot de passe
/// incorrect » laisse croire à une erreur de frappe.
class _EnvironmentNote extends StatelessWidget {
  const _EnvironmentNote();

  void _open(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: VigieColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: const SingleChildScrollView(child: ServerSettingsCard()),
    ),
  );

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      button: true,
      child: GestureDetector(
        onTap: () => _open(context),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Text(
            'Mode de connexion',
            style: vigieText(
              family: VigieFonts.app,
              size: 12.5,
              weight: FontWeight.w600,
              color: VigieColors.slateMuted,
            ),
          ),
        ),
      ),
    ),
  );
}
