import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';

class ProfileSummaryCard extends StatelessWidget {
  final ResumeProfile profile;
  const ProfileSummaryCard({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    final p = profile;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(p.fullName.isEmpty ? 'Unnamed résumé' : p.fullName,
                style: AppTheme.typewriter(fontSize: 16, color: AppColors.ink)),
            if (p.email.isNotEmpty || p.phone.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text([p.email, p.phone].where((s) => s.isNotEmpty).join('  ·  '),
                  style: AppTheme.serif(fontSize: 12, color: AppColors.faded)),
            ],
            if (p.skills.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('SKILLS', style: AppTheme.typewriter(fontSize: 10, color: AppColors.faded, letterSpacing: 1.2)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: p.skills.map((s) => Chip(label: Text(s))).toList()),
            ],
            if (p.experience.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('EXPERIENCE', style: AppTheme.typewriter(fontSize: 10, color: AppColors.faded, letterSpacing: 1.2)),
              const SizedBox(height: 6),
              ...p.experience.map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('${e.role} — ${e.company} (${e.duration})',
                        style: AppTheme.serif(fontSize: 13, color: AppColors.ink)),
                  )),
            ],
            if (p.education.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('EDUCATION', style: AppTheme.typewriter(fontSize: 10, color: AppColors.faded, letterSpacing: 1.2)),
              const SizedBox(height: 6),
              ...p.education.map((e) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('${e.degree}, ${e.institution} (${e.year})',
                        style: AppTheme.serif(fontSize: 13, color: AppColors.ink)),
                  )),
            ],
            if (p.projects.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('PROJECTS', style: AppTheme.typewriter(fontSize: 10, color: AppColors.faded, letterSpacing: 1.2)),
              const SizedBox(height: 6),
              ...p.projects.map((s) => Text('• $s', style: AppTheme.serif(fontSize: 13, color: AppColors.ink))),
            ],
          ],
        ),
      ),
    );
  }
}
