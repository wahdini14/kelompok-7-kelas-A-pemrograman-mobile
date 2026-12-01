import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/chat_format.dart';
import '../../models/chat_model.dart';
import '../employer/applicant_tile.dart';

/// Warna avatar inisial, dipilih tetap berdasarkan nama.
/// (latar, teks)
const List<(Color, Color)> _avatarColors = [
  (Color(0xFFFDE9A5), Color(0xFF7A5B00)), // kuning
  (Color(0xFFE8EAFB), Color(0xFF5060E0)), // ungu
  (Color(0xFFDDF3EC), Color(0xFF0E7A60)), // hijau
  (Color(0xFFFDE2E4), Color(0xFFB3261E)), // merah
  (Color(0xFFEDEFF5), Color(0xFF4A4F63)), // abu
];

/// Nama yang sama selalu mendapat warna yang sama.
(Color, Color) avatarColorsFor(String name) {
  final sum = name.codeUnits.fold<int>(0, (total, unit) => total + unit);
  return _avatarColors[sum % _avatarColors.length];
}

/// Avatar bulat berisi inisial nama.
class InitialsAvatar extends StatelessWidget {
  final String name;
  final double size;

  const InitialsAvatar({super.key, required this.name, this.size = 46});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = avatarColorsFor(name);
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: bg,
      child: Text(
        ApplicantTile.initialsOf(name),
        style: TextStyle(
          fontSize: size * 0.32,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}

/// Daftar percakapan di dalam kartu putih (desain A6).
///
/// Bisa dipakai di halaman Pesan Pencari Kerja maupun Pemberi Kerja:
/// cukup berikan daftar chat, uid pengguna, warna peran, dan aksi tap.
class ChatListView extends StatelessWidget {
  final List<ChatModel> chats;
  final String myUid;
  final Color accent;
  final ValueChanged<ChatModel> onTap;

  const ChatListView({
    super.key,
    required this.chats,
    required this.myUid,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE9EAF4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < chats.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: Color(0xFFEFF0F6)),
            _ChatTile(
              chat: chats[i],
              myUid: myUid,
              accent: accent,
              onTap: () => onTap(chats[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChatTile extends StatelessWidget {
  final ChatModel chat;
  final String myUid;
  final Color accent;
  final VoidCallback onTap;

  const _ChatTile({
    required this.chat,
    required this.myUid,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final unread = chat.unreadFor(myUid);
    final hasUnread = unread > 0;
    final name = chat.otherName(myUid);
    final preview = chat.lastMessage.isEmpty
        ? 'Belum ada pesan. Mulai percakapan!'
        : (chat.lastSenderId == myUid ? 'Kamu: ' : '') + chat.lastMessage;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          children: [
            InitialsAvatar(name: name),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      Text(
                        formatChatListTime(chat.lastMessageAt),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: hasUnread ? accent : AppColors.textGrey,
                          fontWeight:
                              hasUnread ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    chat.jobTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textGrey),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textDark,
                            fontWeight:
                                hasUnread ? FontWeight.w700 : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (hasUnread) ...[
                        const SizedBox(width: 8),
                        Container(
                          constraints: const BoxConstraints(minWidth: 20),
                          height: 20,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$unread',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
