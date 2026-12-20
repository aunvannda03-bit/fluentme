/// IELTS-style rounding to the nearest half band. An average ending in .25
/// rounds up to the next half band and one ending in .75 rounds up to the next
/// whole band (e.g. 6.25 → 6.5, 6.75 → 7.0, 6.125 → 6.0).
double roundBand(double x) => (x * 2).round() / 2;

/// FluentMe's estimated Writing band, with Task 2 weighted twice Task 1.
double? writingEstimate(double? task1, double? task2) {
  if (task1 == null || task2 == null) return null;
  return roundBand((task1 + 2 * task2) / 3);
}

/// Overall band from four skill bands (used for official results entered by
/// the learner).
double overallBand(double l, double r, double w, double s) => roundBand((l + r + w + s) / 4);

bool isValidBand(Object? v) {
  final n = v is num ? v.toDouble() : (v is String ? double.tryParse(v) : null);
  return n != null && n >= 0 && n <= 9;
}

double parseBand(Object? v) =>
    roundBand(v is num ? v.toDouble() : double.parse(v.toString()));
