/// قائمة الضغط المطوّل الذكية (2026-12) — على الجهاز.
///
/// - اقتراح واحد بحسب حال المحادثة مع سببه (غير مقروءة، مجموعة صاخبة،
///   محادثة قديمة لم تُفتح).
/// - بقية الأوامر مرتبة بحسب استخدامك الفعلي (عدّاد محلي لكل أمر).
library;

enum ChatMenuAct { markRead, pin, mute, archive }

class MenuSuggestion {
  const MenuSuggestion(this.act, this.reason);
  final ChatMenuAct act;
  final String reason;
}

class ChatMenuPlanner {
  ChatMenuPlanner._();

  static const noisyGroupUnread = 20;
  static const staleDays = 30;

  static MenuSuggestion? suggest({
    required int unread,
    required bool isGroup,
    required bool muted,
    required bool pinned,
    required bool archived,
    DateTime? lastAt,
    required DateTime now,
  }) {
    if (isGroup && !muted && unread >= noisyGroupUnread) {
      return MenuSuggestion(ChatMenuAct.mute, 'مجموعة نشطة: $unread رسالة لم تقرأها');
    }
    if (unread > 0) {
      return MenuSuggestion(ChatMenuAct.markRead,
          unread == 1 ? 'رسالة واحدة لم تقرأها' : unread == 2 ? 'رسالتان لم تقرأهما' : unread <= 10 ? '$unread رسائل لم تقرأها' : '$unread رسالة لم تقرأها');
    }
    if (lastAt != null && !archived && !pinned) {
      final days = now.difference(lastAt).inDays;
      if (days >= staleDays) {
        return MenuSuggestion(ChatMenuAct.archive, 'لا جديد منذ $days يوماً');
      }
    }
    return null;
  }

  /// ترتيب الأوامر بحسب الاستخدام (الأكثر أولاً)، والتعادل يحفظ الترتيب الأصلي
  static List<ChatMenuAct> order(List<ChatMenuAct> acts, Map<String, int> usage) {
    final idx = {for (var i = 0; i < acts.length; i++) acts[i]: i};
    final out = List.of(acts);
    out.sort((a, b) {
      final d = (usage[b.name] ?? 0).compareTo(usage[a.name] ?? 0);
      return d != 0 ? d : idx[a]!.compareTo(idx[b]!);
    });
    return out;
  }
}
