// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:chatboxapp/chatbox_them/them.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:chatboxapp/Home/messagesPage.dart'; // dùng ChatDetailPage

/// ===================== HELPER: CHECK FRIENDS =====================
/// Giả sử cấu trúc friends: /users/{uid}/friends/{friendId}
Future<bool> _areFriends(String myUid, String peerUid) async {
  try {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(myUid)
        .collection('friends')
        .doc(peerUid)
        .get();

    // tồn tại doc => đã là bạn
    return doc.exists;
  } catch (e) {
    debugPrint('Error in _areFriends: $e');
    return false;
  }
}

class ContactsPage extends StatefulWidget {
  final User currentUser;

  const ContactsPage({
    super.key,
    required this.currentUser,
  });

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  String get _currentName =>
      widget.currentUser.displayName ??
          widget.currentUser.email ??
          'No name';

  String get _currentPhotoUrl => widget.currentUser.photoURL ?? '';

  /// 🔥 Stream lấy danh sách BẠN BÈ:
  /// users/{currentUid}/friends/*
  Stream<QuerySnapshot<Map<String, dynamic>>> _contactsStream() {
    final currentUid = widget.currentUser.uid;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(currentUid)
        .collection('friends')
        .orderBy('displayName', descending: false)
        .snapshots();
  }

  /// 🔥 Stream lấy danh sách LỜI MỜI KẾT BẠN gửi đến mình
  Stream<QuerySnapshot<Map<String, dynamic>>> _friendRequestsStream() {
    final currentUid = widget.currentUser.uid;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(currentUid)
        .collection('friendRequests')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// GỬI LỜI MỜI KẾT BẠN: currentUid -> targetUid
  Future<void> _sendFriendRequest({
    required String targetUid,
    required String targetName,
  }) async {
    final currentUser = widget.currentUser;
    final currentUid = currentUser.uid;

    try {
      // 1. Nếu đã là bạn bè rồi thì thôi
      final friendDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUid)
          .collection('friends')
          .doc(targetUid)
          .get();

      if (friendDoc.exists) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Bạn và $targetName đã là bạn bè rồi')),
        );
        return;
      }

      // 2. Nếu đã gửi lời mời trước đó
      final requestDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(targetUid)
          .collection('friendRequests')
          .doc(currentUid)
          .get();

