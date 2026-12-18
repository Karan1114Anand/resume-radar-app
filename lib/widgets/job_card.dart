import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api_client.dart';
import '../models.dart';
import '../storage.dart';
import '../theme.dart';

class JobCard extends StatefulWidget {
  final Job job;
  /// Needed only to draft outreach (name/email/phone go into the email).
  /// Null on the Saved Jobs tab when no résumé profile has been saved yet —
  /// the card still shows and can be un-saved, just without an outreach option.
  final ResumeProfile? profile;
  /// Fired right after a save/unsave toggle, e.g. so a list showing only
  /// saved jobs can remove this card immediately instead of waiting for the
  /// screen to be revisited.
  final ValueChanged<bool>? onSavedChanged;

  const JobCard({super.key, required this.job, required this.profile, this.onSavedChanged});

  @override
  State<JobCard> createState() => _JobCardState();
}

class _JobCardState extends State<JobCard> {
  final _api = ApiClient();
  bool _open = false;
  bool _saved = false;

  Contact? _contact;
  GeneratedEmail? _email;
  bool _drafting = false;
  String _draftError = '';
  bool _regenerating = false;
  String _emailError = '';

  bool get _hasDraft => _email != null;

  @override
  void initState() {
    super.initState();
    Storage.isJobSaved(widget.job.key).then((v) {
      if (mounted) setState(() => _saved = v);
    });
  }

  Future<void> _toggleSaved() async {
    if (_saved) {
      await Storage.removeSavedJob(widget.job.key);
    } else {
      await Storage.saveJob(widget.job);
    }
    if (mounted) setState(() => _saved = !_saved);
    widget.onSavedChanged?.call(_saved);
  }

  Future<void> _draft() async {
    final profile = widget.profile;
    if (profile == null) return;
    setState(() {
      _drafting = true;
      _draftError = '';
    });
    try {
      final result = await _api.draftOutreach(profile, widget.job);
      setState(() {
        _contact = result.contact;
        _email = result.email;
      });
    } catch (e) {
      setState(() => _draftError = e is ApiException ? e.message : 'Could not draft your outreach. Please try again.');
    } finally {
      setState(() => _drafting = false);
    }
  }

