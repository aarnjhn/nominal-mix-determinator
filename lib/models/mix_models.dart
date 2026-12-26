import 'dart:convert';

/// Standard cement bag weight in kilograms.
const double kCementBagWeightKg = 50.0;

enum WaterUnit {
  lit('lit', 'Liters (lit)'),
  m3('m³', 'Cubic Meter (m³)');

  const WaterUnit(this.symbol, this.label);
  final String symbol;
  final String label;

  static WaterUnit fromSymbol(String? raw) {
    if (raw == 'm3' || raw == 'm³') return WaterUnit.m3;
    return WaterUnit.lit;
  }

  /// Water density taken as 1 kg/litre => 1 m³ = 1000 kg.
  double toKg(double volume) => this == WaterUnit.lit ? volume : volume * 1000.0;
}

class NominalMix {
  const NominalMix({
    required this.grade,
    required this.cement,
    required this.sand,
    required this.agg,
    required this.typicalUse,
  });

  final String grade;
  final double cement;
  final double sand;
  final double agg;
  final String typicalUse;

  String get ratioText =>
      '${formatMixNumber(cement)} : ${formatMixNumber(sand)} : ${formatMixNumber(agg)}';

  /// Sand pans required per 1 cement bag given [pansPerBag].
  double sandPansForBags(double bags, double pansPerBag) =>
      bags * pansPerBag * sand;

  /// Coarse aggregate pans required per 1 cement bag given [pansPerBag].
  double aggPansForBags(double bags, double pansPerBag) =>
      bags * pansPerBag * agg;
}

/// Standard IS 456 nominal concrete mixes (richer to leaner).
const List<NominalMix> kNominalMixes = [
  NominalMix(
    grade: 'M25',
    cement: 1,
    sand: 1,
    agg: 2,
    typicalUse: 'Heavy RCC columns, footings',
  ),
  NominalMix(
    grade: 'M20',
    cement: 1,
    sand: 1.5,
    agg: 3,
    typicalUse: 'Slabs, beams, general RCC',
  ),
  NominalMix(
    grade: 'M15',
    cement: 1,
    sand: 2,
    agg: 4,
    typicalUse: 'Plain foundations, floors',
  ),
  NominalMix(
    grade: 'M10',
    cement: 1,
    sand: 3,
    agg: 6,
    typicalUse: 'PCC leveling, pathways',
  ),
  NominalMix(
    grade: 'M7.5',
    cement: 1,
    sand: 4,
    agg: 8,
    typicalUse: 'Mass concrete, lean base',
  ),
  NominalMix(
    grade: 'M5',
    cement: 1,
    sand: 5,
    agg: 10,
    typicalUse: 'Sub-base & bedding layer',
  ),
];

enum WcStatus {
  none('—', 'Enter batch'),
  low('Low / Stiff', 'Check workability'),
  ideal('Ideal Range', 'Strong & durable'),
  moderate('Moderate', 'Acceptable for PCC'),
  high('High Water', 'Risk of lower strength');

  const WcStatus(this.label, this.hint);
  final String label;
  final String hint;
}

class MixEvaluation {
  const MixEvaluation({
    required this.isValid,
    required this.waterVolume,
    required this.waterUnit,
    required this.waterKg,
    required this.cementBags,
    required this.pansPerBag,
    required this.cementEquivPans,
    required this.cementKg,
    required this.sandPans,
    required this.aggPans,
    required this.wcRatio,
    required this.wcStatus,
    required this.normalizedSand,
    required this.normalizedAgg,
    required this.ratioText,
    required this.gradeLabel,
    this.matchedIndex,
    this.rangeStartIndex,
    this.rangeEndIndex,
  });

  final bool isValid;
  final double waterVolume;
  final WaterUnit waterUnit;
  final double waterKg;

  /// Cement count entered by the user at site (in 50 kg BAGS, NOT pans).
  final double cementBags;

