import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../storage.dart';
import '../theme.dart';
import '../widgets/logo.dart';

/// First-run "sign up" screen: collects the visitor's own Groq + Tavily keys
/// plus a local password. ResumeRadar has no backend of its own — every
/// request goes straight from this device to Groq/Tavily with these keys, so
/// both are required. The password never leaves this screen in plaintext
/// once set. It encrypts the saved keys on this device and is asked for once
/// each time the app is opened.
class OnboardingScreen extends StatefulWidget {
  final VoidCallback onDone;
  const OnboardingScreen({super.key, required this.onDone});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _groqController = TextEditingController();
  final _tavilyController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  String _error = '';
  bool _saving = false;
  bool _showGroq = false;
  bool _showTavily = false;

  Future<void> _save() async {
    final groq = _groqController.text.trim();
    final tavily = _tavilyController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmController.text;

    if (groq.isEmpty || tavily.isEmpty) {
      setState(() => _error = 'Both keys are required — Groq for text, Tavily for search.');
      return;
    }
    if (password.isEmpty) {
      setState(() => _error = 'Choose a password — it protects your saved keys from anyone else '
          'who picks up this phone.');
      return;
    }
    if (password != confirm) {
      setState(() => _error = 'Passwords don\'t match.');
      return;
    }

    setState(() => _saving = true);
    await Storage.setPassword(password);
    await Storage.writeKeys(groq, tavily);
    await Storage.markOnboarded();
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    const RadarLogo(size: 56),
                    const SizedBox(height: 12),
                    Text('ResumeRadar', style: AppTheme.typewriter(fontSize: 22, color: AppColors.ink)),
                    const SizedBox(height: 4),
                    Text('Upload your résumé. Radar finds the rest.',
                        style: AppTheme.serif(fontSize: 13, color: AppColors.faded)),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Text('— Sign up —',
                  style: AppTheme.typewriter(fontSize: 12, color: AppColors.faded, letterSpacing: 2)),
              const SizedBox(height: 6),
              Text(
                'ResumeRadar has no server of its own — it talks to Groq (text) and '
                'Tavily (search) directly from this phone, using your own free keys. '
                'Everything below stays on this device.',
                style: AppTheme.serif(fontSize: 13, color: AppColors.ink, height: 1.4),
              ),
              const SizedBox(height: 20),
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
              const SizedBox(height: 14),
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
              const SizedBox(height: 20),
              Text('Local password', style: AppTheme.typewriter(fontSize: 12, color: AppColors.ink)),
              const SizedBox(height: 2),
              Text(
                'Only used on this device. It encrypts your saved keys, and you enter it '
                'once each time you open the app.',
                style: AppTheme.serif(fontSize: 12, color: AppColors.faded),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _confirmController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Confirm password'),
              ),
              if (_error.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(_error, style: AppTheme.serif(fontSize: 12, color: AppColors.stamp)),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Save and continue'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
