import 'package:flutter/material.dart';

import '../models.dart';
import '../storage.dart';
import '../theme.dart';
import '../widgets/job_card.dart';

/// Jobs bookmarked from any search results list (via the bookmark icon on
/// JobCard). Local-only, persists across searches so a good match isn't lost
/// once a new search overwrites the in-memory results list.
class SavedJobsScreen extends StatefulWidget {
  const SavedJobsScreen({super.key});

  @override
  State<SavedJobsScreen> createState() => _SavedJobsScreenState();
}

class _SavedJobsScreenState extends State<SavedJobsScreen> {
  List<Job>? _jobs;
  ResumeProfile? _profile;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final jobs = await Storage.readSavedJobs();
    final profile = await Storage.readSavedProfile();
    if (!mounted) return;
    setState(() {
      _jobs = jobs;
      _profile = profile;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved Jobs')),
      body: SafeArea(
        child: _jobs == null
            ? const Center(child: CircularProgressIndicator())
            : _jobs!.isEmpty
                ? _buildEmpty()
                : _buildList(_jobs!),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bookmark_border, size: 40, color: AppColors.faded),
            const SizedBox(height: 14),
            Text('No jobs saved yet', style: AppTheme.typewriter(fontSize: 14, color: AppColors.ink)),
            const SizedBox(height: 8),
            Text(
              'Tap the bookmark icon on a job in your search results to keep it '
              'here — even after a new search replaces that results list.',
              textAlign: TextAlign.center,
              style: AppTheme.serif(fontSize: 13, color: AppColors.faded, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<Job> jobs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_profile == null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.highlight.withValues(alpha: 0.25),
              border: Border.all(color: AppColors.ink.withValues(alpha: 0.2)),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'Save a résumé profile (Profile tab) to draft outreach emails from here.',
              style: AppTheme.serif(fontSize: 12, color: AppColors.ink),
            ),
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: jobs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) => JobCard(
              job: jobs[i],
              profile: _profile,
              onSavedChanged: (saved) {
                if (!saved) setState(() => _jobs = [...jobs]..removeAt(i));
              },
            ),
          ),
        ),
      ],
    );
  }
}