  /// How many measuring pans equal 1 bag (50 kg) of cement.
  final double pansPerBag;

  /// Equivalent cement volume in pans = cementBags × pansPerBag.
  final double cementEquivPans;

  /// Total cement mass in kg = cementBags × 50.
  final double cementKg;

  final double sandPans;
  final double aggPans;

  final double wcRatio;
  final WcStatus wcStatus;

  final double? normalizedSand;
  final double? normalizedAgg;
  final String ratioText;
  final String gradeLabel;

  final int? matchedIndex;
  final int? rangeStartIndex;
  final int? rangeEndIndex;

  bool get isExactMatch => matchedIndex != null;
  bool get isBetweenGrades => rangeStartIndex != null && rangeEndIndex != null;

  double get kgPerPan => pansPerBag > 0 ? kCementBagWeightKg / pansPerBag : 0;
}

class MixCalculator {
  const MixCalculator._();

  static const double _matchTolerance = 0.005;

  /// Evaluates a concrete batch where:
  /// - 1 cement bag = 50 kg = [pansPerBag] volume units (pans)
  /// - [cementBags] counts **cement bags** (NOT pans)
  /// - [sandPans] and [aggPans] count **pan units**
  static MixEvaluation evaluate({
    required double waterVolume,
    required WaterUnit waterUnit,
    required double pansPerBag,
    required double cementBags,
    required double sandPans,
    required double aggPans,
  }) {
    final safeWaterVol = waterVolume.isFinite && waterVolume > 0
        ? waterVolume
        : 0.0;
    final safePansPerBag = pansPerBag.isFinite && pansPerBag > 0
        ? pansPerBag
        : 1.0;
    final safeCementBags = cementBags.isFinite && cementBags > 0
        ? cementBags
        : 0.0;
    final safeSandPans = sandPans.isFinite && sandPans > 0 ? sandPans : 0.0;
    final safeAggPans = aggPans.isFinite && aggPans > 0 ? aggPans : 0.0;

    final waterKg = waterUnit.toKg(safeWaterVol);

    if (safeCementBags <= 0 || pansPerBag <= 0 || !pansPerBag.isFinite) {
      return MixEvaluation(
        isValid: false,
        waterVolume: safeWaterVol,
        waterUnit: waterUnit,
        waterKg: waterKg,
        cementBags: safeCementBags,
        pansPerBag: safePansPerBag,
        cementEquivPans: 0,
        cementKg: 0,
        sandPans: safeSandPans,
        aggPans: safeAggPans,
        wcRatio: 0,
        wcStatus: WcStatus.none,
        normalizedSand: null,
        normalizedAgg: null,
        ratioText: '—',
        gradeLabel: 'M —',
      );
    }

    // Core bag-to-pan conversion:
    // Each bag weighs 50 kg and equals [pansPerBag] pans in volume.
    final cementKg = safeCementBags * kCementBagWeightKg;
    final cementEquivPans = safeCementBags * safePansPerBag;

    final wc = cementKg > 0 ? waterKg / cementKg : 0.0;
    final wcStatus = classifyWc(wc);

    // Volume-based nominal ratio normalized to 1 part cement volume.
    final normSand = safeSandPans / cementEquivPans;
    final normAgg = safeAggPans / cementEquivPans;
    final ratioText =
        '1 : ${formatMixNumber(normSand)} : ${formatMixNumber(normAgg)}';

    // Exact match check
    int? matchedIndex;
    for (int i = 0; i < kNominalMixes.length; i++) {
      final mix = kNominalMixes[i];
      if ((normSand - mix.sand).abs() < _matchTolerance &&
          (normAgg - mix.agg).abs() < _matchTolerance) {
        matchedIndex = i;
        break;
      }
    }

    if (matchedIndex != null) {
      final match = kNominalMixes[matchedIndex];
      return MixEvaluation(
        isValid: true,
        waterVolume: safeWaterVol,
        waterUnit: waterUnit,
        waterKg: waterKg,
        cementBags: safeCementBags,
        pansPerBag: safePansPerBag,
        cementEquivPans: cementEquivPans,
        cementKg: cementKg,
        sandPans: safeSandPans,
        aggPans: safeAggPans,
        wcRatio: wc,
        wcStatus: wcStatus,
        normalizedSand: normSand,
        normalizedAgg: normAgg,
        ratioText: match.ratioText,
        gradeLabel: match.grade,
        matchedIndex: matchedIndex,
      );
    }

    // Bracketing check between adjacent standard grades.
    int? rangeStart;
    int? rangeEnd;
    for (int i = 0; i < kNominalMixes.length - 1; i++) {
      final current = kNominalMixes[i];
      final next = kNominalMixes[i + 1];
      final betweenSand = normSand >= current.sand && normSand <= next.sand;
      final betweenAgg = normAgg >= current.agg && normAgg <= next.agg;
      if (betweenSand && betweenAgg) {
        rangeStart = i;
        rangeEnd = i + 1;
        break;
      }
    }

    final gradeLabel = (rangeStart != null && rangeEnd != null)
        ? 'Between ${kNominalMixes[rangeStart].grade} & ${kNominalMixes[rangeEnd].grade}'
        : 'Outside range';

    return MixEvaluation(
      isValid: true,
      waterVolume: safeWaterVol,
      waterUnit: waterUnit,
      waterKg: waterKg,
      cementBags: safeCementBags,
      pansPerBag: safePansPerBag,
      cementEquivPans: cementEquivPans,
      cementKg: cementKg,
      sandPans: safeSandPans,
      aggPans: safeAggPans,
      wcRatio: wc,
      wcStatus: wcStatus,
      normalizedSand: normSand,
      normalizedAgg: normAgg,
      ratioText: ratioText,
      gradeLabel: gradeLabel,
      rangeStartIndex: rangeStart,
      rangeEndIndex: rangeEnd,
    );
  }

