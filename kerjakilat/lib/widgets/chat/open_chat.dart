import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/application_model.dart';
import '../../models/user_role.dart';
import '../../services/chat_service.dart';
import '../../services/session_notifier.dart';

/// Membuka Ruang Chat untuk sebuah lamaran (chat dibuat jika belum ada).
///
/// Bisa dipanggil dari sisi Pencari Kerja maupun Pemberi Kerja, contoh di
/// tombol chat Daftar Pelamar:
///   onPressed: () => openChatForApplication(context, application,
///       employerName: namaPemberiKerja),
Future<void> openChatForApplication(
  BuildContext context,
  ApplicationModel application, {
  String? employerName,
}) async {
  // Ambil semua yang butuh context SEBELUM menunggu (await)
  final chatService = context.read<ChatService>();
  final role =
      context.read<SessionNotifier>().profile?.role ?? UserRole.jobSeeker;
  final router = GoRouter.of(context);
  final messenger = ScaffoldMessenger.of(context);

  try {
    final chatId =
        await chatService.openChat(application, employerName: employerName);
    router.push('/home/${role.value}/chat/$chatId');
  } on ChatException catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(e.message)));
  }
}
