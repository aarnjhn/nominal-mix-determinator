import 'package:flutter_test/flutter_test.dart';
import 'package:nominal_mix_determinator/models/mix_models.dart';
import 'package:nominal_mix_determinator/services/storage_service.dart';

void main() {
  group('Bag-to-Pan MixCalculator', () {
    test('User example: 1 bag = 50 kg = 3 pans, 1 bag cement + 4.5S + 9A = M20', () {
      final eval = MixCalculator.evaluate(
        waterVolume: 25,
        waterUnit: WaterUnit.lit,
        pansPerBag: 3,
        cementBags: 1,
        sandPans: 4.5,
        aggPans: 9,
      );

      expect(eval.isValid, isTrue);
      expect(eval.cementBags, 1);
      expect(eval.cementEquivPans, 3);
      expect(eval.cementKg, 50);
      expect(eval.kgPerPan, closeTo(16.6667, 0.001));
      expect(eval.waterKg, 25);
      expect(eval.wcRatio, closeTo(0.50, 0.001));
      expect(eval.wcStatus, WcStatus.ideal);
      expect(eval.gradeLabel, 'M20');
      expect(eval.ratioText, '1 : 1.5 : 3');
      expect(eval.matchedIndex, 1);
    });

    test('Multi-bag batch: 2 bags cement (3 pans/bag) + 12S + 24A = M15', () {
      final eval = MixCalculator.evaluate(
        waterVolume: 55,
        waterUnit: WaterUnit.lit,
        pansPerBag: 3,
        cementBags: 2,
        sandPans: 12,
        aggPans: 24,
      );

      expect(eval.cementKg, 100);
      expect(eval.cementEquivPans, 6);
      expect(eval.gradeLabel, 'M15');
      expect(eval.ratioText, '1 : 2 : 4');
      expect(eval.wcRatio, closeTo(0.55, 0.001));
    });

    test('Half bag batch: 0.5 bag (3 pans/bag) + 3S + 6A = M15', () {
      final eval = MixCalculator.evaluate(
        waterVolume: 12.5,
        waterUnit: WaterUnit.lit,
        pansPerBag: 3,
        cementBags: 0.5,
        sandPans: 3,
        aggPans: 6,
      );

      expect(eval.cementKg, 25);
      expect(eval.cementEquivPans, 1.5);
      expect(eval.gradeLabel, 'M15');
      expect(eval.wcRatio, closeTo(0.50, 0.001));
    });

    test('Between grades detection: 1 bag (3 pans/bag) + 5S + 10A = Between M20 & M15', () {
      final eval = MixCalculator.evaluate(
        waterVolume: 28,
        waterUnit: WaterUnit.lit,
        pansPerBag: 3,
        cementBags: 1,
        sandPans: 5,
        aggPans: 10,
      );

      expect(eval.isExactMatch, isFalse);
      expect(eval.isBetweenGrades, isTrue);
      expect(eval.gradeLabel, 'Between M20 & M15');
      expect(eval.ratioText, '1 : 1.67 : 3.33');
      expect(eval.rangeStartIndex, 1);
      expect(eval.rangeEndIndex, 2);
    });

    test('Water unit m³ converts to 1000 kg/m³', () {
      final eval = MixCalculator.evaluate(
        waterVolume: 0.025,
        waterUnit: WaterUnit.m3,
        pansPerBag: 3,
        cementBags: 1,
        sandPans: 6,
        aggPans: 12,
      );

      expect(eval.waterKg, closeTo(25, 0.001));
      expect(eval.wcRatio, closeTo(0.50, 0.001));
      expect(eval.gradeLabel, 'M15');
    });

    test('Zero cement produces invalid result', () {
      final eval = MixCalculator.evaluate(
        waterVolume: 20,
        waterUnit: WaterUnit.lit,
        pansPerBag: 3,
        cementBags: 0,
        sandPans: 6,
        aggPans: 12,
      );

      expect(eval.isValid, isFalse);
      expect(eval.gradeLabel, 'M —');
      expect(eval.wcRatio, 0);
    });

    test('CSV export contains UTF-8 BOM and bag/pan columns', () {
      final eval = MixCalculator.evaluate(
        waterVolume: 25,
        waterUnit: WaterUnit.lit,
        pansPerBag: 3,
        cementBags: 1,
        sandPans: 4.5,
        aggPans: 9,
      );
      final record = MixRecord.fromEvaluation(
        timestamp: DateTime(2026, 12, 26, 10, 30, 0),
        site: 'Site Alpha',
        structuralPart: 'Slab',
        eval: eval,
      );
      final csv = CsvExporter.buildCsv([record]);

      expect(csv.startsWith('\uFEFF'), isTrue);
      expect(csv.contains('Cement (bags)'), isTrue);
      expect(csv.contains('Pans per 50kg Bag'), isTrue);
      expect(csv.contains('Cement Equiv. (pans)'), isTrue);
      expect(csv.contains('Photo File'), isTrue);
      expect(csv.contains('"M20"'), isTrue);
      expect(csv.contains('"1 : 1.5 : 3"'), isTrue);
    });

    test('MixRecord persists photoPath and stays backward compatible with v1.0 JSON', () {
      final eval = MixCalculator.evaluate(
        waterVolume: 25,
        waterUnit: WaterUnit.lit,
        pansPerBag: 3,
        cementBags: 1,
        sandPans: 4.5,
        aggPans: 9,
      );
      final withPhoto = MixRecord.fromEvaluation(
        id: '12345',
        timestamp: DateTime(2026, 12, 26, 14, 0, 0),
        site: 'Site B',
        structuralPart: 'Column C1',
        eval: eval,
        photoPath: '/data/user/0/app/app_flutter/batch_photos/batch_12345.jpg',
      );
      expect(withPhoto.hasPhoto, isTrue);

      final roundTrip = MixRecord.fromJson(withPhoto.toJson());
      expect(roundTrip.photoPath, withPhoto.photoPath);
      expect(roundTrip.hasPhoto, isTrue);

      final csv = CsvExporter.buildCsv([withPhoto]);
      expect(csv.contains('"batch_12345.jpg"'), isTrue);

      final report = CsvExporter.formatBatchReport(withPhoto);
      expect(report.contains('Grade: M20'), isTrue);
      expect(report.contains('Site: Site B'), isTrue);

      // Backward compatibility: older v1.0 JSON without photoPath key
      final legacyJson = Map<String, dynamic>.from(withPhoto.toJson())
        ..remove('photoPath');
      final legacyRecord = MixRecord.fromJson(legacyJson);
      expect(legacyRecord.photoPath, isNull);
      expect(legacyRecord.hasPhoto, isFalse);

      final cleared = withPhoto.copyWith(clearPhoto: true);
      expect(cleared.hasPhoto, isFalse);
    });
  });
}
