import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/widget/custom_scroll_view_snapping.dart';
import 'package:trale/widget/user_dialog.dart';

/// Settings page for the user's profile and target weight.
class ProfileSettingsPage extends StatefulWidget {
  /// Constructor.
  const ProfileSettingsPage({super.key});

  @override
  State<ProfileSettingsPage> createState() => _ProfileSettingsPageState();
}

class _ProfileSettingsPageState extends State<ProfileSettingsPage> {
  @override
  Widget build(BuildContext context) {
    final TraleNotifier notifier = Provider.of<TraleNotifier>(context);
    return Scaffold(
      body: SliverAppBarSnap(
        title: context.l10n.profileAndTarget,
        sliverlist: <Widget>[
          UserDetailsGroup(
            title: context.l10n.user,
            notifier: notifier,
            onRefresh: () => setState(() {}),
          ),
          TargetWeightGroup(
            title: context.l10n.targetWeight,
            notifier: notifier,
            onRefresh: () => setState(() {}),
          ),
        ],
      ),
    );
  }
}
