import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/citizen/application/citizen_session.dart';
import '../../features/citizen/presentation/citizen_home_screen.dart';
import '../../features/citizen/presentation/locality_selection_screen.dart';
import '../../features/citizen/presentation/settings_screen.dart';
import '../../features/citizen/presentation/welcome_screen.dart';
import '../../features/map/presentation/citizen_map_screen.dart';
import '../../features/prevention/presentation/prevention_feed_screen.dart';
import '../../features/reports/data/report_models.dart';
import '../../features/reports/presentation/report_form_screen.dart';
import '../../features/reports/presentation/vigilance_screen.dart';
import '../../features/reports/presentation/rules_screen.dart';
import '../../features/reports/presentation/severity_screen.dart';
import '../../features/asc/presentation/asc_home_screen.dart';
import '../../features/asc/presentation/asc_login_screen.dart';
import '../../features/asc/presentation/asc_profile_screen.dart';
import '../../features/asc/presentation/asc_report_detail_screen.dart';
import '../../features/asc/presentation/asc_reports_screen.dart';
import '../../features/asc/presentation/asc_saved_screen.dart';
import '../../features/asc/presentation/asc_settings_screen.dart';
import '../../features/asc/presentation/asc_prevention_screen.dart';
import '../../features/asc/presentation/widgets/asc_chrome.dart';
import '../../features/asc/presentation/space_choice_screen.dart';
import '../../features/assistant/presentation/assistant_screen.dart';
import '../../features/asc/application/asc_session.dart';
import '../design/widgets.dart';

abstract final class AppRoutes {
  static const splash = '/';
  static const localitySelection = '/citizen/locality';
  static const citizenHome = '/citizen/home';
  static const reportForm = '/citizen/report';
  static const reportSeverity = '/citizen/report/severity';
  static const vigilance = '/citizen/report/vigilance';
  static const citizenMap = '/citizen/map';
  static const assistant = '/citizen/assistant';
  static const preventionFeed = '/citizen/prevention';
  static const rules = '/citizen/rules';
  static const settings = '/citizen/settings';
  static const selectSpace = '/select-space';
  static const ascLogin = '/asc/login';
  static const ascHome = '/asc/home';
  static const ascReport = '/asc/report';
  static const ascReportSeverity = '/asc/report/severity';
  static const ascVigilance = '/asc/report/vigilance';
  static const ascSaved = '/asc/report/saved';
  static const ascReports = '/asc/reports';
  static const ascReportDetail = '/asc/reports/:id';
  static const ascMap = '/asc/map';
  static const ascPrevention = '/asc/prevention';
  static const ascProfile = '/asc/profile';
  static const ascSettings = '/asc/settings';
  static const ascRules = '/asc/rules';

  static void goLocality(BuildContext context) => context.go(localitySelection);

  static void goCitizenHome(BuildContext context) => context.go(citizenHome);

  /// Assistant anti-rumeurs : espace citoyen uniquement.
  static void goAssistant(BuildContext context) => context.go(assistant);

  static void goReport(BuildContext context) => context.go(reportForm);

  static void goSeverity(BuildContext context) => context.go(reportSeverity);

  static void goVigilance(BuildContext context, ReportResult result) =>
      context.go(vigilance, extra: result);

  static void goMap(BuildContext context) => context.go(citizenMap);

  static void goPrevention(BuildContext context) => context.go(preventionFeed);

  static void goSettings(BuildContext context) => context.go(settings);
  static void goSpaceChoice(BuildContext context) => context.go(selectSpace);
  static void goAscLogin(BuildContext context) => context.go(ascLogin);
  static void goAscHome(BuildContext context) => context.go(ascHome);
  static void goAscReport(BuildContext context) => context.go(ascReport);
  static void goAscSeverity(BuildContext context) =>
      context.go(ascReportSeverity);
  static void goAscVigilance(BuildContext context, ReportResult result) =>
      context.go(ascVigilance, extra: result);

  /// Signalement gardé sur l'appareil, faute de réseau.
  static void goAscSaved(BuildContext context) => context.go(ascSaved);
  static void goAscReports(BuildContext context) => context.go(ascReports);
  static void goAscReportDetail(BuildContext context, String id) =>
      context.go('/asc/reports/$id');
  static void goAscMap(BuildContext context) => context.go(ascMap);

  /// Les règles s'ouvrent au-dessus de l'écran agent, sans quitter son
  /// espace.
  static void goAscRules(BuildContext context) => context.push(ascRules);
  static void goAscPrevention(BuildContext context) =>
      context.go(ascPrevention);
  static void goAscProfile(BuildContext context) => context.go(ascProfile);
  static void goAscSettings(BuildContext context) => context.go(ascSettings);
  static void goAscTab(BuildContext context, AscTab tab) => switch (tab) {
    AscTab.home => goAscHome(context),
    AscTab.reports => goAscReports(context),
    AscTab.map => goAscMap(context),
    AscTab.profile => goAscProfile(context),
  };

