import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/app_models.dart';
import '../../services/app_store.dart';

/// تبويب:
/// 1) مجتمعاتي الخاصة (إنشاء/انضمام بكود دعوة — بدون مجتمع فرع أو مجتمع عام)
/// 2) الأصدقاء والدردشة (بحث شامل عن الرفاق + طلب صداقة + محادثة خاصة بعد قبول الطرفين)
/// 3) المتصدرون
class CommunitiesTab extends StatelessWidget {
  final AppStore store;
  const CommunitiesTab({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: TabBar(
              indicator: BoxDecoration(color: AppColors.emeraldDark, borderRadius: BorderRadius.circular(12)),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: AppColors.goldLight,
              unselectedLabelColor: AppColors.muted,
              labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5),
              tabs: const [
                Tab(text: 'مجتمعاتي'),
                Tab(text: 'الأصدقاء'),
                Tab(text: 'المتصدرون'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildPrivateCommunities(context),
                _FriendsAndChatTab(store: store),
                _buildLeaderboard(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivateCommunities(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (_, __) {
        final groups = store.privateCommunities;
        return ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emeraldDark,
                      foregroundColor: AppColors.goldLight,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.group_add_rounded, size: 19),
                    label: const Text('إنشاء مجتمع خاص', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
                    onPressed: () => _openCreateDialog(context),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.emeraldDark,
                      side: const BorderSide(color: AppColors.emeraldDark, width: 1.4),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.vpn_key_rounded, size: 18),
                    label: const Text('انضمام بكود', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5)),
                    onPressed: () => _openJoinDialog(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (groups.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.lock_person_rounded, size: 42, color: AppColors.emerald),
                    SizedBox(height: 10),
                    Text('لا توجد مجتمعات خاصة بعد', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: AppColors.ink)),
                    SizedBox(height: 4),
                    Text(
                      'أنشئ مجموعة دراسة خاصة بك وبأصدقائك وشاركهم كود الدعوة، أو انضم إلى مجموعة صديقك عبر الكود.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.5),
                    ),
                  ],
                ),
              )
            else
              ...groups.map((g) {
                final id = g['id'].toString();
                final name = (g['name'] ?? 'مجتمع خاص').toString();
                final desc = (g['desc'] ?? 'مجموعة دراسة خاصة').toString();
                final code = (g['inviteCode'] ?? '').toString();
                final isOwner = g['ownerName'] == store.studentName;
                final members = g['members'] is List ? (g['members'] as List).length : 1;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _PrivateCommunityChatScreen(
                          store: store,
                          communityId: id,
                          title: name,
                          inviteCode: code,
                          isOwner: isOwner,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(color: AppColors.emeraldSoft, borderRadius: BorderRadius.circular(14)),
                            child: const Icon(Icons.lock_rounded, color: AppColors.emeraldDark),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: Text(name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: AppColors.ink))),
                                    if (isOwner)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(color: AppColors.goldSoft, borderRadius: BorderRadius.circular(99)),
                                        child: const Text('مؤسس', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: AppColors.goldText)),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(desc, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    Text('الكود: $code', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: AppColors.emeraldDark)),
                                    const SizedBox(width: 10),
                                    Text('$members أعضاء', style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'نسخ كود الدعوة',
                            icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.goldText),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: code));
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم نسخ كود الدعوة: $code')));
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Future<void> _openCreateDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('إنشاء مجتمع خاص', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'اسم المجموعة', border: OutlineInputBorder())),
              const SizedBox(height: 10),
              TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'وصف مختصر (اختياري)', border: OutlineInputBorder())),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.emeraldDark, foregroundColor: AppColors.goldLight),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('إنشاء'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      final code = await store.createPrivateCommunity(nameCtrl.text.trim(), descCtrl.text.trim());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم إنشاء المجتمع الخاص! كود الدعوة: $code')));
      }
    }
    nameCtrl.dispose();
    descCtrl.dispose();
  }

  Future<void> _openJoinDialog(BuildContext context) async {
    final codeCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('انضمام إلى مجتمع خاص', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          content: TextField(
            controller: codeCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(labelText: 'أدخل كود الدعوة (مثال: MK-4821)', border: OutlineInputBorder()),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.emeraldDark, foregroundColor: AppColors.goldLight),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('انضمام'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && codeCtrl.text.trim().isNotEmpty) {
      final msg = await store.joinPrivateCommunityByCode(codeCtrl.text.trim());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    }
    codeCtrl.dispose();
  }

  Widget _buildLeaderboard() {
    final rows = store.leaderboard.isNotEmpty
        ? store.leaderboard
        : [
            {'name': store.studentName, 'faculty': store.selectedFaculty, 'xp': store.xp},
          ];
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final r = rows[i];
        final rank = i + 1;
        final name = (r['name'] ?? r['studentName'] ?? 'طالب').toString();
        final fac = (r['faculty'] ?? '').toString();
        final xp = ((r['xp'] ?? r['score'] ?? 0) as num).round();
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: rank == 1 ? AppColors.goldSoft : AppColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: rank == 1 ? AppColors.gold : AppColors.border),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: rank <= 3 ? AppColors.emeraldDark : AppColors.emeraldSoft,
                child: Text('$rank', style: TextStyle(color: rank <= 3 ? AppColors.goldLight : AppColors.emeraldDark, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: AppColors.ink)),
                    if (fac.isNotEmpty) Text(fac, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                  ],
                ),
              ),
              Text('$xp XP', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.goldText)),
            ],
          ),
        );
      },
    );
  }
}

