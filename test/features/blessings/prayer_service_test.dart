import 'package:flutter_test/flutter_test.dart';
import 'package:wasl_chat/features/blessings/services/prayer_service.dart';

void main() {
  test('الصلاة القادمة في المدينة صباحاً هي الظهر', () {
    // 09:00 بتوقيت الرياض = 06:00 UTC
    final now = DateTime.utc(2026, 12, 5, 6, 0);
    final n = PrayerService.next(24.47, 39.61, now)!;
    expect(n.$1, 'الظهر');
    expect(n.$2.toUtc().hour, 9); // ~12:1x بتوقيت الرياض
  });
  test('بعد العشاء تنتقل لفجر الغد', () {
    final now = DateTime.utc(2026, 12, 5, 19, 30); // 22:30 الرياض
    expect(PrayerService.next(24.47, 39.61, now)!.$1, 'الفجر');
  });
  test('الصيغة', () {
    final now = DateTime(2026, 12, 5, 10);
    expect(PrayerService.label('الظهر', now.add(const Duration(minutes: 130)), now), 'الظهر بعد 2:10');
    expect(PrayerService.label('العصر', now.add(const Duration(minutes: 35)), now), 'العصر بعد 35 د');
  });
}
