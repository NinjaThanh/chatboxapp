//
// // ignore_for_file: unused_import
//
// import 'dart:ui' show ImageFilter;
//
// import 'package:flutter/material.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
//
// class IncomingCallPage extends StatelessWidget {
//   final String callerName;
//   final String? callerPhotoUrl;
//   final String? callerId; // uid trong collection users (nếu là 1-1)
//
//   const IncomingCallPage({
//     super.key,
//     required this.callerName,
//     this.callerPhotoUrl,
//     this.callerId,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     // Nếu có callerId -> lấy realtime từ Firestore để cập nhật tên + avatar
//     if (callerId != null) {
//       return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
//         stream: FirebaseFirestore.instance
//             .collection('users')
//             .doc(callerId)
//             .snapshots(),
//         builder: (context, snapshot) {
//           String displayName = callerName;
//           String? photoUrl = callerPhotoUrl;
//
//           if (snapshot.hasData && snapshot.data!.data() != null) {
//             final data = snapshot.data!.data()!;
//             displayName = (data['displayName'] ??
//                 data['name'] ??
//                 callerName) as String;
//             final dbPhoto = data['photoURL'] as String?;
//             if (dbPhoto != null && dbPhoto.isNotEmpty) {
//               photoUrl = dbPhoto;
//             }
//           }
//
//           final ImageProvider avatar = (photoUrl != null &&
//               photoUrl.isNotEmpty)
//               ? NetworkImage(photoUrl)
//               : const AssetImage('assets/images/AlexLinderson.png')
//           as ImageProvider;
//
//           return _IncomingCallScaffold(
//             callerName: displayName,
//             avatar: avatar,
//           );
//         },
//       );
//     }
//
//     // Không có callerId => dùng tạm dữ liệu truyền vào
//     final ImageProvider avatar = (callerPhotoUrl != null &&
//         callerPhotoUrl!.isNotEmpty)
//         ? NetworkImage(callerPhotoUrl!)
//         : const AssetImage('assets/images/AlexLinderson.png')
//     as ImageProvider;
//
//     return _IncomingCallScaffold(
//       callerName: callerName,
//       avatar: avatar,
//     );
//   }
// }
//
// /// Layout chính của màn hình gọi
// class _IncomingCallScaffold extends StatelessWidget {
//   final String callerName;
//   final ImageProvider avatar;
//
//   const _IncomingCallScaffold({
//     required this.callerName,
//     required this.avatar,
//   });
//
//   void _acceptCall(BuildContext context) {
//     // Demo: nhận cuộc gọi -> đóng màn + thông báo
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('Đã nhận cuộc gọi (demo)')),
//     );
//     Navigator.pop(context);
//   }
//
//   void _remindLater(BuildContext context) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(
//         content: Text('Nhắc sau (demo – tự thêm logic reminder)'),
//       ),
//     );
//   }
//
//   void _goToMessage(BuildContext context) {
//     // Demo: quay lại màn trước (ví dụ ChatDetailPage)
//     Navigator.pop(context);
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.black,
//       body: Stack(
//         fit: StackFit.expand,
//         children: [
//           // Background mờ từ avatar
//           Image(
//             image: avatar,
//             fit: BoxFit.cover,
//           ),
//           BackdropFilter(
//             filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
//             child: Container(
//               color: Colors.black.withOpacity(0.45),
//             ),
//           ),
//           SafeArea(
//             child: Column(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 const SizedBox(height: 40),
//                 // Avatar + tên + trạng thái
//                 Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     CircleAvatar(
//                       radius: 60,
//                       backgroundImage: avatar,
//                     ),
//                     const SizedBox(height: 24),
//                     Text(
//                       callerName,
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 24,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                     const SizedBox(height: 8),
//                     const Text(
//                       'Incoming call',
//                       style: TextStyle(
//                         color: Colors.white70,
//                         fontSize: 16,
//                       ),
//                     ),
//                   ],
//                 ),
//                 // Các action phía dưới
//                 Padding(
//                   padding: const EdgeInsets.only(bottom: 40),
//                   child: Column(
//                     children: [
//                       Row(
//                         mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                         children: [
//                           _IncomingCallAction(
//                             icon: Icons.access_time,
//                             label: 'Remind me',
//                             onTap: () => _remindLater(context),
//                           ),
//                           _IncomingCallAction(
//                             icon: Icons.message,
//                             label: 'Message',
//                             onTap: () => _goToMessage(context),
//                           ),
//                         ],
//                       ),
//                       const SizedBox(height: 40),
//                       // "slide to answer" – hiện tại cho phép TAP để nhận
//                       GestureDetector(
//                         onTap: () => _acceptCall(context),
//                         child: Container(
//                           margin:
//                           const EdgeInsets.symmetric(horizontal: 24),
//                           padding: const EdgeInsets.all(4),
//                           decoration: BoxDecoration(
//                             color: Colors.white.withOpacity(0.18),
//                             borderRadius: BorderRadius.circular(40),
//                           ),
//                           child: Row(
//                             children: [
//                               Container(
//                                 width: 60,
//                                 height: 60,
//                                 decoration: const BoxDecoration(
//                                   shape: BoxShape.circle,
//                                   color: Color(0xFF30D158),
//                                 ),
//                                 child: const Icon(
//                                   Icons.call,
//                                   color: Colors.white,
//                                   size: 28,
//                                 ),
//                               ),
//                               const SizedBox(width: 16),
//                               const Text(
//                                 'slide to answer',
//                                 style: TextStyle(
//                                   color: Colors.white,
//                                   fontSize: 16,
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _IncomingCallAction extends StatelessWidget {
//   final IconData icon;
//   final String label;
//   final VoidCallback? onTap;
//
//   const _IncomingCallAction({
//     required this.icon,
//     required this.label,
//     this.onTap,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return InkWell(
//       onTap: onTap,
//       borderRadius: BorderRadius.circular(40),
//       child: Column(
//         children: [
//           CircleAvatar(
//             radius: 26,
//             backgroundColor: Colors.white.withOpacity(0.15),
//             child: Icon(icon, color: Colors.white),
//           ),
//           const SizedBox(height: 8),
//           Text(
//             label,
//             style: const TextStyle(
//               color: Colors.white,
//               fontSize: 14,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
