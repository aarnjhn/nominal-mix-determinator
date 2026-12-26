import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/mix_models.dart';

class AppPreferences {
  const AppPreferences({
    required this.site,
    required this.structuralPart,
    required this.waterUnit,
    required this.pansPerBag,
    required this.resetAfterDetermine,
  });

  final String site;
  final String structuralPart;
  final WaterUnit waterUnit;
  final double pansPerBag;
  final bool resetAfterDetermine;
}

class StorageService {
  static const _kHistoryKey = 'concrete_mix_history_v2';
  static const _kSiteKey = 'last_site_v2';
  static const _kPartKey = 'last_part_v2';
  static const _kWaterUnitKey = 'last_water_unit_v2';
  static const _kPansPerBagKey = 'last_pans_per_bag_v2';
  static const _kResetToggleKey = 'reset_after_determine_v2';

  static Future<List<MixRecord>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    return MixRecord.decodeList(prefs.getString(_kHistoryKey));
  }

  static Future<void> saveHistory(List<MixRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kHistoryKey, MixRecord.encodeList(records));
  }

  static Future<AppPreferences> loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    return AppPreferences(
      site: prefs.getString(_kSiteKey) ?? '',
      structuralPart: prefs.getString(_kPartKey) ?? '',
      waterUnit: WaterUnit.fromSymbol(prefs.getString(_kWaterUnitKey)),
      pansPerBag: prefs.getDouble(_kPansPerBagKey) ?? 3.0,
      resetAfterDetermine: prefs.getBool(_kResetToggleKey) ?? true,
    );
  }

  static Future<void> savePreferences({
    required String site,
    required String structuralPart,
    required WaterUnit waterUnit,
    required double pansPerBag,
    required bool resetAfterDetermine,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSiteKey, site);
    await prefs.setString(_kPartKey, structuralPart);
    await prefs.setString(_kWaterUnitKey, waterUnit.symbol);
    await prefs.setDouble(_kPansPerBagKey, pansPerBag);
    await prefs.setBool(_kResetToggleKey, resetAfterDetermine);
  }
}

/// Manages persistent storage of concrete site photos in the app documents folder.
class PhotoStorageService {
  const PhotoStorageService._();

  static Future<Directory> _photosDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'batch_photos'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Copies [sourcePath] into persistent app storage for [recordId] and returns the saved path.
  static Future<String> savePhoto(
    String sourcePath, {
    required String recordId,
  }) async {
    final dir = await _photosDir();
    final ext = p.extension(sourcePath).toLowerCase();
    final safeExt = (ext == '.jpg' || ext == '.jpeg' || ext == '.png' || ext == '.webp')
        ? ext
        : '.jpg';
    final destPath = p.join(dir.path, 'batch_$recordId$safeExt');
    final sourceFile = File(sourcePath);
    await sourceFile.copy(destPath);
    return destPath;
  }

  static Future<void> deletePhoto(String? path) async {
    if (path == null || path.trim().isEmpty) return;
    try {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {
      // Ignore cleanup errors so UI flows stay smooth.
    }
  }

  static Future<void> deleteAllPhotos(List<MixRecord> records) async {
    for (final r in records) {
      await deletePhoto(r.photoPath);
    }
    try {
      final dir = await _photosDir();
      if (await dir.exists()) {
        await for (final entity in dir.list()) {
          if (entity is File) {
            await entity.delete();
          }
        }
      }
    } catch (_) {
      // Ignore cleanup errors.
    }
  }

  static bool fileExists(String? path) {
    if (path == null || path.trim().isEmpty) return false;
    return File(path).existsSync();
  }
}

class CsvExporter {
  const CsvExporter._();

  static String _csvCell(Object? value) {
    final escaped = (value ?? '').toString().replaceAll('"', '""');
    return '"$escaped"';
  }

