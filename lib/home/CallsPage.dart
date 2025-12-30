import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:chatboxapp/home/MessagesPage.dart';
class CallsPage extends StatefulWidget {
  final User user;
  const CallsPage({
    super.key,
    required this.user,
  });
  @override
  State<CallsPage> createState() => _CallsPageState();
}
class _CallsPageState extends State<CallsPage> {
  Stream<QuerySnapshot<Map<String, dynamic>>> _callsStream() {
    return FirebaseFirestore.instance
        .collectionGroup('messages')
        .where('type', isEqualTo: 'call')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots();
  }
  String _formatTime(Timestamp? ts) {
    if (ts == null) return '';
    final dt = ts.toDate();
    final now = DateTime.now();
    final sameDay = now.year == dt.year && now.month == dt.month && now.day == dt.day;
    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = yesterday.year == dt.year && yesterday.month == dt.month && yesterday.day == dt.day;
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final amPm = dt.hour >= 12 ? 'PM' : 'AM';
    if (sameDay) {
      return 'Today, $hour:$minute $amPm';
    } else if (isYesterday) {
      return 'Yesterday, $hour:$minute $amPm';
    } else {
      final d = dt.day.toString().padLeft(2, '0');
      final m = dt.month.toString().padLeft(2, '0');
      return '$d/$m, $hour:$minute $amPm';
    }
  }
  String? _getPeerId(List<dynamic> members, String myUid) {
    try {
      return members.map((e) => e.toString()).firstWhere((id) => id != myUid);
    } catch (_) {
      return null;
    }
  }
  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return Scaffold(
      backgroundColor: const Color(0xFF0E0800),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: IconButton(
          onPressed: () {},
          icon: const Icon(Icons.search, color: Colors.white),
        ),
        title: const Text(
          'Calls',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.call, color: Colors.white),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'Recent',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF000E08),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: _callsStream(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        if (snapshot.hasError) {
                          return Center(
                            child: Text(
                              'Lỗi tải lịch sử cuộc gọi: ${snapshot.error}',
                              style: const TextStyle(color: Colors.red),
                            ),
                          );
                        }
                        if (!snapshot.hasData ||
                            snapshot.data!.docs.isEmpty) {
                          return const Center(
                            child: Text(
                              'Chưa có cuộc gọi nào',
                              style: TextStyle(
                                color: Color(0xFF797C7B),
                                fontSize: 16,
                              ),
                            ),
                          );
                        }
                        final callDocs = snapshot.data!.docs;
                        return ListView.separated(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          itemCount: callDocs.length,
                          separatorBuilder: (_, __) => Container(
                            height: 1,
                            color: const Color(0xFFF2F4F3),
                          ),
                          itemBuilder: (context, index) {
                            final callDoc = callDocs[index];
                            final data = callDoc.data();

                            final ts =
                            data['createdAt'] as Timestamp?;
                            final timeText = _formatTime(ts);
                            final convRef = callDoc.reference.parent.parent;
                            final convId = convRef?.id;

                            if (convRef == null || convId == null) {
                              return _buildCallTile(
                                name: 'Unknown',
                                subtitle: 'Voice call',
                                timeText: timeText,
                                isGroup: false,
                                avatarProvider: const AssetImage(
                                  'assets/images/Alex.png',
                                ),
                                onTap: null,
                              );
                            }
                            // Lấy thông tin conversation: isGroup / members / name / avatar
                            return StreamBuilder<
                                DocumentSnapshot<Map<String, dynamic>>>(
                              stream: convRef.snapshots(),
                              builder: (context, convSnap) {
                                final convData = convSnap.data?.data();
                                if (convData == null) {
                                  return _buildCallTile(
                                    name: 'Unknown',
                                    subtitle: 'Voice call',
                                    timeText: timeText,
                                    isGroup: false,
                                    avatarProvider: const AssetImage(
                                      'assets/images/Alex.png',
                                    ),
                                    onTap: null,
                                  );
                                }
                                final membersDyn = (convData['members'] ?? [])
                                as List<dynamic>;
                                final members = membersDyn.map((e) => e.toString()).toList();
                                // Nếu currentUser không thuộc conversation -> bỏ
                                if (!members.contains(user.uid)) {
                                  return const SizedBox.shrink();
                                }
                                final isGroup =
                                    (convData['isGroup'] ?? false) == true;
                                final convName =
                                (convData['name'] ?? 'Unknown')
                                as String;
                                final avatarUrl =
                                convData['avatarUrl'] as String?;
                                if (isGroup) {
                                  // ======= GROUP CALL =======
                                  final ImageProvider groupAvatar =
                                  (avatarUrl != null &&
                                      avatarUrl.isNotEmpty)
                                      ? NetworkImage(avatarUrl)
                                      : const AssetImage(
                                    'assets/images/Alex.png',
                                  );

                                  return _buildCallTile(
                                    name: convName,
                                    subtitle: 'Group voice call',
                                    timeText: timeText,
                                    isGroup: true,
                                    avatarProvider: groupAvatar,
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ChatDetailPage(
                                            currentUser: user,
                                            conversationId: convId,
                                            conversationName: convName,
                                            isGroup: true,
                                            peerId: null,
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                } else {
                                  // ======= 1-1 CALL =======
                                  final peerId =
                                  _getPeerId(members, user.uid);
                                  if (peerId == null) {
                                    return _buildCallTile(
                                      name: convName,
                                      subtitle: 'Voice call',
                                      timeText: timeText,
                                      isGroup: false,
                                      avatarProvider:
                                      const AssetImage(
                                        'assets/images/Alex.png',
                                      ),
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                ChatDetailPage(
                                                  currentUser: user,
                                                  conversationId: convId,
                                                  conversationName:
                                                  convName,
                                                  isGroup: false,
                                                  peerId: null,
                                                ),
                                          ),
                                        );
                                      },
                                    );
                                  }
                                  return StreamBuilder<
                                      DocumentSnapshot<
                                          Map<String, dynamic>>>(
                                    stream: FirebaseFirestore.instance
                                        .collection('users')
                                        .doc(peerId)
                                        .snapshots(),
                                    builder: (context, userSnap) {
                                      final uData =
                                      userSnap.data?.data();
                                      final peerName =
                                      (uData?['displayName'] ??
                                          uData?['name'] ??
                                          convName) as String;
                                      final photoUrl =
                                      uData?['photoURL'] as String?;
                                      final ImageProvider avatar =
                                      (photoUrl != null &&
                                          photoUrl.isNotEmpty)
                                          ? NetworkImage(photoUrl)
                                          : const AssetImage(
                                        'assets/images/Alex.png',
                                      );

                                      return _buildCallTile(
                                        name: peerName,
                                        subtitle: 'Voice call',
                                        timeText: timeText,
                                        isGroup: false,
                                        avatarProvider: avatar,
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  ChatDetailPage(
                                                    currentUser: user,
                                                    conversationId: convId,
                                                    conversationName:
                                                    peerName,
                                                    isGroup: false,
                                                    peerId: peerId,
                                                  ),
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  );
                                }
                              },
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildCallTile({
    required String name,
    required String subtitle,
    required String timeText,
    required bool isGroup,
    required ImageProvider avatarProvider,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 70),
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: const BoxDecoration(
                color: Color(0xFFFFE29A),
                shape: BoxShape.circle,
              ),
              child: CircleAvatar(
                backgroundImage: avatarProvider,
                backgroundColor: Colors.transparent,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF000E08),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.call_made,
                        size: 16,
                        color: Color(0xFF229D62),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        timeText,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF797C7B),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Icon(
              Icons.call,
              size: 22,
              color: Color(0xFFB0B3B2),
            ),
            const SizedBox(width: 16),
            const Icon(
              Icons.videocam,
              size: 22,
              color: Color(0xFFB0B3B2),
            ),
          ],
        ),
      ),
    );
  }
}
