import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/chat_format.dart';
import '../../core/display_format.dart';
import '../../models/application_model.dart';
import '../../models/chat_model.dart';
import '../../models/user_role.dart';
import '../../services/application_service.dart';
import '../../services/chat_service.dart';
import '../../services/session_notifier.dart';
import '../../widgets/chat/chat_list_view.dart';
import '../../widgets/employer/applicant_tile.dart';
import '../../widgets/seeker/application_card.dart';
import '../../widgets/state_boxes.dart';

/// Ruang Chat (A7). Dipakai oleh Pencari Kerja DAN Pemberi Kerja:
/// warna dan arah navigasi menyesuaikan peran pengguna yang login.
///
/// Rute: /home/job_seeker/chat/:chatId atau /home/employer/chat/:chatId
class ChatRoomScreen extends StatefulWidget {
  final String chatId;

  const ChatRoomScreen({super.key, required this.chatId});

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  late final ChatService _chatService = context.read<ChatService>();
  late final Stream<ChatModel?> _chatStream =
      _chatService.watchChat(widget.chatId);
  late final Stream<List<MessageModel>> _messagesStream =
      _chatService.watchMessages(widget.chatId);
  Stream<ApplicationModel?>? _applicationStream;

  final TextEditingController _input = TextEditingController();
  bool _sending = false;
  bool _markingRead = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  /// Tandai sudah dibaca jika masih ada pesan belum dibaca untuk saya.
  void _markReadIfNeeded(ChatModel chat, String myUid) {
    if (_markingRead || chat.unreadFor(myUid) == 0) return;
    _markingRead = true;
    _chatService
        .markAsRead(chat.id, myUid)
        .whenComplete(() => _markingRead = false);
  }

  Future<void> _send(ChatModel chat, String myUid) async {
    final text = _input.text;
    if (text.trim().isEmpty || _sending) return;

    setState(() => _sending = true);
    _input.clear();
    try {
      await _chatService.sendMessage(chat, myUid, text);
    } on ChatException catch (e) {
      if (!mounted) return;
      _input.text = text; // kembalikan teks supaya bisa dikirim ulang
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _goBack(UserRole role) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home/${role.value}');
    }
  }

  /// Kartu pekerjaan di atas chat: Pencari Kerja ke detail pekerjaan,
  /// Pemberi Kerja ke daftar pelamar pekerjaan itu.
  void _openJob(ChatModel chat, UserRole role) {
    if (role == UserRole.jobSeeker) {
      context.push('/home/job_seeker/job/${chat.jobId}');
    } else {
      context.push('/home/employer/my-posts/${chat.jobId}/applicants');
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.read<SessionNotifier>().profile;
    final myUid = profile?.uid ?? '';
    final role = profile?.role ?? UserRole.jobSeeker;
    final accent = AppColors.forRole(role);

    return StreamBuilder<ChatModel?>(
      stream: _chatStream,
      builder: (context, chatSnapshot) {
        final chat = chatSnapshot.data;

        Widget body;
        if (chatSnapshot.hasError) {
          debugPrint('Gagal memuat chat: ${chatSnapshot.error}');
          body = const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: EmptyBox(message: 'Percakapan tidak bisa dibuka.'),
            ),
          );
        } else if (chat == null) {
          body = chatSnapshot.connectionState == ConnectionState.waiting
              ? Center(child: LoadingBox(color: accent))
              : const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: EmptyBox(message: 'Percakapan tidak ditemukan.'),
                  ),
                );
        } else {
          _markReadIfNeeded(chat, myUid);
          _applicationStream ??= context
              .read<ApplicationService>()
              .watchApplication(chat.jobId, chat.seekerId);

          body = Column(
            children: [
              _JobBanner(
                chat: chat,
                applicationStream: _applicationStream!,
                onTap: () => _openJob(chat, role),
              ),
              Expanded(
                child: _MessageList(
                  stream: _messagesStream,
                  myUid: myUid,
                  accent: accent,
                ),
              ),
              _InputBar(
                controller: _input,
                accent: accent,
                sending: _sending,
                onSend: () => _send(chat, myUid),
              ),
            ],
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF3F4FC),
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              onPressed: () => _goBack(role),
              icon: const Icon(Icons.chevron_left_rounded, size: 30),
            ),
            titleSpacing: 0,
            title: chat == null
                ? null
                : Row(
                    children: [
                      InitialsAvatar(name: chat.otherName(myUid), size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              chat.otherName(myUid),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                            Text(
                              chat.otherRoleLabel(myUid),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          body: body,
        );
      },
    );
  }
}