  static WcStatus classifyWc(double wc) {
    if (wc <= 0) return WcStatus.none;
    if (wc < 0.40) return WcStatus.low;
    if (wc <= 0.55) return WcStatus.ideal;
    if (wc <= 0.65) return WcStatus.moderate;
    return WcStatus.high;
  }
}

class MixRecord {
  const MixRecord({
    required this.id,
    required this.date,
    required this.time,
    required this.site,
    required this.structuralPart,
    required this.waterVolume,
    required this.waterUnit,
    required this.waterKg,
    required this.cementBags,
    required this.pansPerBag,
    required this.cementEquivPans,
    required this.cementKg,
    required this.sandPans,
    required this.aggPans,
    required this.mix,
    required this.grade,
    required this.wc,
    this.photoPath,
  });

  final String id;
  final String date;
  final String time;
  final String site;
  final String structuralPart;
  final double waterVolume;
  final String waterUnit;
  final double waterKg;
  final double cementBags;
  final double pansPerBag;
  final double cementEquivPans;
  final double cementKg;
  final double sandPans;
  final double aggPans;
  final String mix;
  final String grade;
  final double wc;
  final String? photoPath;

  bool get hasPhoto => photoPath != null && photoPath!.trim().isNotEmpty;

  MixRecord copyWith({String? photoPath, bool clearPhoto = false}) {
    return MixRecord(
      id: id,
      date: date,
      time: time,
      site: site,
      structuralPart: structuralPart,
      waterVolume: waterVolume,
      waterUnit: waterUnit,
      waterKg: waterKg,
      cementBags: cementBags,
      pansPerBag: pansPerBag,
      cementEquivPans: cementEquivPans,
      cementKg: cementKg,
      sandPans: sandPans,
      aggPans: aggPans,
      mix: mix,
      grade: grade,
      wc: wc,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
    );
  }

