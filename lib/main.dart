import 'package:flutter/material.dart';

import 'screens/account_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/unlock_screen.dart';
import 'screens/saved_jobs_screen.dart';
import 'storage.dart';
import 'theme.dart';
import 'widgets/logo.dart';

void main() {
  runApp(const ResumeRadarApp());
}

class ResumeRadarApp extends StatelessWidget {
  const ResumeRadarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ResumeRadar',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: const _RootGate(),
    );
  }
}

/// Shows the onboarding ("sign up") screen once, on first launch, then the
/// main app shell. Re-checked from Account too, so a later Skip can still be
/// completed at any time — this gate only ever runs once.
class _RootGate extends StatefulWidget {
  const _RootGate();

  @override
  State<_RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<_RootGate> {
  bool? _onboarded;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final onboarded = await Storage.readOnboarded();
    final locked = onboarded && await Storage.needsUnlock();
    if (!mounted) return;
    setState(() {
      _onboarded = onboarded;
      _locked = locked;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_onboarded == null) {
      return const Scaffold(body: Center(child: RadarLogo(size: 48)));
    }
    if (_onboarded == false) {
      return OnboardingScreen(onDone: () => setState(() => _onboarded = true));
    }
    if (_locked) {
      return UnlockScreen(onUnlocked: () => setState(() => _locked = false));
    }
    return const _AppShell();
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell();

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  int _index = 0;

  // Home keeps an in-progress upload alive across tab switches (Offstage
  // never unmounts it). Profile / Saved Jobs / Account read from local
  // storage, so they're rebuilt fresh each time they're selected — an
  // IndexedStack would keep their State (and its stale initState read)
  // alive forever instead, which is what made a just-saved résumé or job
  // fail to show up after switching tabs.
  final _home = const HomeScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Offstage(offstage: _index != 0, child: _home),
          if (_index == 1) const ProfileScreen(),
          if (_index == 2) const SavedJobsScreen(),
          if (_index == 3) const AccountScreen(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.upload_file_outlined), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.folder_outlined), label: 'Profile'),
          BottomNavigationBarItem(icon: Icon(Icons.bookmark_outline), label: 'Saved Jobs'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Account'),
        ],
      ),
    );
  }
}
