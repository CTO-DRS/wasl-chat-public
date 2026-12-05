import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wasl_chat/features/home_shell/services/start_sheet_planner.dart';
import 'package:wasl_chat/shared/theme.dart';
import 'package:wasl_chat/shared/widgets/common.dart';
import 'package:wasl_chat/shared/widgets/wasl_popup.dart';

/// يفتح بطاقة «ابدأ» العائمة: نفس بطاقات وصل الموحّدة (وسط الشاشة، خلفية مضبّبة)
/// لكنها تتمدّد من زر القلم نفسه وتعود إليه عند الإغلاق.
Future<void> showStartCard(
  BuildContext context, {
  required Rect? fabRect,
  required StartSheet Function() builder,
}) {
  if (fabRect != null) WaslTapOrigin.last = fabRect.center;
  return showWaslPopup<void>(context: context, builder: (_) => builder());
}

/// محتوى بطاقة «ابدأ» الذكية (2026-12):
/// خانة واحدة تفهم @المعرّف ورابط الدعوة مع نتائج فورية، «بانتظار ردّك»،
/// من تراسلهم، اقتراح مجموعة، لصق لا يقرأ الحافظة إلا بلمستك، وأوامر بحسب استخدامك.
class StartSheet extends StatefulWidget {
  const StartSheet({
    super.key,
    required this.people,
    required this.groupHint,
    required this.onPerson,
    required this.onNewChat,
    required this.onNewGroup,
    this.awaiting = const [],
    this.onSearch,
    this.onUser,
    this.onScan,
  });

  final List<StartPerson> people;
  final List<StartPerson>? groupHint;
  final List<StartPerson> awaiting;
  final void Function(StartPerson) onPerson;
  final void Function({String? query, String? invite}) onNewChat;
  final void Function(Map<String, String> members) onNewGroup;

  /// بحث فوري بالمعرّف (يُعيد حتى بضعة صفوف profiles)
  final Future<List<Map<String, dynamic>>> Function(String q)? onSearch;
  final void Function(Map<String, dynamic> user)? onUser;

  /// مسح QR (كاميرا أو صورة من المعرض) — يُستدعى بعد إغلاق البطاقة
  final VoidCallback? onScan;

  static const usagePrefix = 'start_use_';

  @override
  State<StartSheet> createState() => _StartSheetState();
}

