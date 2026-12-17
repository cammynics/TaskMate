import 'package:flutter/material.dart';
import 'package:taskmate_mobile/services/api_client.dart';
import 'package:taskmate_mobile/services/taskmate_api.dart';
import 'package:taskmate_mobile/theme/app_theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    required this.api,
    required this.initialRegister,
    required this.onAuthenticated,
    required this.onModeChanged,
    super.key,
  });

  final TaskMateApi api;
  final bool initialRegister;
  final VoidCallback onAuthenticated;
  final ValueChanged<bool> onModeChanged;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _login = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  late bool _register;
  bool _busy = false;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _register = widget.initialRegister;
  }

  @override
  void dispose() {
    _fullName.dispose();
    _username.dispose();
    _email.dispose();
    _login.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final result = _register
          ? await widget.api.register(
              fullName: _fullName.text.trim(),
              username: _username.text.trim(),
              email: _email.text.trim(),
              password: _password.text,
              confirmPassword: _confirm.text,
            )
          : await widget.api.login(_login.text.trim(), _password.text);
      await widget.api.client.saveToken(result['token'] as String);
      if (mounted) widget.onAuthenticated();
    } on ApiException catch (error) {
      if (mounted) _showError(error.toString());
    } catch (_) {
      if (mounted) _showError('Could not complete sign in. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFB54755),
        behavior: SnackBarBehavior.floating,
      ));
  }

  void _setMode(bool value) {
    setState(() => _register = value);
    widget.onModeChanged(value);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Column(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF737EF4), AppTheme.primary],
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(Icons.check_rounded,
                          color: Colors.white, size: 33),
                    ),
                    const SizedBox(height: 12),
                    const Text('TaskMate',
                        style: TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 5),
                    const Text('A little more focus, one task at a time.',
                        style: TextStyle(color: AppTheme.muted)),
                    const SizedBox(height: 26),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                _register
                                    ? 'Create your account'
                                    : 'Welcome back',
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                _register
                                    ? 'Your tasks, organized your way.'
                                    : 'Sign in to pick up where you left off.',
                                style: const TextStyle(color: AppTheme.muted),
                              ),
                              const SizedBox(height: 20),
                              if (_register) ...[
                                TextFormField(
                                  controller: _fullName,
                                  textCapitalization: TextCapitalization.words,
                                  decoration: const InputDecoration(
                                    labelText: 'Full name',
                                    prefixIcon: Icon(Icons.person_outline),
                                  ),
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                          ? 'Enter your name'
                                          : null,
                                ),
                                const SizedBox(height: 13),
                                TextFormField(
                                  controller: _username,
                                  autocorrect: false,
                                  decoration: const InputDecoration(
                                    labelText: 'Username',
                                    prefixIcon: Icon(Icons.alternate_email),
                                  ),
                                  validator: (value) {
                                    final text = value?.trim() ?? '';
                                    return RegExp(r'^[A-Za-z0-9_.-]{3,50}$')
                                            .hasMatch(text)
                                        ? null
                                        : 'Use 3–50 letters, numbers, dots, _ or -';
                                  },
                                ),
                                const SizedBox(height: 13),
                                TextFormField(
                                  controller: _email,
                                  keyboardType: TextInputType.emailAddress,
                                  autocorrect: false,
                                  decoration: const InputDecoration(
                                    labelText: 'Email address',
                                    prefixIcon: Icon(Icons.email_outlined),
                                  ),
                                  validator: (value) {
                                    final text = value?.trim() ?? '';
                                    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                            .hasMatch(text)
                                        ? null
                                        : 'Enter a valid email address';
                                  },
                                ),
                              ] else
                                TextFormField(
                                  controller: _login,
                                  autocorrect: false,
                                  decoration: const InputDecoration(
                                    labelText: 'Username or email',
                                    prefixIcon: Icon(Icons.person_outline),
                                  ),
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                          ? 'Enter your username or email'
                                          : null,
                                ),
                              const SizedBox(height: 13),
                              TextFormField(
                                controller: _password,
                                obscureText: _obscure,
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  prefixIcon:
                                      const Icon(Icons.lock_outline_rounded),
                                  suffixIcon: IconButton(
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                    icon: Icon(_obscure
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined),
                                  ),
                                ),
                                validator: (value) =>
                                    value == null || value.length < 8
                                        ? 'Use at least 8 characters'
                                        : null,
                              ),
                              if (_register) ...[
                                const SizedBox(height: 13),
                                TextFormField(
                                  controller: _confirm,
                                  obscureText: _obscure,
                                  decoration: const InputDecoration(
                                    labelText: 'Confirm password',
                                    prefixIcon:
                                        Icon(Icons.lock_outline_rounded),
                                  ),
                                  validator: (value) => value != _password.text
                                      ? 'Passwords do not match'
                                      : null,
                                ),
                              ],
                              const SizedBox(height: 20),
                              FilledButton(
                                onPressed: _busy ? null : _submit,
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  child: _busy
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        )
                                      : Text(_register
                                          ? 'Create account'
                                          : 'Sign in'),
                                ),
                              ),
                              const SizedBox(height: 13),
                              TextButton(
                                onPressed:
                                    _busy ? null : () => _setMode(!_register),
                                child: Text(_register
                                    ? 'Already have an account? Sign in'
                                    : 'New to TaskMate? Create an account'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
