import 'package:material_ui/material_ui.dart';

import 'package:wasl_chat/app/config.dart';
import 'package:wasl_chat/features/security/services/e2e_service.dart';
import 'package:wasl_chat/shared/theme.dart';
import 'package:wasl_chat/features/chats/screens/chat_screen.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key, this.initialMembers = const {}});

  /// أعضاء مختارون مسبقاً من اقتراح «مجموعة مع …» (id → الاسم)
  final Map<String, String> initialMembers;

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final _title = TextEditingController();
  final _query = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  final Map<String, String> _selected = {}; // id -> name
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _selected.addAll(widget.initialMembers);
  }

  @override
  void dispose() {
    _title.dispose();
    _query.dispose();
    super.dispose();
  }

  Future<void> _search(String q) async {
    q = q.trim();
    if (q.length < 2) {
      setState(() => _results = []);
      return;
    }
    try {
      final data = await supabase
          .from('profiles')
          .select('id, username, display_name')
          .ilike('username', '%$q%')
          .neq('id', supabase.auth.currentUser!.id)
          .limit(20);
      if (mounted) setState(() => _results = List<Map<String, dynamic>>.from(data));
    } catch (_) {}
  }

  Future<void> _create() async {
    final title = _title.text.trim();
    if (title.isEmpty || _selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اكتب اسم المجموعة واختر عضواً واحداً على الأقل')));
      return;
    }
    setState(() => _creating = true);
    try {
      // يُنشأ الاسم كعنوان عام مؤقت ثم يُستبدل بنسخة مشفرة بمفتاح المجموعة
      // (المفتاح لا وجود له قبل إنشاء المحادثة — أسوأ حالة تعطل: يبقى «مجموعة»)
      final id = await supabase.rpc('create_group_chat', params: {
        'p_title': 'مجموعة',
        'p_members': _selected.keys.toList(),
      });
      final convId = id as String;
      // تهيئة المفتاح وتغليفه للأعضاء الآن (لا في الخلفية) حتى يُشفَّر الاسم به فوراً
      final key = await E2eService.groupKey(convId);
      if (key != null) {
        try {
          final enc = await E2eService.encryptText(key, convId, title);
          await supabase.rpc('group_rename', params: {'p_conv': convId, 'p_title': enc});
        } catch (_) {
          // غالباً ترحيل 022 غير مطبق: يبقى العنوان العام «مجموعة» — بلا كشف بيانات
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('تعذّر تشفير اسم المجموعة — تأكد من تطبيق ترحيل 022')));
          }
        }
      }
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
              conversationId: convId, title: title, isGroup: true, encrypted: true),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('تعذّر إنشاء المجموعة')));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مجموعة جديدة'),
        actions: [
          TextButton(
            onPressed: _creating ? null : _create,
            child: const Text('إنشاء', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(WaslSpace.md, WaslSpace.md, WaslSpace.md, WaslSpace.sm),
          child: TextField(
            controller: _title,
            decoration: const InputDecoration(
                hintText: 'اسم المجموعة', prefixIcon: Icon(Icons.groups_2_outlined)),
          ),
        ),
        if (_selected.isNotEmpty)
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: WaslSpace.md),
              children: _selected.entries
                  .map((e) => Padding(
                        padding: const EdgeInsetsDirectional.only(end: WaslSpace.sm),
                        child: Chip(
                          label: Text(e.value),
                          onDeleted: () => setState(() => _selected.remove(e.key)),
                        ),
                      ))
                  .toList(),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(WaslSpace.md, WaslSpace.sm, WaslSpace.md, WaslSpace.sm),
          child: TextField(
            controller: _query,
            onChanged: _search,
            decoration: const InputDecoration(
                hintText: 'أضف أعضاء باسم المستخدم', prefixIcon: Icon(Icons.search)),
          ),
        ),
        if (_creating) const LinearProgressIndicator(),
        Expanded(
          child: ListView.builder(
            itemCount: _results.length,
            itemBuilder: (context, i) {
              final u = _results[i];
              final id = u['id'] as String;
              final name = (u['display_name'] ?? u['username']) as String;
              final checked = _selected.containsKey(id);
              return CheckboxListTile(
                value: checked,
                activeColor: WaslColors.teal,
                onChanged: (v) => setState(() {
                  if (v == true) {
                    _selected[id] = name;
                  } else {
                    _selected.remove(id);
                  }
                }),
                secondary: CircleAvatar(
                  backgroundColor: WaslColors.indigo,
                  child: Text(name.characters.first, style: const TextStyle(color: Colors.white)),
                ),
                title: Text(name),
                subtitle: Text('@${u['username']}'),
              );
            },
          ),
        ),
      ]),
    );
  }
}
