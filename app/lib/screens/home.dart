import 'package:material_ui/material_ui.dart';

import '../api.dart';
import 'leads.dart';
import 'login.dart';
import 'overview.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  void _logout() async {
    await Api.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  /// Called by child screens when the server says the session is over.
  void onLoggedOut() => _logout();

  @override
  Widget build(BuildContext context) {
    final pages = [OverviewScreen(onLoggedOut: onLoggedOut), LeadsScreen(onLoggedOut: onLoggedOut)];
    return Scaffold(
      appBar: AppBar(
        title: Text(_tab == 0 ? 'Overview' : 'Leads', style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(tooltip: 'Log out', icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Overview'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Leads'),
        ],
      ),
    );
  }
}
