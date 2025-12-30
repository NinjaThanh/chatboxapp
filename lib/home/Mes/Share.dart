// // lib/Home/share_contact_page.dart
// // ignore_for_file: unused_import
//
// import 'package:flutter/material.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
//
// Future<bool> areFriends(String myUid, String peerUid) async {
//   try {
//     final doc = await FirebaseFirestore.instance
//         .collection('users')
//         .doc(myUid)
//         .collection('friends')
//         .doc(peerUid)
//         .get();
//
//     return doc.exists; // tồn tại doc => đã là bạn
//   } catch (_) {
//     return false;
//   }
// }
//
// /// ===================== SHARE CONTACT PAGE =====================
//
// class ShareContactPage extends StatelessWidget {
//   final User currentUser;
//   final String conversationId;
//   const ShareContactPage({
//     super.key,
//     required this.currentUser,
//     required this.conversationId,
//   });
//
//   Stream<QuerySnapshot<Map<String, dynamic>>> _usersStream() {
//     return FirebaseFirestore.instance.collection('users').snapshots();
//   }
//
//   Future<void> _sendContact(
//       BuildContext context,
//       DocumentSnapshot<Map<String, dynamic>> doc,
//       ) async {
//     final data = doc.data();
//     if (data == null) return;
//     final contactId = doc.id;
//     final contactName =
//     (data['displayName'] ?? data['name'] ?? 'Unknown') as String;
//     final contactPhoto = (data['photoURL'] ?? '') as String;
//     try {
//       final isFriend = await areFriends(currentUser.uid, contactId);
//       if (!isFriend) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(
//             content:
//             Text('Bạn chỉ có thể chia sẻ liên hệ là bạn bè của mình.'),
//           ),
//         );
//         return;
//       }
//       final now = FieldValue.serverTimestamp();
//       final messagesCol = FirebaseFirestore.instance
//           .collection('conversations')
//           .doc(conversationId)
//           .collection('messages');
//       await messagesCol.add({
//         'senderId': currentUser.uid,
//         'senderName': currentUser.displayName ?? 'Unknown',
//         'type': 'contact',
//         'text': '',
//         'contactId': contactId,
//         'contactName': contactName,
//         'contactPhoto': contactPhoto,
//         'createdAt': now,
//       });
//       final convRef = FirebaseFirestore.instance
//           .collection('conversations')
//           .doc(conversationId);
//       await convRef.update({
//         'lastMessage': '[Contact] $contactName',
//         'updatedAt': now,
//         'lastSenderId': currentUser.uid,
//         'unreadCount': FieldValue.increment(1),
//       });
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Đã chia sẻ liên hệ $contactName')),
//       );
//       Navigator.pop(context);
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Lỗi chia sẻ liên hệ: $e')),
//       );
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final currentUid = currentUser.uid;
//
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Chia sẻ liên hệ'),
//       ),
//       body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
//         stream: _usersStream(),
//         builder: (context, snapshot) {
//           if (snapshot.connectionState ==
//               ConnectionState.waiting) {
//             return const Center(child: CircularProgressIndicator());
//           }
//           if (snapshot.hasError) {
//             return Center(
//               child: Text(
//                 'Lỗi tải users: ${snapshot.error}',
//                 style: const TextStyle(color: Colors.red),
//               ),
//             );
//           }
//           if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
//             return const Center(child: Text('Chưa có user nào'));
//           }
//           final docs = snapshot.data!.docs
//               .where((d) => d.id != currentUid)
//               .toList();
//           return ListView.builder(
//             itemCount: docs.length,
//             itemBuilder: (context, index) {
//               final doc = docs[index];
//               final data = doc.data();
//               final name = (data['displayName'] ??
//                   data['name'] ??
//                   'Unknown') as String;
//               final photoUrl = data['photoURL'] as String?;
//               final bool isOnline =
//               (data['isOnline'] ?? false) as bool;
//               return ListTile(
//                 leading: Stack(
//                   children: [
//                     CircleAvatar(
//                       backgroundImage: (photoUrl != null &&
//                           photoUrl.isNotEmpty
//                           ? NetworkImage(photoUrl)
//                           : const AssetImage('assets/images/Alex.png'))
//                       as ImageProvider,
//                     ),
//                     Positioned(
//                       bottom: 0,
//                       right: 0,
//                       child: Container(
//                         width: 11,
//                         height: 11,
//                         decoration: BoxDecoration(
//                           shape: BoxShape.circle,
//                           color:
//                           isOnline ? Colors.green : Colors.grey,
//                           border: Border.all(
//                             color: Colors.white,
//                             width: 1.5,
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//                 title: Text(name),
//                 trailing: const Icon(Icons.send_rounded),
//                 onTap: () => _sendContact(context, doc),
//               );
//             },
//           );
//         },
//       ),
//     );
//   }
// }
//
// /// ===================== SELECT GROUP FOR CONTACT PAGE =====================
//
// Future<void> sendContactToConversation({
//   required BuildContext context,
//   required User currentUser,
//   required String conversationId,
//   required String contactUserId,
// }) async {
//   try {
//     final contactDoc = await FirebaseFirestore.instance
//         .collection('users')
//         .doc(contactUserId)
//         .get();
//     final data = contactDoc.data();
//     if (data == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Không tìm thấy liên hệ')),
//       );
//       return;
//     }
//     final contactName =
//     (data['displayName'] ?? data['name'] ?? 'Unknown') as String;
//     final contactPhoto = (data['photoURL'] ?? '') as String;
//     final isFriend = await areFriends(currentUser.uid, contactUserId);
//     if (!isFriend) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(
//           content:
//           Text('Bạn chỉ có thể chia sẻ liên hệ là bạn bè của mình.'),
//         ),
//       );
//       return;
//     }
//     final now = FieldValue.serverTimestamp();
//     final messagesCol = FirebaseFirestore.instance
//         .collection('conversations')
//         .doc(conversationId)
//         .collection('messages');
//     await messagesCol.add({
//       'senderId': currentUser.uid,
//       'senderName': currentUser.displayName ?? 'Unknown',
//       'type': 'contact',
//       'text': '',
//       'contactId': contactUserId,
//       'contactName': contactName,
//       'contactPhoto': contactPhoto,
//       'createdAt': now,
//     });
//     final convRef = FirebaseFirestore.instance
//         .collection('conversations')
//         .doc(conversationId);
//     await convRef.update({
//       'lastMessage': '[Contact] $contactName',
//       'updatedAt': now,
//       'lastSenderId': currentUser.uid,
//       'unreadCount': FieldValue.increment(1),
//     });
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(content: Text('Đã chia sẻ liên hệ $contactName')),
//     );
//   } catch (e) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(content: Text('Lỗi chia sẻ liên hệ: $e')),
//     );
//   }
// }
//
// class SelectGroupForContactPage extends StatelessWidget {
//   final User currentUser;
//   final String contactUserId;
//
//   const SelectGroupForContactPage({
//     super.key,
//     required this.currentUser,
//     required this.contactUserId,
//   });
//
//   Stream<QuerySnapshot<Map<String, dynamic>>> _groupsStream() {
//     return FirebaseFirestore.instance
//         .collection('conversations')
//         .where('isGroup', isEqualTo: true)
//         .where('members', arrayContains: currentUser.uid)
//         .snapshots();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Chọn group để chia sẻ'),
//       ),
//       body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
//         stream: _groupsStream(),
//         builder: (context, snapshot) {
//           if (snapshot.connectionState ==
//               ConnectionState.waiting) {
//             return const Center(child: CircularProgressIndicator());
//           }
//           if (snapshot.hasError) {
//             return Center(
//               child: Text(
//                 'Lỗi tải group: ${snapshot.error}',
//                 style: const TextStyle(color: Colors.red),
//               ),
//             );
//           }
//           if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
//             return const Center(
//               child: Text('Bạn chưa có group nào'),
//             );
//           }
//           final groups = snapshot.data!.docs;
//           return ListView.builder(
//             itemCount: groups.length,
//             itemBuilder: (context, index) {
//               final doc = groups[index];
//               final data = doc.data();
//               final name =
//               (data['name'] ?? 'Unnamed group') as String;
//               final avatarUrl = data['avatarUrl'] as String?;
//
//               return ListTile(
//                 leading: CircleAvatar(
//                   backgroundImage: (avatarUrl != null &&
//                       avatarUrl.isNotEmpty
//                       ? NetworkImage(avatarUrl)
//                       : const AssetImage('assets/images/Alex.png'))
//                   as ImageProvider,
//                 ),
//                 title: Text(name),
//                 subtitle: const Text(
//                     'Chạm để chia sẻ contact vào group này'),
//                 onTap: () async {
//                   await sendContactToConversation(
//                     context: context,
//                     currentUser: currentUser,
//                     conversationId: doc.id,
//                     contactUserId: contactUserId,
//                   );
//                   Navigator.pop(context);
//                 },
//               );
//             },
//           );
//         },
//       ),
//     );
//   }
// }
