import 'package:material_ui/material_ui.dart';
import 'package:veriqo_app/screens/assistant_screen.dart';
import 'package:veriqo_app/screens/compare_screen.dart';
import 'package:veriqo_app/screens/home_screen.dart';
import 'package:veriqo_app/screens/profile_screen.dart';
import 'package:veriqo_app/screens/saved_screen.dart';
import 'package:veriqo_app/screens/search_screen.dart';
import 'package:veriqo_app/services/app_state.dart';
import 'package:veriqo_app/theme/app_colors.dart';
import 'package:veriqo_app/widgets/veriqo_logo.dart';

/// Root Android navigation shell hosting the five core tabs:
/// Home, Search, Compare, Saved, Profile, and the Veriqo Assistant entry point.
class MainShellScreen extends StatelessWidget {
  const MainShellScreen({super.key});

  static const List<Widget> _pages = [
    HomeScreen(),
    SearchScreen(),
    CompareScreen(),
    SavedScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final appState = VeriqoScope.of(context);
    final selectedIndex = appState.selectedTabIndex;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const VeriqoLogo(size: 32, darkBackground: false),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  'Veriqo',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.deepNavy,
                  ),
                ),
                Text(
                  'AI Product Intelligence',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.tealDark,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Veriqo Assistant',
            icon: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.tealDark,
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AssistantScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: IndexedStack(index: selectedIndex, children: _pages),
      floatingActionButton: selectedIndex == 0 || selectedIndex == 1
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AssistantScreen(),
                  ),
                );
              },
              backgroundColor: AppColors.deepNavy,
              foregroundColor: AppColors.pureWhite,
              icon: const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.tealLight,
                size: 18,
              ),
              label: const Text(
                'Ask Assistant',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: appState.setTabIndex,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search_rounded),
            label: 'Search',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: appState.compareIds.isNotEmpty,
              label: Text('${appState.compareIds.length}'),
              child: const Icon(Icons.compare_arrows_rounded),
            ),
            selectedIcon: Badge(
              isLabelVisible: appState.compareIds.isNotEmpty,
              label: Text('${appState.compareIds.length}'),
              child: const Icon(Icons.compare_arrows_rounded),
            ),
            label: 'Compare',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: appState.savedIds.isNotEmpty,
              label: Text('${appState.savedIds.length}'),
              child: const Icon(Icons.bookmark_outline_rounded),
            ),
            selectedIcon: Badge(
              isLabelVisible: appState.savedIds.isNotEmpty,
              label: Text('${appState.savedIds.length}'),
              child: const Icon(Icons.bookmark_rounded),
            ),
            label: 'Saved',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