  Future<void> _regenerate() async {
    final profile = widget.profile;
    if (profile == null) return;
    setState(() {
      _regenerating = true;
      _emailError = '';
    });
    try {
      final next = await _api.generateEmail(profile, widget.job, _contact ?? Contact(found: false));
      setState(() => _email = next);
    } catch (e) {
      setState(() => _emailError = e is ApiException ? e.message : 'Could not redraft the email.');
    } finally {
      setState(() => _regenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(job.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            _ScoreBadge(score: job.matchScore),
                            if (_hasDraft)
                              const Chip(
                                label: Text('Draft ready', style: TextStyle(fontSize: 10)),
                                avatar: Icon(Icons.mail, size: 12),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            _MetaItem(icon: Icons.business, text: job.company),
                            if (job.location.isNotEmpty) _MetaItem(icon: Icons.place, text: job.location),
                            if (job.workMode.isNotEmpty) _MetaItem(icon: Icons.desktop_windows, text: job.workMode),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(job.matchReason, style: const TextStyle(fontSize: 13, color: Colors.black87)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(_saved ? Icons.bookmark : Icons.bookmark_border, color: AppColors.corp),
                    tooltip: _saved ? 'Remove from Saved Jobs' : 'Save this job',
                    onPressed: _toggleSaved,
                    visualDensity: VisualDensity.compact,
                  ),
                  Icon(_open ? Icons.expand_less : Icons.expand_more, color: Colors.black45),
                ],
              ),
            ),
          ),
          if (_open)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.02),
                border: const Border(top: BorderSide(color: Colors.black12)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (job.url.isNotEmpty && (job.url.startsWith('http://') || job.url.startsWith('https://')))
                    TextButton.icon(
                      onPressed: () => launchUrl(Uri.parse(job.url), mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('View job listing'),
                    ),
                  if (widget.profile == null && !_hasDraft)
                    const Text(
                      'Save a résumé profile (Profile tab) to draft outreach for this job.',
                      style: TextStyle(fontSize: 13, color: Colors.black54, fontStyle: FontStyle.italic),
                    ),
                  if (widget.profile != null && !_hasDraft && !_drafting) ...[
                    const Text(
                      'Ready to reach out? Radar will find a hiring contact and draft an email in your voice.',
                      style: TextStyle(fontSize: 13, color: Colors.black54),
                    ),
                    if (_draftError.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(_draftError, style: const TextStyle(color: Colors.red, fontSize: 12)),
                    ],
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: _draft,
                      icon: const Icon(Icons.mail_outline, size: 16),
                      label: const Text('Draft my outreach'),
                    ),
                  ],
                  if (_drafting || _hasDraft) ...[
                    const SizedBox(height: 4),
                    const Text('Hiring contact', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    _ContactView(contact: _contact, loading: _drafting),
                    const SizedBox(height: 14),
                    const Text('Your outreach email', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 6),
                    _EmailView(
                      email: _email,
                      loading: _drafting,
                      regenerating: _regenerating,
                      error: _emailError,
                      onRegenerate: _regenerate,
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  final int score;
  const _ScoreBadge({required this.score});

  @override
  Widget build(BuildContext context) {
    final color = score >= 80
        ? Colors.green
        : score >= 60
            ? Colors.orange
            : Colors.grey;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text('$score% match', style: TextStyle(color: color.shade800, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MetaItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.black45),
        const SizedBox(width: 3),
        Text(text, style: const TextStyle(fontSize: 12, color: Colors.black54)),
      ],
    );
  }
}

class _ContactView extends StatelessWidget {
  final Contact? contact;
  final bool loading;
  const _ContactView({required this.contact, required this.loading});

  @override
  Widget build(BuildContext context) {
    if (loading && contact == null) {
      return const _SkeletonBox(height: 60);
    }
    if (contact == null || !contact!.found) {
      return const Text('No confident contact found for this role.', style: TextStyle(fontSize: 13, color: Colors.black54, fontStyle: FontStyle.italic));
    }
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black12), borderRadius: BorderRadius.circular(4)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(contact!.name ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          if (contact!.title != null) Text(contact!.title!, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          if (contact!.email != null) Text(contact!.email!, style: const TextStyle(fontSize: 12)),
          if (contact!.linkedinUrl != null)
            TextButton(
              onPressed: () => launchUrl(Uri.parse(contact!.linkedinUrl!), mode: LaunchMode.externalApplication),
              style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 30), alignment: Alignment.centerLeft),
              child: const Text('LinkedIn profile', style: TextStyle(fontSize: 12)),
            ),
        ],
      ),
    );
  }
}

class _EmailView extends StatelessWidget {
  final GeneratedEmail? email;
  final bool loading;
  final bool regenerating;
  final String error;
  final VoidCallback onRegenerate;

  const _EmailView({
    required this.email,
    required this.loading,
    required this.regenerating,
    required this.error,
    required this.onRegenerate,
  });

  @override
  Widget build(BuildContext context) {
    if (loading && email == null) {
      return const _SkeletonBox(height: 100);
    }
    if (email == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black12), borderRadius: BorderRadius.circular(4)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(email!.subject, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const Divider(height: 16),
              Text(email!.body, style: const TextStyle(fontSize: 13)),
            ],
          ),
        ),
        if (error.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(error, style: const TextStyle(color: Colors.red, fontSize: 12)),
        ],
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: regenerating ? null : onRegenerate,
          icon: regenerating
              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.refresh, size: 16),
          label: const Text('Regenerate'),
        ),
      ],
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  final double height;
  const _SkeletonBox({required this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(4)),
    );
  }
}
