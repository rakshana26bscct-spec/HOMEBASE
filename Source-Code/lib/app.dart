import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/home_room.dart';
import 'models/home_role.dart';
import 'models/home_task.dart';
import 'screens/audit_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/tasks_screen.dart';
import 'theme/app_theme.dart';

class HomebaseApp extends StatefulWidget {
  const HomebaseApp({super.key});

  @override
  State<HomebaseApp> createState() => _HomebaseAppState();
}

class _HomebaseAppState extends State<HomebaseApp> {
  int _selectedIndex = 0;
  int _hazardRefreshToken = 0;
  List<HomeTask> _tasks = HomeTask.samples;
  List<String> _customRooms = [];
  Future<void> _taskMutationQueue = Future<void>.value();
  Future<void> _roomMutationQueue = Future<void>.value();
  HomeRole? _selectedRole;
  bool _startupReady = false;
  bool _hasSeenOnboarding = false;
  bool _splashComplete = false;
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    _restoreTasks();
    _splashTimer = Timer(const Duration(milliseconds: 1550), () {
      if (mounted) setState(() => _splashComplete = true);
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  Future<void> _restoreTasks() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedTasks = preferences.getString('homebase.tasks');
      final tasks = savedTasks == null
          ? _tasks
          : (jsonDecode(savedTasks) as List<dynamic>)
                .map((task) => HomeTask.fromJson(task as Map<String, dynamic>))
                .toList();
      final hasSeenOnboarding =
          preferences.getBool('homebase.onboarding_seen') ?? false;
      final selectedRole = HomeRole.fromStorage(
        preferences.getString('homebase.user_option'),
      );
      final customRooms = HomeRoom.normalizeCustomNames(
        preferences.getStringList('homebase.custom_rooms') ?? const [],
      );
      if (mounted) {
        setState(() {
          _tasks = tasks;
          _customRooms = customRooms;
          _selectedRole = selectedRole;
          _hasSeenOnboarding = hasSeenOnboarding && selectedRole != null;
        });
      }
    } on Object catch (error) {
      _showStorageError('Could not load your saved home details: $error');
    } finally {
      if (mounted) setState(() => _startupReady = true);
    }
  }

  void _selectRole(HomeRole role) {
    setState(() => _selectedRole = role);
  }

  Future<void> _completeOnboarding(HomeRole role) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final roleSaved = await preferences.setString(
        'homebase.user_option',
        role.name,
      );
      if (!roleSaved) throw StateError('The device did not save your option.');
      final onboardingSaved = await preferences.setBool(
        'homebase.onboarding_seen',
        true,
      );
      if (!onboardingSaved) {
        throw StateError('The device did not save your preference.');
      }
      if (mounted) {
        setState(() {
          _selectedRole = role;
          _hasSeenOnboarding = true;
        });
      }
    } on Object catch (error) {
      _showStorageError('Could not save your preference: $error');
    }
  }

  Future<void> _saveTasks(List<HomeTask> tasks) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      'homebase.tasks',
      jsonEncode(tasks.map((task) => task.toJson()).toList()),
    );
    if (!saved) throw StateError('The device did not save the task list.');
  }

  Future<void> _toggleTask(HomeTask task) => _queueTaskMutation(
    (tasks) => tasks
        .map(
          (item) => item.id == task.id
              ? item.copyWith(isComplete: !item.isComplete)
              : item,
        )
        .toList(),
    (error) => 'Could not save this change: $error',
  );

  Future<void> _addTask(String title, String category) => _queueTaskMutation(
    (tasks) => [
      HomeTask(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title,
        category: category,
      ),
      ...tasks,
    ],
    (error) => 'Could not save your task: $error',
  );

  Future<void> _queueTaskMutation(
    List<HomeTask> Function(List<HomeTask>) update,
    String Function(Object error) errorMessage,
  ) {
    final operation = _taskMutationQueue.then((_) async {
      final updatedTasks = update(_tasks);
      try {
        await _saveTasks(updatedTasks);
        if (mounted) setState(() => _tasks = updatedTasks);
      } on Object catch (error) {
        _showStorageError(errorMessage(error));
      }
    });
    _taskMutationQueue = operation;
    return operation;
  }

  Future<void> _addCustomRoom(String name) {
    final room = HomeRoom.canonicalize(name);
    if (room.isEmpty) {
      _showStorageError('Enter a room name.');
      return Future<void>.value();
    }

    final operation = _roomMutationQueue.then((_) async {
      if (HomeRoom.containsName([
        HomeRoom.generalCategory,
        ...HomeRoom.defaultNames,
        ..._customRooms,
      ], room)) {
        _showStorageError('A room with that name already exists.');
        return;
      }

      final updatedRooms = [..._customRooms, room];
      try {
        final preferences = await SharedPreferences.getInstance();
        final saved = await preferences.setStringList(
          'homebase.custom_rooms',
          updatedRooms,
        );
        if (!saved) throw StateError('The device did not save your room list.');
        if (mounted) setState(() => _customRooms = updatedRooms);
      } on Object catch (error) {
        _showStorageError('Could not save your room: $error');
      }
    });
    _roomMutationQueue = operation;
    return operation;
  }

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
      _hazardRefreshToken++;
    });
  }

  void _showStorageError(String message) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      DashboardScreen(
        tasks: _tasks,
        roomCount: HomeRoom.defaultNames.length + _customRooms.length,
        onOpenTasks: () => _selectTab(2),
        onToggleTask: _toggleTask,
      ),
      AuditScreen(
        tasks: _tasks,
        customRooms: _customRooms,
        onReviewFixes: () => _selectTab(2),
        onAddRoom: _addCustomRoom,
      ),
      TasksScreen(
        tasks: _tasks,
        customRooms: _customRooms,
        hazardRefreshToken: _hazardRefreshToken,
        onToggleTask: _toggleTask,
        onAddTask: _addTask,
      ),
      ReportsScreen(
        tasks: _tasks,
        rooms: [...HomeRoom.defaultNames, ..._customRooms],
        refreshToken: _hazardRefreshToken,
      ),
    ];

    final Widget startupScreen;
    if (!_splashComplete || !_startupReady) {
      startupScreen = const SplashScreen(key: ValueKey('homebase-splash'));
    } else if (!_hasSeenOnboarding) {
      startupScreen = OnboardingScreen(
        key: const ValueKey('homebase-onboarding'),
        selectedRole: _selectedRole,
        onRoleSelected: _selectRole,
        onGetStarted: _completeOnboarding,
      );
    } else {
      startupScreen = Scaffold(
        key: const ValueKey('homebase-app'),
        body: IndexedStack(index: _selectedIndex, children: screens),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _selectTab,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
              tooltip: 'Open home dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.fact_check_outlined),
              selectedIcon: Icon(Icons.fact_check_rounded),
              label: 'Audit',
              tooltip: 'Browse room audits',
            ),
            NavigationDestination(
              icon: Icon(Icons.handyman_outlined),
              selectedIcon: Icon(Icons.handyman_rounded),
              label: 'Fix List',
              tooltip: 'Manage tasks and hazards',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart_rounded),
              label: 'Reports',
              tooltip: 'View task and audit reports',
            ),
          ],
        ),
      );
    }

    return MaterialApp(
      title: 'HOMEBASE',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        transitionBuilder: (child, animation) =>
            FadeTransition(opacity: animation, child: child),
        child: startupScreen,
      ),
    );
  }
}
