import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import 'results_screen.dart';

class PreferencesScreen extends StatefulWidget {
  final ResumeProfile profile;
  const PreferencesScreen({super.key, required this.profile});

  @override
  State<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends State<PreferencesScreen> {
  final List<String> _locations = ['Remote'];
  final _cityController = TextEditingController();
  String _jobType = 'Both';
  String _jobProfile = 'Auto';

  void _addCity(String value) {
    final city = value.trim();
    if (city.isNotEmpty && !_locations.any((l) => l.toLowerCase() == city.toLowerCase())) {
      setState(() => _locations.add(city));
    }
    _cityController.clear();
  }

  void _findJobs() {
    if (_locations.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          profile: widget.profile,
          locations: List.of(_locations),
          jobType: _jobType,
          jobProfile: _jobProfile,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preferences')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Where do you want to work?', style: AppTheme.typewriter(fontSize: 13, color: AppColors.ink)),
              Text('Add one or more cities, or keep Remote.',
                  style: AppTheme.serif(fontSize: 12, color: AppColors.faded)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _locations
                    .map((loc) => InputChip(
                          label: Text(loc),
                          onDeleted: () => setState(() => _locations.remove(loc)),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _cityController,
                decoration: const InputDecoration(hintText: 'Type a city and press enter', isDense: true),
                onSubmitted: _addCity,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: quickCities
                    .where((c) => !_locations.contains(c))
                    .map((c) => ActionChip(label: Text('+ $c'), onPressed: () => _addCity(c)))
                    .toList(),
              ),
              const SizedBox(height: 24),
              Text('Job type', style: AppTheme.typewriter(fontSize: 13, color: AppColors.ink)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: jobTypes.map((t) => ButtonSegment(value: t, label: Text(t))).toList(),
                selected: {_jobType},
                onSelectionChanged: (s) => setState(() => _jobType = s.first),
              ),
              const SizedBox(height: 24),
              Text('Field of work', style: AppTheme.typewriter(fontSize: 13, color: AppColors.ink)),
              Text('Narrows the search to one discipline. Auto-detect reads it off your résumé.',
                  style: AppTheme.serif(fontSize: 12, color: AppColors.faded)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: jobProfiles.entries
                    .map((e) => ChoiceChip(
                          label: Text(e.value),
                          selected: _jobProfile == e.key,
                          onSelected: (_) => setState(() => _jobProfile = e.key),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _locations.isEmpty ? null : _findJobs,
                  child: const Text('Find matching jobs'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
