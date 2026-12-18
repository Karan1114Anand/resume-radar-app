import 'package:flutter/material.dart';

import '../storage.dart';
import '../theme.dart';
import '../widgets/logo.dart';

/// Shown once each time the app opens. The saved API keys are encrypted under
/// the password, so nothing can call Groq or Tavily until it is entered.
class UnlockScreen extends StatefulWidget {
  final VoidCallback onUnlocked;
  const UnlockScreen({super.key, required this.onUnlocked});

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen> {
  final _controller = TextEditingController();
  String _error = '';
  bool _busy = false;

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    final ok = await Storage.unlock(_controller.text);
    if (!mounted) return;
    if (ok) {
      widget.onUnlocked();
    } else {
      setState(() {
        _busy = false;
        _error = 'Wrong password.';
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const RadarLogo(size: 56),
                const SizedBox(height: 12),
                Text('ResumeRadar', style: AppTheme.typewriter(fontSize: 22, color: AppColors.ink)),
                const SizedBox(height: 4),
                Text('Enter your password to unlock your keys.',
                    style: AppTheme.serif(fontSize: 13, color: AppColors.faded)),
                const SizedBox(height: 28),
                TextField(
                  controller: _controller,
                  obscureText: true,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Password'),
                  onSubmitted: (_) => _submit(),
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(_error, style: AppTheme.serif(fontSize: 12, color: AppColors.stamp)),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Text(_busy ? 'Unlocking…' : 'Unlock'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
