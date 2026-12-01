import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/chat_model.dart';
import '../../services/chat_service.dart';
import '../../services/session_notifier.dart';
import '../../widgets/chat/chat_list_view.dart';
import '../../widgets/employer/employer_bottom_nav.dart';
import '../../widgets/state_boxes.dart';

/// Halaman "Pesan" Pemberi Kerja: daftar semua percakapan dengan pelamar.
class EmployerMessagesScreen extends StatefulWidget {
  const EmployerMessagesScreen({super.key});

  @override
  State<EmployerMessagesScreen> createState() => _EmployerMessagesScreenState();
}

class _EmployerMessagesScreenState extends State<EmployerMessagesScreen> {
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

  void _onTab(int index) {
    switch (index) {
      case 0:
        context.go('/home/employer');
      case 1:
        context.go('/home/employer/my-posts');
      case 3:
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Profil belum tersedia.')),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final myUid = context.read<SessionNotifier>().profile?.uid ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF1F7F4),
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<List<ChatModel>>(
          stream: _stream,
          builder: (context, snapshot) {
            final all = snapshot.data ?? const <ChatModel>[];
            final unreadChats = all.where((c) => c.unreadFor(myUid) > 0).length;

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
                          color: const Color(0xFFDDF3EC),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$unreadChats belum dibaca',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.employer,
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
                      borderSide: const BorderSide(color: Color(0xFFD9E6DF)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFD9E6DF)),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (snapshot.hasError)
                  ErrorBox(
                      onRetry: () => setState(() => _stream = _createStream()))
                else if (snapshot.connectionState == ConnectionState.waiting)
                  const LoadingBox(color: AppColors.employer)
                else if (shown.isEmpty)
                  EmptyBox(
                    message: all.isEmpty
                        ? 'Belum ada percakapan.\n'
                            'Buka Postingan Saya, pilih pekerjaan, lalu ketuk '
                            'ikon pesan pada pelamar.'
                        : 'Tidak ada percakapan yang cocok.',
                  )
                else
                  ChatListView(
                    chats: shown,
                    myUid: myUid,
                    accent: AppColors.employer,
                    onTap: (chat) =>
                        context.push('/home/employer/chat/${chat.id}'),
                  ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/home/employer/new-job'),
        backgroundColor: AppColors.employer,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        child: const Icon(Icons.add_rounded, size: 30),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: EmployerBottomNav(
        currentIndex: 2,
        onTap: _onTab,
      ),
    );
  }
}