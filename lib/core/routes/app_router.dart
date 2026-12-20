import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../features/admin/review_work_screen.dart';
import '../../features/admin/validation_queue_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/author/my_works_screen.dart';
import '../../features/author/publish_screen.dart';
import '../../features/profile/edit_profile_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/reader/home_screen.dart';
import '../../features/reader/library_screen.dart';
import '../../features/reader/pdf_reader_screen.dart';
import '../../features/reader/work_detail_screen.dart';
import '../../models/downloaded_work.dart';
import '../../services/auth_service.dart';
import '../../services/work_service.dart';
import '../widgets/main_shell.dart';
import '../widgets/placeholder_screen.dart';
import 'auth_refresh.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  refreshListenable: AuthRefreshNotifier(
    AuthService.instance.authStateChanges,
  ),
  redirect: (context, state) {
    final connecte = AuthService.instance.currentSession != null;
    final chemin = state.matchedLocation;
    final surPageAuth = chemin == '/connexion' || chemin == '/inscription';

    if (!connecte && !surPageAuth) return '/connexion';
    if (connecte && surPageAuth) return '/';
    return null;
  },
  routes: [
    GoRoute(
      path: '/connexion',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/inscription',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/modifier-profil',
      builder: (context, state) => EditProfileScreen(
        profile: (state.extra as Map<String, dynamic>?) ?? {},
      ),
    ),
    GoRoute(
      path: '/publier',
      builder: (context, state) => const PublishWorkScreen(),
    ),
    GoRoute(
      path: '/mes-oeuvres',
      builder: (context, state) => const MyWorksScreen(),
    ),
    GoRoute(
      path: '/oeuvre',
      builder: (context, state) {
        final work = state.extra;
        if (work is! Work) {
          return const PlaceholderScreen(
            title: 'Œuvre introuvable',
            icon: Icons.error_outline,
          );
        }
        return WorkDetailScreen(work: work);
      },
    ),
    GoRoute(
      path: '/lecture',
      builder: (context, state) {
        final work = state.extra;
        if (work is! Work) {
          return const PlaceholderScreen(
            title: 'Œuvre introuvable',
            icon: Icons.error_outline,
          );
        }
        return PdfReaderScreen(work: work);
      },
    ),
    GoRoute(
      path: '/lecture-locale',
      builder: (context, state) {
        final downloaded = state.extra;
        if (downloaded is! DownloadedWork) {
          return const PlaceholderScreen(
            title: 'Œuvre introuvable',
            icon: Icons.error_outline,
          );
        }
        return PdfReaderScreen(
          work: downloaded.toWork(),
          downloaded: downloaded,
        );
      },
    ),
    GoRoute(
      path: '/admin/validation',
      builder: (context, state) => const ValidationQueueScreen(),
    ),
    GoRoute(
      path: '/admin/validation/detail',
      builder: (context, state) {
        final work = state.extra;
        if (work is! Work) {
          return const PlaceholderScreen(
            title: 'Œuvre introuvable',
            icon: Icons.error_outline,
          );
        }
        return ReviewWorkScreen(work: work);
      },
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          MainShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/recherche',
              builder: (context, state) => const PlaceholderScreen(
                title: 'Recherche',
                icon: Icons.search,
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/bibliotheque',
              builder: (context, state) => const LibraryScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profil',
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);