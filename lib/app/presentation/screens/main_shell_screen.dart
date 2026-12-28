import "package:flutter/material.dart";

import "../../../features/account/presentation/screens/account_screen.dart";
import "../../../features/grades/presentation/screens/grades_screen.dart";
import "../../../features/quizzes/domain/folder.dart";
import "../../../features/quizzes/presentation/screens/folder_screen.dart";
import "../../../features/quizzes/presentation/screens/quizzes_screen.dart";
import "../widgets/app_bottom_nav_bar.dart";

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late int _currentIndex = widget.initialIndex;
  final List<Folder> _openedFolders = [];

  void _onSelectTab(int index) {
    setState(() {
      if (index == 0 && _currentIndex == 0 && _openedFolders.isNotEmpty) {
        _openedFolders.clear();
      } else {
        _currentIndex = index;
      }
    });
  }

  void _openFolder(Folder folder) {
    setState(() {
      _openedFolders.add(folder);
    });
  }

  void _closeFolder() {
    if (_openedFolders.isEmpty) return;
    setState(_openedFolders.removeLast);
  }

  @override
  Widget build(BuildContext context) {
    final bool canPop = !(_currentIndex == 0 && _openedFolders.isNotEmpty);

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentIndex == 0 && _openedFolders.isNotEmpty) {
          _closeFolder();
        }
      },
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: [
            if (_openedFolders.isNotEmpty)
              FolderScreen(
                key: ValueKey(_openedFolders.last.id),
                folder: _openedFolders.last,
                onBack: _closeFolder,
                onOpenFolder: _openFolder,
              )
            else
              QuizzesScreen(onOpenFolder: _openFolder),
            const GradesScreen(),
            const AccountScreen(),
          ],
        ),
        bottomNavigationBar: AppBottomNavBar(currentIndex: _currentIndex, onSelect: _onSelectTab),
      ),
    );
  }
}
