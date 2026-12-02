import 'package:flutter_test/flutter_test.dart';
import 'package:task_assignment/core/khmer_lunar.dart';
import 'package:task_assignment/core/khmer_lunar_data.dart';
import 'package:task_assignment/core/vassa.dart';

void main() {
  group('Vassa date lookup', () {
    test('uses second Asadha when available and otherwise regular Asadha', () {
      final asadha = kLunarMonthNames.indexOf('អាសាឍ');
      final secondAsadha = kLunarMonthNames.indexOf('ទុតិយាសាឍ');
      var foundSecondAsadhaYear = false;
      var foundRegularAsadhaYear = false;

      for (var year = kLunarFirstYear; year <= kLunarLastYear; year++) {
        final hasSecondAsadha = List.generate(
          DateTime(year + 1).difference(DateTime(year)).inDays,
          (day) => khmerLunarOf(DateTime(year, 1, 1 + day)),
        ).any((date) => date?.monthIndex == secondAsadha);
        final start = vassaStartDateForYear(year);
        expect(start, isNotNull);
        final lunar = khmerLunarOf(start!);
        expect(lunar?.day, 1);
        expect(lunar?.waning, isTrue);
        expect(lunar?.monthIndex, hasSecondAsadha ? secondAsadha : asadha);
        foundSecondAsadhaYear |= hasSecondAsadha;
        foundRegularAsadhaYear |= !hasSecondAsadha;
      }

      expect(foundSecondAsadhaYear, isTrue);
      expect(foundRegularAsadhaYear, isTrue);
    });

    test('increments on the first waning day of Asuja', () {
      final incrementDate = vassaIncrementDateForYear(2026);
      expect(incrementDate, isNotNull);
      final lunar = khmerLunarOf(incrementDate!);
      expect(lunar?.monthIndex, kLunarMonthNames.indexOf('អស្សុជ'));
      expect(lunar?.day, 1);
      expect(lunar?.waning, isTrue);
    });
  });

  group('Vassa eligibility', () {
    final startDate = DateTime(2026, 7, 1);

    test('counts people ordained by Vassa start', () {
      expect(
        shouldIncrementVassa(
          status: 'នៅវត្ត',
          ordinationDate: '2026-06-30',
          vassaStartDate: startDate,
        ),
        isTrue,
      );
      expect(
        shouldIncrementVassa(
          status: 'ទៅស្រុក',
          ordinationDate: '2026-07-01',
          vassaStartDate: startDate,
        ),
        isTrue,
      );
    });

    test('increments manually entered Vassa counts without an ordination date',
        () {
      expect(
        shouldIncrementVassa(
          status: 'នៅវត្ត',
          ordinationDate: null,
          vassaStartDate: startDate,
        ),
        isTrue,
      );
    });

    test('manual Vassa mode ignores the preserved ordination date', () {
      expect(
        shouldIncrementVassaForRecord(
          status: 'នៅវត្ត',
          vassaMode: vassaCountMode,
          ordinationDate: '2026-07-02',
          vassaStartDate: startDate,
        ),
        isTrue,
      );
      expect(
        shouldIncrementVassaForRecord(
          status: 'នៅវត្ត',
          vassaMode: vassaOrdinationDateMode,
          ordinationDate: '2026-07-02',
          vassaStartDate: startDate,
        ),
        isFalse,
      );
    });

    test(
        'does not count people ordained after Vassa starts or excluded statuses',
        () {
      for (final status in ['នៅវត្ត', 'មិននៅវត្ត', 'ទៅស្រុក']) {
        expect(
          shouldIncrementVassa(
            status: status,
            ordinationDate: '2026-07-02',
            vassaStartDate: startDate,
          ),
          isFalse,
        );
      }
      for (final status in ['លាចាកសិក្ខាបទ', 'បានចេញពីវត្តហើយ']) {
        expect(
          shouldIncrementVassa(
            status: status,
            ordinationDate: '2025-01-01',
            vassaStartDate: startDate,
          ),
          isFalse,
        );
      }
    });
  });

  test('recalculates completed Vassa count from the ordination date', () {
    final today = DateTime(2026, 11, 28);
    final startOf2019 = vassaStartDateForYear(2019);

    expect(startOf2019, isNotNull);
    expect(startOf2019!.isAfter(DateTime(2019, 5, 17)), isTrue);
    expect(
      completedVassaCount(
        ordinationDate: '2019-05-17',
        throughDate: today,
      ),
      8,
    );
    expect(
      completedVassaCount(
        ordinationDate: '2015-05-17',
        throughDate: today,
      ),
      12,
    );
  });

  test('ordination after the Vassa start skips that year', () {
    final startDate = vassaStartDateForYear(2025)!;

    expect(
      completedVassaCount(
        ordinationDate:
            startDate.add(const Duration(days: 1)).toIso8601String(),
        throughDate: DateTime(2026, 11, 28),
      ),
      1,
    );
  });

  test('manual Vassa count sets an ordination year and preserves month/day',
      () {
    final today = DateTime(2026, 12, 2);
    for (final existingDate in [
      DateTime(2000, 5, 17),
      DateTime(2000, 10, 20),
    ]) {
      final result = ordinationDateForVassaCount(
        vassaCount: 5,
        throughDate: today,
        existingDate: existingDate,
      );

      expect(result, isNotNull);
      expect(result!.month, existingDate.month);
      expect(result.day, existingDate.day);
      expect(
        completedVassaCount(ordinationDate: result, throughDate: today),
        5,
      );
    }
  });

  test('manual Vassa count uses Asuja date when no date exists', () {
    final today = DateTime(2026, 12, 2);
    final result = ordinationDateForVassaCount(
      vassaCount: 5,
      throughDate: today,
    );

    expect(result, isNotNull);
    final date = result!;
    expect(date, vassaIncrementDateForYear(date.year));
    expect(completedVassaCount(ordinationDate: date, throughDate: today), 5);
  });

  test('manual Vassa count accounts for this year increment not yet reached',
      () {
    final today = DateTime(2026, 9, 1);
    final result = ordinationDateForVassaCount(
      vassaCount: 5,
      throughDate: today,
    );

    expect(result, isNotNull);
    expect(
      completedVassaCount(ordinationDate: result, throughDate: today),
      5,
    );
  });
}
