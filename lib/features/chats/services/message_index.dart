/// فهرس الرسائل المحلي الدائم (2026-12).
///
/// ما يُفك على جهازك يُحفظ هنا في قاعدة SQLite خاصة بالتطبيق، فالبحث
/// الشامل يفتح فوراً ولا يعيد فك ما فُك من قبل، ويصل لأقدم مما يجلبه
/// الخادم في كل مرة. لا شيء يغادر الجهاز. على الويب يعمل في الذاكرة فقط.
library;

import 'package:wasl_chat/features/chats/services/message_index/index_store.dart'
    if (dart.library.ffi) 'package:wasl_chat/features/chats/services/message_index/index_store_io.dart' as store;

class IndexedMsg {
  const IndexedMsg({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.text,
    required this.createdAtIso,
  });
  final String id;
  final String conversationId;
  final String senderId;
  final String text;
  final String createdAtIso;
}

class MessageIndex {
  MessageIndex._();

  static const maxRows = 50000;

  static Future<List<IndexedMsg>> all({int limit = 20000}) => store.all(limit);

  static Future<void> put(List<IndexedMsg> rows) async {
    if (rows.isEmpty) return;
    await store.put(rows.where((r) => r.text.trim().isNotEmpty && !r.text.startsWith('🔒')).toList());
    await store.trim(maxRows);
  }

  /// يحذف ما اختفى من الخادم داخل نافذة زمنية جُلبت كاملة (رسائل حُذفت)
  static Future<void> reconcile(String sinceIso, Set<String> liveIds) =>
      store.reconcile(sinceIso, liveIds);

  static Future<int> count() => store.count();

  /// يمسح الفهرس كله (عند الخروج من الحساب)
  static Future<void> clear() => store.clear();
}
