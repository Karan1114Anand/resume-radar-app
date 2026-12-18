import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../api_client.dart';
import '../models.dart';
import '../storage.dart';
import '../theme.dart';
import '../widgets/logo.dart';
import '../widgets/profile_summary_card.dart';
import 'preferences_screen.dart';

enum _Step { upload, confirm }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _api = ApiClient();
  _Step _step = _Step.upload;

  PlatformFile? _file;
  bool _parsing = false;
  String _uploadError = '';

  ResumeProfile? _profile;
  bool _savedLocally = false;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _file = result.files.first;
        _uploadError = '';
      });
    }
  }

  Future<void> _analyze() async {
    final file = _file;
    if (file == null || file.bytes == null) return;
    setState(() {
      _parsing = true;
      _uploadError = '';
    });
    try {
      final profile = await _api.parseResume(file.bytes!, file.name);
      setState(() {
        _profile = profile;
        _step = _Step.confirm;
        _savedLocally = false;
      });
    } catch (e) {
      setState(() => _uploadError = e is ApiException ? e.message : "We couldn't read that resume. Please try another PDF.");
    } finally {
      setState(() => _parsing = false);
    }
  }

  Future<void> _saveLocally() async {
    final profile = _profile;
    if (profile == null) return;
    await Storage.writeSavedProfile(profile);
    if (mounted) setState(() => _savedLocally = true);
  }

  void _continueToPreferences() {
    final profile = _profile;
    if (profile == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PreferencesScreen(profile: profile)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            RadarLogo(size: 22),
            SizedBox(width: 8),
            Text('ResumeRadar'),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_step == _Step.upload) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.stamp.withValues(alpha: 0.6), width: 1.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: Text(
                    'INTER-OFFICE MEMO · FROM: RADAR · RE: YOUR CAREER',
                    style: AppTheme.typewriter(fontSize: 9, color: AppColors.stamp, letterSpacing: 1.2),
                  ),
                ),
                const SizedBox(height: 14),
                Text('Upload your résumé.', style: AppTheme.typewriter(fontSize: 24, color: AppColors.ink)),
                Container(
                  color: AppColors.highlight.withValues(alpha: 0.6),
                  child: Text('Radar finds the rest.', style: AppTheme.typewriter(fontSize: 24, color: AppColors.ink)),
                ),
                const SizedBox(height: 10),
                Text(
                  'Hand one PDF to the front desk and walk away with ten matched roles, '
                  'a hiring contact for each, and an outreach email ready to send.',
                  style: AppTheme.serif(fontSize: 13, color: AppColors.faded, height: 1.4),
                ),
                const SizedBox(height: 20),
              ],
              _Stepper(step: _step),
              const SizedBox(height: 20),
              if (_step == _Step.upload) _buildUpload(),
              if (_step == _Step.confirm && _profile != null) _buildConfirm(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUpload() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: _parsing ? null : _pickFile,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.ink.withValues(alpha: 0.4)),
              borderRadius: BorderRadius.circular(4),
              color: AppColors.cream,
            ),
            child: Column(
              children: [
                const Icon(Icons.upload_file, size: 34, color: AppColors.corp),
                const SizedBox(height: 10),
                Text(
                  _file?.name ?? 'Tap to choose a PDF résumé',
                  textAlign: TextAlign.center,
                  style: AppTheme.serif(fontSize: 13, color: AppColors.ink),
                ),
              ],
            ),
          ),
        ),
        if (_uploadError.isNotEmpty) ...[
          const SizedBox(height: 10),
          _ErrorNote(message: _uploadError),
        ],
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: (_file == null || _parsing) ? null : _analyze,
            child: _parsing
                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Analyze résumé'),
          ),
        ),
        const SizedBox(height: 28),
        const Row(
          children: [
            Expanded(child: _HowItWorks(icon: Icons.desktop_windows, n: 1, title: 'Reception', body: 'Files your skills, experience, and education from the PDF.')),
          ],
        ),
        const SizedBox(height: 10),
        const Row(
          children: [
            Expanded(child: _HowItWorks(icon: Icons.call, n: 2, title: 'Sales', body: 'Live search finds real openings and scores each one.')),
          ],
        ),
        const SizedBox(height: 10),
        const Row(
          children: [
            Expanded(child: _HowItWorks(icon: Icons.coffee, n: 3, title: 'The Corner Office', body: 'A tailored outreach email plus a hiring contact, drafted for you.')),
          ],
        ),
      ],
    );
  }

  Widget _buildConfirm() {
    final p = _profile!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Reception filed this from your résumé. Everything check out?',
            style: AppTheme.serif(fontSize: 13, color: AppColors.faded)),
        const SizedBox(height: 12),
        ProfileSummaryCard(profile: p),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _savedLocally ? null : _saveLocally,
          icon: Icon(_savedLocally ? Icons.check : Icons.save_outlined, size: 16),
          label: Text(_savedLocally ? 'Saved to this device' : 'Save profile to this device'),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() {
                  _step = _Step.upload;
                  _profile = null;
                  _file = null;
                }),
                child: const Text('Re-file'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: _continueToPreferences,
                child: const Text('Looks good, continue'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  final _Step step;
  const _Stepper({required this.step});

  @override
  Widget build(BuildContext context) {
    const labels = ['Upload', 'Confirm'];
    final active = _Step.values.indexOf(step);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(labels.length * 2 - 1, (i) {
        if (i.isOdd) {
          return Container(width: 24, height: 1, color: AppColors.ink.withValues(alpha: 0.3));
        }
        final idx = i ~/ 2;
        final done = idx < active;
        final isActive = idx == active;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: done
                    ? AppColors.sage.withValues(alpha: 0.2)
                    : isActive
                        ? AppColors.corp
                        : AppColors.parchment,
                child: done
                    ? const Icon(Icons.check, size: 14, color: AppColors.sage)
                    : Text('${idx + 1}',
                        style: AppTheme.typewriter(fontSize: 11, color: isActive ? AppColors.cream : AppColors.faded)),
              ),
              const SizedBox(height: 4),
              Text(labels[idx], style: AppTheme.typewriter(fontSize: 10, color: AppColors.faded)),
            ],
          ),
        );
      }),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  final IconData icon;
  final int n;
  final String title;
  final String body;
  const _HowItWorks({required this.icon, required this.n, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cream,
        border: Border.all(color: AppColors.ink.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.parchment,
              border: Border.all(color: AppColors.ink.withValues(alpha: 0.3)),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Icon(icon, size: 18, color: AppColors.corp),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$n. $title', style: AppTheme.typewriter(fontSize: 12, color: AppColors.ink)),
                const SizedBox(height: 3),
                Text(body, style: AppTheme.serif(fontSize: 12, color: AppColors.faded, height: 1.3)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorNote extends StatelessWidget {
  final String message;
  const _ErrorNote({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.stamp.withValues(alpha: 0.08),
        border: Border.all(color: AppColors.stamp.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: AppColors.stamp, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: AppTheme.serif(fontSize: 13, color: AppColors.ink))),
        ],
      ),
    );
  }
}