  /// Les règles s'ouvrent au-dessus de l'écran courant : la planche 7 revient
  /// à l'écran d'où elle a été ouverte.
  static void goRules(BuildContext context) => context.push(rules);

  static void goTab(BuildContext context, VigieTab tab) => switch (tab) {
    VigieTab.home => goCitizenHome(context),
    VigieTab.report => goReport(context),
    VigieTab.prevention => goPrevention(context),
    VigieTab.settings => goSettings(context),
  };
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.localitySelection,
        builder: (context, state) => const LocalitySelectionScreen(),
      ),
      GoRoute(
        path: AppRoutes.citizenHome,
        builder: (context, state) => const CitizenHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.reportForm,
        builder: (context, state) => const ReportFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.reportSeverity,
        builder: (context, state) => const SeverityScreen(),
      ),
      GoRoute(
        path: AppRoutes.vigilance,
        builder: (context, state) {
          final result = state.extra;
          return result is ReportResult
              ? VigilanceScreen(result: result)
              : const CitizenHomeScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.assistant,
        builder: (context, state) => const AssistantScreen(),
      ),
      GoRoute(
        path: AppRoutes.citizenMap,
        builder: (context, state) => const CitizenMapScreen(),
      ),
      GoRoute(
        path: AppRoutes.preventionFeed,
        builder: (context, state) => const PreventionFeedScreen(),
      ),
      GoRoute(
        path: AppRoutes.rules,
        builder: (context, state) => const RulesScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.selectSpace,
        builder: (context, state) => const SpaceChoiceScreen(),
      ),
      GoRoute(
        path: AppRoutes.ascLogin,
        builder: (context, state) => const AscLoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.ascHome,
        builder: (context, state) => const AscHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.ascReport,
        builder: (context, state) => const ReportFormScreen(professional: true),
      ),
      GoRoute(
        path: AppRoutes.ascReportSeverity,
        builder: (context, state) => const SeverityScreen(professional: true),
      ),
      GoRoute(
        path: AppRoutes.ascVigilance,
        builder: (context, state) {
          final result = state.extra;
          return result is ReportResult
              ? VigilanceScreen(result: result, professional: true)
              : const AscHomeScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.ascSaved,
        builder: (context, state) => const AscSavedScreen(),
      ),
      GoRoute(
        path: AppRoutes.ascReports,
        builder: (context, state) => const AscReportsScreen(),
      ),
      GoRoute(
        path: AppRoutes.ascReportDetail,
        builder: (context, state) {
          final id = state.pathParameters['id'];
          return id == null
              ? const AscReportsScreen()
              : AscReportDetailScreen(id: id);
        },
      ),
      GoRoute(
        path: AppRoutes.ascMap,
        builder: (context, state) => const CitizenMapScreen(professional: true),
      ),
      GoRoute(
        path: AppRoutes.ascPrevention,
        builder: (context, state) => const AscPreventionScreen(),
      ),
      GoRoute(
        path: AppRoutes.ascProfile,
        builder: (context, state) => const AscProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.ascRules,
        builder: (context, state) => const RulesScreen(),
      ),
      GoRoute(
        path: AppRoutes.ascSettings,
        builder: (context, state) => const AscSettingsScreen(),
      ),
    ],
    // Sans localité choisie, le parcours repart du choix de la localité :
    // c'est le premier écran de la maquette.
    redirect: (context, state) {
      final path = state.matchedLocation;
      // Écrans communs aux deux espaces : l'ouverture et le choix.
      if (path == AppRoutes.splash ||
          path == AppRoutes.selectSpace ||
          path == AppRoutes.ascLogin) {
        return null;
      }

      final session = ref.read(ascSessionProvider);
      if (path.startsWith('/asc')) {
        if (!session.connected) return AppRoutes.ascLogin;
        return null;
      }

      // Les deux espaces sont étanches : tant qu'une session agent est
      // ouverte, aucune URL citoyenne n'est servie — ni tapée à la main, ni
      // atteinte par un lien oublié dans un écran partagé. Le choix de
      // localité en fait partie : la zone de l'agent vient de son compte.
      if (session.connected) return AppRoutes.ascHome;

      if (path == AppRoutes.localitySelection) return null;
      return ref.read(selectedLocalityProvider) == null
          ? AppRoutes.localitySelection
          : null;
    },
  );

  ref.onDispose(router.dispose);
  return router;
});