  factory MixRecord.fromEvaluation({
    required DateTime timestamp,
    required String site,
    required String structuralPart,
    required MixEvaluation eval,
    String? id,
    String? photoPath,
  }) {
    final day = timestamp.day.toString().padLeft(2, '0');
    final month = timestamp.month.toString().padLeft(2, '0');
    final year = timestamp.year.toString();
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final min = timestamp.minute.toString().padLeft(2, '0');
    final sec = timestamp.second.toString().padLeft(2, '0');

    return MixRecord(
      id: id ?? timestamp.microsecondsSinceEpoch.toString(),
      date: '$day/$month/$year',
      time: '$hour:$min:$sec',
      site: site.trim().isEmpty ? '—' : site.trim(),
      structuralPart: structuralPart.trim().isEmpty
          ? '—'
          : structuralPart.trim(),
      waterVolume: eval.waterVolume,
      waterUnit: eval.waterUnit.symbol,
      waterKg: eval.waterKg,
      cementBags: eval.cementBags,
      pansPerBag: eval.pansPerBag,
      cementEquivPans: eval.cementEquivPans,
      cementKg: eval.cementKg,
      sandPans: eval.sandPans,
      aggPans: eval.aggPans,
      mix: eval.ratioText,
      grade: eval.gradeLabel,
      wc: eval.wcRatio,
      photoPath: photoPath,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'date': date,
    'time': time,
    'site': site,
    'structuralPart': structuralPart,
    'waterVolume': waterVolume,
    'waterUnit': waterUnit,
    'waterKg': waterKg,
    'cementBags': cementBags,
    'pansPerBag': pansPerBag,
    'cementEquivPans': cementEquivPans,
    'cementKg': cementKg,
    'sandPans': sandPans,
    'aggPans': aggPans,
    'mix': mix,
    'grade': grade,
    'wc': wc,
    'photoPath': photoPath,
  };

  factory MixRecord.fromJson(Map<String, dynamic> json) {
    double toDouble(dynamic v, [double fallback = 0]) {
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? fallback;
      return fallback;
    }

    final rawPhoto = json['photoPath'];
    final photoPath = rawPhoto is String && rawPhoto.trim().isNotEmpty
        ? rawPhoto.trim()
        : null;

    return MixRecord(
      id:
          (json['id'] as String?) ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      date: (json['date'] as String?) ?? '—',
      time: (json['time'] as String?) ?? '—',
      site: (json['site'] as String?) ?? '—',
      structuralPart: (json['structuralPart'] as String?) ?? '—',
      waterVolume: toDouble(json['waterVolume']),
      waterUnit: (json['waterUnit'] as String?) ?? 'lit',
      waterKg: toDouble(json['waterKg']),
      cementBags: toDouble(json['cementBags']),
      pansPerBag: toDouble(json['pansPerBag'], 1),
      cementEquivPans: toDouble(json['cementEquivPans']),
      cementKg: toDouble(json['cementKg']),
      sandPans: toDouble(json['sandPans']),
      aggPans: toDouble(json['aggPans']),
      mix: (json['mix'] as String?) ?? '—',
      grade: (json['grade'] as String?) ?? '—',
      wc: toDouble(json['wc']),
      photoPath: photoPath,
    );
  }

  static List<MixRecord> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(MixRecord.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static String encodeList(List<MixRecord> records) =>
      jsonEncode(records.map((r) => r.toJson()).toList());
}

/// Formats numbers cleanly without trailing zeroes (e.g. 3.0 -> "3", 1.50 -> "1.5").
String formatMixNumber(double value, {int decimals = 2}) {
  if (!value.isFinite) return '0';
  final rounded = (value * _pow10(decimals)).round() / _pow10(decimals);
  if (rounded == rounded.roundToDouble()) {
    return rounded.toInt().toString();
  }
  var text = rounded.toStringAsFixed(decimals);
  while (text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) {
    text = text.substring(0, text.length - 1);
  }
  return text;
}

double _pow10(int n) {
  double r = 1;
  for (int i = 0; i < n; i++) {
    r *= 10;
  }
  return r;
}
