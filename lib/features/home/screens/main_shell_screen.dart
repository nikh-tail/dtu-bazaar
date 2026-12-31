import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/screens/home_placeholder_screen.dart';
import '../providers/home_provider.dart';
import '../widgets/floating_bottom_bar.dart';
import 'home_tab_screen.dart';
import 'tab_placeholder_screens.dart';

class MainShellScreen extends StatelessWidget {
  const MainShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final selectedIndex = context.select<HomeProvider, int>(
      (home) => home.selectedTabIndex,
    );

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: selectedIndex,
        children: const [
          HomeTabScreen(),
          TabPlaceholderScreen(
            title: 'Explore',
            subtitle: 'Advanced search, filters and campus discovery coming soon.',
            icon: Icons.explore_rounded,
          ),
          TabPlaceholderScreen(
            title: 'Sell',
            subtitle: 'Post books, cycles, gadgets and hostel essentials in seconds.',
            icon: Icons.add_box_rounded,
          ),
          TabPlaceholderScreen(
            title: 'Chats',
            subtitle: 'Chat safely with buyers and sellers right inside DTU Bazaar.',
            icon: Icons.chat_bubble_rounded,
          ),
          HomePlaceholderScreen(),
        ],
      ),
      bottomNavigationBar: FloatingBottomBar(
        selectedIndex: selectedIndex,
        onSelect: context.read<HomeProvider>().selectTab,
      ),
    );
  }
}
