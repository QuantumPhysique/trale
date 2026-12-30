import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/changelog.dart';
import 'package:trale/core/health_connect_service.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/quick_actions_service.dart';
import 'package:trale/pages/measurement_screen.dart';
import 'package:trale/pages/overview.dart';
import 'package:trale/pages/settings_overview.dart';
import 'package:trale/pages/stat_screen.dart';
import 'package:trale/widget/add_weight_dialog.dart';
import 'package:trale/widget/github_star_banner.dart';
import 'package:trale/widget/user_dialog.dart';

/// home scaffold
class Home extends StatefulWidget {
  /// constructor
  const Home({super.key});
  @override
  /// create state
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  bool _popupShown = false;
  late final Stream<List<Measurement>> _measurementStream =
      MeasurementDatabase().streamController.stream;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Open the add-weight dialog when launched via the home-screen shortcut.
    // Handles the warm-start case (app already running) and flushes any
    // pending request stored during cold start.
    QuickActionsService().registerHandler(_onShortcut);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    QuickActionsService().unregisterHandler();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Check if Health Connect integration is enabled and trigger
      // a 30-day sync on app resume.
      if (Preferences().healthConnectEnabled &&
          Preferences().healthConnectImportEnabled) {
        HealthConnectService().importMeasurements(days: 30);
      }
    }
  }

  void _onShortcut() {
    // Defer to the next frame so the navigator/overlay is ready to host the
    // dialog (the handler may fire during initState on cold start).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_popupShown) {
        _onFABPressed();
      }
    });
  }

  Future<void> _onFABPressed() async {
    setState(() {
      _popupShown = true;
    });
    await showTodaysAddWeightDialog(context);
    setState(() {
      _popupShown = false;
    });
  }

  void _onPostInit(BuildContext ctx) {
    if (Preferences().showChangelog) {
      Preferences().showChangelog = false;
      showQPChangelog(ctx, changelog, headerWidget: const GithubStarBanner());
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Measurement>>(
      stream: _measurementStream,
      builder: (BuildContext context, _) => _homePage(context),
    );
  }

  Widget _homePage(BuildContext context) {
    return QPHomePage(
      // No tab has a text field; only dialogs open the keyboard and they
      // float above it, so the tabs must not be squeezed by its inset.
      resizeToAvoidBottomInset: false,
      tabs: <QPHomeTab>[
        QPHomeTab(
          icon: PPIcon(PhosphorIconsDuotone.lineSegments, context),
          selectedIcon: PPIcon(PhosphorIconsFill.lineSegments, context),
          label: context.l10n.home,
          buildContent: (TabController tc) => OverviewScreen(tabController: tc),
        ),
        QPHomeTab(
          icon: PPIcon(PhosphorIconsDuotone.trophy, context),
          selectedIcon: PPIcon(PhosphorIconsFill.trophy, context),
          label: context.l10n.achievements,
          buildContent: (TabController tc) => StatsScreen(tabController: tc),
        ),
        QPHomeTab(
          icon: PPIcon(PhosphorIconsDuotone.archive, context),
          selectedIcon: PPIcon(PhosphorIconsFill.archive, context),
          label: context.l10n.measurements,
          buildContent: (TabController tc) =>
              MeasurementScreen(tabController: tc),
        ),
      ],
      // On wide windows, the list shows beside the chart on demand instead
      // of as a tab of its own.
      supportingTabs: const <int, int>{0: 2},
      settingsPageBuilder: (_) => const SettingsOverviewPage(),
      settingsTooltip: context.l10n.settings,
      onUserPressed: () => showUserDialog(context: context),
      userTooltip: context.l10n.user,
      // The empty diary has a button of its own.
      onFABPressed: _popupShown || MeasurementDatabase().isEmpty
          ? null
          : _onFABPressed,
      fabOnFirstTabOnly: true,
      fabTooltip: context.l10n.addWeight,
      onPostInit: _onPostInit,
    );
  }
}
