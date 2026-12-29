import 'package:flutter/material.dart';

import '../api_client.dart';
import '../models.dart';
import '../widgets/job_card.dart';

class ResultsScreen extends StatefulWidget {
  final ResumeProfile profile;
  final List<String> locations;
  final String jobType;
  /// Field-of-work ids or typed names. Empty means auto-detect.
  final List<String> fields;
  final String postedWithin;

  /// Lets tests supply a fake client; the app always uses the default.
  final ApiClient? api;

  const ResultsScreen({
    super.key,
    required this.profile,
    required this.locations,
    required this.jobType,
    this.fields = const [],
    this.postedWithin = 'month',
    this.api,
  });

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  late final ApiClient _api = widget.api ?? ApiClient();
  bool _loading = true;
  bool _notFound = false;
  String _error = '';
  List<Job>? _jobs;

  int _minScore = 0;
  String _workMode = 'all';
  String _location = 'all';

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      _loading = true;
      _error = '';
      _notFound = false;
    });
    try {
      final jobs = await _api.matchJobs(
        widget.profile,
        widget.locations,
        widget.jobType,
        fields: widget.fields,
        postedWithin: widget.postedWithin,
      );
      setState(() => _jobs = jobs);
    } catch (e) {
      if (e is ApiException && e.statusCode == 404) {
        setState(() => _notFound = true);
      } else {
        setState(() => _error = e is ApiException ? e.message : 'Job matching failed. Please try again.');
      }
    } finally {
      setState(() => _loading = false);
    }
  }

  List<Job> get _filtered {
    final jobs = _jobs ?? [];
    return jobs.where((j) {
      if (j.matchScore < _minScore) return false;
      if (_workMode != 'all' && j.workMode.toLowerCase() != _workMode) return false;
      if (_location != 'all' && !j.location.toLowerCase().contains(_location.toLowerCase())) return false;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your matches'),
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Working the phones…'),
          ],
        ),
      );
    }

    if (_notFound) {
      return _EmptyState(
        icon: Icons.search_off,
        title: 'Slow news day',
        body: 'Nothing recent came back. Go back and widen "Posted within", add locations, or switch the job type to "Both".',
        onRetry: _run,
      );
    }

    if (_error.isNotEmpty) {
      return _EmptyState(
        icon: Icons.error_outline,
        title: 'Job matching failed',
        body: _error,
        onRetry: _run,
      );
    }

    final filtered = _filtered;
    final jobs = _jobs ?? [];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Text(
            '${jobs.length} roles for ${widget.jobType.toLowerCase()} · ${widget.locations.join(", ")}'
            '${widget.fields.isEmpty ? '' : ' · ${widget.fields.map((f) => jobProfiles[f] ?? f).join(', ')}'}',
            style: const TextStyle(color: Colors.black54, fontSize: 13),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: _FilterBar(
            minScore: _minScore,
            workMode: _workMode,
            location: _location,
            locations: widget.locations,
            resultCount: filtered.length,
            totalCount: jobs.length,
            onChanged: (minScore, workMode, location) => setState(() {
              _minScore = minScore;
              _workMode = workMode;
              _location = location;
            }),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Nothing matches these filters. Loosen the score or work mode.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54, fontStyle: FontStyle.italic),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => JobCard(job: filtered[i], profile: widget.profile),
                ),
        ),
      ],
    );
  }
}

class _FilterBar extends StatelessWidget {
  final int minScore;
  final String workMode;
  final String location;
  final List<String> locations;
  final int resultCount;
  final int totalCount;
  final void Function(int minScore, String workMode, String location) onChanged;

  const _FilterBar({
    required this.minScore,
    required this.workMode,
    required this.location,
    required this.locations,
    required this.resultCount,
    required this.totalCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Showing $resultCount of $totalCount', style: const TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: minScore,
                isDense: true,
                decoration: const InputDecoration(labelText: 'Min score', isDense: true, border: OutlineInputBorder()),
                items: [0, 50, 70, 85].map((v) => DropdownMenuItem(value: v, child: Text('$v+'))).toList(),
                onChanged: (v) => onChanged(v ?? 0, workMode, location),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: workMode,
                isDense: true,
                decoration: const InputDecoration(labelText: 'Work mode', isDense: true, border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All')),
                  DropdownMenuItem(value: 'remote', child: Text('Remote')),
                  DropdownMenuItem(value: 'hybrid', child: Text('Hybrid')),
                  DropdownMenuItem(value: 'on-site', child: Text('Onsite')),
                ],
                onChanged: (v) => onChanged(minScore, v ?? 'all', location),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: location,
          isDense: true,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Location', isDense: true, border: OutlineInputBorder()),
          items: [
            const DropdownMenuItem(value: 'all', child: Text('All locations')),
            ...locations.map((l) => DropdownMenuItem(value: l, child: Text(l))),
          ],
          onChanged: (v) => onChanged(minScore, workMode, v ?? 'all'),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onRetry;

  const _EmptyState({required this.icon, required this.title, required this.body, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: Colors.black38),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 6),
            Text(body, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 16),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Retry')),
                const SizedBox(width: 10),
                TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Start over')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