  /// Generates RFC 4180 UTF-8 CSV with a real BOM so Excel & Sheets open cleanly.
  static String buildCsv(List<MixRecord> records) {
    const headers = [
      'Date',
      'Time',
      'Site of Work',
      'Structural Part',
      'Water Volume',
      'Water Unit',
      'Water (kg)',
      'Cement (bags)',
      'Pans per 50kg Bag',
      'Cement Equiv. (pans)',
      'Cement (kg)',
      'Sand (pans)',
      'Aggregate (pans)',
      'Mix Ratio (Volume)',
      'Concrete Grade',
      'Water/Cement Ratio',
      'Photo File',
    ];

    final lines = <String>[headers.map(_csvCell).join(',')];
    for (final r in records) {
      final photoName = r.hasPhoto ? p.basename(r.photoPath!) : '—';
      lines.add(
        [
          r.date,
          r.time,
          r.site,
          r.structuralPart,
          formatMixNumber(r.waterVolume, decimals: 3),
          r.waterUnit,
          r.waterKg.toStringAsFixed(2),
          formatMixNumber(r.cementBags, decimals: 3),
          formatMixNumber(r.pansPerBag, decimals: 2),
          formatMixNumber(r.cementEquivPans, decimals: 2),
          r.cementKg.toStringAsFixed(2),
          formatMixNumber(r.sandPans, decimals: 3),
          formatMixNumber(r.aggPans, decimals: 3),
          r.mix,
          r.grade,
          r.wc.toStringAsFixed(2),
          photoName,
        ].map(_csvCell).join(','),
      );
    }

    // Real UTF-8 BOM prefix so mobile Excel/Google Sheets preserves symbols like m³ & —.
    return '\uFEFF${lines.join('\r\n')}';
  }

  /// Formats a readable single-batch report for WhatsApp / SMS / email sharing.
  static String formatBatchReport(MixRecord r) {
    return [
      'APRICITY Concrete Nominal Mix Record',
      'Grade: ${r.grade}  (${r.mix})',
      'W/C Ratio: ${r.wc.toStringAsFixed(2)}',
      'Site: ${r.site}',
      'Structural Part: ${r.structuralPart}',
      'Date/Time: ${r.date} ${r.time}',
      'Cement: ${formatMixNumber(r.cementBags)} bag (${r.cementKg.toStringAsFixed(0)} kg = ${formatMixNumber(r.cementEquivPans)} pans)',
      'Sand: ${formatMixNumber(r.sandPans)} pans | Agg: ${formatMixNumber(r.aggPans)} pans',
      'Water: ${formatMixNumber(r.waterVolume)} ${r.waterUnit} (${r.waterKg.toStringAsFixed(1)} kg)',
      'Calibration: 1 bag (50 kg) = ${formatMixNumber(r.pansPerBag)} pans',
    ].join('\n');
  }

  /// Saves CSV to a temporary file and opens the native Android share sheet.
  static Future<ShareResult> shareCsv(List<MixRecord> records) async {
    final dir = await getTemporaryDirectory();
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final file = File('${dir.path}/concrete_mix_history_$stamp.csv');
    final csvContent = buildCsv(records);
    await file.writeAsBytes(utf8.encode(csvContent), flush: true);

    return SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: 'APRICITY Concrete Nominal Mix Records ($stamp)',
        text:
            'Concrete mix site record export (${records.length} batches). Open in Excel or Google Sheets.',
      ),
    );
  }

  /// Shares a single batch record along with its actual concrete photo (if attached).
  static Future<ShareResult> shareRecord(MixRecord record) async {
    final caption = formatBatchReport(record);
    final hasFile = PhotoStorageService.fileExists(record.photoPath);
    if (hasFile) {
      return SharePlus.instance.share(
        ShareParams(
          files: [XFile(record.photoPath!)],
          subject: '${record.grade} Mix Record — ${record.site}',
          text: caption,
        ),
      );
    }
    return SharePlus.instance.share(
      ShareParams(
        subject: '${record.grade} Mix Record — ${record.site}',
        text: caption,
      ),
    );
  }
}
