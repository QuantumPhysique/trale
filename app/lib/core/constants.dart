/// Address of the privacy policy, also opened by `PrivacyPolicyActivity.kt`.
const String privacyPolicyUrl =
    'https://github.com/QuantumPhysique/trale/blob/main/docs/privacy_policy.html';

/// 24 hours expressed in milliseconds.
const int dayInMs = 24 * 3600 * 1000;

/// Approximate kcal per kg of body weight change.
const double kcalPerKg = 7700;

/// Lowest weight in kg accepted by manual keyboard entry.
///
/// Manual entry is an alternative to scrolling the ruler, so it spans the
/// same range: the ruler starts at zero, and so does typing.
const double minWeightKg = 0;

/// Widest weight in kg the manual entry field reserves room for.
///
/// The ruler has no upper end, so neither has typing: this is not a limit on
/// the value but the digit budget of the input field, which needs a fixed
/// width so it does not resize with every keystroke. It caps typed input
/// only in the sense that no more digits than these fit.
const double maxWeightKg = 500;

/// Weights in kg are rounded to multiples of one over this factor.
///
/// Ten decimals hold every lb or st entry exactly, as their kg factors have
/// eight, while the float noise of the conversion is cut off. Dividing by it
/// is exact, multiplying by its inverse would add noise again.
const double weightRoundingFactor = 1e10;

/// Slowest trend still counted as heading towards the target, as a fraction
/// of body weight per day: 0.005 kg/day at 83 kg.
const double minSlopeToTarget = 0.00006;

/// Median gap in days between measurements from which a diary is read as
/// sparse: its rate is then the tissue trend's level change over
/// [sparseRateWindowInDays], which such a diary separates better from the
/// week-scale changes than the slope.
const int sparseGapInDays = 7;

/// Last gaps between measurements whose median decides whether a diary is
/// sparse.
const int sparseGapsCounted = 10;

/// Days over which a sparse diary's rate is read.
const int sparseRateWindowInDays = 14;

/// Tolerance of the maintain goal, relative to its target weight.
const double maintainTolerance = 0.01;

/// Days over which the tissue trend's slope fades.
///
/// Over weeks a slope is set by behaviour, not by the body: it holds, then
/// changes on a date. 30 days gave the best forecasts.
const double tissueSlopeMemoryInDays = 30;

/// Length scale in days of the week-scale changes the curve follows.
const double weekScaleLengthInDays = 7;

/// Length scale in days of water and gut content, which follow what was eaten
/// and relax within about a day (Hall et al. 2011).
const double waterLengthInDays = 1;

/// Prior centre of the week-scale and the water amplitude, as a fraction of
/// body weight: a day-to-day scatter of about 0.6 % (Khosla & Billewicz 1964;
/// Cheuvront et al. 2004), split between the two.
const double amplitudePriorCentre = 0.0042;

/// One prior standard deviation of an amplitude or of the scale error, as a
/// factor either way: the spread between people.
const double priorWidthFactor = 2;

/// Rate of the tissue trend, as a fraction of body weight per day, from which
/// the automatic strength reads a change: 0.5 % a week.
const double changeOnRate = 0.005 / 7;

/// Days the rate stays at [changeOnRate] or more before a change is read.
const int changeOnDays = 3;

/// Days before the rate rose that a change is dated back to, as a diet needs
/// about a week to show in the rate.
const int changeBackDays = 7;

/// Rate below which the automatic strength reads calm: 0.25 % a week.
const double changeOffRate = 0.0025 / 7;

/// Days the rate stays below [changeOffRate] before a change is read as over.
const int changeOffDays = 7;

/// Measurements before the first change can be read.
const int changeFirstMeasurements = 3;

/// Smallest distance of a goal's target in its direction, as a fraction of
/// body weight, that lets the trend follow a change: 0.5 %, what a diet of
/// 0.25 % a week covers in [goalChangeDays].
const double goalSmallestChange = 0.005;

/// Days from setting a goal in which the trend follows a change: long enough
/// for a diet that starts a few days late, short enough not to show a change
/// that never comes.
const int goalChangeDays = 14;

/// Days with measurements before the first refit of the amplitudes and the
/// scale error.
const int firstRefitDays = 5;

/// Days with measurements up to which every new one refits.
const int refitEveryDayUpTo = 60;

/// New days with measurements between two refits after that.
const int refitIntervalDays = 7;

/// Fewest days with measurements for the predictive band.
///
/// On fewer days the noise estimate is too uncertain for a band.
const int minimumDaysForBand = 7;

/// Two-sided z of the 95 % band.
const double z95 = 1.959963984540054;

/// App name a backup file is marked with.
const String backupApp = 'trale';

/// Version of the backup format; every change to the format raises it.
const int backupVersion = 1;

/// Longest note of a measurement, in characters: one line of the list.
const int maxNoteLength = 20;

/// BMI from which a weight counts as underweight rather than severe (WHO).
const double bmiUnderweightMin = 17;

/// BMI from which a weight counts as normal (WHO).
const double bmiNormalMin = 18.5;

/// BMI from which a weight counts as overweight (WHO).
const double bmiOverweightMin = 25;

/// BMI from which a weight counts as obese (WHO).
const double bmiObeseMin = 30;

/// Days a diary has to span for its trend to be shown and continued.
const int minTrendDays = 7;

/// Days over which the time within the target range is counted.
const int targetRangeDays = 30;

/// Fewest measurements on a weekday for the weekday pattern to show it.
const int minMeasurementsPerWeekday = 4;

/// Text scale from which stat cards get more height.
const double largeTextScale = 1.15;

/// Difference between the weekdays from which one stands out, so that chance is
/// no pattern [kg].
const double minWeekdayDifference = 0.2;

/// Decimals of a change per week: a few hundred grams, or tenths of a percent.
const int weeklyRateDecimals = 2;

/// Decimals of the measurements per week.
const int measurementFrequencyDecimals = 2;

/// Short stats the layouts above the chart pick from, shared between them so
/// that a layout keeps its stats while another one is tried.
const int homeShortSlots = 4;

/// Long stats the layouts above the chart pick from, see [homeShortSlots].
const int homeLongSlots = 2;

/// Widest the stat cards above the chart get in windows wider than a phone,
/// in dp: a large phone's width, as the bento cells are square and wider
/// cards would also grow taller.
const double homeStatsMaxWidth = 412;
