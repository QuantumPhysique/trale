import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_database.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/widget/add_weight_dialog.dart';
import 'package:trale/widget/stats_widgets.dart';

part 'user_dialog/form_field.dart';
part 'user_dialog/target_date.dart';
part 'user_dialog/target_weight.dart';
part 'user_dialog/user_details.dart';

/// Shows the user dialog.
Future<bool> showUserDialog({required BuildContext context}) async {
  final TraleNotifier notifier = Provider.of<TraleNotifier>(
    context,
    listen: false,
  );

  final Widget content = StatefulBuilder(
    builder: (BuildContext innerContext, StateSetter setState) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          UserDetailsGroup(
            notifier: notifier,
            onRefresh: () => setState(() {}),
            title: AppLocalizations.of(innerContext)!.user,
          ),
          TargetWeightGroup(
            notifier: notifier,
            onRefresh: () => setState(() {}),
          ),
        ],
      );
    },
  );

  final bool accepted =
      await showDialog<bool>(
        barrierDismissible: false,
        context: context,
        builder: (BuildContext context) {
          return QPDialog(
            title: context.l10n.userDialogTitle,
            // The dialog shrinks to stay clear of the software keyboard, so
            // the content has to give way with it — without a scroll view
            // [AlertDialog] hands it a hard height and it overflows.
            content: SingleChildScrollView(
              child: SizedBox(
                width: MediaQuery.of(context).size.width,
                child: content,
              ),
            ),
            contentPadding: weightDialogContentPadding,
            actions: <Widget>[
              QPDialogAction(
                onPressed: () => Navigator.pop(context, true),
                icon: PhosphorIconsRegular.arrowLeft,
                label: context.l10n.back.inCaps,
                isPrimary: true,
              ),
            ],
          );
        },
      ) ??
      false;
  return accepted;
}
