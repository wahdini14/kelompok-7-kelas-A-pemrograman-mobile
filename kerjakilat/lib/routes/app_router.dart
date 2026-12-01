import 'package:go_router/go_router.dart';

import '../models/user_role.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/chat/chat_room_screen.dart';
import '../screens/employer/job_form_screen.dart';
import '../screens/home/employer_home.dart';
import '../screens/home/job_seeker_home.dart';
import '../screens/role_selection/role_selection_screen.dart';
import '../screens/seeker/job_detail_screen.dart';
import '../screens/seeker/messages_screen.dart';
import '../screens/seeker/my_applications_screen.dart';
import '../screens/seeker/profile_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../services/session_notifier.dart';
import '../screens/employer/my_posts_screen.dart';
import '../screens/employer/applicants_screen.dart';
import '../screens/employer/applicant_profile_screen.dart';
import '../screens/employer/employer_messages_screen.dart';
import '../screens/employer/employer_profile_screen.dart';
import '../screens/employer/edit_employer_profile_screen.dart';

/// Daftar halaman dan aturan akses.
/// Router dibuat dengan [session] agar bisa memeriksa status login.
GoRouter createAppRouter(SessionNotifier session) {
  return GoRouter(
    initialLocation: '/',
    // Router dievaluasi ulang setiap kali status login berubah
    refreshListenable: session,
    redirect: (context, state) {
      final profile = session.profile;
      final loc = state.matchedLocation;
      final isHome = loc.startsWith('/home');

      // Belum login: halaman di bawah /home tidak boleh dibuka
      if (profile == null) {
        return isHome ? '/role' : null;
      }

      // Sudah login: hanya beranda peran sendiri (dan halaman di bawahnya,
      // misalnya /home/employer/new-job) yang boleh dibuka.
      final myHome = '/home/${profile.role.value}';
      if (loc == myHome || loc.startsWith('$myHome/')) return null;
      return myHome;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/role',
        builder: (context, state) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: '/login/:role',
        builder: (context, state) => LoginScreen(
          role: UserRole.fromValue(state.pathParameters['role'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/register/:role',
        builder: (context, state) => RegisterScreen(
          role: UserRole.fromValue(state.pathParameters['role'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/home/:role',
        builder: (context, state) {
          final role = UserRole.fromValue(state.pathParameters['role'] ?? '');
          return role == UserRole.employer
              ? const EmployerHome()
              : const JobSeekerHome();
        },
      ),
      // Hanya bisa dibuka Pemberi Kerja (dijaga oleh redirect di atas)
      GoRoute(
        path: '/home/employer/new-job',
        builder: (context, state) => const JobFormScreen(),
      ),
      // Hanya bisa dibuka Pencari Kerja (dijaga oleh redirect di atas)
      GoRoute(
        path: '/home/job_seeker/job/:jobId',
        builder: (context, state) => JobDetailScreen(
          jobId: state.pathParameters['jobId'] ?? '',
        ),
      ),

      GoRoute(
        path: '/home/employer/my-posts',
        builder: (context, state) => const MyPostsScreen(),
      ),
      
      GoRoute(
        path: '/home/employer/my-posts/:jobId/applicants',
        builder: (context, state) => ApplicantsScreen(
          jobId: state.pathParameters['jobId'] ?? '',
        ),
      ),
      
      GoRoute(
        path: '/home/employer/my-posts/:jobId/applicants/:applicationId',
        builder: (context, state) => ApplicantProfileScreen(
          applicationId: state.pathParameters['applicationId'] ?? '',
        ),
      ),

      // Lamaran Saya (A5). "?sent=1" menampilkan kotak "Lamaran terkirim".
      GoRoute(
        path: '/home/job_seeker/applications',
        builder: (context, state) => MyApplicationsScreen(
          justSent: state.uri.queryParameters['sent'] == '1',
        ),
      ),

      // Profil Saya Pencari Kerja (A8)
      GoRoute(
        path: '/home/job_seeker/profile',
        builder: (context, state) => const ProfileScreen(),
      ),

      // Pesan Pencari Kerja (A6)
      GoRoute(
        path: '/home/job_seeker/messages',
        builder: (context, state) => const MessagesScreen(),
      ),

      // Ruang Chat (A7), dipakai kedua peran:
      // /home/job_seeker/chat/:chatId dan /home/employer/chat/:chatId
      GoRoute(
        path: '/home/:role/chat/:chatId',
        builder: (context, state) => ChatRoomScreen(
          chatId: state.pathParameters['chatId'] ?? '',
        ),
      ),

      GoRoute(
        path: '/home/employer/messages',
        builder: (context, state) => const EmployerMessagesScreen(),
      ),

      GoRoute(
        path: '/home/employer/profile',
        builder: (context, state) => const EmployerProfileScreen(),
      ),

        GoRoute(
        path: '/home/employer/profile/edit',
        builder: (context, state) => const EditEmployerProfileScreen(),
      ),
    ],
  );
}