/// تبويب البحث عن الأصدقاء عبر جميع الفروع + طلبات الصداقة + محادثة خاصة بعد قبول الطرفين
class _FriendsAndChatTab extends StatefulWidget {
  final AppStore store;
  const _FriendsAndChatTab({required this.store});

  @override
  State<_FriendsAndChatTab> createState() => _FriendsAndChatTabState();
}

class _FriendsAndChatTabState extends State<_FriendsAndChatTab> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    widget.store.syncPublicProfile();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _doSearch() async {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) {
      setState(() => _results = []);
      return;
    }
    setState(() => _searching = true);
    final res = await widget.store.searchStudents(q);
    if (!mounted) return;
    setState(() {
      _results = res;
      _searching = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final db = widget.store.firestore;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // بطاقة معرف الطالب الخاص للمشاركة مع الرفاق
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.emeraldSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.emerald.withOpacity(0.35)),
          ),
          child: Row(
            children: [
              const Icon(Icons.badge_rounded, color: AppColors.emeraldDark, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('معرّفك لإضافتك من الرفاق:', style: TextStyle(fontSize: 10.5, color: AppColors.muted, fontWeight: FontWeight.w700)),
                    Text(widget.store.studentId, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppColors.emeraldDark)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'نسخ معرّفك',
                icon: const Icon(Icons.copy_rounded, size: 18, color: AppColors.emeraldDark),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: widget.store.studentId));
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم نسخ معرّفك: ${widget.store.studentId}')));
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // البحث الشامل عن أي رفيق عبر كل الكليات والفروع
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                onSubmitted: (_) => _doSearch(),
                decoration: InputDecoration(
                  hintText: 'ابحث باسم رفيقك أو معرّفه (مثال: NUR-1234)',
                  prefixIcon: const Icon(Icons.person_search_rounded, color: AppColors.emerald),
                  filled: true,
                  fillColor: AppColors.card,
                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.border)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.emeraldDark,
                foregroundColor: AppColors.goldLight,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _doSearch,
              child: const Text('بحث', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
        if (_searching) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
        if (!_searching && _results.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text('نتائج البحث', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppColors.ink)),
          const SizedBox(height: 6),
          ..._results.map((u) {
            final name = (u['name'] ?? 'طالب').toString();
            final fac = (u['faculty'] ?? '').toString();
            final yr = u['year'] ?? 1;
            final id = (u['studentId'] ?? '').toString();
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
              child: Row(
                children: [
                  const CircleAvatar(backgroundColor: AppColors.emeraldSoft, child: Icon(Icons.person_rounded, color: AppColors.emeraldDark)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppColors.ink)),
                        Text('$fac • السنة $yr • $id', style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.emeraldDark,
                      foregroundColor: AppColors.goldLight,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    onPressed: () async {
                      final msg = await widget.store.sendFriendRequest(u);
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                    },
                    child: const Text('إرسال طلب', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
            );
          }),
        ],
        const SizedBox(height: 16),

        // طلبات الصداقة والأصدقاء المقبولين (لا تُفتح المحادثة إلا بعد قبول الطرفين)
        if (db == null)
          const Center(child: Text('البحث عن الأصدقاء والمحادثات الخاصة يتطلب اتصالاً بالإنترنت.', style: TextStyle(color: AppColors.muted, fontSize: 12)))
        else
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: db.collection('friend_requests').where('participants', arrayContains: widget.store.studentId).snapshots(),
            builder: (_, snap) {
              final docs = snap.data?.docs ?? [];
              final incoming = docs.where((d) => d.data()['status'] == 'pending' && d.data()['toId'] == widget.store.studentId).toList();
              final outgoing = docs.where((d) => d.data()['status'] == 'pending' && d.data()['fromId'] == widget.store.studentId).toList();
              final friends = docs.where((d) => d.data()['status'] == 'accepted').toList();

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (incoming.isNotEmpty) ...[
                    const Text('طلبات صداقة واردة (بانتظار قبولك)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppColors.ink)),
                    const SizedBox(height: 6),
                    ...incoming.map((d) {
                      final m = d.data();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: AppColors.goldSoft, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.gold)),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text((m['fromName'] ?? 'طالب').toString(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                                  Text('${m['fromFaculty'] ?? ''} • السنة ${m['fromYear'] ?? 1} • ${m['fromId'] ?? ''}', style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'قبول',
                              icon: const Icon(Icons.check_circle_rounded, color: Colors.green),
                              onPressed: () => widget.store.respondToFriendRequest(d.id, accept: true),
                            ),
                            IconButton(
                              tooltip: 'رفض',
                              icon: const Icon(Icons.cancel_rounded, color: Colors.redAccent),
                              onPressed: () => widget.store.respondToFriendRequest(d.id, accept: false),
                            ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 12),
                  ],
                  if (outgoing.isNotEmpty) ...[
                    const Text('طلبات أرسلتها (بانتظار موافقة الطرف الآخر)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: AppColors.muted)),
                    const SizedBox(height: 6),
                    ...outgoing.map((d) {
                      final m = d.data();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                        child: Text('بانتظار قبول: ${m['toName']} (${m['toId']})', style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w700)),
                      );
                    }),
                    const SizedBox(height: 12),
                  ],
                  const Text('أصدقائي (محادثة خاصة بعد قبول الطرفين)', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: AppColors.ink)),
                  const SizedBox(height: 6),
                  if (friends.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                      child: const Center(
                        child: Text('لا يوجد أصدقاء بعد. ابحث عن رفيقك وأرسل طلب صداقة، وعند قبوله تُفتح الدردشة بينكما تلقائياً.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.5)),
                      ),
                    )
                  else
                    ...friends.map((d) {
                      final m = d.data();
                      final isFromMe = m['fromId'] == widget.store.studentId;
                      final friendName = (isFromMe ? m['toName'] : m['fromName'] ?? 'صديق').toString();
                      final friendFac = (isFromMe ? m['toFaculty'] : m['fromFaculty'] ?? '').toString();
                      final friendYr = isFromMe ? m['toYear'] ?? 1 : m['fromYear'] ?? 1;
                      final friendId = (isFromMe ? m['toId'] : m['fromId'] ?? '').toString();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
                        child: ListTile(
                          leading: const CircleAvatar(backgroundColor: AppColors.emeraldDark, child: Icon(Icons.chat_rounded, color: AppColors.goldLight, size: 19)),
                          title: Text(friendName, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5)),
                          subtitle: Text('$friendFac • السنة $friendYr • $friendId', style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
                          trailing: const Icon(Icons.chevron_left_rounded, color: AppColors.goldText),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _DirectChatScreen(store: widget.store, pairId: d.id, friendName: friendName, friendInfo: '$friendFac • $friendId'),
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _DirectChatScreen extends StatefulWidget {
  final AppStore store;
  final String pairId;
  final String friendName;
  final String friendInfo;
  const _DirectChatScreen({required this.store, required this.pairId, required this.friendName, required this.friendInfo});

  @override
  State<_DirectChatScreen> createState() => _DirectChatScreenState();
}

class _DirectChatScreenState extends State<_DirectChatScreen> {
  final msgCtrl = TextEditingController();

  @override
  void dispose() {
    msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = widget.store.firestore;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.ivory,
        appBar: AppBar(
          backgroundColor: AppColors.emeraldDark,
          foregroundColor: AppColors.goldLight,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.friendName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
              Text(widget.friendInfo, style: const TextStyle(fontSize: 10.5, color: Colors.white70)),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: db == null
                  ? const Center(child: Text('الدردشة تتطلب اتصالاً بالإنترنت.', style: TextStyle(color: AppColors.muted)))
                  : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: db.collection('private_chats').doc(widget.pairId).collection('messages').orderBy('createdAt', descending: true).limit(60).snapshots(),
                      builder: (_, snap) {
                        final docs = snap.data?.docs ?? [];
                        if (docs.isEmpty) {
                          return const Center(child: Text('ابدأ أول رسالة خاصة مع صديقك.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)));
                        }
                        return ListView.builder(
                          reverse: true,
                          padding: const EdgeInsets.all(12),
                          itemCount: docs.length,
                          itemBuilder: (_, i) {
                            final m = docs[i].data();
                            final isMe = m['senderId'] == widget.store.studentId;
                            return Align(
                              alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                                decoration: BoxDecoration(
                                  color: isMe ? AppColors.emeraldDark : AppColors.card,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: isMe ? AppColors.gold.withOpacity(0.4) : AppColors.border),
                                ),
                                child: Text(
                                  (m['text'] ?? '').toString(),
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isMe ? Colors.white : AppColors.ink),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
            SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                color: AppColors.card,
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: msgCtrl,
                        decoration: InputDecoration(
                          hintText: 'اكتب رسالة لصديقك...',
                          filled: true,
                          fillColor: AppColors.ivory,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: AppColors.emeraldDark),
                      icon: const Icon(Icons.send_rounded, color: AppColors.goldLight, size: 19),
                      onPressed: () async {
                        final txt = msgCtrl.text;
                        msgCtrl.clear();
                        await widget.store.sendDirectMessage(widget.pairId, txt);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivateCommunityChatScreen extends StatefulWidget {
  final AppStore store;
  final String communityId;
  final String title;
  final String inviteCode;
  final bool isOwner;
  const _PrivateCommunityChatScreen({
    required this.store,
    required this.communityId,
    required this.title,
    required this.inviteCode,
    required this.isOwner,
  });

  @override
  State<_PrivateCommunityChatScreen> createState() => _PrivateCommunityChatScreenState();
}

class _PrivateCommunityChatScreenState extends State<_PrivateCommunityChatScreen> {
  final msgCtrl = TextEditingController();

  @override
  void dispose() {
    msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = widget.store.firestore;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.ivory,
        appBar: AppBar(
          backgroundColor: AppColors.emeraldDark,
          foregroundColor: AppColors.goldLight,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
              Text('كود الدعوة: ${widget.inviteCode}', style: const TextStyle(fontSize: 10.5, color: Colors.white70)),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'نسخ كود الدعوة',
              icon: const Icon(Icons.copy_rounded),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: widget.inviteCode));
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم نسخ الكود: ${widget.inviteCode}')));
              },
            ),
            IconButton(
              tooltip: widget.isOwner ? 'حذف المجتمع' : 'مغادرة المجتمع',
              icon: const Icon(Icons.exit_to_app_rounded),
              onPressed: () async {
                await widget.store.leaveOrDeletePrivateCommunity(widget.communityId);
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: db == null
                  ? const Center(child: Text('الدردشة المباشرة تتطلب اتصالاً بالإنترنت.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)))
                  : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: db.collection('private_communities').doc(widget.communityId).collection('messages').orderBy('createdAt', descending: true).limit(50).snapshots(),
                      builder: (_, snap) {
                        if (snap.hasError) {
                          return const Center(child: Text('تعذّر تحميل الرسائل حالياً.', style: TextStyle(color: AppColors.muted)));
                        }
                        final docs = snap.data?.docs ?? [];
                        if (docs.isEmpty) {
                          return const Center(child: Text('ابدأ أول رسالة في مجموعتكم الخاصة.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)));
                        }
                        return ListView.builder(
                          reverse: true,
                          padding: const EdgeInsets.all(12),
                          itemCount: docs.length,
                          itemBuilder: (_, i) {
                            final m = docs[i].data();
                            final isMe = m['sender'] == widget.store.studentName;
                            return Align(
                              alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                                decoration: BoxDecoration(
                                  color: isMe ? AppColors.emeraldDark : AppColors.card,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: isMe ? AppColors.gold.withOpacity(0.4) : AppColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${m['sender'] ?? 'طالب'}${(m['faculty'] ?? '').toString().isNotEmpty ? ' • ${m['faculty']}' : ''}',
                                      style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: isMe ? AppColors.goldLight : AppColors.muted),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      (m['text'] ?? '').toString(),
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: isMe ? Colors.white : AppColors.ink),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
            SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                color: AppColors.card,
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: msgCtrl,
                        decoration: InputDecoration(
                          hintText: 'اكتب رسالتك...',
                          filled: true,
                          fillColor: AppColors.ivory,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: AppColors.emeraldDark),
                      icon: const Icon(Icons.send_rounded, color: AppColors.goldLight, size: 19),
                      onPressed: () async {
                        final txt = msgCtrl.text;
                        msgCtrl.clear();
                        await widget.store.sendPrivateMessage(widget.communityId, txt);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
