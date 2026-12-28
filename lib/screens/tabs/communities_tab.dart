import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../models/app_models.dart';
import '../../services/app_store.dart';

class CommunitiesTab extends StatelessWidget {
  final AppStore store;
  const CommunitiesTab({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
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
              labelStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5),
              tabs: const [
                Tab(text: 'المجتمعات الطلابية'),
                Tab(text: 'المتصدرون'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildCommunities(context),
                _buildLeaderboard(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommunities(BuildContext context) {
    final list = store.communities.isNotEmpty
        ? store.communities
        : [
            {'id': 'general', 'name': 'المجتمع العام للطلبة', 'desc': 'نقاشات يومية وتبادل ملخصات لجميع الكليات'},
            {'id': 'nursing', 'name': 'مجتمع كلية التمريض', 'desc': 'أسئلة سريرية وخطط NANDA-I ومراجعة الامتحانات'},
          ];
    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final c = list[i];
        final name = (c['name'] ?? c['title'] ?? 'مجتمع طلابي').toString();
        final desc = (c['desc'] ?? c['description'] ?? 'غرفة نقاش طلابية تفاعلية').toString();
        final cid = (c['id'] ?? 'general').toString();
        return Material(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => _CommunityChatScreen(store: store, communityId: cid, title: name)),
            ),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: AppColors.emeraldSoft, borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.forum_rounded, color: AppColors.emerald),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: AppColors.ink)),
                        const SizedBox(height: 2),
                        Text(desc, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_left_rounded, color: AppColors.goldText),
                ],
              ),
            ),
          ),
        );
      },
    );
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

class _CommunityChatScreen extends StatefulWidget {
  final AppStore store;
  final String communityId;
  final String title;
  const _CommunityChatScreen({required this.store, required this.communityId, required this.title});

  @override
  State<_CommunityChatScreen> createState() => _CommunityChatScreenState();
}

class _CommunityChatScreenState extends State<_CommunityChatScreen> {
  final msgCtrl = TextEditingController();

  @override
  void dispose() {
    msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = widget.store.firestore;
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        backgroundColor: AppColors.emeraldDark,
        foregroundColor: AppColors.goldLight,
        title: Text(widget.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
      ),
      body: Column(
        children: [
          Expanded(
            child: db == null
                ? const Center(child: Text('الدردشة المباشرة تتطلب اتصالاً بالإنترنت.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)))
                : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: db.collection('communities').doc(widget.communityId).collection('messages').orderBy('createdAt', descending: true).limit(40).snapshots(),
                    builder: (_, snap) {
                      if (snap.hasError) {
                        return const Center(child: Text('تعذّر تحميل الرسائل حالياً.', style: TextStyle(color: AppColors.muted)));
                      }
                      final docs = snap.data?.docs ?? [];
                      if (docs.isEmpty) {
                        return const Center(child: Text('ابدأ أول رسالة في هذا المجتمع.', style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)));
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
                      await widget.store.sendCommunityMessage(widget.communityId, txt);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
