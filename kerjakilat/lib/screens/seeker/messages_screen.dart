import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/chat_model.dart';
import '../../routes/seeker_tabs.dart';
import '../../services/chat_service.dart';
import '../../services/session_notifier.dart';
import '../../widgets/chat/chat_list_view.dart';
import '../../widgets/seeker/seeker_bottom_nav.dart';
import '../../widgets/state_boxes.dart';

/// Halaman "Pesan" Pencari Kerja (A6): daftar semua percakapan.
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  Stream<List<ChatModel>>? _stream;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _stream = _createStream();
  }

  Stream<List<ChatModel>>? _createStream() {
    final uid = context.read<SessionNotifier>().profile?.uid;
    if (uid == null) return null;
    return context.read<ChatService>().watchMyChats(uid);
  }

  @override
  Widget build(BuildContext context) {
    final myUid = context.read<SessionNotifier>().profile?.uid ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF3F4FC),
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<List<ChatModel>>(
          stream: _stream,
          builder: (context, snapshot) {
            final all = snapshot.data ?? const <ChatModel>[];
            final unreadChats = all.where((c) => c.unreadFor(myUid) > 0).length;

            // Pencarian berdasarkan nama lawan bicara atau judul pekerjaan
            final query = _query.toLowerCase();
            final shown = query.isEmpty
                ? all
                : all
                    .where((c) =>
                        c.otherName(myUid).toLowerCase().contains(query) ||
                        c.jobTitle.toLowerCase().contains(query))
                    .toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Pesan',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    if (unreadChats > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppColors.seekerLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$unreadChats belum dibaca',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.seeker,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  onChanged: (value) => setState(() => _query = value.trim()),
                  decoration: InputDecoration(
                    hintText: 'Cari percakapan...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE4E6F4)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE4E6F4)),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (snapshot.hasError)
                  ErrorBox(onRetry: () => setState(() => _stream = _createStream()))
                else if (snapshot.connectionState == ConnectionState.waiting)
                  const LoadingBox(color: AppColors.seeker)
                else if (shown.isEmpty)
                  EmptyBox(
                    message: all.isEmpty
                        ? 'Belum ada percakapan.\n'
                            'Buka Lamaran Saya lalu tekan kartu lamaran '
                            'untuk mengirim pesan ke pemberi kerja.'
                        : 'Tidak ada percakapan yang cocok.',
                  )
                else
                  ChatListView(
                    chats: shown,
                    myUid: myUid,
                    accent: AppColors.seeker,
                    onTap: (chat) =>
                        context.push('/home/job_seeker/chat/${chat.id}'),
                  ),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: SeekerBottomNav(
        currentIndex: 2,
        onTap: (index) {
          if (index != 2) openSeekerTab(context, index);
        },
      ),
    );
  }
}
