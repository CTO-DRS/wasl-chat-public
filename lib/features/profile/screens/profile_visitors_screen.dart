import 'package:material_ui/material_ui.dart';

import 'package:wasl_chat/features/profile/services/visitors_service.dart';
import 'package:wasl_chat/shared/theme.dart';
import 'package:wasl_chat/shared/widgets/common.dart';
import 'package:wasl_chat/shared/widgets/wasl_sheet.dart';

/// زوّار ملفك — مفتاح الميزة وشرح الخصوصية والقائمة (آخر 30 يوماً)
class ProfileVisitorsScreen extends StatefulWidget {
  const ProfileVisitorsScreen({super.key});

  @override
  State<ProfileVisitorsScreen> createState() => _ProfileVisitorsScreenState();
}

class _ProfileVisitorsScreenState extends State<ProfileVisitorsScreen> {
  List<ProfileVisitor> _list = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    await VisitorsService.load();
    final l = VisitorsService.on.value ? await VisitorsService.list() : const <ProfileVisitor>[];
    if (mounted) {
      setState(() {
        _list = l;
        _loading = false;
      });
    }
  }

  String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'الآن';
    if (d.inMinutes < 60) return 'قبل ${d.inMinutes} د';
    if (d.inHours < 24) return 'قبل ${d.inHours} س';
    if (d.inDays == 1) return 'أمس';
    return 'قبل ${d.inDays} يوم';
  }

  @override
  Widget build(BuildContext context) {
    final on = VisitorsService.on.value;
    return Scaffold(
      appBar: AppBar(title: const Text('زوّار ملفك')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(padding: const EdgeInsets.all(WaslSpace.lg), children: [
          GlassGroup([
            SwitchListTile(
              key: const ValueKey('visitors-switch'),
              secondary: const Icon(Icons.visibility_outlined, color: WaslColors.teal),
              title: const Text('اعرف من زار ملفك', style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: const Text('متبادلة: تظهر زياراتك لمن يفعّلها، وترى زوّارك المفعّلين مثلك فقط',
                  style: TextStyle(fontSize: WaslFont.small)),
              value: on,
              activeThumbColor: WaslColors.teal,
              onChanged: (v) async {
                setState(() => _loading = true);
                await VisitorsService.setOn(v);
                await _refresh();
              },
            ),
            ListTile(
              leading: Icon(Icons.shield_outlined, color: context.textTertiary),
              title: Text('تُمحى بعد 30 يوماً، ولا يظهر من حظرته أو حظرك. الإطفاء يمسح أثرك فوراً.',
                  style: TextStyle(fontSize: WaslFont.small, color: context.textTertiary)),
            ),
          ]),
          const SizedBox(height: WaslSpace.lg),
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          else if (!on)
            const GlassEmptyState(
              icon: Icons.visibility_off_outlined,
              title: 'الميزة مطفأة',
              subtitle: 'فعّلها لترى من زار ملفك خلال آخر 30 يوماً',
            )
          else if (_list.isEmpty)
            const GlassEmptyState(
              icon: Icons.person_search_outlined,
              title: 'لا زوّار بعد',
              subtitle: 'ستظهر هنا زيارات من فعّلوا الميزة',
            )
          else
            GlassGroup([
              for (final v in _list)
                ListTile(
                  leading: UserAvatar(name: v.name, url: v.avatarUrl, radius: 22),
                  title: Text(v.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  trailing: Text(_ago(v.at), style: TextStyle(color: context.textTertiary, fontSize: WaslFont.small)),
                ),
            ]),
        ]),
      ),
    );
  }
}
