import "package:flutter/material.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";

import "../core/theme/app_theme.dart";
import "../features/auth/presentation/screens/login_screen.dart";

class TestownikApp extends StatelessWidget {
  const TestownikApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProviderScope(
      child: MaterialApp(
        title: "Testownik",
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: LoginScreen(),
      ),
    );
  }
}
