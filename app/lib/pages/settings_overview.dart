import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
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
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);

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
              subtitle: _profile(context, notifier),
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
              subtitle:
                  '${notifier.dateFormat(context).format(DateTime.now())} · '
                  '${notifier.unit.name} · ${notifier.heightUnit.label}',
              pageBuilder: (_) => const UnitsSettingsPage(),
            ),
            QPSettingsTile(
              icon: PhosphorIconsDuotone.palette,
              title: l10n.theme,
              subtitle: _darkMode(l10n, notifier.themeMode),
              pageBuilder: (_) => const ThemeSettingsPage(),
            ),
            QPSettingsTile(
              icon: PhosphorIconsDuotone.globe,
              title: l10n.language,
              subtitle: notifier.language.languageLong(l10n.defaultLang),
              pageBuilder: (_) => const LanguageSettingsPage(),
            ),
          ],
        ),
        QPSettingsGroup(
          title: l10n.notifications,
          tiles: <QPSettingsTile>[
            QPSettingsTile(
              icon: PhosphorIconsDuotone.bellRinging,
              title: l10n.qp_reminderTitle,
              subtitle: _reminders(context, notifier),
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
              subtitle: _lastBackup(context, notifier),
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

  /// The name of the user and the target weight, as far as they are set.
  String _profile(BuildContext context, TraleNotifier notifier) {
    final double? target = notifier.effectiveTargetWeight;
    final String? weight = target == null
        ? null
        : notifier.unit.targetToString(target, notifier.unitPrecision);
    final String profile = <String>[
      if (notifier.userName.isNotEmpty) notifier.userName,
      if (weight != null) '${context.l10n.targetWeightShort} $weight',
    ].join(' · ');
    return profile.isEmpty ? context.l10n.profileAndTargetSubtitle : profile;
  }

  /// Whether the app is light or dark.
  String _darkMode(AppLocalizations l10n, ThemeMode mode) {
    final String name = switch (mode) {
      ThemeMode.system => l10n.qp_darkModeAuto,
      ThemeMode.light => l10n.qp_darkModeLight,
      ThemeMode.dark => l10n.qp_darkModeDark,
    };
    return '${l10n.qp_darkMode}: $name';
  }

  /// Days and time of the reminders, once there are any.
  String _reminders(BuildContext context, TraleNotifier notifier) {
    if (!notifier.reminderEnabled || notifier.reminderDays.isEmpty) {
      return context.l10n.reminderSubtitle;
    }
    final String locale = Localizations.localeOf(context).toString();
    final DateFormat weekday = DateFormat.E(locale);
    // 1 January 2024 is a Monday, the first ISO weekday.
    final String days = <String>[
      for (final int day in notifier.reminderDays)
        weekday.format(DateTime(2024, 1, day)),
    ].join(', ');
    return '$days · ${notifier.reminderTime.format(context)}';
  }

  /// Date of the last backup.
  String _lastBackup(BuildContext context, TraleNotifier notifier) {
    final DateTime? latest = notifier.latestBackupDate;
    final String date = latest == null
        ? context.l10n.never
        : notifier.dateFormat(context).format(latest);
    return '${context.l10n.lastBackup.inCaps}: $date';
  }
}
