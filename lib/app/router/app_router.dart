import "package:flutter/cupertino.dart";
import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";

import "../../features/account/presentation/screens/account_screen.dart";
import "../../features/auth/presentation/screens/login_screen.dart";
import "../../features/grades/presentation/screens/grades_screen.dart";
import "../../features/quizzes/domain/entities/quiz_folder.dart";
import "../../features/quizzes/presentation/screens/folder_screen.dart";
import "../../features/quizzes/presentation/screens/quizzes_screen.dart";
import "../../features/study/presentation/screens/flashcards_screen.dart";
import "../../features/study/presentation/screens/quiz_question_screen.dart";
import "../../l10n/l10n.dart";
import "../presentation/screens/main_shell_screen.dart";
import "../session/session_provider.dart";

final appRouterProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(sessionProvider);
  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: "/",
    refreshListenable: session,
    redirect: (context, state) {
      final location = state.matchedLocation;
      if (session.isRestoring) {
        return location == "/splash" ? null : "/splash";
      }
      if (!session.isSignedIn) {
        return location == "/login" ? null : "/login";
      }
      if (location == "/login" || location == "/splash" || location == "/") {
        return "/quizzes";
      }
      return null;
    },
    routes: [
      GoRoute(path: "/login", builder: (context, state) => const LoginScreen()),
      GoRoute(path: "/splash", builder: (context, state) => const _SessionRestoringScreen()),
      GoRoute(path: "/blocked", builder: (context, state) => const _BlockedScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => MainShellScreen(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: "/quizzes",
                builder: (context, state) => const QuizzesScreen(),
                routes: [
                  GoRoute(
                    path: "folder/:folderId",
                    name: "quizFolder",
                    pageBuilder: (context, state) {
                      final folder = state.extra is QuizFolder ? state.extra! as QuizFolder : null;
                      return _adaptivePage(
                        context,
                        state,
                        FolderScreen(
                          folderId: state.pathParameters["folderId"]!,
                          folder: folder,
                          folderKind: state.uri.queryParameters["type"],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: "/grades", builder: (context, state) => const GradesScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: "/account", builder: (context, state) => const AccountScreen())],
          ),
        ],
      ),
      GoRoute(
        path: "/study/:quizId/quiz",
        parentNavigatorKey: _rootNavigatorKey,
        name: "studyQuiz",
        pageBuilder: (context, state) {
          final quizId = state.pathParameters["quizId"]!;
          return _adaptivePage(
            context,
            state,
            QuizQuestionScreen(quizId: quizId, title: state.uri.queryParameters["title"] ?? quizId),
          );
        },
      ),
      GoRoute(
        path: "/study/:quizId/flashcards",
        parentNavigatorKey: _rootNavigatorKey,
        name: "studyFlashcards",
        pageBuilder: (context, state) {
          final quizId = state.pathParameters["quizId"]!;
          return _adaptivePage(
            context,
            state,
            FlashcardsScreen(quizId: quizId, title: state.uri.queryParameters["title"] ?? quizId),
          );
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

final _rootNavigatorKey = GlobalKey<NavigatorState>();

Page<void> _adaptivePage(BuildContext context, GoRouterState state, Widget child) {
  if (Theme.of(context).platform == TargetPlatform.iOS) {
    return CupertinoPage<void>(key: state.pageKey, child: child);
  }
  return MaterialPage<void>(key: state.pageKey, child: child);
}

class _SessionRestoringScreen extends StatelessWidget {
  const _SessionRestoringScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _BlockedScreen extends StatelessWidget {
  const _BlockedScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(context.l10n.blockedScreenPlaceholder, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
