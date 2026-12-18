import 'package:flutter/material.dart';

import '../models.dart';
import '../storage.dart';
import '../theme.dart';
import '../widgets/profile_summary_card.dart';
import 'preferences_screen.dart';

/// Profile tab: personal details (name, email, phone, role actively looking
/// for) plus the locally saved résumé — both local-only, reusable across
/// sessions without re-parsing a PDF or spending another LLM call.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _roleController = TextEditingController();

  ResumeProfile? _resume;
  bool _loading = true;
  String _personalStatus = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final info = await Storage.readPersonalInfo();
    final resume = await Storage.readSavedProfile();
    if (!mounted) return;
    setState(() {
      _nameController.text = info.name;
      _emailController.text = info.email;
      _phoneController.text = info.phone;
      _roleController.text = info.roleLookingFor;
      _resume = resume;
      _loading = false;
    });
  }

  Future<void> _savePersonalInfo() async {
    await Storage.writePersonalInfo(PersonalInfo(
      name: _nameController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      roleLookingFor: _roleController.text,
    ));
    if (mounted) setState(() => _personalStatus = 'Saved.');
  }

  Future<void> _forgetResume() async {
    await Storage.clearSavedProfile();
    if (mounted) setState(() => _resume = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Personal details', style: AppTheme.typewriter(fontSize: 13, color: AppColors.ink)),
                    const SizedBox(height: 4),
                    Text('Kept on this device only.', style: AppTheme.serif(fontSize: 12, color: AppColors.faded)),
                    const SizedBox(height: 14),
                    TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'Name')),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _emailController,
                      decoration: const InputDecoration(labelText: 'Email'),
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _phoneController,
                      decoration: const InputDecoration(labelText: 'Contact number'),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _roleController,
                      decoration: const InputDecoration(labelText: 'Role actively looking for', hintText: 'e.g. Backend Engineer'),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _savePersonalInfo, child: const Text('Save details')),
                    if (_personalStatus.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(_personalStatus, style: AppTheme.serif(fontSize: 12, color: AppColors.sage)),
                    ],
                    const Divider(height: 40),
                    Text('Saved résumé', style: AppTheme.typewriter(fontSize: 13, color: AppColors.ink)),
                    const SizedBox(height: 10),
                    if (_resume == null) _buildEmptyResume() else _buildResume(_resume!),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildEmptyResume() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.ink.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.folder_off_outlined, size: 28, color: AppColors.faded),
          const SizedBox(height: 10),
          Text('No résumé saved yet', style: AppTheme.typewriter(fontSize: 13, color: AppColors.ink)),
          const SizedBox(height: 6),
          Text(
            'Upload a résumé from the Home tab, then tap "Save profile to this '
            'device" on the confirm step. It\'ll show up here for next time.',
            style: AppTheme.serif(fontSize: 12, color: AppColors.faded, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildResume(ResumeProfile resume) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProfileSummaryCard(profile: resume),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            icon: const Icon(Icons.search, size: 18),
            label: const Text('Find jobs with this résumé'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => PreferencesScreen(profile: resume)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Forget this résumé'),
            onPressed: _forgetResume,
          ),
        ),
      ],
    );
  }
}
