import 'package:flutter/material.dart';
import 'package:taskmate_mobile/screens/activity_screen.dart';
import 'package:taskmate_mobile/screens/calendar_screen.dart';
import 'package:taskmate_mobile/screens/categories_screen.dart';
import 'package:taskmate_mobile/screens/dashboard_screen.dart';
import 'package:taskmate_mobile/screens/profile_screen.dart';
import 'package:taskmate_mobile/screens/tasks_screen.dart';
import 'package:taskmate_mobile/services/taskmate_api.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    required this.api,
    required this.onSignOut,
    super.key,
  });

  final TaskMateApi api;
  final Future<void> Function() onSignOut;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  int _morePage = 0;

  List<Widget> get _pages => [
        DashboardScreen(
          api: widget.api,
          onOpenTab: _goTo,
          onOpenActivity: () => _openMore(1),
        ),
        TasksScreen(api: widget.api),
        CategoriesScreen(api: widget.api),
        CalendarScreen(api: widget.api),
        if (_morePage == 1) ActivityScreen(api: widget.api),
        if (_morePage == 2)
          ProfileScreen(api: widget.api, onSignOut: widget.onSignOut),
      ];

  void _goTo(int index) {
    setState(() {
      _morePage = 0;
      _index = index;
    });
  }

  void _openMore(int value) {
    setState(() {
      _index = 4;
      _morePage = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Overview', 'My tasks', 'Categories', 'Calendar'];
    final title = _index < 4
        ? titles[_index]
        : (_morePage == 1 ? 'Activity log' : 'My profile');
    final pages = _pages;
    final pageIndex = _index < 4 ? _index : pages.length - 1;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'More',
            onPressed: () => _showMoreMenu(context),
            icon: const Icon(Icons.more_horiz_rounded),
          ),
        ],
      ),
      body: IndexedStack(
        index: pageIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index < 4 ? _index : 0,
        onDestinationSelected: (index) => _goTo(index),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.space_dashboard_outlined),
              selectedIcon: Icon(Icons.space_dashboard),
              label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.checklist_outlined),
              selectedIcon: Icon(Icons.checklist),
              label: 'Tasks'),
          NavigationDestination(
              icon: Icon(Icons.folder_open_outlined),
              selectedIcon: Icon(Icons.folder),
              label: 'Categories'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Calendar'),
        ],
      ),
    );
  }

  Future<void> _showMoreMenu(BuildContext context) async {
    final selection = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.history_rounded),
              title: const Text('Activity log'),
              onTap: () => Navigator.pop(context, 1),
            ),
            ListTile(
              leading: const Icon(Icons.account_circle_outlined),
              title: const Text('My profile'),
              onTap: () => Navigator.pop(context, 2),
            ),
          ],
        ),
      ),
    );
    if (selection != null) _openMore(selection);
  }
}
