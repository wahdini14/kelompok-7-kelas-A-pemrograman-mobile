import 'package:cloud_firestore/cloud_firestore.dart';

/// Satu percakapan antara Pencari Kerja dan Pemberi Kerja
/// (koleksi "chats" di Firestore).
///
/// Satu chat = satu lamaran. ID chat sama dengan ID lamaran
/// ("jobId_uidPelamar"), sehingga tidak ada chat dobel.
class ChatModel {
  final String id;
  final String jobId;
  final String jobTitle;
  final int wage;
  final String seekerId;
  final String seekerName;
  final String employerId;
  final String employerName;
  final String lastMessage;
  final DateTime lastMessageAt;
  final String lastSenderId;

  /// Jumlah pesan belum dibaca per pengguna, contoh: {uidA: 0, uidB: 2}.
  final Map<String, int> unread;

  const ChatModel({
    required this.id,
    required this.jobId,
    required this.jobTitle,
    required this.wage,
    required this.seekerId,
    required this.seekerName,
    required this.employerId,
    required this.employerName,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.lastSenderId,
    required this.unread,
  });

  factory ChatModel.fromMap(String id, Map<String, dynamic> map) {
    final last = map['lastMessageAt'];
    final rawUnread = map['unread'];

    return ChatModel(
      id: id,
      jobId: (map['jobId'] ?? '') as String,
      jobTitle: (map['jobTitle'] ?? '') as String,
      wage: (map['wage'] as num?)?.toInt() ?? 0,
      seekerId: (map['seekerId'] ?? '') as String,
      seekerName: (map['seekerName'] ?? '') as String,
      employerId: (map['employerId'] ?? '') as String,
      employerName: (map['employerName'] ?? '') as String,
      lastMessage: (map['lastMessage'] ?? '') as String,
      // Waktu dari server bisa masih kosong sesaat setelah mengirim
      lastMessageAt: last is Timestamp ? last.toDate() : DateTime.now(),
      lastSenderId: (map['lastSenderId'] ?? '') as String,
      unread: rawUnread is Map
          ? rawUnread.map((key, value) =>
              MapEntry(key.toString(), (value as num?)?.toInt() ?? 0))
          : const {},
    );
  }

  /// ID lawan bicara dari sudut pandang [myUid].
  String otherId(String myUid) => myUid == seekerId ? employerId : seekerId;

  /// Nama lawan bicara dari sudut pandang [myUid].
  String otherName(String myUid) {
    final name = myUid == seekerId ? employerName : seekerName;
    if (name.isNotEmpty) return name;
    return myUid == seekerId ? 'Pemberi Kerja' : 'Pencari Kerja';
  }

  /// Peran lawan bicara, untuk keterangan di bawah nama.
  String otherRoleLabel(String myUid) =>
      myUid == seekerId ? 'Pemberi Kerja' : 'Pencari Kerja';

  int unreadFor(String uid) => unread[uid] ?? 0;
}

/// Satu pesan di dalam chat (subkoleksi "chats/{chatId}/messages").
class MessageModel {
  final String id;
  final String senderId;
  final String text;
  final DateTime createdAt;

  const MessageModel({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
  });

  factory MessageModel.fromMap(String id, Map<String, dynamic> map) {
    final created = map['createdAt'];
    return MessageModel(
      id: id,
      senderId: (map['senderId'] ?? '') as String,
      text: (map['text'] ?? '') as String,
      createdAt: created is Timestamp ? created.toDate() : DateTime.now(),
    );
  }
}
