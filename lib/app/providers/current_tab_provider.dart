import "package:hooks_riverpod/hooks_riverpod.dart";

enum AppTab { quizzes, grades, account }

class CurrentTabController extends Notifier<AppTab> {
  @override
  AppTab build() => AppTab.quizzes;

  void select(AppTab tab) {
    state = tab;
  }
}

final currentTabProvider = NotifierProvider<CurrentTabController, AppTab>(CurrentTabController.new);
