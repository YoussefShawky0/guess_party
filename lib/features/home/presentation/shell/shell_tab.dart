import 'package:flutter/material.dart';

enum HomeTab { play, arena, crew, me }

/// Tracks the top root page. Popup routes such as dialogs leave it unchanged.
class ShellPageObserver extends NavigatorObserver {
  final _pages = <PageRoute<dynamic>>[];
  final topPage = ValueNotifier<PageRoute<dynamic>?>(null);

  void _publish() => topPage.value = _pages.lastOrNull;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute<dynamic>) {
      _pages.add(route);
      _publish();
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      didRemove(route, previousRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_pages.remove(route)) _publish();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = _pages.indexWhere((page) => page == oldRoute);
    if (index == -1) return;
    if (newRoute is PageRoute<dynamic>) {
      _pages[index] = newRoute;
    } else {
      _pages.removeAt(index);
    }
    _publish();
  }
}

/// Whether a branch is selected, uncovered by another page and in the foreground.
/// Consumers rebuild on visibility changes. Dialogs leave the branch visible.
class ShellTab extends InheritedWidget {
  const ShellTab({
    super.key,
    required this.tab,
    required this.visible,
    required this.controllers,
    required super.child,
  });

  final HomeTab? tab;
  final bool Function(HomeTab) visible;
  final Map<HomeTab, ScrollController> controllers;

  static ScrollController? scrollOf(BuildContext context, HomeTab tab) =>
      context.getInheritedWidgetOfExactType<ShellTab>()?.controllers[tab];

  static bool of(BuildContext context, HomeTab tab) =>
      context.dependOnInheritedWidgetOfExactType<ShellTab>()?.visible(tab) ??
      (ModalRoute.of(context)?.isCurrent ?? true);

  @override
  bool updateShouldNotify(ShellTab oldWidget) => tab != oldWidget.tab;
}
