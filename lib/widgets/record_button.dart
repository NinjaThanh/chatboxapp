import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RecordButton extends StatefulWidget {
  final User currentUser;
  final String conversationId;
  const RecordButton({
    super.key,
    required this.currentUser,
    required this.conversationId,
  });
  @override
  State<RecordButton> createState() => _RecordButtonState();
}
class _RecordButtonState extends State<RecordButton> {
  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  bool isRecorderReady = false;
  bool isRecording = false;
  @override
  void initState() {
    super.initState();
    _initRecorder();
  }
  Future<void> _initRecorder() async {
    final micStatus = await Permission.microphone.request();
    if (!micStatus.isGranted) {
      debugPrint('Không có quyền micro (Permission.microphone bị từ chối)');
      return;
    }
    try {
      await _recorder.openRecorder();
      setState(() {
        isRecorderReady = true;
      });
      debugPrint('Recorder đã sẵn sàng');
    } catch (e) {
      debugPrint('Lỗi openRecorder: $e');
    }
  }
  Future<void> _startRecording() async {
    if (!isRecorderReady) {
      debugPrint('Recorder chưa sẵn sàng');
      return;
    }
    final fileName = "voice_${DateTime.now().millisecondsSinceEpoch}.m4a";
    try {
      await _recorder.startRecorder(
        toFile: fileName,
        codec: Codec.aacMP4,
      );
      setState(() {
        isRecording = true;
      });
      debugPrint("🎤 Bắt đầu ghi âm: $fileName");
    } catch (e) {
      debugPrint("Lỗi startRecorder: $e");
    }
  }
  Future<void> _stopRecording() async {
    if (!isRecorderReady) return;
    try {
      final path = await _recorder.stopRecorder();
      setState(() {
        isRecording = false;
      });
      if (path == null) {
        debugPrint("stopRecorder trả về path = null");
        return;
      }
      debugPrint("Dừng ghi. File audio lưu tại: $path");
      // ===== UPLOAD LÊN FIREBASE STORAGE =====
      final file = File(path);
      final fileName = path.split('/').last;
      final ref = FirebaseStorage.instance
          .ref()
          .child('voice_messages')
          .child(widget.conversationId)
          .child(fileName);
      final uploadTask = await ref.putFile(file);
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      debugPrint("Upload xong. URL: $downloadUrl");
      // ===== TẠO MESSAGE VOICE TRONG FIRESTORE =====
      final now = FieldValue.serverTimestamp();

      final messagesCol = FirebaseFirestore.instance
          .collection('conversations')
          .doc(widget.conversationId)
          .collection('messages');

      await messagesCol.add({
        'senderId': widget.currentUser.uid,
        'senderName': widget.currentUser.displayName ?? 'Unknown',
        'text': '',
        'audioUrl': downloadUrl,
        'createdAt': now,
      });
      final convRef = FirebaseFirestore.instance
          .collection('conversations')
          .doc(widget.conversationId);
      await convRef.update({
        'lastMessage': '[Voice message]',
        'updatedAt': now,
        'lastSenderId': widget.currentUser.uid,
        'unreadCount': FieldValue.increment(1),
      });
    } catch (e) {
      debugPrint("Lỗi stopRecording / upload / send: $e");
    }
  }
  @override
  void dispose() {
    if (isRecording) {
      _recorder.stopRecorder();
    }
    _recorder.closeRecorder();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () async {
        if (!isRecorderReady) {
          debugPrint(
              '⏳ Recorder chưa sẵn sàng (chưa openRecorder xong hoặc bị từ chối quyền)');
          return;
        }
        if (!isRecording) {
          await _startRecording();
        } else {
          await _stopRecording();
        }
      },
      icon: SvgPicture.asset(
        'assets/icons/microphone.svg',
        width: 24,
        height: 24,
        colorFilter: ColorFilter.mode(
          isRecording ? Colors.red : const Color(0xFF8E8E93),
          BlendMode.srcIn,
        ),
      ),
    );
  }
}
