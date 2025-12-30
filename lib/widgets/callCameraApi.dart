import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
Future<void> callCameraApi({
  required BuildContext context,
  required User currentUser,
  required String conversationId,
}) async {
  try {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Chụp ảnh'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Chọn từ thư viện'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        );
      },
    );

    if (source == null) return;

    final XFile? picked = await picker.pickImage(
      source: source,
      imageQuality: 80, // nén nhẹ cho đỡ nặng
    );
    if (picked == null) return;
    final file = File(picked.path);
    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}_${currentUser.uid}.jpg';
    final ref = FirebaseStorage.instance.ref().child('chat_images').child(conversationId).child(fileName);
    final uploadTask = await ref.putFile(file);
    final downloadUrl = await uploadTask.ref.getDownloadURL();
    final now = FieldValue.serverTimestamp();

    final messagesCol = FirebaseFirestore.instance.collection('conversations').doc(conversationId).collection('messages');
    await messagesCol.add({
      'senderId': currentUser.uid,
      'senderName': currentUser.displayName ?? 'Unknown',
      'text': '',
      'imageUrl': downloadUrl,
      'createdAt': now,
    });
    final convRef = FirebaseFirestore.instance.collection('conversations').doc(conversationId);
    await convRef.update({
      'lastMessage': '[Photo]',
      'updatedAt': now,
      'lastSenderId': currentUser.uid,
      'unreadCount': FieldValue.increment(1),
    });
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Lỗi upload ảnh: $e')),
    );
  }
}
