import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../storage.dart';
import '../theme.dart';

/// Account tab: this device's own Groq + Tavily keys, hidden behind the local
/// password set at sign-up. Entering the password reveals the saved values so
/// they can be checked or updated; the keys themselves are still used for
/// every request whether or not the tab is unlocked — the password only gates
/// *viewing* them here.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _groqController = TextEditingController();
  final _tavilyController = TextEditingController();
  final _unlockController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _showGroq = false;
  bool _showTavily = false;

  bool _loading = true;
  bool _hasKeys = false;
  bool _hasPassword = true; // assume set until _load says otherwise, to avoid a flash of the bootstrap form
  bool _unlocked = false;
  bool _showChangePassword = false;
  String _unlockError = '';
  String _status = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final keys = await Storage.readKeys();
    final hasPassword = await Storage.hasPassword();
    if (!mounted) return;
    setState(() {
      _hasKeys = keys != null;
      _hasPassword = hasPassword;
      _loading = false;
    });
  }

  Future<void> _unlock() async {
    final ok = await Storage.verifyPassword(_unlockController.text);
    if (!ok) {
      setState(() => _unlockError = 'Wrong password.');
      return;
    }
    final keys = await Storage.readKeys();
    setState(() {
      _unlocked = true;
      _unlockError = '';
      if (keys != null) {
        _groqController.text = keys.groq;
        _tavilyController.text = keys.tavily;
      }
    });
  }

  /// Bootstrap path: installs from before the password feature existed have
  /// keys (maybe) but no password hash to check against. Set one now instead
  /// of asking for a password that was never created.
  Future<void> _bootstrapPassword() async {
    final next = _newPasswordController.text;
    if (next.isEmpty || next != _confirmPasswordController.text) {
      setState(() => _status = 'Passwords don\'t match.');
      return;
    }
    await Storage.setPassword(next);
    final keys = await Storage.readKeys();
    _newPasswordController.clear();
    _confirmPasswordController.clear();
    setState(() {
      _hasPassword = true;
      _unlocked = true;
      _status = '';
      if (keys != null) {
        _groqController.text = keys.groq;
        _tavilyController.text = keys.tavily;
      }
    });
  }

  Future<void> _saveKeys() async {
    final groq = _groqController.text.trim();
    final tavily = _tavilyController.text.trim();
    if (groq.isEmpty || tavily.isEmpty) {
      setState(() => _status = 'Both keys are required — ResumeRadar has no server to fall back to.');
      return;
    }
    await Storage.writeKeys(groq, tavily);
    setState(() {
      _hasKeys = true;
      _status = 'Saved.';
    });
  }

  Future<void> _changePassword() async {
    final ok = await Storage.verifyPassword(_currentPasswordController.text);
    if (!ok) {
      setState(() => _status = 'Current password is wrong.');
      return;
    }
    final next = _newPasswordController.text;
    if (next.isEmpty || next != _confirmPasswordController.text) {
      setState(() => _status = 'New passwords don\'t match.');
      return;
    }
    await Storage.setPassword(next);
    _currentPasswordController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();
    setState(() {
      _showChangePassword = false;
      _status = 'Password updated.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _unlocked
                    ? _buildUnlocked()
                    : (_hasPassword ? _buildLocked() : _buildBootstrapPassword()),
              ),
            ),
    );
  }

  Widget _buildBootstrapPassword() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Set a password', style: AppTheme.typewriter(fontSize: 13, color: AppColors.ink)),
        const SizedBox(height: 4),
        Text(
          'This device doesn\'t have one yet — set it now to protect your saved keys '
          'before viewing or changing them.',
          style: AppTheme.serif(fontSize: 12, color: AppColors.faded),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _newPasswordController,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Password'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _confirmPasswordController,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Confirm password'),
        ),
        if (_status.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(_status, style: AppTheme.serif(fontSize: 12, color: AppColors.stamp)),
        ],
        const SizedBox(height: 12),
        FilledButton(onPressed: _bootstrapPassword, child: const Text('Set password')),
      ],
    );
  }

  Widget _buildLocked() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your API keys', style: AppTheme.typewriter(fontSize: 13, color: AppColors.ink)),
        const SizedBox(height: 4),
        Text(
          _hasKeys
              ? 'Saved and in use. Enter your password to view or change them.'
              : 'Not set yet. Enter your password to add them.',
          style: AppTheme.serif(fontSize: 12, color: AppColors.faded),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _unlockController,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Password'),
          onSubmitted: (_) => _unlock(),
        ),
        if (_unlockError.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(_unlockError, style: AppTheme.serif(fontSize: 12, color: AppColors.stamp)),
        ],
        const SizedBox(height: 12),
        FilledButton(onPressed: _unlock, child: const Text('Unlock')),
      ],
    );
  }

  Widget _buildUnlocked() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your API keys', style: AppTheme.typewriter(fontSize: 13, color: AppColors.ink)),
        const SizedBox(height: 4),
        Text(
          'Every request goes straight from this device to Groq and Tavily using these.',
          style: AppTheme.serif(fontSize: 12, color: AppColors.sage),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _groqController,
          obscureText: !_showGroq,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: 'Groq API key',
            hintText: 'gsk_...',
            suffixIcon: IconButton(
              icon: Icon(_showGroq ? Icons.visibility_off : Icons.visibility, size: 18),
              onPressed: () => setState(() => _showGroq = !_showGroq),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, left: 4),
          child: GestureDetector(
            onTap: () => launchUrl(Uri.parse('https://console.groq.com/keys'), mode: LaunchMode.externalApplication),
            child: Text('Get a free Groq key', style: AppTheme.serif(fontSize: 12, color: AppColors.corp)),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _tavilyController,
          obscureText: !_showTavily,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: 'Tavily API key',
            hintText: 'tvly-...',
            suffixIcon: IconButton(
              icon: Icon(_showTavily ? Icons.visibility_off : Icons.visibility, size: 18),
              onPressed: () => setState(() => _showTavily = !_showTavily),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, left: 4),
          child: GestureDetector(
            onTap: () => launchUrl(Uri.parse('https://app.tavily.com/home'), mode: LaunchMode.externalApplication),
            child: Text('Get a free Tavily key', style: AppTheme.serif(fontSize: 12, color: AppColors.corp)),
          ),
        ),
        const SizedBox(height: 14),
        FilledButton(onPressed: _saveKeys, child: Text(_hasKeys ? 'Update keys' : 'Save keys')),
        if (_status.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(_status, style: AppTheme.serif(fontSize: 12, color: AppColors.sage)),
        ],
        const Divider(height: 40),
        TextButton(
          onPressed: () => setState(() => _showChangePassword = !_showChangePassword),
          child: const Text('Change password'),
        ),
        if (_showChangePassword) ...[
          const SizedBox(height: 10),
          TextField(
            controller: _currentPasswordController,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Current password'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _newPasswordController,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'New password'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _confirmPasswordController,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Confirm new password'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: _changePassword, child: const Text('Update password')),
        ],
        const Divider(height: 40),
        Text(
          'ResumeRadar runs entirely on this device. There is no backend server — '
          'résumé parsing, job matching, and outreach drafting all call Groq and '
          'Tavily directly using the keys above.',
          style: AppTheme.serif(fontSize: 12, color: AppColors.faded, height: 1.4),
        ),
      ],
    );
  }
}
