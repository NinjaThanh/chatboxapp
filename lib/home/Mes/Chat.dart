// // lib/Home/chat_detail_page.dart
// // ignore_for_file: unused_import
//
// import 'dart:io';
//
// import 'package:flutter/material.dart';
// import 'package:firebase_auth/firebase_auth.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:flutter_svg/flutter_svg.dart';
// import 'package:url_launcher/url_launcher.dart';
// import 'package:file_picker/file_picker.dart';
// import 'package:http/http.dart' as http;
// import 'package:firebase_storage/firebase_storage.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:chatboxapp/widgets/record_button.dart';
// import 'package:chatboxapp/widgets/callCameraApi.dart';
// import 'package:chatboxapp/Home/Mes/Call.dart';
// import 'package:chatboxapp/Home/Mes/Share.dart';
//
// class ChatDetailPage extends StatefulWidget {
//   final User currentUser;
//   final String conversationId;
//   final String conversationName;
//   final bool isGroup;
//   final String? peerId;
//
//   const ChatDetailPage({
//     super.key,
//     required this.currentUser,
//     required this.conversationId,
//     required this.conversationName,
//     required this.isGroup,
//     this.peerId,
//   });
//
//   @override
//   State<ChatDetailPage> createState() => _ChatDetailPageState();
// }
//
// class _ChatDetailPageState extends State<ChatDetailPage> {
//   final TextEditingController _messageController = TextEditingController();
//   final ScrollController _scrollController = ScrollController();
//   bool _sending = false;
//
//   CollectionReference<Map<String, dynamic>> get _messagesCol =>
//       FirebaseFirestore.instance
//           .collection('conversations')
//           .doc(widget.conversationId)
//           .collection('messages');
//
//   // ================== PICK & UPLOAD DOCUMENT ==================
//   Future<void> _pickAndUploadDocument(BuildContext context) async {
//     final result = await FilePicker.platform.pickFiles(
//       allowMultiple: false,
//       withReadStream: true,
//     );
//     if (result == null) return;
//
//     final file = result.files.single;
//
//     try {
//       final uri = Uri.parse('https://your-api.com/upload'); // API demo
//       final request = http.MultipartRequest('POST', uri)
//         ..files.add(
//           http.MultipartFile(
//             'file',
//             file.readStream!,
//             file.size,
//             filename: file.name,
//           ),
//         )
//         ..fields['conversationId'] = widget.conversationId
//         ..fields['senderId'] = widget.currentUser.uid;
//
//       final response = await request.send();
//
//       if (!mounted) return;
//       if (response.statusCode == 200) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text('Upload tài liệu thành công')),
//         );
//       } else {
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text('Upload thất bại: ${response.statusCode}'),
//           ),
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Lỗi upload: $e')),
//       );
//     }
//   }
//
//   // ================== PICK & SEND MEDIA (IMAGE / VIDEO) ==================
//   Future<void> _pickAndSendMedia() async {
//     try {
//       final result = await FilePicker.platform.pickFiles(
//         type: FileType.media,
//         allowMultiple: false,
//       );
//       if (result == null) return;
//
//       final picked = result.files.single;
//       final path = picked.path;
//       if (path == null) return;
//
//       final lowerPath = path.toLowerCase();
//       final isVideo = lowerPath.endsWith('.mp4') ||
//           lowerPath.endsWith('.mov') ||
//           lowerPath.endsWith('.avi') ||
//           lowerPath.endsWith('.mkv') ||
//           lowerPath.endsWith('.3gp') ||
//           lowerPath.endsWith('.wmv');
//
//       final folder = isVideo ? 'chat_videos' : 'chat_images';
//       final ext = lowerPath.contains('.') ? lowerPath.split('.').last : '';
//       final fileName =
//           '${widget.conversationId}_${DateTime.now().millisecondsSinceEpoch}.${ext.isNotEmpty ? ext : "dat"}';
//
//       final ref =
//       FirebaseStorage.instance.ref().child(folder).child(fileName);
//
//       final file = File(path);
//       final uploadTask = await ref.putFile(file);
//       final url = await uploadTask.ref.getDownloadURL();
//
//       await _sendMediaMessage(
//         url: url,
//         mediaType: isVideo ? 'video' : 'image',
//       );
//
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             isVideo ? 'Đã gửi video thành công' : 'Đã gửi ảnh thành công',
//           ),
//         ),
//       );
//     } catch (e) {
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Lỗi gửi media: $e')),
//       );
//     }
//   }
//
//   Future<void> _sendMediaMessage({
//     required String url,
//     required String mediaType, // 'image' | 'video'
//   }) async {
//     try {
//       final now = FieldValue.serverTimestamp();
//       final user = widget.currentUser;
//
//       await _messagesCol.add({
//         'senderId': user.uid,
//         'senderName': user.displayName ?? 'Unknown',
//         'text': '',
//         'type': mediaType,
//         'fileUrl': url,
//         'createdAt': now,
//       });
//
//       final convRef = FirebaseFirestore.instance
//           .collection('conversations')
//           .doc(widget.conversationId);
//
//       final lastMsg = mediaType == 'video' ? '[Video]' : '[Image]';
//
//       await convRef.update({
//         'lastMessage': lastMsg,
//         'updatedAt': now,
//         'lastSenderId': user.uid,
//         'unreadCount': FieldValue.increment(1),
//       });
//     } catch (e) {
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Lỗi lưu tin nhắn media: $e')),
//       );
//     }
//   }
//
//   // ================== LẤY VỊ TRÍ HIỆN TẠI (GEOLocator) ==================
//   Future<Position> _getCurrentLocation() async {
//     bool serviceEnabled;
//     LocationPermission permission;
//
//     // 1. Kiểm tra GPS đã bật chưa
//     serviceEnabled = await Geolocator.isLocationServiceEnabled();
//     if (!serviceEnabled) {
//       throw 'Vui lòng bật GPS / Location trên thiết bị';
//     }
//
//     // 2. Kiểm tra quyền truy cập
//     permission = await Geolocator.checkPermission();
//     if (permission == LocationPermission.denied) {
//       permission = await Geolocator.requestPermission();
//       if (permission == LocationPermission.denied) {
//         throw 'Bạn đã từ chối quyền truy cập vị trí';
//       }
//     }
//
//     if (permission == LocationPermission.deniedForever) {
//       throw 'Quyền vị trí đã bị từ chối vĩnh viễn. Vào Settings để bật lại.';
//     }
//
//     // 3. Lấy vị trí hiện tại
//     return await Geolocator.getCurrentPosition(
//       desiredAccuracy: LocationAccuracy.high,
//     );
//   }
//
//   // ================== SHARE LOCATION (GỬI TIN NHẮN KIỂU location) ==================
//   Future<void> _shareLocation() async {
//     try {
//       final position = await _getCurrentLocation();
//       final lat = position.latitude;
//       final lng = position.longitude;
//
//       final now = FieldValue.serverTimestamp();
//       final user = widget.currentUser;
//
//       await _messagesCol.add({
//         'senderId': user.uid,
//         'senderName': user.displayName ?? 'Unknown',
//         'type': 'location',
//         'text': '',
//         'lat': lat,
//         'lng': lng,
//         'createdAt': now,
//       });
//
//       final convRef = FirebaseFirestore.instance
//           .collection('conversations')
//           .doc(widget.conversationId);
//
//       await convRef.update({
//         'lastMessage': '[Location]',
//         'updatedAt': now,
//         'lastSenderId': user.uid,
//         'unreadCount': FieldValue.increment(1),
//       });
//
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Đã chia sẻ vị trí của bạn')),
//       );
//     } catch (e) {
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Lỗi chia sẻ vị trí: $e')),
//       );
//     }
//   }
//
//   // ================== SEND TEXT MESSAGE ==================
//   Future<void> _sendMessage() async {
//     final text = _messageController.text.trim();
//     if (text.isEmpty || _sending) return;
//
//     setState(() {
//       _sending = true;
//     });
//
//     try {
//       final now = FieldValue.serverTimestamp();
//       final user = widget.currentUser;
//
//       await _messagesCol.add({
//         'senderId': user.uid,
//         'senderName': user.displayName ?? 'Unknown',
//         'text': text,
//         'type': 'text',
//         'createdAt': now,
//       });
//
//       final convRef = FirebaseFirestore.instance
//           .collection('conversations')
//           .doc(widget.conversationId);
//
//       await convRef.update({
//         'lastMessage': text,
//         'updatedAt': now,
//         'lastSenderId': user.uid,
//         'unreadCount': FieldValue.increment(1),
//       });
//
//       _messageController.clear();
//
//       await Future.delayed(const Duration(milliseconds: 100));
//       if (_scrollController.hasClients) {
//         _scrollController.animateTo(
//           _scrollController.position.maxScrollExtent,
//           duration: const Duration(milliseconds: 250),
//           curve: Curves.easeOut,
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Lỗi gửi tin nhắn: $e')),
//       );
//     } finally {
//       if (mounted) {
//         setState(() {
//           _sending = false;
//         });
//       }
//     }
//   }
//
//   // ================== MARK READ ==================
//   Future<void> _markRead() async {
//     try {
//       await FirebaseFirestore.instance
//           .collection('conversations')
//           .doc(widget.conversationId)
//           .update({'unreadCount': 0});
//     } catch (_) {}
//   }
//
//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       _markRead();
//     });
//   }
//
//   @override
//   void dispose() {
//     _messageController.dispose();
//     _scrollController.dispose();
//     super.dispose();
//   }
//
//   // ================== APPBAR (1-1 / GROUP) ==================
//   PreferredSizeWidget _buildAppBar() {
//     // ---- 1-1 CHAT ----
//     if (!widget.isGroup && widget.peerId != null) {
//       return AppBar(
//         backgroundColor: Colors.white,
//         elevation: 0,
//         automaticallyImplyLeading: false,
//         titleSpacing: 0,
//         leading: IconButton(
//           icon: const Icon(
//             Icons.arrow_back_ios_new_rounded,
//             size: 20,
//             color: Colors.black,
//           ),
//           onPressed: () => Navigator.pop(context),
//         ),
//         title: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
//           stream: FirebaseFirestore.instance
//               .collection('users')
//               .doc(widget.peerId)
//               .snapshots(),
//           builder: (context, snapshot) {
//             final data = snapshot.data?.data();
//             final name = (data?['displayName'] ??
//                 data?['name'] ??
//                 widget.conversationName) as String;
//             final photoUrl = data?['photoURL'] as String?;
//             final isOnline = (data?['isOnline'] ?? false) as bool;
//
//             return Row(
//               children: [
//                 CircleAvatar(
//                   radius: 20,
//                   backgroundImage: (photoUrl != null && photoUrl.isNotEmpty
//                       ? NetworkImage(photoUrl)
//                       : const AssetImage(
//                       'assets/images/AlexLinderson.png'))
//                   as ImageProvider,
//                 ),
//                 const SizedBox(width: 10),
//                 Column(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       name,
//                       style: const TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.black,
//                       ),
//                     ),
//                     Row(
//                       children: [
//                         Container(
//                           width: 6,
//                           height: 6,
//                           decoration: BoxDecoration(
//                             shape: BoxShape.circle,
//                             color: isOnline
//                                 ? const Color(0xFF0A7C66)
//                                 : Colors.grey,
//                           ),
//                         ),
//                         const SizedBox(width: 4),
//                         Text(
//                           isOnline ? 'Active now' : 'Offline',
//                           style: const TextStyle(
//                             fontSize: 12,
//                             color: Color(0xFF9C9C9C),
//                           ),
//                         ),
//                       ],
//                     ),
//                   ],
//                 ),
//               ],
//             );
//           },
//         ),
//         actions: [
//           // CALL sử dụng dữ liệu từ Firestore
//           IconButton(
//             icon: SvgPicture.asset(
//               "assets/icons/Call.svg",
//               width: 24,
//               height: 24,
//               colorFilter:
//               const ColorFilter.mode(Colors.black, BlendMode.srcIn),
//             ),
//             onPressed: () async {
//               if (widget.peerId == null) return;
//               try {
//                 final snap = await FirebaseFirestore.instance
//                     .collection('users')
//                     .doc(widget.peerId)
//                     .get();
//                 final data = snap.data();
//
//                 final name = (data?['displayName'] ??
//                     data?['name'] ??
//                     widget.conversationName) as String;
//                 final photoUrl = data?['photoURL'] as String?;
//
//                 if (!mounted) return;
//                 Navigator.push(
//                   context,
//                   MaterialPageRoute(
//                     builder: (_) => IncomingCallPage(
//                       callerId: widget.peerId!,
//                       callerName: name,
//                       callerPhotoUrl: photoUrl,
//                     ),
//                   ),
//                 );
//               } catch (_) {
//                 if (!mounted) return;
//                 Navigator.push(
//                   context,
//                   MaterialPageRoute(
//                     builder: (_) => IncomingCallPage(
//                       callerId: widget.peerId!,
//                       callerName: widget.conversationName,
//                       callerPhotoUrl: null,
//                     ),
//                   ),
//                 );
//               }
//             },
//           ),
//           IconButton(
//             icon: const Icon(Icons.videocam_outlined, color: Colors.black),
//             onPressed: () {},
//           ),
//           IconButton(
//             icon: const Icon(Icons.more_vert, color: Colors.black),
//             onPressed: () {},
//           ),
//           const SizedBox(width: 4),
//         ],
//       );
//     }
//
//     // ---- GROUP CHAT ----
//     return AppBar(
//       backgroundColor: Colors.white,
//       elevation: 0,
//       automaticallyImplyLeading: false,
//       titleSpacing: 0,
//       leading: IconButton(
//         icon: const Icon(
//           Icons.arrow_back_ios_new_rounded,
//           size: 20,
//           color: Colors.black,
//         ),
//         onPressed: () => Navigator.pop(context),
//       ),
//       title: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
//         stream: FirebaseFirestore.instance
//             .collection('conversations')
//             .doc(widget.conversationId)
//             .snapshots(),
//         builder: (context, convSnap) {
//           final convData = convSnap.data?.data();
//           final name =
//           (convData?['name'] ?? widget.conversationName) as String;
//           final List<dynamic> memberListDyn =
//           (convData?['members'] ?? []) as List<dynamic>;
//           final List<String> memberIds =
//           memberListDyn.map((e) => e.toString()).toList();
//           final int memberCount = memberIds.length;
//
//           if (memberIds.isEmpty) {
//             return Row(
//               children: [
//                 const CircleAvatar(
//                   radius: 20,
//                   backgroundImage:
//                   AssetImage('assets/images/AlexLinderson.png'),
//                 ),
//                 const SizedBox(width: 10),
//                 Column(
//                   mainAxisAlignment: MainAxisAlignment.center,
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       name,
//                       style: const TextStyle(
//                         fontSize: 16,
//                         fontWeight: FontWeight.w600,
//                         color: Colors.black,
//                       ),
//                     ),
//                     Text(
//                       '$memberCount members',
//                       style: const TextStyle(
//                         fontSize: 12,
//                         color: Color(0xFF9C9C9C),
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             );
//           }
//
//           final List<String> whereInIds =
//           memberIds.length > 10 ? memberIds.sublist(0, 10) : memberIds;
//
//           return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
//             stream: FirebaseFirestore.instance
//                 .collection('users')
//                 .where(FieldPath.documentId, whereIn: whereInIds)
//                 .snapshots(),
//             builder: (context, usersSnap) {
//               int onlineCount = 0;
//               if (usersSnap.hasData) {
//                 for (final d in usersSnap.data!.docs) {
//                   final data = d.data();
//                   if (data['isOnline'] == true) onlineCount++;
//                 }
//               }
//
//               return Row(
//                 children: [
//                   const CircleAvatar(
//                     radius: 20,
//                     backgroundImage:
//                     AssetImage('assets/images/AlexLinderson.png'),
//                   ),
//                   const SizedBox(width: 10),
//                   Column(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         name,
//                         style: const TextStyle(
//                           fontSize: 16,
//                           fontWeight: FontWeight.w600,
//                           color: Colors.black,
//                         ),
//                       ),
//                       Text(
//                         '$memberCount members, $onlineCount online',
//                         style: const TextStyle(
//                           fontSize: 12,
//                           color: Color(0xFF9C9C9C),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               );
//             },
//           );
//         },
//       ),
//       actions: [
//         GestureDetector(
//           onTap: () async {
//             try {
//               final convSnap = await FirebaseFirestore.instance
//                   .collection('conversations')
//                   .doc(widget.conversationId)
//                   .get();
//               final convData = convSnap.data();
//               final name =
//               (convData?['name'] ?? widget.conversationName) as String;
//               final avatarUrl = convData?['avatarUrl'] as String?;
//
//               if (!mounted) return;
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(
//                   builder: (_) => IncomingCallPage(
//                     callerId: null,
//                     callerName: name,
//                     callerPhotoUrl: avatarUrl,
//                   ),
//                 ),
//               );
//             } catch (_) {}
//           },
//           child: SvgPicture.asset(
//             "assets/icons/Call.svg",
//             width: 24,
//             height: 24,
//             colorFilter:
//             const ColorFilter.mode(Colors.black, BlendMode.srcIn),
//           ),
//         ),
//         GestureDetector(
//           onTap: () {},
//           child: SvgPicture.asset(
//             "assets/icons/Cam.svg",
//             width: 24,
//             height: 24,
//             colorFilter:
//             const ColorFilter.mode(Colors.black, BlendMode.srcIn),
//           ),
//         ),
//         IconButton(
//           icon: const Icon(Icons.more_vert, color: Colors.black),
//           onPressed: () {},
//         ),
//         const SizedBox(width: 4),
//       ],
//     );
//   }
//
//   void _openShare(BuildContext context) {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Colors.white,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
//       ),
//       builder: (_) {
//         return SafeArea(
//           child: Padding(
//             padding: const EdgeInsets.symmetric(vertical: 12),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 const SizedBox(height: 10),
//                 const Text(
//                   'Share Content',
//                   style: TextStyle(
//                     fontSize: 18,
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//                 const SizedBox(height: 20),
//                 buildShareItem(
//                   iconWidget: SvgPicture.asset("assets/icons/camera.svg"),
//                   title: "Camera",
//                   subtitle: "Capture a photo",
//                   onTap: () {
//                     Navigator.pop(context);
//                     callCameraApi(
//                       context: context,
//                       currentUser: widget.currentUser,
//                       conversationId: widget.conversationId,
//                     );
//                   },
//                 ),
//                 buildShareItem(
//                   iconWidget: SvgPicture.asset(
//                     "assets/icons/doc.svg",
//                     width: 24,
//                     height: 24,
//                     colorFilter: const ColorFilter.mode(
//                       Color(0xFF8E8E93),
//                       BlendMode.srcIn,
//                     ),
//                   ),
//                   title: "Documents",
//                   subtitle: "Share your files",
//                   onTap: () async {
//                     Navigator.pop(context);
//                     await _pickAndUploadDocument(context);
//                   },
//                 ),
//                 buildShareItem(
//                   iconWidget: SvgPicture.asset("assets/icons/Chart.svg"),
//                   title: "Create a poll",
//                   subtitle: "Create a poll for any query",
//                   onTap: () {
//                     Navigator.pop(context);
//                   },
//                 ),
//                 buildShareItem(
//                   iconWidget: SvgPicture.asset("assets/icons/media.svg"),
//                   title: "Media",
//                   subtitle: "Share photos and videos",
//                   onTap: () async {
//                     Navigator.pop(context);
//                     await _pickAndSendMedia();
//                   },
//                 ),
//                 buildShareItem(
//                   iconWidget: SvgPicture.asset("assets/icons/user.svg"),
//                   title: "Contact",
//                   subtitle: "Share your contacts",
//                   onTap: () {
//                     Navigator.pop(context);
//                     Navigator.push(
//                       context,
//                       MaterialPageRoute(
//                         builder: (_) => ShareContactPage(
//                           currentUser: widget.currentUser,
//                           conversationId: widget.conversationId,
//                         ),
//                       ),
//                     );
//                   },
//                 ),
//                 buildShareItem(
//                   iconWidget: SvgPicture.asset("assets/icons/Group.svg"),
//                   title: "Location",
//                   subtitle: "Share your location",
//                   onTap: () async {
//                     Navigator.pop(context);
//                     await _shareLocation();
//                   },
//                 ),
//                 const SizedBox(height: 20),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }
//
//   Widget buildShareItem({
//     required Widget iconWidget,
//     required String title,
//     required String subtitle,
//     required VoidCallback onTap,
//   }) {
//     return ListTile(
//       leading: CircleAvatar(
//         radius: 24,
//         backgroundColor: const Color(0xFFF0F2F5),
//         child: iconWidget,
//       ),
//       title: Text(
//         title,
//         style: const TextStyle(
//           fontSize: 16,
//           fontWeight: FontWeight.w600,
//         ),
//       ),
//       subtitle: Text(
//         subtitle,
//         style: const TextStyle(
//           fontSize: 13,
//           color: Color(0xFF8E8E93),
//         ),
//       ),
//       onTap: onTap,
//     );
//   }
//
//   Widget _buildMessage({
//     required bool isMe,
//     required String text,
//     required String timeText,
//     String? senderName,
//     String? type,
//     String? fileUrl,
//     String? contactName,
//     String? contactPhoto,
//     double? lat,
//     double? lng,
//   }) {
//     final bubbleColor = isMe ? const Color(0xFF0A7C66) : Colors.white;
//     final textColor = isMe ? Colors.white : Colors.black87;
//     final radius = BorderRadius.only(
//       topLeft: const Radius.circular(18),
//       topRight: const Radius.circular(18),
//       bottomLeft: Radius.circular(isMe ? 18 : 4),
//       bottomRight: Radius.circular(isMe ? 4 : 18),
//     );
//
//     Widget content;
//
//     // MEDIA
//     if ((type == 'image' || type == 'video') && fileUrl != null) {
//       content = Column(
//         crossAxisAlignment:
//         isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
//         children: [
//           if (widget.isGroup && !isMe && (senderName?.isNotEmpty ?? false))
//             Padding(
//               padding: const EdgeInsets.only(bottom: 2.0),
//               child: Text(
//                 senderName ?? '',
//                 style: TextStyle(
//                   fontSize: 11,
//                   fontWeight: FontWeight.w600,
//                   color:
//                   isMe ? Colors.white70 : const Color(0xFF4E4E4E),
//                 ),
//               ),
//             ),
//           if (text.isNotEmpty)
//             Padding(
//               padding: const EdgeInsets.only(bottom: 6.0),
//               child: Text(
//                 text,
//                 style: TextStyle(
//                   color: textColor,
//                   fontSize: 14,
//                   height: 1.3,
//                 ),
//               ),
//             ),
//           if (type == 'image')
//             ClipRRect(
//               borderRadius: BorderRadius.circular(12),
//               child: Image.network(
//                 fileUrl,
//                 width: 220,
//                 fit: BoxFit.cover,
//               ),
//             )
//           else if (type == 'video')
//             GestureDetector(
//               onTap: () async {
//                 try {
//                   final uri = Uri.parse(fileUrl);
//                   await launchUrl(
//                     uri,
//                     mode: LaunchMode.externalApplication,
//                   );
//                 } catch (_) {}
//               },
//               child: Container(
//                 padding: const EdgeInsets.all(8),
//                 decoration: BoxDecoration(
//                   color: isMe
//                       ? Colors.white.withOpacity(0.1)
//                       : const Color(0xFFF2F2F7),
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: const [
//                     Icon(
//                       Icons.play_circle_fill_outlined,
//                       size: 28,
//                       color: Colors.black87,
//                     ),
//                     SizedBox(width: 8),
//                     Text(
//                       'Video đính kèm (nhấn để xem)',
//                       style: TextStyle(
//                         fontSize: 13,
//                         color: Colors.black87,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//         ],
//       );
//     } else if (type == 'contact') {
//       content = Column(
//         crossAxisAlignment:
//         isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
//         children: [
//           if (widget.isGroup && !isMe && (senderName?.isNotEmpty ?? false))
//             Padding(
//               padding: const EdgeInsets.only(bottom: 2.0),
//               child: Text(
//                 senderName ?? '',
//                 style: TextStyle(
//                   fontSize: 11,
//                   fontWeight: FontWeight.w600,
//                   color:
//                   isMe ? Colors.white70 : const Color(0xFF4E4E4E),
//                 ),
//               ),
//             ),
//           Container(
//             padding: const EdgeInsets.all(10),
//             decoration: BoxDecoration(
//               color: isMe
//                   ? Colors.white.withOpacity(0.1)
//                   : const Color(0xFFF2F2F7),
//               borderRadius: BorderRadius.circular(12),
//             ),
//             child: Row(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 CircleAvatar(
//                   radius: 18,
//                   backgroundImage: (contactPhoto != null &&
//                       contactPhoto.isNotEmpty)
//                       ? NetworkImage(contactPhoto)
//                       : const AssetImage(
//                     'assets/images/Alex.png',
//                   ) as ImageProvider,
//                 ),
//                 const SizedBox(width: 10),
//                 Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(
//                       contactName ?? 'Shared contact',
//                       style: TextStyle(
//                         fontSize: 14,
//                         fontWeight: FontWeight.w600,
//                         color: isMe ? Colors.white : Colors.black87,
//                       ),
//                     ),
//                     const SizedBox(height: 2),
//                     Text(
//                       'Contact shared',
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: isMe
//                             ? Colors.white70
//                             : const Color(0xFF4E4E4E),
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//         ],
//       );
//     } else if (type == 'location' && lat != null && lng != null) {
//       content = Column(
//         crossAxisAlignment:
//         isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
//         children: [
//           if (widget.isGroup && !isMe && (senderName?.isNotEmpty ?? false))
//             Padding(
//               padding: const EdgeInsets.only(bottom: 2.0),
//               child: Text(
//                 senderName ?? '',
//                 style: TextStyle(
//                   fontSize: 11,
//                   fontWeight: FontWeight.w600,
//                   color:
//                   isMe ? Colors.white70 : const Color(0xFF4E4E4E),
//                 ),
//               ),
//             ),
//           GestureDetector(
//             onTap: () async {
//               final uri = Uri.parse(
//                   'https://www.google.com/maps/search/?api=1&query=$lat,$lng');
//               try {
//                 final ok = await launchUrl(
//                   uri,
//                   mode: LaunchMode.externalApplication,
//                 );
//                 if (!ok && mounted) {
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(
//                       content: Text('Không mở được Google Maps'),
//                     ),
//                   );
//                 }
//               } catch (_) {}
//             },
//             child: Container(
//               padding: const EdgeInsets.all(10),
//               decoration: BoxDecoration(
//                 color: isMe
//                     ? Colors.white.withOpacity(0.1)
//                     : const Color(0xFFF2F2F7),
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   const Icon(
//                     Icons.location_on_outlined,
//                     size: 24,
//                     color: Color(0xFF0A7C66),
//                   ),
//                   const SizedBox(width: 8),
//                   Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         'Shared location',
//                         style: TextStyle(
//                           fontSize: 14,
//                           fontWeight: FontWeight.w600,
//                           color: isMe ? Colors.white : Colors.black87,
//                         ),
//                       ),
//                       const SizedBox(height: 2),
//                       Text(
//                         'Tap to open in Google Maps',
//                         style: TextStyle(
//                           fontSize: 12,
//                           color: isMe
//                               ? Colors.white70
//                               : const Color(0xFF4E4E4E),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       );
//     }
//     // TEXT
//     else {
//       content = Column(
//         crossAxisAlignment:
//         isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
//         children: [
//           if (widget.isGroup && !isMe && (senderName?.isNotEmpty ?? false))
//             Padding(
//               padding: const EdgeInsets.only(bottom: 2.0),
//               child: Text(
//                 senderName ?? '',
//                 style: TextStyle(
//                   fontSize: 11,
//                   fontWeight: FontWeight.w600,
//                   color:
//                   isMe ? Colors.white70 : const Color(0xFF4E4E4E),
//                 ),
//               ),
//             ),
//           Text(
//             text,
//             style: TextStyle(
//               color: textColor,
//               fontSize: 14,
//               height: 1.3,
//             ),
//           ),
//         ],
//       );
//     }
//
//     final bubble = Container(
//       padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
//       decoration: BoxDecoration(
//         color: bubbleColor,
//         borderRadius: radius,
//         boxShadow: isMe
//             ? []
//             : [
//           BoxShadow(
//             blurRadius: 4,
//             offset: const Offset(0, 1),
//             color: Colors.black.withOpacity(0.03),
//           ),
//         ],
//       ),
//       child: content,
//     );
//
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
//       child: Column(
//         crossAxisAlignment:
//         isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
//         children: [
//           Align(
//             alignment:
//             isMe ? Alignment.centerRight : Alignment.centerLeft,
//             child: bubble,
//           ),
//           const SizedBox(height: 3),
//           Text(
//             timeText,
//             style: const TextStyle(
//               fontSize: 11,
//               color: Color(0xFFB0B0B0),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final user = widget.currentUser;
//
//     return Scaffold(
//       backgroundColor: const Color(0xFFF5F5F7),
//       appBar: _buildAppBar(),
//       body: Column(
//         children: [
//           Expanded(
//             child: Container(
//               color: Colors.white,
//               child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
//                 stream: _messagesCol
//                     .orderBy('createdAt', descending: false)
//                     .snapshots(),
//                 builder: (context, snapshot) {
//                   if (snapshot.connectionState ==
//                       ConnectionState.waiting) {
//                     return const Center(
//                         child: CircularProgressIndicator());
//                   }
//                   if (snapshot.hasError) {
//                     return Center(
//                       child: Text(
//                         'Lỗi tải tin nhắn: ${snapshot.error}',
//                         style: const TextStyle(color: Colors.red),
//                       ),
//                     );
//                   }
//                   if (!snapshot.hasData ||
//                       snapshot.data!.docs.isEmpty) {
//                     return const Center(
//                       child: Text(
//                         'Hãy bắt đầu cuộc trò chuyện ',
//                         style: TextStyle(color: Colors.grey),
//                       ),
//                     );
//                   }
//
//                   final messages = snapshot.data!.docs;
//
//                   WidgetsBinding.instance.addPostFrameCallback((_) {
//                     if (_scrollController.hasClients) {
//                       _scrollController.jumpTo(
//                         _scrollController.position.maxScrollExtent,
//                       );
//                     }
//                   });
//
//                   return ListView.builder(
//                     controller: _scrollController,
//                     padding: const EdgeInsets.symmetric(
//                         vertical: 12, horizontal: 8),
//                     itemCount: messages.length,
//                     itemBuilder: (context, index) {
//                       final msgDoc = messages[index];
//                       final data = msgDoc.data();
//                       final isMe = data['senderId'] == user.uid;
//                       final text = (data['text'] ?? '') as String;
//                       final senderName =
//                       (data['senderName'] ?? 'Unknown') as String;
//                       final type =
//                       (data['type'] ?? 'text') as String;
//                       final fileUrl = data['fileUrl'] as String?;
//                       final contactName = data['contactName'] as String?;
//                       final contactPhoto =
//                       data['contactPhoto'] as String?;
//                       final double? lat =
//                       (data['lat'] as num?)?.toDouble();
//                       final double? lng =
//                       (data['lng'] as num?)?.toDouble();
//                       final ts = data['createdAt'] as Timestamp?;
//                       String timeText = '';
//                       if (ts != null) {
//                         final dt = ts.toDate();
//                         final hour =
//                         dt.hour.toString().padLeft(2, '0');
//                         final minute =
//                         dt.minute.toString().padLeft(2, '0');
//                         timeText = '$hour:$minute';
//                       }
//
//                       return _buildMessage(
//                         isMe: isMe,
//                         text: text,
//                         timeText: timeText,
//                         senderName: senderName,
//                         type: type,
//                         fileUrl: fileUrl,
//                         contactName: contactName,
//                         contactPhoto: contactPhoto,
//                         lat: lat,
//                         lng: lng,
//                       );
//                     },
//                   );
//                 },
//               ),
//             ),
//           ),
//           SafeArea(
//             top: false,
//             child: Container(
//               padding: const EdgeInsets.symmetric(
//                 horizontal: 12,
//                 vertical: 8,
//               ),
//               decoration: const BoxDecoration(
//                 color: Colors.white,
//                 border: Border(
//                   top:
//                   BorderSide(color: Color(0xFFE5E5EA), width: 0.5),
//                 ),
//               ),
//               child: Row(
//                 children: [
//                   IconButton(
//                     onPressed: () {
//                       _openShare(context);
//                     },
//                     icon: SvgPicture.asset(
//                       'assets/icons/Path.svg',
//                       width: 24,
//                       height: 24,
//                       colorFilter: const ColorFilter.mode(
//                         Color(0xFF8E8E93),
//                         BlendMode.srcIn,
//                       ),
//                     ),
//                   ),
//                   IconButton(
//                     onPressed: () async {
//                       await callCameraApi(
//                         context: context,
//                         currentUser: user,
//                         conversationId: widget.conversationId,
//                       );
//                     },
//                     icon: SvgPicture.asset(
//                       'assets/icons/camera.svg',
//                       width: 24,
//                       height: 24,
//                       colorFilter: const ColorFilter.mode(
//                         Color(0xFF8E8E93),
//                         BlendMode.srcIn,
//                       ),
//                     ),
//                   ),
//                   Expanded(
//                     child: Container(
//                       padding: const EdgeInsets.symmetric(
//                           horizontal: 14, vertical: 6),
//                       decoration: BoxDecoration(
//                         color: const Color(0xFFF2F2F7),
//                         borderRadius: BorderRadius.circular(22),
//                       ),
//                       child: TextField(
//                         controller: _messageController,
//                         minLines: 1,
//                         maxLines: 4,
//                         style:
//                         const TextStyle(color: Colors.black),
//                         decoration: const InputDecoration(
//                           border: InputBorder.none,
//                           hintText: 'Write your message',
//                           hintStyle: TextStyle(
//                             color: Color(0xFF8E8E93),
//                           ),
//                         ),
//                         onSubmitted: (_) => _sendMessage(),
//                       ),
//                     ),
//                   ),
//                   const SizedBox(width: 8),
//                   RecordButton(
//                     currentUser: user,
//                     conversationId: widget.conversationId,
//                   ),
//                   const SizedBox(width: 2),
//                   GestureDetector(
//                     onTap: _sending ? null : _sendMessage,
//                     child: CircleAvatar(
//                       radius: 20,
//                       backgroundColor: const Color(0xFF0A7C66),
//                       child: _sending
//                           ? const SizedBox(
//                         width: 18,
//                         height: 18,
//                         child: CircularProgressIndicator(
//                           strokeWidth: 2,
//                           color: Colors.white,
//                         ),
//                       )
//                           : const Icon(
//                         Icons.send_rounded,
//                         color: Colors.white,
//                         size: 18,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
