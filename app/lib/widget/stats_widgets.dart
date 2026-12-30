import 'dart:math';

import 'package:flutter_auto_size_text/flutter_auto_size_text.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/duration_extension.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/widget/icon_hero.dart';

part 'stats/info_cards.dart';
part 'stats/rate_cards.dart';
part 'stats/streak_cards.dart';
part 'stats/utils.dart';
part 'stats/weekday_card.dart';
part 'stats/weight_cards.dart';

// ---------------------------------------------------------------------------
// BentoCard-based widget builders
// ---------------------------------------------------------------------------
