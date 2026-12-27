import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/pages/about.dart';
import 'package:trale/pages/faq.dart';
import 'package:trale/pages/settings_chart.dart';
import 'package:trale/pages/settings_export.dart';
import 'package:trale/pages/settings_health_connect.dart';
import 'package:trale/pages/settings_home_screen.dart';
import 'package:trale/pages/settings_language.dart';
import 'package:trale/pages/settings_profile.dart';
import 'package:trale/pages/settings_reminder.dart';
import 'package:trale/pages/settings_theme.dart';
import 'package:trale/pages/settings_units.dart';
import 'package:trale/widget/sinewave.dart';

/// Settings overview page.
class SettingsOverviewPage extends StatelessWidget {
  /// Constructor.
  const SettingsOverviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;

    return QPSettingsOverviewPage(
      strings: qpStringsFromL10n(l10n),
      headerWidget: Column(
        children: <Widget>[
          QPSettingsBanner(
            leadingIcon: PhosphorIconsBold.handHeart,
            title: l10n.donation,
            subtitle: l10n.donationSubtitle,
            url: 'https://ko-fi.com/quantumphysique',
          ),
          const SineWave(),
        ],
      ),
      groups: <QPSettingsGroup>[
        QPSettingsGroup(
          title: l10n.customization,
          tiles: <QPSettingsTile>[
            QPSettingsTile(
              icon: PhosphorIconsDuotone.user,
              title: l10n.profileAndTarget,
              subtitle: l10n.profileAndTargetSubtitle,
              pageBuilder: (_) => const ProfileSettingsPage(),
            ),
            QPSettingsTile(
              icon: PhosphorIconsDuotone.chartLine,
              title: l10n.trendAndChart,
              subtitle: l10n.trendAndChartSubtitle,
              pageBuilder: (_) => const ChartSettingsPage(),
            ),
            QPSettingsTile(
              icon: PhosphorIconsDuotone.layout,
              title: l10n.homeScreen,
              subtitle: l10n.homeScreenSubtitle,
              pageBuilder: (_) => const HomeScreenSettingsPage(),
            ),
            QPSettingsTile(
              icon: PhosphorIconsDuotone.ruler,
              title: l10n.unitsAndDates,
              subtitle: l10n.unitsAndDatesSubtitle,
              pageBuilder: (_) => const UnitsSettingsPage(),
            ),
            QPSettingsTile(
              icon: PhosphorIconsDuotone.palette,
              title: l10n.theme,
              subtitle: l10n.themeSubtitle,
              pageBuilder: (_) => const ThemeSettingsPage(),
            ),
            QPSettingsTile(
              icon: PhosphorIconsDuotone.globe,
              title: l10n.language,
              subtitle: l10n.languageSubtitle,
              pageBuilder: (_) => const LanguageSettingsPage(),
            ),
          ],
        ),
        QPSettingsGroup(
          title: l10n.notifications,
          tiles: <QPSettingsTile>[
            QPSettingsTile(
              icon: PhosphorIconsDuotone.bellRinging,
              title: l10n.reminderTitle,
              subtitle: l10n.reminderSubtitle,
              pageBuilder: (_) => const ReminderSettingsPage(),
            ),
          ],
        ),
        QPSettingsGroup(
          title: l10n.dataSettings,
          tiles: <QPSettingsTile>[
            QPSettingsTile(
              icon: PhosphorIconsDuotone.database,
              title: l10n.importAndExport,
              subtitle: l10n.importAndExportSubtitle,
              pageBuilder: (_) => const ExportSettingsPage(),
            ),
            QPSettingsTile(
              icon: PhosphorIconsDuotone.heartbeat,
              title: l10n.healthConnect,
              subtitle: l10n.healthConnectSubtitle,
              pageBuilder: (_) => const HealthConnectSettingsPage(),
            ),
          ],
        ),
        QPSettingsGroup(
          title: l10n.aboutTheApp,
          tiles: <QPSettingsTile>[
            QPSettingsTile(
              icon: PhosphorIconsDuotone.question,
              title: l10n.faq,
              subtitle: l10n.faqSubtitle,
              pageBuilder: (_) => const FAQ(),
            ),
            QPSettingsTile(
              icon: PhosphorIconsDuotone.info,
              title: l10n.about,
              subtitle: l10n.aboutSubtitle,
              pageBuilder: (_) => const About(),
            ),
          ],
        ),
      ],
    );
  }
}
