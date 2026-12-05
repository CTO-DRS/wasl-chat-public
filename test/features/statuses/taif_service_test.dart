import 'package:flutter_test/flutter_test.dart';
import 'package:wasl_chat/features/statuses/services/taif_service.dart';

void main() {
  final c = DateTime.utc(2026, 12, 5, 0);
  final e = c.add(const Duration(hours: 24));
  test('العمر الباقي والخفوت التدريجي', () {
    expect(TaifService.life(c, e, c), 1);
    expect(TaifService.life(c, e, c.add(const Duration(hours: 12))), closeTo(.5, .001));
    expect(TaifService.life(c, e, e.add(const Duration(hours: 1))), 0);
    expect(TaifService.opacity(1), 1);
    expect(TaifService.opacity(.8), 1);
    expect(TaifService.opacity(0), closeTo(.45, .001));
    expect(TaifService.opacity(.375), closeTo(.725, .001));
    expect(TaifService.saturation(0), closeTo(.35, .001));
  });
  test('«يتلاشى بعد»', () {
    expect(TaifService.fadesIn(e, e.subtract(const Duration(hours: 5, minutes: 10))), 'يتلاشى بعد 5 س');
    expect(TaifService.fadesIn(e, e.subtract(const Duration(minutes: 20))), 'يتلاشى بعد 20 د');
    expect(TaifService.fadesIn(e, e), 'يتلاشى الآن');
  });
  test('الصدى والرد يقتبسان باختصار', () {
    expect(TaifService.echoText('❤️', snippet: 'صباح الخير'), 'صدى ❤️ على طيفك: «صباح الخير»');
    expect(TaifService.echoText('👏', kind: 'image'), 'صدى 👏 على طيفك (صورة)');
    final long = 'أ' * 60;
    expect(TaifService.echoText('😮', snippet: long).contains('…'), isTrue);
    expect(TaifService.replyText(' جميل ', snippet: 'غروب'), '↩ على طيفك «غروب»\nجميل');
    expect(TaifService.replyText('واو', kind: 'video'), '↩ على طيفك فيديو\nواو');
  });
  test('دائرة المقرّبين تقصر الجمهور', () {
    final t = [
      {'id': 'a'},
      {'id': 'b'},
      {'id': 'c'},
    ];
    expect(TaifService.filterAudience(t, closeOnly: false, close: {'a'}).length, 3);
    expect(TaifService.filterAudience(t, closeOnly: true, close: {'a', 'c'}).map((e) => e['id']), ['a', 'c']);
    expect(TaifService.filterAudience(t, closeOnly: true, close: {}), isEmpty);
  });
  test('مصفوفة التشبّع: 1 = هوية', () {
    final m = TaifService.saturationMatrix(1);
    expect(m[0], closeTo(1, 1e-9));
    expect(m[6], closeTo(1, 1e-9));
    expect(m[1], closeTo(0, 1e-9));
  });
}
