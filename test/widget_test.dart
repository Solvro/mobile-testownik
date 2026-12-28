import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:google_fonts/google_fonts.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";
import "package:lucide_icons_flutter/lucide_icons.dart";
import "package:mobile_testownik/app/app.dart";
import "package:mobile_testownik/features/quizzes/data/folders_providers.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_folders_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/quizzes_local_source_providers.dart";

import "features/quizzes/data/cached_folders_repository_test.dart";
import "features/quizzes/data/local_sources_contract.dart";

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets("Renders all 9 demo screens and overlays without overflow", (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final serverFolders = [
      testFolder("f-1", name: "Moje Quizy"),
      testFolder("f-1a", name: "Archiwum", parentLocalId: "f-1", folderType: "archive"),
      testFolder("f-1b", name: "Kosz", parentLocalId: "f-1", folderType: "trash"),
      testFolder("f-1c", name: "Semestr 1", parentLocalId: "f-1"),
      testFolder("f-1c-1", name: "Analiza", parentLocalId: "f-1c"),
    ];
    final local = InMemoryFoldersLocalSource();
    await local.upsertAll(serverFolders);
    final remote = FakeFoldersRemoteSource()..folders = serverFolders;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          foldersLocalSourceProvider.overrideWithValue(local),
          foldersRemoteSourceProvider.overrideWithValue(remote),
        ],
        child: const TestownikApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text("Testownik"), findsOneWidget);
    expect(find.text("Twoje narzędzie do nauki na PWr"), findsOneWidget);

    await tester.tap(find.text("Zaloguj się"));
    await tester.pumpAndSettle();
    expect(find.text("Ostatnio uczone"), findsOneWidget);

    await tester.tap(find.text("Semestr 1"));
    await tester.pumpAndSettle();
    expect(find.text("Szukaj w folderze"), findsOneWidget);

    await tester.tap(find.text("Analiza"));
    await tester.pumpAndSettle();
    expect(find.text("Analiza"), findsOneWidget);
    expect(find.text("Semestr 1"), findsNothing);

    await tester.tap(find.text("Quizy").first);
    await tester.pumpAndSettle();
    expect(find.text("Semestr 1"), findsOneWidget);

    await tester.tap(find.text("Analiza"));
    await tester.pumpAndSettle();
    expect(find.text("Semestr 1"), findsNothing);
    await local.delete(serverFolders.last.localId);
    await tester.pumpAndSettle();
    expect(find.text("Semestr 1"), findsOneWidget);
    expect(find.text("Analiza"), findsNothing);

    await tester.tap(find.text("Quizy").first);
    await tester.pumpAndSettle();
    expect(find.text("Ostatnio uczone"), findsOneWidget);

    await tester.ensureVisible(find.text("Archiwum"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Archiwum"));
    await tester.pumpAndSettle();
    expect(find.text("Szukaj w folderze"), findsOneWidget);

    await tester.tap(find.text("Quizy").first);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text("Kosz"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Kosz"));
    await tester.pumpAndSettle();
    expect(find.text("Szukaj w folderze"), findsOneWidget);

    await tester.tap(find.text("Quizy").first);
    await tester.pumpAndSettle();
    expect(find.text("Ostatnio uczone"), findsOneWidget);

    await tester.ensureVisible(find.text("Fizyka 1 – egzamin"));
    await tester.tap(find.text("Fizyka 1 – egzamin"));
    await tester.pumpAndSettle();
    expect(find.text("Jak chcesz się uczyć?"), findsOneWidget);

    await tester.tap(find.text("Ucz się fiszkami"));
    await tester.pumpAndSettle();
    expect(find.text("Tryb fiszek"), findsOneWidget);
    expect(find.text("Pytanie"), findsOneWidget);

    await tester.tap(find.text("Dotknij, aby odwrócić"));
    await tester.pumpAndSettle();
    expect(find.text("Odpowiedź"), findsOneWidget);

    await tester.tap(find.text("Zapytaj AI o tę kartę"));
    await tester.pumpAndSettle();
    expect(find.text("Asystent AI"), findsOneWidget);

    await tester.tap(find.byIcon(LucideIcons.x).last);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(LucideIcons.x));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text("Kontynuuj").first);
    await tester.pumpAndSettle();
    await tester.tap(find.text("Kontynuuj").first);
    await tester.pumpAndSettle();
    expect(find.text("Połączono na żywo"), findsOneWidget);

    await tester.tap(find.text("f(x) = |x|"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Sprawdź odpowiedź"));
    await tester.pumpAndSettle();
    expect(find.text("Poprawna odpowiedź!"), findsOneWidget);

    await tester.tap(find.text("Zapytaj AI"));
    await tester.pumpAndSettle();
    expect(find.text("Asystent AI"), findsOneWidget);
    await tester.tap(find.byIcon(LucideIcons.x).last);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(LucideIcons.x));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Oceny"));
    await tester.pumpAndSettle();
    expect(find.text("Średnia ważona"), findsOneWidget);

    await tester.tap(find.text("Konto"));
    await tester.pumpAndSettle();
    expect(find.text("Jan Kowalski"), findsOneWidget);

    await tester.ensureVisible(find.text("Wyloguj się"));
    await tester.tap(find.text("Wyloguj się"));
    await tester.pumpAndSettle();
    expect(find.text("Zaloguj się"), findsOneWidget);
  });
}
