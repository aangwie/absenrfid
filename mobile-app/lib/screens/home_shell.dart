import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/update_checker.dart';
import 'dashboard_tab.dart';
import 'profil_tab.dart';
import 'siswa_form_screen.dart';
import 'siswa_tab.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) UpdateChecker.autoCheck(context);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      UpdateChecker.autoCheck(context);
    }
  }

  Future<void> _tambahSiswa() async {
    final state = AppScope.read(context);
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const SiswaFormScreen(autoScan: false)),
    );
    if (saved == true && mounted) {
      state.notifySiswaChanged();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Siswa berhasil ditambahkan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: IndexedStack(
          index: _index,
          children: [
            DashboardTab(onGoToSiswa: () => setState(() => _index = 1)),
            const SiswaTab(),
            const ProfilTab(),
          ],
        ),
        floatingActionButton: _index == 1
            ? FloatingActionButton.extended(
                onPressed: _tambahSiswa,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 4,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Tambah Siswa', style: TextStyle(fontWeight: FontWeight.w800)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.space_dashboard_outlined),
              selectedIcon: Icon(Icons.space_dashboard_rounded),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(Icons.groups_rounded),
              label: 'Siswa',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Akun',
            ),
          ],
        ),
      ),
    );
  }
}
