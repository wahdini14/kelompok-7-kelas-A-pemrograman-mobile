import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/application_model.dart';
import '../models/chat_model.dart';

/// Pesan error chat yang aman ditampilkan ke pengguna.
class ChatException implements Exception {
  final String message;
  const ChatException(this.message);

  @override
  String toString() => message;
}

/// Urusan data chat. Dipakai oleh sisi Pencari Kerja DAN Pemberi Kerja.
///
/// Struktur Firestore:
///   chats/{idLamaran}            -> ChatModel
///   chats/{idLamaran}/messages/* -> MessageModel
class ChatService {
  ChatService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection('chats');

  /// Memantau semua chat milik [uid] (halaman Pesan), terbaru di atas.
  Stream<List<ChatModel>> watchMyChats(String uid) {
    return _chats
        .where('participants', arrayContains: uid)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => ChatModel.fromMap(doc.id, doc.data()))
          .toList();
      // Diurutkan di aplikasi supaya tidak perlu membuat indeks Firestore
      list.sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));
      return list;
    });
  }

  /// Memantau satu chat. Null jika chat tidak ada.
  Stream<ChatModel?> watchChat(String chatId) {
    return _chats.doc(chatId).snapshots().map((snapshot) {
      final data = snapshot.data();
      return data == null ? null : ChatModel.fromMap(snapshot.id, data);
    });
  }

  /// Memantau pesan di sebuah chat, urut dari yang paling lama.
  Stream<List<MessageModel>> watchMessages(String chatId) {
    return _chats
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt')
        .limitToLast(300)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => MessageModel.fromMap(doc.id, doc.data()))
          .toList();
      // Pesan yang baru dikirim belum punya waktu server; urutkan ulang
      list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return list;
    });
  }

  /// Membuka chat untuk sebuah lamaran. Jika belum ada, chat dibuat dulu.
  /// Mengembalikan ID chat (sama dengan ID lamaran).
  ///
  /// [employerName] boleh diisi sisi Pemberi Kerja untuk lamaran lama
  /// yang belum menyimpan nama pemberi kerja.
  Future<String> openChat(
    ApplicationModel application, {
    String? employerName,
  }) async {
    final ref = _chats.doc(application.id);

    try {
      final snapshot = await ref.get().timeout(const Duration(seconds: 15));
      if (!snapshot.exists) {
        await ref.set({
          'jobId': application.jobId,
          'jobTitle': application.jobTitle,
          'wage': application.wage,
          'seekerId': application.applicantId,
          'seekerName': application.applicantName,
          'employerId': application.employerId,
          'employerName': employerName ?? application.employerName,
          'participants': [application.applicantId, application.employerId],
          'lastMessage': '',
          'lastMessageAt': FieldValue.serverTimestamp(),
          'lastSenderId': '',
          'unread': {
            application.applicantId: 0,
            application.employerId: 0,
          },
          'createdAt': FieldValue.serverTimestamp(),
        }).timeout(const Duration(seconds: 15));
      }
      return ref.id;
    } on TimeoutException {
      throw const ChatException(
          'Koneksi lambat atau terputus. Periksa internet lalu coba lagi.');
    } on FirebaseException catch (e) {
      throw ChatException('Gagal membuka percakapan (${e.code}).');
    }
  }

  /// Mengirim pesan [text] dari [senderId] ke [chat].
  /// Pesan disimpan dan data ringkas chat diperbarui bersamaan (batch).
  Future<void> sendMessage(ChatModel chat, String senderId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final chatRef = _chats.doc(chat.id);
    final messageRef = chatRef.collection('messages').doc();
    final receiverId = chat.otherId(senderId);

    final batch = _db.batch();
    batch.set(messageRef, {
      'senderId': senderId,
      'text': trimmed,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(chatRef, {
      'lastMessage': trimmed,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'lastSenderId': senderId,
      // Tambah 1 pesan belum dibaca untuk penerima
      'unread.$receiverId': FieldValue.increment(1),
    });

    try {
      await batch.commit().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const ChatException(
          'Pesan belum terkirim. Periksa internet lalu coba lagi.');
    } on FirebaseException catch (e) {
      throw ChatException('Pesan gagal dikirim (${e.code}).');
    }
  }

  /// Menandai semua pesan di [chatId] sudah dibaca oleh [uid].
  Future<void> markAsRead(String chatId, String uid) async {
    try {
      await _chats.doc(chatId).update({'unread.$uid': 0});
    } on FirebaseException catch (e) {
      // Tidak fatal: cukup dicatat di konsol
      debugPrint('Gagal menandai chat dibaca: ${e.code}');
    }
  }
}
