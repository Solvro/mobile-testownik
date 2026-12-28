import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";

import "../../providers/current_tab_provider.dart";
import "../widgets/app_bottom_nav_bar.dart";

class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(currentTabProvider);
    final branchTab = AppTab.values[widget.navigationShell.currentIndex];
    if (tab != branchTab) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(currentTabProvider.notifier).select(branchTab);
      });
    }

    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: AppBottomNavBar(
        currentIndex: branchTab.index,
        onSelect: (index) {
          final selected = AppTab.values[index];
          final isActiveTab = widget.navigationShell.currentIndex == index;
          ref.read(currentTabProvider.notifier).select(selected);
          widget.navigationShell.goBranch(index, initialLocation: isActiveTab);
        },
      ),
    );
  }
}
