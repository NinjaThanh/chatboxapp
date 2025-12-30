// import 'package:flutter/material.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
//
// class CreateGroupPage extends StatefulWidget {
//   final User currentUser;
//   const CreateGroupPage({super.key, required this.currentUser});
//
//   @override
//   State<CreateGroupPage> createState() => _CreateGroupPageState();
// }
//
// class _CreateGroupPageState extends State<CreateGroupPage> {
//   final TextEditingController _nameController = TextEditingController();
//   bool _creating = false;
//   final Set<String> _selectedUserIds = {};
//
//   Future<void> _createGroup() async {
//     final name = _nameController.text.trim();
//     if (name.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Nhập tên nhóm')),
//       );
//       return;
//     }
//
//     if (_selectedUserIds.isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Chọn ít nhất 1 thành viên')),
//       );
//       return;
//     }
//     setState(() {
//       _creating = true;
//     });
//     try {
//       final members = <String>{
//         widget.currentUser.uid,
//         ..._selectedUserIds,
//       }.toList();
//
//       await FirebaseFirestore.instance.collection('conversations').add({
//         'name': name,
//         'isGroup': true,
//         'avatarUrl': '',
//         'members': members,
//         'lastMessage': '',
//         'unreadCount': 0,
//         'updatedAt': FieldValue.serverTimestamp(),
//         'createdBy': widget.currentUser.uid,
//       });
//       if (mounted) {
//         Navigator.pop(context);
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text('Tạo nhóm thành công')),
//         );
//       }
//     } catch (e) {
//       if (mounted) {
//         setState(() {
//           _creating = false;
//         });
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text('Lỗi tạo nhóm: $e')),
//         );
//       }
//     }
//   }
//
//   @override
//   void dispose() {
//     _nameController.dispose();
//     super.dispose();
//   }
//
//   // Stream lấy danh sách user thật từ Firestore
//   Stream<QuerySnapshot<Map<String, dynamic>>> _usersStream() {
//     return FirebaseFirestore.instance.collection('users').snapshots();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final currentUid = widget.currentUser.uid;
//
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Tạo nhóm mới'),
//       ),
//       body: Column(
//         children: [
//           Padding(
//             padding:
//             const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//             child: TextField(
//               controller: _nameController,
//               decoration: const InputDecoration(
//                 labelText: 'Tên nhóm',
//                 border: OutlineInputBorder(),
//               ),
//             ),
//           ),
//           const Padding(
//             padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
//             child: Align(
//               alignment: Alignment.centerLeft,
//               child: Text(
//                 'Chọn thành viên:',
//                 style: TextStyle(fontWeight: FontWeight.w600),
//               ),
//             ),
//           ),
//           Expanded(
//             child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
//               stream: _usersStream(),
//               builder: (context, snapshot) {
//                 if (snapshot.connectionState == ConnectionState.waiting) {
//                   return const Center(
//                     child: CircularProgressIndicator(),
//                   );
//                 }
//
//                 if (snapshot.hasError) {
//                   return Center(
//                     child: Text(
//                       'Lỗi tải users: ${snapshot.error}',
//                       style: const TextStyle(color: Colors.red),
//                     ),
//                   );
//                 }
//
//                 if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
//                   return const Center(
//                     child: Text('Chưa có user nào'),
//                   );
//                 }
//
//                 final docs = snapshot.data!.docs;
//
//                 return ListView.builder(
//                   itemCount: docs.length,
//                   itemBuilder: (context, index) {
//                     final doc = docs[index];
//                     final data = doc.data();
//                     final uid = doc.id; // giả sử docId = uid
//
//                     // bỏ qua chính currentUser (vì mặc định đã là member)
//                     final isCurrent = uid == currentUid;
//
//                     final name =
//                     (data['displayName'] ?? data['name'] ?? 'Unknown')
//                     as String;
//                     final photoUrl = data['photoURL'] as String?;
//                     final bool isOnline =
//                     (data['isOnline'] ?? false) as bool;
//
//                     final selected = _selectedUserIds.contains(uid);
//
//                     return CheckboxListTile(
//                       secondary: Stack(
//                         children: [
//                           CircleAvatar(
//                             backgroundImage: photoUrl != null &&
//                                 photoUrl.isNotEmpty
//                                 ? NetworkImage(photoUrl)
//                                 : const AssetImage(
//                                 'assets/images/AlexLinderson.png')
//                             as ImageProvider,
//                           ),
//                           Positioned(
//                             bottom: 0,
//                             right: 0,
//                             child: Container(
//                               width: 11,
//                               height: 11,
//                               decoration: BoxDecoration(
//                                 shape: BoxShape.circle,
//                                 color: isOnline
//                                     ? Colors.green
//                                     : Colors.grey,
//                                 border: Border.all(
//                                   color: Colors.white,
//                                   width: 1.5,
//                                 ),
//                               ),
//                             ),
//                           ),
//                         ],
//                       ),
//                       title: Text(
//                         isCurrent ? '$name (Bạn)' : name,
//                       ),
//                       value: isCurrent ? true : selected,
//                       onChanged: isCurrent
//                           ? null
//                           : (val) {
//                         setState(() {
//                           if (val == true) {
//                             _selectedUserIds.add(uid);
//                           } else {
//                             _selectedUserIds.remove(uid);
//                           }
//                         });
//                       },
//                     );
//                   },
//                 );
//               },
//             ),
//           ),
//           SafeArea(
//             top: false,
//             child: Padding(
//               padding: const EdgeInsets.all(16.0),
//               child: SizedBox(
//                 width: double.infinity,
//                 child: ElevatedButton.icon(
//                   onPressed: _creating ? null : _createGroup,
//                   icon: _creating
//                       ? const SizedBox(
//                     width: 16,
//                     height: 16,
//                     child: CircularProgressIndicator(
//                       strokeWidth: 2,
//                       color: Colors.white,
//                     ),
//                   )
//                       : const Icon(Icons.check),
//                   label: Text(
//                     _creating ? 'Đang tạo nhóm...' : 'Tạo nhóm',
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