class _StartSheetState extends State<StartSheet> {
  final _field = TextEditingController();
  List<StartAct> _order = StartAct.values;
  bool _canPaste = false;
  List<Map<String, dynamic>> _hits = [];
  bool _searching = false;
  Timer? _debounce;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _field.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    try {
      final p = await SharedPreferences.getInstance();
      final usage = {
        for (final a in StartAct.values) a.name: p.getInt('${StartSheet.usagePrefix}${a.name}') ?? 0,
      };
      // hasStrings لا يقرأ المحتوى (ولا يُظهر تنبيه اللصق في أندرويد)
      final has = await Clipboard.hasStrings();
      if (!mounted) return;
      setState(() {
        _order = StartSheetPlanner.order(usage);
        _canPaste = has;
      });
    } catch (_) {}
  }

  Future<void> _count(StartAct a) async {
    try {
      final p = await SharedPreferences.getInstance();
      final k = '${StartSheet.usagePrefix}${a.name}';
      await p.setInt(k, (p.getInt(k) ?? 0) + 1);
    } catch (_) {}
  }

  void _close() => Navigator.of(context).pop();

  void _onChanged(String v) {
    _debounce?.cancel();
    final intent = StartSheetPlanner.parseTyped(v);
    if (intent == null || intent.kind == PasteKind.invite || intent.value.length < 2 ||
        widget.onSearch == null) {
      setState(() {
        _hits = [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 280), () async {
      final my = ++_seq;
      try {
        final r = await widget.onSearch!(intent.value);
        if (!mounted || my != _seq) return;
        setState(() {
          _hits = r.take(3).toList();
          _searching = false;
        });
      } catch (_) {
        if (mounted && my == _seq) setState(() => _searching = false);
      }
    });
  }

  void _submit(String v) {
    final intent = StartSheetPlanner.parseTyped(v);
    if (intent == null) return;
    if (intent.kind == PasteKind.username && _hits.length == 1 && widget.onUser != null) {
      _close();
      widget.onUser!(_hits.first);
      return;
    }
    _count(StartAct.chat);
    _close();
    intent.kind == PasteKind.invite
        ? widget.onNewChat(invite: intent.value)
        : widget.onNewChat(query: intent.value);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final intent = StartSheetPlanner.parsePaste(data?.text);
    if (!mounted) return;
    if (intent == null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(
          content: Text('لا يوجد في الحافظة رابط دعوة أو @معرّف')));
      return;
    }
    if (intent.kind == PasteKind.invite) {
      _close();
      widget.onNewChat(invite: intent.value);
    } else {
      _field.text = '@${intent.value}';
      _onChanged(_field.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hint = widget.groupHint;
    final faint = context.textFaint;
    final typing = _field.text.trim().isNotEmpty;
    final typedInvite = StartSheetPlanner.parseTyped(_field.text)?.kind == PasteKind.invite;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: WaslSpace.md, bottom: WaslSpace.sm),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: WaslSpace.md),
          child: TextField(
            key: const Key('start-field'),
            controller: _field,
            onChanged: _onChanged,
            onSubmitted: _submit,
            textInputAction: TextInputAction.go,
            // المعرّفات والروابط لاتينية: تُكتب من اليسار كي لا تنقلب «@sa» إلى «sa@»
            textDirection: typing && !RegExp(r'[\u0600-\u06FF]').hasMatch(_field.text)
                ? TextDirection.ltr
                : null,
            decoration: InputDecoration(
              hintText: '@معرّف أو رابط دعوة',
              prefixIcon: const Icon(Icons.alternate_email_rounded),
              suffixIcon: typing
                  ? IconButton(
                      tooltip: 'مسح',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _field.clear();
                        _onChanged('');
                      },
                    )
                  : Row(mainAxisSize: MainAxisSize.min, children: [
                      if (_canPaste)
                        IconButton(
                          key: const Key('start-paste'),
                          tooltip: 'لصق',
                          icon: const Icon(Icons.content_paste_go_rounded),
                          onPressed: _paste,
                        ),
                      if (widget.onScan != null)
                        IconButton(
                          key: const Key('start-scan'),
                          tooltip: 'مسح رمز QR',
                          icon: const Icon(Icons.qr_code_scanner_rounded),
                          onPressed: () {
                            _close();
                            widget.onScan!();
                          },
                        ),
                    ]),
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(WaslRadius.lg),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        if (typing) ...[
          if (_searching) const Padding(
            padding: EdgeInsets.symmetric(horizontal: WaslSpace.lg, vertical: WaslSpace.xs),
            child: LinearProgressIndicator(minHeight: 2),
          ),
          if (typedInvite)
            ListTile(
              key: const Key('start-join'),
              leading: const Icon(Icons.link_rounded, color: WaslColors.teal),
              title: const Text('انضم إلى المجموعة من الرابط'),
              onTap: () => _submit(_field.text),
            ),
          for (final u in _hits)
            ListTile(
              leading: UserAvatar(
                  name: (u['display_name'] ?? u['username'] ?? '?') as String,
                  url: u['avatar_url'] as String?,
                  radius: 20),
              title: Text((u['display_name'] ?? u['username'] ?? '') as String,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('@${u['username'] ?? ''}',
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 12, color: faint)),
              onTap: () {
                _close();
                widget.onUser?.call(u);
              },
            ),
          if (!typedInvite && !_searching && _hits.isEmpty)
            ListTile(
              leading: const Icon(Icons.search_rounded),
              title: const Text('بحث كامل'),
              subtitle: Text('اضغط إدخال أو هنا', style: TextStyle(fontSize: 12, color: faint)),
              onTap: () => _submit(_field.text),
            ),
        ] else ...[
          for (final p in widget.awaiting)
            ListTile(
              key: Key('start-await-${p.conversationId}'),
              leading: Stack(clipBehavior: Clip.none, children: [
                UserAvatar(name: p.name, url: p.avatarUrl, radius: 20),
                PositionedDirectional(
                  top: -2, end: -2,
                  child: Container(
                    width: 12, height: 12,
                    decoration: BoxDecoration(
                      color: WaslColors.warning,
                      shape: BoxShape.circle,
                      border: Border.all(color: context.surfaceAlt, width: 2),
                    ),
                  ),
                ),
              ]),
              title: Text('ردّ على ${StartSheetPlanner.shortName(p.name)}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(StartSheetPlanner.awaitingLabel(p),
                  style: TextStyle(fontSize: 12, color: faint)),
              trailing: const Icon(Icons.reply_rounded, size: 20),
              onTap: () {
                _close();
                widget.onPerson(p);
              },
            ),
          if (widget.people.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(WaslSpace.lg, WaslSpace.sm, WaslSpace.lg, WaslSpace.xs),
              child: Text('من تراسلهم', style: TextStyle(fontSize: 12, color: faint)),
            ),
            SizedBox(
              height: 86,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: WaslSpace.lg),
                itemCount: widget.people.length,
                separatorBuilder: (_, _) => const SizedBox(width: WaslSpace.md),
                itemBuilder: (_, i) {
                  final p = widget.people[i];
                  return InkWell(
                    key: Key('start-person-$i'),
                    borderRadius: BorderRadius.circular(WaslRadius.md),
                    onTap: () {
                      _close();
                      widget.onPerson(p);
                    },
                    child: SizedBox(
                      width: 64,
                      child: Column(children: [
                        UserAvatar(name: p.name, url: p.avatarUrl, radius: 26),
                        const SizedBox(height: WaslSpace.xs),
                        Text(StartSheetPlanner.shortName(p.name),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12)),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ],
          if (hint != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(WaslSpace.md, WaslSpace.xs, WaslSpace.md, WaslSpace.xs),
              child: Material(
                color: WaslColors.teal.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(WaslRadius.lg),
                child: ListTile(
                  key: const Key('start-group-hint'),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(WaslRadius.lg)),
                  leading: const Icon(Icons.auto_awesome_rounded, color: WaslColors.teal),
                  title: Text(StartSheetPlanner.groupLabel(hint),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('تراسلهم هذه الأيام — الأعضاء جاهزون',
                      style: TextStyle(fontSize: 12, color: faint)),
                  onTap: () {
                    _count(StartAct.group);
                    _close();
                    widget.onNewGroup({for (final p in hint) p.otherId: p.name});
                  },
                ),
              ),
            ),
          const SizedBox(height: WaslSpace.xs),
          for (final a in _order) _actTile(a),
        ],
      ]),
    );
  }

  Widget _actTile(StartAct a) {
    final chat = a == StartAct.chat;
    return ListTile(
      key: Key('start-act-${a.name}'),
      leading: Icon(chat ? Icons.person_add_alt_1_outlined : Icons.group_add_outlined,
          color: chat ? WaslColors.indigo : WaslColors.teal),
      title: Text(chat ? 'محادثة جديدة' : 'مجموعة جديدة'),
      subtitle: Text(chat ? 'ابحث بالاسم أو المعرّف' : 'اختر الأعضاء وسمّها — مشفّرة',
          style: TextStyle(fontSize: 12, color: context.textFaint)),
      onTap: () {
        _count(a);
        _close();
        chat ? widget.onNewChat() : widget.onNewGroup(const {});
      },
    );
  }
}
