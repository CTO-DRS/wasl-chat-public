import 'package:adhan/adhan.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// الصلاة القادمة في البانر (2026-12): تُحسب على الجهاز بطريقة أم القرى
/// (مكتبة adhan) من آخر موقع معروف — لا يطلب الإذن إلا حين تضغط أنت.
class PrayerService {
  PrayerService._();

  static const _kCoords = 'wasl.prayer.coords.v1';

  static const names = {
    Prayer.fajr: 'الفجر',
    Prayer.sunrise: 'الشروق',
    Prayer.dhuhr: 'الظهر',
    Prayer.asr: 'العصر',
    Prayer.maghrib: 'المغرب',
    Prayer.isha: 'العشاء',
  };

  /// الصلاة القادمة (يتخطى الشروق) — تنتقل لفجر الغد بعد العشاء
  static (String, DateTime)? next(double lat, double lng, DateTime now) {
    final c = Coordinates(lat, lng);
    final params = CalculationMethod.umm_al_qura.getParameters();
    for (var d = 0; d < 2; d++) {
      final day = now.add(Duration(days: d));
      final t = PrayerTimes(c, DateComponents.from(day), params);
      for (final p in [Prayer.fajr, Prayer.dhuhr, Prayer.asr, Prayer.maghrib, Prayer.isha]) {
        final at = t.timeForPrayer(p);
        if (at != null && at.isAfter(now)) return (names[p]!, at);
      }
    }
    return null;
  }

  /// «الظهر بعد 2:10» أو «العصر بعد 35 د»
  static String label(String name, DateTime at, DateTime now) {
    final m = at.difference(now).inMinutes;
    if (m < 1) return 'حان وقت $name';
    if (m < 60) return '$name بعد $m د';
    final h = m ~/ 60, r = m % 60;
    return '$name بعد $h:${r.toString().padLeft(2, '0')}';
  }

  /// آخر إحداثيات محفوظة، أو آخر موقع معروف إن كان الإذن ممنوحاً مسبقاً
  static Future<(double, double)?> coords({bool ask = false}) async {
    try {
      final p = await SharedPreferences.getInstance();
      final saved = p.getStringList(_kCoords);
      if (!ask && saved != null && saved.length == 2) {
        return (double.parse(saved[0]), double.parse(saved[1]));
      }
      var perm = await Geolocator.checkPermission();
      if (ask && (perm == LocationPermission.denied)) {
        perm = await Geolocator.requestPermission();
      }
      if (perm != LocationPermission.always && perm != LocationPermission.whileInUse) {
        return saved != null && saved.length == 2
            ? (double.parse(saved[0]), double.parse(saved[1]))
            : null;
      }
      Position? pos = kIsWeb ? null : await Geolocator.getLastKnownPosition();
      pos ??= ask
          ? await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(accuracy: LocationAccuracy.low))
          : null;
      if (pos == null) return null;
      // دقة مدينة تكفي للمواقيت — لا نحفظ الموقع الدقيق
      final lat = double.parse(pos.latitude.toStringAsFixed(2));
      final lng = double.parse(pos.longitude.toStringAsFixed(2));
      await p.setStringList(_kCoords, ['$lat', '$lng']);
      return (lat, lng);
    } catch (_) {
      return null;
    }
  }
}