/// Kartu pekerjaan + status lamaran di bagian atas chat.
class _JobBanner extends StatelessWidget {
  final ChatModel chat;
  final Stream<ApplicationModel?> applicationStream;
  final VoidCallback onTap;

  const _JobBanner({
    required this.chat,
    required this.applicationStream,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final wage = chat.wage > 0 ? ' · ${formatRupiah(chat.wage)}' : '';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE9EAF4)),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.seekerLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    ApplicantTile.initialsOf(chat.jobTitle),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.seeker,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${chat.jobTitle}$wage',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      StreamBuilder<ApplicationModel?>(
                        stream: applicationStream,
                        builder: (context, snapshot) {
                          final application = snapshot.data;
                          final status = application == null
                              ? '-'
                              : ApplicationStatusStyle.of(application.status)
                                  .label;
                          return Text(
                            'Status lamaran: $status',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textGrey,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.textGrey),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Daftar gelembung pesan, terbaru di bawah, dengan pemisah tanggal.
class _MessageList extends StatelessWidget {
  final Stream<List<MessageModel>> stream;
  final String myUid;
  final Color accent;

  const _MessageList({
    required this.stream,
    required this.myUid,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MessageModel>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('Gagal memuat pesan: ${snapshot.error}');
          return const Center(
            child: Text('Pesan gagal dimuat.',
                style: TextStyle(color: AppColors.textGrey)),
          );
        }
        final messages = snapshot.data;
        if (messages == null) {
          return Center(child: LoadingBox(color: accent));
        }
        if (messages.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Belum ada pesan.\nSapa lawan bicaramu dulu 👋',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textGrey),
              ),
            ),
          );
        }

        // Susun isi daftar: pemisah tanggal + pesan, urut dari yang lama
        final items = <Widget>[];
        DateTime? lastDay;
        for (final message in messages) {
          if (lastDay == null || !isSameDay(lastDay, message.createdAt)) {
            items.add(_DayLabel(formatChatDay(message.createdAt)));
            lastDay = message.createdAt;
          }
          items.add(_Bubble(
            message: message,
            isMine: message.senderId == myUid,
            accent: accent,
          ));
        }

        // reverse: true supaya daftar otomatis berada di pesan terbaru
        final reversed = items.reversed.toList();
        return ListView.builder(
          reverse: true,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          itemCount: reversed.length,
          itemBuilder: (context, index) => reversed[index],
        );
      },
    );
  }
}

class _DayLabel extends StatelessWidget {
  final String text;

  const _DayLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFE6E8F2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 11.5, color: AppColors.textGrey),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final MessageModel message;
  final bool isMine;
  final Color accent;

  const _Bubble({
    required this.message,
    required this.isMine,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    const radius = Radius.circular(16);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.72,
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment:
                isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isMine ? accent : Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: radius,
                    topRight: radius,
                    bottomLeft: isMine ? radius : const Radius.circular(4),
                    bottomRight: isMine ? const Radius.circular(4) : radius,
                  ),
                ),
                child: Text(
                  message.text,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: isMine ? Colors.white : AppColors.textDark,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                formatClock(message.createdAt),
                style:
                    const TextStyle(fontSize: 11, color: AppColors.textGrey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kolom ketik pesan + tombol kirim.
class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final Color accent;
  final bool sending;
  final VoidCallback onSend;

  const _InputBar({
    required this.controller,
    required this.accent,
    required this.sending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 1000,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  decoration: InputDecoration(
                    hintText: 'Tulis pesan...',
                    counterText: '',
                    filled: true,
                    fillColor: const Color(0xFFF1F2F8),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 48,
                height: 48,
                child: IconButton.filled(
                  onPressed: sending ? null : onSend,
                  style: IconButton.styleFrom(backgroundColor: accent),
                  icon: const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
