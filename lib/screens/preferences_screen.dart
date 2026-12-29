import 'package:flutter/material.dart';

import '../models.dart';
import '../services/job_profiles_data.dart';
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
  static const _maxFields = 4;

  /// Ids (or typed names) of the picked fields. Empty means auto-detect.
  final List<String> _fields = [];
  final _fieldController = TextEditingController();
  final _cityFocus = FocusNode();
  String _postedWithin = 'month';
  bool _allCities = false;
  bool _allFields = false;

  @override
  void dispose() {
    _cityController.dispose();
    _fieldController.dispose();
    _cityFocus.dispose();
    super.dispose();
  }

  void _addCity(String value) {
    final city = value.trim();
    if (city.isNotEmpty && !_locations.any((l) => l.toLowerCase() == city.toLowerCase())) {
      setState(() => _locations.add(city));
    }
    _cityController.clear();
  }

  void _addField(String value) {
    final typed = value.trim();
    // Typing a listed field's name picks that chip.
    final id = getJobProfile(typed)?.id;
    if (id != null && !_fields.contains(id) && _fields.length < _maxFields) {
      setState(() => _fields.add(id));
    }
    _fieldController.clear();
  }

  void _findJobs() {
    _addField(_fieldController.text);
    // A city typed but not yet entered still counts.
    _addCity(_cityController.text);
    if (_locations.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          profile: widget.profile,
          locations: List.of(_locations),
          jobType: _jobType,
          fields: List.of(_fields),
          postedWithin: _postedWithin,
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
              RawAutocomplete<String>(
                textEditingController: _cityController,
                focusNode: _cityFocus,
                optionsBuilder: (value) {
                  final typed = value.text.trim().toLowerCase();
                  if (typed.isEmpty) return const [];
                  return citySuggestions.where((c) => c.toLowerCase().startsWith(typed) && !_locations.contains(c));
                },
                onSelected: _addCity,
                fieldViewBuilder: (context, controller, focusNode, _) => TextField(
                  key: const Key('city-input'),
                  controller: controller,
                  focusNode: focusNode,
                  decoration: const InputDecoration(hintText: 'Type any city or country', isDense: true),
                  onChanged: (_) => setState(() {}),
                  // Enter adds exactly what was typed, not the first suggestion.
                  onSubmitted: _addCity,
                ),
                optionsViewBuilder: (context, onSelected, options) => Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 4,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 220, maxWidth: 320),
                      child: ListView(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        children: options
                            .map((c) => ListTile(dense: true, title: Text(c), onTap: () => onSelected(c)))
                            .toList(),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in quickCities.where((c) => !_locations.contains(c)).take(_allCities ? quickCities.length : 8))
                    ActionChip(label: Text('+ $c'), onPressed: () => _addCity(c)),
                  TextButton(
                    onPressed: () => setState(() => _allCities = !_allCities),
                    child: Text(_allCities ? 'Fewer cities' : 'More cities'),
                  ),
                ],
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
              Text('Pick up to $_maxFields. Auto-detect reads it off your résumé.',
                  style: AppTheme.serif(fontSize: 12, color: AppColors.faded)),
              const SizedBox(height: 8),
              TextField(
                key: const Key('field-input'),
                controller: _fieldController,
                enabled: _fields.length < _maxFields,
                decoration: const InputDecoration(hintText: 'Type your own and press enter', isDense: true),
                onSubmitted: _addField,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  // Folded: the first few, plus whatever is picked.
                  for (final (i, e) in {
                    ...jobProfiles,
                    for (final f in _fields)
                      if (!jobProfiles.containsKey(f)) f: f,
                  }.entries.indexed)
                    if (_allFields || i < 9 || _fields.contains(e.key))
                      FilterChip(
                        label: Text(e.value),
                        selected: e.key == auto ? _fields.isEmpty : _fields.contains(e.key),
                        // At the limit only picked chips (and Auto) still respond.
                        onSelected: e.key != auto && !_fields.contains(e.key) && _fields.length >= _maxFields
                            ? null
                            : (on) => setState(() {
                                  if (e.key == auto) {
                                    _fields.clear();
                                  } else if (on) {
                                    _fields.add(e.key);
                                  } else {
                                    _fields.remove(e.key);
                                  }
                                }),
                      ),
                  TextButton(
                    onPressed: () => setState(() => _allFields = !_allFields),
                    child: Text(_allFields ? 'Fewer fields' : 'More fields'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Posted within', style: AppTheme.typewriter(fontSize: 13, color: AppColors.ink)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: postedWindows.entries.map((e) => ButtonSegment(value: e.key, label: Text(e.value))).toList(),
                showSelectedIcon: false, // keeps 'Past month' on one line
                selected: {_postedWithin},
                onSelectionChanged: (s) => setState(() => _postedWithin = s.first),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _locations.isEmpty && _cityController.text.trim().isEmpty ? null : _findJobs,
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
