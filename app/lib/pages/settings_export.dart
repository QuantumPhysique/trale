import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/backup_interval.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/widget/custom_scroll_view_snapping.dart';
import 'package:trale/widget/io_widgets.dart';
import 'package:trale/widget/menu_list_tile.dart';

/// Lines of a text file with own measurements that can be imported.
const String _importExample = '2025-12-24 67.9\n2025-12-24T16:00 67.9';

/// Export settings page.
class ExportSettingsPage extends StatelessWidget {
  /// Constructor.
  const ExportSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ThemeData theme = Theme.of(context);
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final DateTime? nextBackup = notifier.nextBackupDate;
    return Scaffold(
      body: SliverAppBarSnap(
        title: l10n.importAndExport,
        sliverlist: <Widget>[
          QPWidgetGroup(
            title: l10n.backup,
            children: <Widget>[
              const _BackupTile(),
              MenuListTile<BackupInterval>(
                title: l10n.backupInterval,
                value: notifier.backupInterval,
                values: BackupInterval.values,
                nameOf: (BackupInterval interval) =>
                    interval.nameLong(context).inCaps,
                details: nextBackup == null
                    ? null
                    : '${l10n.nextBackup.inCaps}: '
                          '${notifier.dateFormat(context).format(nextBackup)}',
                onSelected: (BackupInterval interval) =>
                    notifier.backupInterval = interval,
              ),
            ],
          ),
          QPWidgetGroup(
            children: <Widget>[
              const _ImportTile(),
              QPGroupedText(
                color: theme.colorScheme.surfaceBright,
                text: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.importLongDescription,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: QPLayout.smallPadding),
                    Text(
                      _importExample,
                      style: theme.textTheme.monospace.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          QPWidgetGroup(
            title: l10n.dangerzone,
            children: const <Widget>[_ResetTile()],
          ),
        ],
      ),
    );
  }
}

/// Date of the last backup and the buttons to make a new one.
class _BackupTile extends StatelessWidget {
  const _BackupTile();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    final DateTime? latest = notifier.latestBackupDate;
    return QPGroupedWidget(
      color: theme.colorScheme.surfaceBright,
      child: Padding(
        padding: const EdgeInsets.all(QPLayout.padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: double.infinity,
              child: Text(
                context.l10n.lastBackup.inCaps,
                style: theme.textTheme.bodyLarge,
              ),
            ),
            Text(
              latest == null
                  ? context.l10n.never.inCaps
                  : notifier.dateFormat(context).format(latest),
              style: theme.textTheme.sporty.headlineSmall,
            ),
            const SizedBox(height: QPLayout.smallPadding),
            Text(
              context.l10n.exportSubtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: QPLayout.padding),
            Wrap(
              spacing: QPLayout.smallPadding,
              runSpacing: QPLayout.smallPadding,
              children: <Widget>[
                FilledButton.icon(
                  icon: const Icon(PhosphorIconsBold.downloadSimple),
                  label: Text(context.l10n.save),
                  onPressed: () => exportBackup(context),
                ),
                FilledButton.tonalIcon(
                  icon: const Icon(PhosphorIconsBold.shareNetwork),
                  label: Text(
                    MaterialLocalizations.of(context).shareButtonLabel,
                  ),
                  onPressed: () => exportBackup(context, share: true),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Imports measurements from a file.
class _ImportTile extends StatelessWidget {
  const _ImportTile();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return QPGroupedListTile(
      color: theme.colorScheme.surfaceBright,
      contentPadding: const EdgeInsets.symmetric(horizontal: QPLayout.padding),
      leading: PPIcon(PhosphorIconsDuotone.fileArrowUp, context),
      title: Text(context.l10n.import, style: theme.textTheme.bodyLarge),
      subtitle: Text(context.l10n.importSubtitle),
      onTap: () async {
        if (await importBackup(context) && context.mounted) {
          _leaveSettings(context);
        }
      },
    );
  }
}

/// Deletes all settings and measurements.
class _ResetTile extends StatelessWidget {
  const _ResetTile();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color color = theme.colorScheme.onErrorContainer;
    return QPGroupedListTile(
      color: theme.colorScheme.errorContainer,
      contentPadding: const EdgeInsets.symmetric(horizontal: QPLayout.padding),
      leading: PPIcon(
        PhosphorIconsDuotone.trash,
        context,
        duotoneSecondaryColor: theme.colorScheme.onError,
      ),
      title: Text(
        context.l10n.factoryReset,
        style: theme.textTheme.bodyLarge?.copyWith(color: color),
      ),
      subtitle: Text(
        context.l10n.factoryResetSubtitle,
        style: theme.textTheme.bodyMedium?.copyWith(color: color),
      ),
      onTap: () => _reset(context),
    );
  }

  Future<void> _reset(BuildContext context) async {
    final bool accepted =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext context) => QPDialog(
            title: context.l10n.factoryReset,
            content: SingleChildScrollView(
              child: Text(
                context.l10n.factoryResetDialog,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            actions: <Widget>[
              QPDialogAction(
                onPressed: () => Navigator.pop(context, false),
                icon: PhosphorIconsRegular.x,
                label: context.l10n.abort,
              ),
              QPDialogAction(
                onPressed: () => Navigator.pop(context, true),
                icon: PhosphorIconsRegular.trash,
                label: context.l10n.delete,
                isDestructive: true,
              ),
            ],
          ),
        ) ??
        false;
    if (accepted && context.mounted) {
      Provider.of<TraleNotifier>(context, listen: false).factoryReset();
      _leaveSettings(context);
    }
  }
}

/// Returns to the home page, from a pushed page or a settings pane alike.
void _leaveSettings(BuildContext context) => Navigator.of(
  context,
  rootNavigator: true,
).popUntil((Route<dynamic> route) => route.isFirst);
