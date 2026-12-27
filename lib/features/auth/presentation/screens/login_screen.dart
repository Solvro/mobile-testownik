import "dart:async";

import "package:flutter/gestures.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";
import "package:lucide_icons_flutter/lucide_icons.dart";
import "package:url_launcher/url_launcher.dart";

import "../../../../app/presentation/screens/main_shell_screen.dart";
import "../../../../core/theme/app_colors.dart";
import "../../../../core/theme/app_radii.dart";
import "../../../../core/theme/app_typography.dart";
import "../../../../core/widgets/gradient_scaffold_background.dart";
import "../controllers/auth_controller.dart";
import "../widgets/login_hero_illustration.dart";

class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  void _openMainShell(BuildContext context) {
    unawaited(Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const MainShellScreen())));
  }

  void _openUrl(String urlString) {
    final uri = Uri.parse(urlString);
    unawaited(launchUrl(uri, mode: LaunchMode.externalApplication));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    ref.listen<AuthLoginState>(authControllerProvider, (previous, next) {
      if (next is AuthLoginSuccess) {
        _openMainShell(context);
      }
    });

    return Scaffold(
      body: GradientScaffoldBackground(
        isRadialHero: true,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(AppRadii.md),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        LucideIcons.check,
                        size: 20,
                        color: AppColors.primaryForeground,
                        semanticLabel: "Logo Testownik",
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Testownik",
                          style: AppTypography.headingSm.copyWith(
                            height: 24 / 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text("by KN Solvro", style: AppTypography.caption),
                      ],
                    ),
                  ],
                ),
                const Expanded(
                  child: Center(
                    child: FittedBox(fit: BoxFit.scaleDown, child: LoginHeroIllustration()),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Twoje narzędzie do nauki na PWr", style: AppTypography.headingLg),
                    const SizedBox(height: 10),
                    Text(
                      "Quizy, fiszki i oceny w jednym miejscu. Utknąłeś na pytaniu? Zapytaj AI.",
                      style: AppTypography.body.copyWith(color: AppColors.mutedForeground),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadii.md),
                  clipBehavior: Clip.antiAlias,
                  child: Ink(
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      gradient: const RadialGradient(
                        center: Alignment.topLeft,
                        radius: 2.2,
                        colors: [AppColors.ctaGradientFrom, AppColors.ctaGradientTo],
                      ),
                    ),
                    child: InkWell(
                      onTap: authState is AuthLoginLoading ? null : () {
                        unawaited(HapticFeedback.lightImpact());
                        unawaited(ref.read(authControllerProvider.notifier).startLogin());
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children:  [
                          if(authState is AuthLoginLoading) ...[
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primaryForeground,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ] else ...[
                            const Icon(
                              LucideIcons.logIn,
                              size: 18,
                              color: AppColors.primaryForeground,
                              semanticLabel: "Zaloguj się",
                            ),
                            const SizedBox(width: 8),
                            Text(
                              "Zaloguj się",
                              style: AppTypography.labelSemiBold.copyWith(color: AppColors.primaryForeground),
                            ),
                          ],
                      ]
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (authState is AuthLoginError) ...[
                  const SizedBox(height: 12),
                  Text(
                    authState.error.messagePl(),
                    style: AppTypography.captionRegular.copyWith(
                      color: AppColors.destructive,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                Text.rich(
                  TextSpan(
                    text: "Logując się, akceptujesz ",
                    children: [
                      TextSpan(
                        text: "Regulamin",
                        style: AppTypography.captionRegular.copyWith(
                          height: 18 / 12,
                          decoration: TextDecoration.underline,
                        ),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () => _openUrl("https://testownik.solvro.pl/terms")
                      ),
                      const TextSpan(text: " i "),
                      TextSpan(
                        text: "Politykę prywatności",
                        style: AppTypography.captionRegular.copyWith(
                          height: 18 / 12,
                          decoration: TextDecoration.underline,
                        ),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () => _openUrl("https://testownik.solvro.pl/privacy-policy")
                      ),
                      const TextSpan(text: "."),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: AppTypography.captionRegular.copyWith(height: 18 / 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
