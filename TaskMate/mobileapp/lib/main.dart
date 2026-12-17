import 'package:flutter/material.dart';
import 'package:taskmate_mobile/config/app_config.dart';
import 'package:taskmate_mobile/screens/auth_screen.dart';
import 'package:taskmate_mobile/screens/home_shell.dart';
import 'package:taskmate_mobile/services/api_client.dart';
import 'package:taskmate_mobile/services/taskmate_api.dart';
import 'package:taskmate_mobile/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TaskMateApp());
}

class TaskMateApp extends StatefulWidget {
  const TaskMateApp({super.key});

  @override
  State<TaskMateApp> createState() => _TaskMateAppState();
}

class _TaskMateAppState extends State<TaskMateApp> {
  late final ApiClient _client;
  late final TaskMateApi _api;
  bool _checkingSession = true;
  bool _signedIn = false;
  bool _showRegister = false;

  @override
  void initState() {
    super.initState();
    _client = ApiClient(baseUrl: AppConfig.resolvedApiBaseUrl);
    _api = TaskMateApi(_client);
    _client.onUnauthorized = () {
      if (mounted) setState(() => _signedIn = false);
    };
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    String? token;
    try {
      token = await _client.readStoredToken();
      if (token != null && token.isNotEmpty) {
        await _api.profile();
        _signedIn = true;
      }
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await _client.clearToken();
      } else {
        _signedIn = token != null && token.isNotEmpty;
      }
    } catch (_) {
      _signedIn = token != null && token.isNotEmpty;
    } finally {
      if (mounted) setState(() => _checkingSession = false);
    }
  }

  void _authenticated() => setState(() => _signedIn = true);

  Future<void> _signedOut() async {
    try {
      await _api.logout();
    } finally {
      if (mounted) setState(() => _signedIn = false);
    }
  }

  @override
  void dispose() {
    _client.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'TaskMate',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: _checkingSession
            ? const _StartupScreen()
            : _signedIn
                ? HomeShell(api: _api, onSignOut: _signedOut)
                : AuthScreen(
                    api: _api,
                    initialRegister: _showRegister,
                    onAuthenticated: _authenticated,
                    onModeChanged: (register) =>
                        setState(() => _showRegister = register),
                  ),
      );
}

class _StartupScreen extends StatelessWidget {
  const _StartupScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_rounded,
                  color: Color(0xFF5965E9), size: 46),
              SizedBox(height: 16),
              CircularProgressIndicator(),
            ],
          ),
        ),
      );
}