      if (requestDoc.exists) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã gửi lời mời cho $targetName rồi')),
        );
        return;
      }

      // 3. Tạo doc friendRequests dưới user BỊ MỜI (targetUid)
      await FirebaseFirestore.instance
          .collection('users')
          .doc(targetUid)
          .collection('friendRequests')
          .doc(currentUid)
          .set({
        'fromUid': currentUid,
        'fromName': _currentName,
        'fromPhotoURL': _currentPhotoUrl,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã gửi lời mời kết bạn tới $targetName')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi gửi lời mời: $e')),
      );
    }
  }

  /// ACCEPT: tạo bạn bè 2 chiều + xoá request
  Future<void> _acceptFriendRequest({
    required String fromUid,
    required String fromName,
    required String fromPhotoURL,
  }) async {
    final myUid = widget.currentUser.uid;

    final batch = FirebaseFirestore.instance.batch();

    final myFriendRef = FirebaseFirestore.instance
        .collection('users')
        .doc(myUid)
        .collection('friends')
        .doc(fromUid);

    final theirFriendRef = FirebaseFirestore.instance
        .collection('users')
        .doc(fromUid)
        .collection('friends')
        .doc(myUid);

    final reqRef = FirebaseFirestore.instance
        .collection('users')
        .doc(myUid)
        .collection('friendRequests')
        .doc(fromUid);

    // Mình lưu thông tin bạn
    batch.set(myFriendRef, {
      'displayName': fromName,
      'photoURL': fromPhotoURL,
      'friendUid': fromUid,
      'status': '',
      'addedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Bên kia lưu thông tin mình
    batch.set(theirFriendRef, {
      'displayName': _currentName,
      'photoURL': _currentPhotoUrl,
      'friendUid': myUid,
      'status': '',
      'addedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Xoá lời mời
    batch.delete(reqRef);

    try {
      await batch.commit();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã chấp nhận lời mời kết bạn')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi chấp nhận lời mời: $e')),
      );
    }
  }

  /// DECLINE: chỉ xoá request
  Future<void> _rejectFriendRequest(String fromUid) async {
    final myUid = widget.currentUser.uid;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(myUid)
          .collection('friendRequests')
          .doc(fromUid)
          .delete();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã từ chối lời mời kết bạn')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi từ chối lời mời: $e')),
      );
    }
  }

  /// HỦY KẾT BẠN: xoá friends 2 chiều
  Future<void> _unfriend(String friendUid, String friendName) async {
    final myUid = widget.currentUser.uid;
    final batch = FirebaseFirestore.instance.batch();

    final myFriendRef = FirebaseFirestore.instance
        .collection('users')
        .doc(myUid)
        .collection('friends')
        .doc(friendUid);

    final theirFriendRef = FirebaseFirestore.instance
        .collection('users')
        .doc(friendUid)
        .collection('friends')
        .doc(myUid);

    batch.delete(myFriendRef);
    batch.delete(theirFriendRef);

    try {
      await batch.commit();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Đã hủy kết bạn với $friendName')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi hủy kết bạn: $e')),
      );
    }
  }

  /// Hộp thoại xác nhận hủy kết bạn
  void _showUnfriendDialog(String friendUid, String friendName) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Hủy kết bạn'),
          content: Text('Bạn có chắc muốn hủy kết bạn với $friendName?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
              },
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _unfriend(friendUid, friendName);
              },
              child: const Text(
                'Đồng ý',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }
  void _showFriendOptions({
    required String friendUid,
    required String friendName,
  }) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.person),
                title: const Text('View profile'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _openProfile(friendUid);
                },
              ),
              ListTile(
                leading:
                const Icon(Icons.person_remove_alt_1, color: Colors.red),
                title: const Text(
                  'Unfriend',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _showUnfriendDialog(friendUid, friendName);
                },
              ),
              const SizedBox(height: 4),
            ],
          ),
        );
      },
    );
  }
  Future<void> _openChatWithUser({
    required String peerId,
    required String peerName,
    String? avatarUrl,
  }) async {
    final currentUser = widget.currentUser;
    try {
      final isFriend = await _areFriends(currentUser.uid, peerId);
      if (!isFriend) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hai bạn chưa kết bạn nên chưa thể nhắn tin.'),
          ),
        );
        return;
      }
      final convsSnap = await FirebaseFirestore.instance.collection('conversations').where('isGroup', isEqualTo: false).where('members', arrayContains: currentUser.uid).get();
      DocumentSnapshot<Map<String, dynamic>>? existing;
      for (final doc in convsSnap.docs) {
        final data = doc.data();
        final members =
        (data['members'] as List).map((e) => e.toString()).toList();
        if (members.contains(peerId)) {
          existing = doc;
          break;
        }
      }
      String conversationId;
      if (existing != null) {
        conversationId = existing.id;
      } else {
        final newConvRef =
        await FirebaseFirestore.instance.collection('conversations').add({
          'name': peerName,
          'isGroup': false,
          'avatarUrl': avatarUrl ?? '',
          'members': [currentUser.uid, peerId],
          'lastMessage': '',
          'unreadCount': 0,
          'updatedAt': FieldValue.serverTimestamp(),
          'createdBy': currentUser.uid,
          'lastSenderId': null,
        });
        conversationId = newConvRef.id;
      }
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatDetailPage(
            currentUser: currentUser,
            conversationId: conversationId,
            conversationName: peerName,
            isGroup: false,
            peerId: peerId,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi mở cuộc trò chuyện: $e')),
      );
    }
  }

  void _openProfile(String uid) {
    // TODO: điều hướng sang màn Profile nếu muốn
  }

  /// ================== BOTTOM SHEET TÌM KIẾM ĐỂ GỬI LỜI MỜI KẾT BẠN ==================
  void _showAddFriendSheet() {
    final currentUser = widget.currentUser;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final TextEditingController searchCtrl = TextEditingController();

        return SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.8,
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return Column(
                children: [
                  const SizedBox(height: 8),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Find friends',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: TextField(
                      controller: searchCtrl,
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        hintText: "Search by name...",
                        prefixIcon:
                        const Icon(Icons.search, color: Colors.grey),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 0,
                          horizontal: 16,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: searchCtrl.text.isNotEmpty
                            ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            searchCtrl.clear();
                            setModalState(() {});
                          },
                        )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: StreamBuilder<
                        QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('users')
                          .orderBy('displayName', descending: false)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (snapshot.hasError) {
                          return Center(
                            child: Text(
                              'Lỗi: ${snapshot.error}',
                              style: const TextStyle(color: Colors.red),
                            ),
                          );
                        }
                        if (!snapshot.hasData ||
                            snapshot.data!.docs.isEmpty) {
                          return const Center(
                            child: Text('Chưa có người dùng nào'),
                          );
                        }

                        final currentUid = currentUser.uid;
                        List<QueryDocumentSnapshot<Map<String, dynamic>>> users =
                        snapshot.data!.docs
                            .where((d) => d.id != currentUid)
                            .toList();
                        final query =
                        searchCtrl.text.trim().toLowerCase();
                        if (query.isNotEmpty) {
                          users = users.where((doc) {
                            final data = doc.data();
                            final name = (data['displayName'] ??
                                data['name'] ??
                                '')
                                .toString()
                                .toLowerCase();
                            final email = (data['email'] ?? '')
                                .toString()
                                .toLowerCase();
                            return name.contains(query) ||
                                email.contains(query);
                          }).toList();
                        }

                        if (users.isEmpty) {
                          return const Center(
                            child: Text('Không tìm thấy ai phù hợp 😢'),
                          );
                        }
                        return ListView.builder(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 8),
                          itemCount: users.length,
                          itemBuilder: (context, index) {
                            final doc = users[index];
                            final data = doc.data();
                            final uid = doc.id;
                            final name =
                            (data['displayName'] ?? data['name'] ?? '')
                                .toString();
                            final photoUrl =
                            (data['photoURL'] ?? '').toString();
                            final status = (data['status'] ??
                                data['about'] ??
                                '')
                                .toString();

                            return Padding(
                              padding:
                              const EdgeInsets.only(bottom: 12.0),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor:
                                    Colors.grey.shade300,
                                    backgroundImage: photoUrl.isNotEmpty
                                        ? NetworkImage(photoUrl)
                                        : null,
                                    child: photoUrl.isEmpty
                                        ? Text(
                                      name.isNotEmpty
                                          ? name[0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight:
                                        FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    )
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name.isNotEmpty
                                              ? name
                                              : 'No name',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight:
                                            FontWeight.w500,
                                          ),
                                        ),
                                        if (status.isNotEmpty)
                                          Text(
                                            status,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors
                                                  .grey.shade600,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  TextButton.icon(
                                    // 🔥 GIỜ LÀ GỬI LỜI MỜI, KHÔNG THÊM BẠN TRỰC TIẾP
                                    onPressed: () {
                                      _sendFriendRequest(
                                        targetUid: uid,
                                        targetName: name.isNotEmpty
                                            ? name
                                            : 'No name',
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.person_add_alt_1,
                                      size: 18,
                                    ),
                                    label: const Text('Add'),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  /// ========== SECTION LỜI MỜI KẾT BẠN TRONG TAB CONTACTS ==========
  Widget _buildFriendRequestsSection(User currentUser) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _friendRequestsStream(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final requests = snapshot.data!.docs;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Friend requests (${requests.length})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              ...requests.map((doc) {
                final data = doc.data();
                final fromUid = doc.id;
                final fromName =
                (data['fromName'] ?? 'No name').toString();
                final fromPhotoURL =
                (data['fromPhotoURL'] ?? '').toString();

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.grey.shade300,
                        backgroundImage: fromPhotoURL.isNotEmpty
                            ? NetworkImage(fromPhotoURL)
                            : null,
                        child: fromPhotoURL.isEmpty
                            ? Text(
                          fromName.isNotEmpty
                              ? fromName[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          fromName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _acceptFriendRequest(
                          fromUid: fromUid,
                          fromName: fromName,
                          fromPhotoURL: fromPhotoURL,
                        ),
                        child: const Text('Accept'),
                      ),
                      TextButton(
                        onPressed: () => _rejectFriendRequest(fromUid),
                        child: const Text(
                          'Decline',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ],
          ),
        );
      },
    );
  }

  /// ============ DANH SÁCH BẠN BÈ ============
  Widget _buildFriendsList(User currentUser) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _contactsStream(), // friends stream
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Lỗi: ${snapshot.error}',
              style: const TextStyle(color: Colors.red),
            ),
          );
        }
        if (!snapshot.hasData ||
            snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text(
              'Bạn chưa kết bạn với ai \nNhấn nút + ở góc trên để tìm bạn!',
              textAlign: TextAlign.center,
            ),
          );
        }

        List<QueryDocumentSnapshot<Map<String, dynamic>>> contacts =
        snapshot.data!.docs.toList();

        // Sort theo tên
        contacts.sort((a, b) {
          final da = a.data();
          final db = b.data();
          final nameA =
          (da['displayName'] ?? '').toString().toLowerCase();
          final nameB =
          (db['displayName'] ?? '').toString().toLowerCase();
          return nameA.compareTo(nameB);
        });

        final query = _searchController.text.trim().toLowerCase();
        List<QueryDocumentSnapshot<Map<String, dynamic>>> showList;
        if (query.isEmpty) {
          showList = contacts;
        } else {
          showList = contacts.where((doc) {
            final data = doc.data();
            final name =
            (data['displayName'] ?? '').toString().toLowerCase();
            return name.contains(query);
          }).toList();
        }

        if (showList.isEmpty) {
          return const Center(
            child: Text('Không tìm thấy liên hệ nào '),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          itemCount: showList.length,
          itemBuilder: (context, index) {
            final doc = showList[index];
            final data = doc.data();
            final uid = doc.id;
            final name = (data['displayName'] ?? '').toString();
            final status = (data['status'] ?? '').toString();
            final photoUrl = (data['photoURL'] ?? '').toString();
            final firstLetter = name.isNotEmpty ? name[0].toUpperCase() : '#';
            String? previousLetter;
            if (index > 0) {
              final prevData = showList[index - 1].data();
              final prevName =
              (prevData['displayName'] ?? '').toString();
              previousLetter =
              prevName.isNotEmpty ? prevName[0].toUpperCase() : '#';
            }
            final showHeader = index == 0 || firstLetter != previousLetter;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showHeader) ...[
                  const SizedBox(height: 8),
                  Text(
                    firstLetter,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      _openChatWithUser(
                        peerId: uid,
                        peerName: name.isNotEmpty ? name : 'Unknown',
                        avatarUrl:
                        photoUrl.isNotEmpty ? photoUrl : null,
                      );
                    },
                    onLongPress: () {
                      _showFriendOptions(
                        friendUid: uid,
                        friendName:
                        name.isNotEmpty ? name : 'No name',
                      );
                    },
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: Colors.grey.shade300,
                          backgroundImage: photoUrl.isNotEmpty
                              ? NetworkImage(photoUrl)
                              : null,
                          child: photoUrl.isEmpty
                              ? Text(
                            name.isNotEmpty
                                ? name[0].toUpperCase()
                                : '?',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                name.isNotEmpty ? name : 'No name',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              if (status.isNotEmpty)
                                Text(
                                  status,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// ============ TAB CONTACTS ============
  Widget _buildContactsTab(User currentUser) {
    return Column(
      children: [
        // Phần lời mời kết bạn
        _buildFriendRequestsSection(currentUser),
        // Danh sách bạn bè
        Expanded(
          child: _buildFriendsList(currentUser),
        ),
      ],
    );
  }

  /// ============ TAB GROUPS ============
  Widget _buildGroupsTab(User currentUser) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('conversations')
          .where('isGroup', isEqualTo: true)
          .where('members', arrayContains: currentUser.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Lỗi tải nhóm: ${snapshot.error}',
              style: const TextStyle(color: Colors.red),
            ),
          );
        }
        if (!snapshot.hasData ||
            snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text('Bạn chưa có nhóm nào'),
          );
        }
        List<QueryDocumentSnapshot<Map<String, dynamic>>> groups =
        snapshot.data!.docs.toList();
        final query = _searchController.text.trim().toLowerCase();
        if (query.isNotEmpty) {
          groups = groups.where((doc) {
            final data = doc.data();
            final name = (data['name'] ?? 'Unnamed group')
                .toString()
                .toLowerCase();
            return name.contains(query);
          }).toList();
        }
        if (groups.isEmpty) {
          return const Center(
            child: Text('Không tìm thấy nhóm nào '),
          );
        }
        groups.sort((a, b) {
          final da = a.data();
          final db = b.data();
          final ta = da['updatedAt'];
          final tb = db['updatedAt'];
          if (ta is! Timestamp || tb is! Timestamp) return 0;
          return tb.toDate().compareTo(ta.toDate());
        });

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          itemCount: groups.length,
          itemBuilder: (context, index) {
            final doc = groups[index];
            final data = doc.data();
            final name = (data['name'] ?? 'Unnamed group').toString();
            final avatarUrl = (data['avatarUrl'] ?? '').toString();
            final lastMessage = (data['lastMessage'] ?? '').toString();
            final timestamp = data['updatedAt'];

            String timeText = '';
            if (timestamp is Timestamp) {
              final dt = timestamp.toDate();
              timeText = '${dt.day}/${dt.month}';
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatDetailPage(
                        currentUser: currentUser,
                        conversationId: doc.id,
                        conversationName: name,
                        isGroup: true,
                        peerId: null,
                      ),
                    ),
                  );
                },
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundImage: avatarUrl.isNotEmpty
                          ? NetworkImage(avatarUrl)
                          : const AssetImage(
                        'assets/images/Alex.png',
                      ) as ImageProvider,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight:
                              FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          if (lastMessage.isNotEmpty)
                            Text(
                              lastMessage,
                              maxLines: 1,
                              overflow:
                              TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors
                                    .grey.shade600,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (timeText.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text(
                        timeText,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF797C7B),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final background = ChatboxCourseAppTheme.themDarkGray;
    const sheetColor = Colors.white;
    final currentUser = widget.currentUser;
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
                children: [
                  // Icon search bật / tắt ô search ở trên list
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _isSearching = !_isSearching;
                        _searchController.clear();
                      });
                    },
                    child: _circleIcon("assets/icons/Search.svg"),
                  ),
                  const Text(
                    'Contacts',
                    style: TextStyle(
                      fontSize: 20,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  // Icon user-add: mở bottom sheet tìm kiếm để gửi lời mời
                  GestureDetector(
                    onTap: _showAddFriendSheet,
                    child: _circleIcon("assets/icons/user-add.svg"),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_isSearching)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) {
                    setState(() {});
                  },
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: "Search contacts or groups...",
                    prefixIcon:
                    const Icon(Icons.search, color: Colors.grey),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 0,
                      horizontal: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                        : null,
                  ),
                ),
              ),
            if (_isSearching) const SizedBox(height: 10),
            Expanded(
              child: DefaultTabController(
                length: 2,
                child: Container(
                  decoration: const BoxDecoration(
                    color: sheetColor,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(32),
                      topRight: Radius.circular(32),
                    ),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Container(
                        width: 50,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Padding(
                        padding:
                        EdgeInsets.symmetric(horizontal: 24),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            "My Contacts",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // TABBAR: Contacts | Groups
                      const TabBar(
                        labelColor: Colors.black,
                        unselectedLabelColor: Colors.grey,
                        indicatorColor: Colors.black,
                        tabs: [
                          Tab(text: "Contacts"),
                          Tab(text: "Groups"),
                        ],
                      ),

                      // NỘI DUNG 2 TAB
                      Expanded(
                        child: TabBarView(
                          children: [
                            _buildContactsTab(currentUser),
                            _buildGroupsTab(currentUser),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _circleIcon(String assetPath) {
  return Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: Colors.white54, width: 1),
    ),
    child: Center(
      child: SvgPicture.asset(
        assetPath,
        width: 20,
        height: 20,
        colorFilter:
        const ColorFilter.mode(Colors.white, BlendMode.srcIn),
      ),
    ),
  );
}
