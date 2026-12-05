// مخزن الجوال وسطح المكتب: SQLite دائم في مجلد التطبيق الخاص
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:wasl_chat/features/chats/services/message_index.dart';

Database? _db;
Future<Database?>? _opening;

Future<Database?> _open() {
  if (_db != null) return Future.value(_db);
  return _opening ??= () async {
    try {
      final dir = await getApplicationSupportDirectory();
      final db = sqlite3.open('${dir.path}${Platform.pathSeparator}wasl_index.db');
      db.execute('''
        CREATE TABLE IF NOT EXISTS msgs (
          id TEXT PRIMARY KEY,
          conv TEXT NOT NULL,
          sender TEXT NOT NULL,
          body TEXT NOT NULL,
          at TEXT NOT NULL
        );
        CREATE INDEX IF NOT EXISTS msgs_at ON msgs(at);
      ''');
      _db = db;
      return db;
    } catch (_) {
      return null; // بلا فهرس: البحث يعمل كما كان من الخادم
    }
  }();
}

Future<List<IndexedMsg>> all(int limit) async {
  final db = await _open();
  if (db == null) return const [];
  final rs = db.select('SELECT id, conv, sender, body, at FROM msgs ORDER BY at DESC LIMIT ?', [limit]);
  return [
    for (final r in rs)
      IndexedMsg(
        id: r['id'] as String,
        conversationId: r['conv'] as String,
        senderId: r['sender'] as String,
        text: r['body'] as String,
        createdAtIso: r['at'] as String,
      ),
  ];
}

Future<void> put(List<IndexedMsg> rows) async {
  final db = await _open();
  if (db == null || rows.isEmpty) return;
  final st = db.prepare('INSERT OR REPLACE INTO msgs (id, conv, sender, body, at) VALUES (?, ?, ?, ?, ?)');
  try {
    db.execute('BEGIN');
    for (final r in rows) {
      st.execute([r.id, r.conversationId, r.senderId, r.text, r.createdAtIso]);
    }
    db.execute('COMMIT');
  } catch (_) {
    try {
      db.execute('ROLLBACK');
    } catch (_) {}
  } finally {
    st.close();
  }
}

Future<void> trim(int max) async {
  final db = await _open();
  if (db == null) return;
  db.execute('DELETE FROM msgs WHERE id NOT IN (SELECT id FROM msgs ORDER BY at DESC LIMIT ?)', [max]);
}

Future<void> reconcile(String sinceIso, Set<String> liveIds) async {
  final db = await _open();
  if (db == null) return;
  final rs = db.select('SELECT id FROM msgs WHERE at >= ?', [sinceIso]);
  final gone = [for (final r in rs) r['id'] as String].where((id) => !liveIds.contains(id)).toList();
  if (gone.isEmpty) return;
  final st = db.prepare('DELETE FROM msgs WHERE id = ?');
  try {
    for (final id in gone) {
      st.execute([id]);
    }
  } finally {
    st.close();
  }
}

Future<int> count() async {
  final db = await _open();
  if (db == null) return 0;
  return db.select('SELECT COUNT(*) AS n FROM msgs').first['n'] as int;
}

Future<void> clear() async {
  final db = await _open();
  db?.execute('DELETE FROM msgs');
}
