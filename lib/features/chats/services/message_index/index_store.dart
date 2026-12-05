// مخزن الويب: في الذاكرة فقط (لا قاعدة دائمة على المتصفح)
import 'package:wasl_chat/features/chats/services/message_index.dart';

final Map<String, IndexedMsg> _rows = {};

Future<List<IndexedMsg>> all(int limit) async {
  final l = _rows.values.toList()..sort((a, b) => b.createdAtIso.compareTo(a.createdAtIso));
  return l.take(limit).toList();
}

Future<void> put(List<IndexedMsg> rows) async {
  for (final r in rows) {
    _rows[r.id] = r;
  }
}

Future<void> trim(int max) async {
  if (_rows.length <= max) return;
  final l = await all(max);
  _rows
    ..clear()
    ..addEntries(l.map((r) => MapEntry(r.id, r)));
}

Future<void> reconcile(String sinceIso, Set<String> liveIds) async {
  _rows.removeWhere((id, r) => r.createdAtIso.compareTo(sinceIso) >= 0 && !liveIds.contains(id));
}

Future<int> count() async => _rows.length;

Future<void> clear() async => _rows.clear();
