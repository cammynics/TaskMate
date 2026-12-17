import 'package:flutter/material.dart';
import 'package:taskmate_mobile/models/user.dart';
import 'package:taskmate_mobile/services/api_client.dart';
import 'package:taskmate_mobile/services/taskmate_api.dart';
import 'package:taskmate_mobile/theme/app_theme.dart';
import 'package:taskmate_mobile/widgets/common.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.api,
    required this.onSignOut,
    super.key,
  });

  final TaskMateApi api;
  final Future<void> Function() onSignOut;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profileKey = GlobalKey<FormState>();
  final _passwordKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _currentPassword = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  UserProfile? _user;
  bool _loading = true;
  bool _savingProfile = false;
  bool _savingPassword = false;
  bool _signingOut = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _fullName.dispose();
    _username.dispose();
    _email.dispose();
    _currentPassword.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final user = await widget.api.profile();
      if (mounted) {
        setState(() {
          _user = user;
          _fullName.text = user.fullName;
          _username.text = user.username;
          _email.text = user.email;
        });
      }
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    if (!_profileKey.currentState!.validate()) return;
    setState(() => _savingProfile = true);
    try {
      final updated = await widget.api.updateProfile({
        'fullname': _fullName.text.trim(),
        'username': _username.text.trim(),
        'email': _email.text.trim(),
      });
      if (mounted) {
        setState(() => _user = updated);
        showMessage(context, 'Profile updated.');
      }
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _changePassword() async {
    if (!_passwordKey.currentState!.validate()) return;
    setState(() => _savingPassword = true);
    try {
      await widget.api.changePassword(
        currentPassword: _currentPassword.text,
        password: _password.text,
        confirmPassword: _confirm.text,
      );
      _currentPassword.clear();
      _password.clear();
      _confirm.clear();
      if (mounted) showMessage(context, 'Password changed.');
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _savingPassword = false);
    }
  }

  Future<void> _logout() async {
    if (!await confirmAction(
      context,
      title: 'Sign out?',
      message: 'You can sign back in at any time.',
      action: 'Sign out',
    )) {
      return;
    }
    setState(() => _signingOut = true);
    try {
      await widget.onSignOut();
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.toString(), error: true);
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _user == null) return loadingView();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
      children: [
        if (_user != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 27,
                    backgroundColor: const Color(0xFFF0F1FF),
                    foregroundColor: AppTheme.primary,
                    child: Text(
                      _user!.fullName.isEmpty
                          ? 'U'
                          : _user!.fullName[0].toUpperCase(),
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_user!.fullName,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 16)),
                        Text('@${_user!.username}',
                            style: const TextStyle(color: AppTheme.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 13),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(17),
            child: Form(
              key: _profileKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Personal details',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _fullName,
                    maxLength: 100,
                    decoration: const InputDecoration(labelText: 'Full name'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter your name'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _username,
                    maxLength: 50,
                    autocorrect: false,
                    decoration: const InputDecoration(labelText: 'Username'),
                    validator: (value) => RegExp(r'^[A-Za-z0-9_.-]{3,50}$')
                            .hasMatch(value?.trim() ?? '')
                        ? null
                        : 'Enter a valid username',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _email,
                    maxLength: 100,
                    keyboardType: TextInputType.emailAddress,
                    decoration:
                        const InputDecoration(labelText: 'Email address'),
                    validator: (value) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(value?.trim() ?? '')
                        ? null
                        : 'Enter a valid email address',
                  ),
                  if (_user?.createdAt != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 13),
                      child: Text(
                        'Member since ${formatDate(_user!.createdAt, pattern: 'MMMM d, yyyy')}',
                        style: const TextStyle(color: AppTheme.muted),
                      ),
                    ),
                  FilledButton(
                    onPressed: _savingProfile ? null : _saveProfile,
                    child: _savingProfile
                        ? const CircularProgressIndicator()
                        : const Text('Save profile'),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 13),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(17),
            child: Form(
              key: _passwordKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Change password',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _currentPassword,
                    obscureText: true,
                    decoration:
                        const InputDecoration(labelText: 'Current password'),
                    validator: (value) =>
                        value == null || value.isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration:
                        const InputDecoration(labelText: 'New password'),
                    validator: (value) => value == null || value.length < 8
                        ? 'Use at least 8 characters'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _confirm,
                    obscureText: true,
                    decoration: const InputDecoration(
                        labelText: 'Confirm new password'),
                    validator: (value) => value != _password.text
                        ? 'Passwords do not match'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _savingPassword ? null : _changePassword,
                    child: _savingPassword
                        ? const CircularProgressIndicator()
                        : const Text('Update password'),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: _signingOut ? null : _logout,
          icon: const Icon(Icons.logout_rounded),
          label: Text(_signingOut ? 'Signing out...' : 'Sign out'),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFD75C6A),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    );
  }
}
