import 'package:flutter/material.dart';

import '../services/profile_service.dart';
import 'home_screen.dart';
import 'ledger_screen.dart';
import 'live_screen.dart';
import 'reports_screen.dart';
import 'more_screen.dart';
import 'login_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _profileService = ProfileService();
  int _index = 0;
  bool _signedIn = false;
  bool _loadingProfile = true;
  MerchantProfile? _profile;

  @override
  void initState() {
    super.initState();
    _restoreProfile();
  }

  Future<void> _restoreProfile() async {
    final profile = await _profileService.load();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _signedIn = profile != null;
      _loadingProfile = false;
    });
  }

  Future<void> _continueWithProfile(MerchantProfile profile) async {
    await _profileService.save(profile);
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _signedIn = true;
      _index = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingProfile) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!_signedIn || _profile == null) {
      return LoginScreen(onContinue: _continueWithProfile);
    }

    final profile = _profile!;
    final pages = [
      HomeScreen(
        merchantName: profile.name,
        businessName: profile.businessName,
        onLive: () => setState(() => _index = 2),
        onLedger: () => setState(() => _index = 1),
      ),
      const LedgerScreen(),
      LiveScreen(preferredLocale: profile.locale),
      const ReportsScreen(),
      const MoreScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFDDF8E9),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Ledger',
          ),
          NavigationDestination(
            icon: Icon(Icons.graphic_eq),
            selectedIcon: Icon(Icons.graphic_eq),
            label: 'Live AI',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Reports',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            selectedIcon: Icon(Icons.grid_view_rounded),
            label: 'More',
          ),
        ],
      ),
    );
  }
}
