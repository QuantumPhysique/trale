import 'dart:async';
import 'dart:math';
import 'dart:ui' show PathMetric;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/scheduler.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ml_linalg/linalg.dart' as ml;
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:provider/provider.dart';
import 'package:quantumphysique/quantumphysique.dart';
import 'package:trale/core/constants.dart';
import 'package:trale/core/l10n_extension.dart';
import 'package:trale/core/measurement.dart';
import 'package:trale/core/measurement_interpolation.dart';
import 'package:trale/core/measurement_stats.dart';
import 'package:trale/core/preferences.dart';
import 'package:trale/core/text_size.dart';
import 'package:trale/core/trale_notifier.dart';
import 'package:trale/core/units.dart';
import 'package:trale/core/weight_goal.dart';
import 'package:trale/core/zoom_level.dart';

part 'linechart_parts/chart_controls.dart';
part 'linechart_parts/custom_line_chart.dart';
part 'linechart_parts/expressive_dots.dart';
part 'linechart_parts/target_weight_segments.dart';
