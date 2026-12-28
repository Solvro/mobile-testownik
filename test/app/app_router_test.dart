import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";
import "package:mobile_testownik/app/app.dart";
import "package:mobile_testownik/app/presentation/widgets/app_bottom_nav_bar.dart";
import "package:mobile_testownik/app/session/fake_session_controller.dart";
import "package:mobile_testownik/app/session/session_provider.dart";
import "package:mobile_testownik/features/auth/presentation/screens/login_screen.dart";
import "package:mobile_testownik/features/quizzes/presentation/screens/folder_screen.dart";
import "package:mobile_testownik/features/quizzes/presentation/screens/quizzes_screen.dart";

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("signed out sessions are redirected to login", (tester) async {
    await _pumpApp(tester, FakeSessionController());

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(QuizzesScreen), findsNothing);
  });

  testWidgets("signed in sessions are redirected to quizzes", (tester) async {
    await _pumpApp(tester, FakeSessionController(isSignedIn: true));

    expect(find.byType(QuizzesScreen), findsOneWidget);
    expect(find.text("Ostatnio uczone"), findsOneWidget);
  });

  testWidgets("restoring sessions show splash until restoration completes", (tester) async {
    final session = FakeSessionController(isRestoring: true);
    await _pumpApp(tester, session, settle: false);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(QuizzesScreen), findsNothing);

    session.setRestoringForDevelopment(value: false);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets("tab changes preserve the quizzes branch stack", (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpApp(tester, FakeSessionController(isSignedIn: true));
    await tester.tap(find.text("Semestr 1"));
    await tester.pumpAndSettle();
    expect(find.byType(FolderScreen), findsOneWidget);

    final nav = find.byType(AppBottomNavBar);
    await tester.tap(find.descendant(of: nav, matching: find.text("Oceny")));
    await tester.pumpAndSettle();
    expect(find.text("Średnia ważona"), findsOneWidget);

    await tester.tap(find.descendant(of: find.byType(AppBottomNavBar), matching: find.text("Quizy")));
    await tester.pumpAndSettle();
    expect(find.byType(FolderScreen), findsOneWidget);

    await tester.tap(find.descendant(of: find.byType(AppBottomNavBar), matching: find.text("Quizy")));
    await tester.pumpAndSettle();
    expect(find.byType(FolderScreen), findsNothing);
    expect(find.byType(QuizzesScreen), findsOneWidget);
  });
}

Future<void> _pumpApp(WidgetTester tester, FakeSessionController session, {bool settle = true}) async {
  addTearDown(session.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sessionProvider.overrideWithValue(session)],
      child: const TestownikApp(locale: Locale("pl")),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 400));
  }
}
