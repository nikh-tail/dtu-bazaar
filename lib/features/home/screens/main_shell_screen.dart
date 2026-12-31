import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/screens/home_placeholder_screen.dart';
import '../../listing/screens/sell_screen.dart';
import '../providers/home_provider.dart';
import '../widgets/floating_bottom_bar.dart';
import 'home_tab_screen.dart';
import 'tab_placeholder_screens.dart';

class MainShellScreen extends StatelessWidget {
  const MainShellScreen({super.key});

  void _handleNavSelect(BuildContext context, int index) {
    if (index == 2) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const SellScreen(),
        ),
      );
      return;
    }
    context.read<HomeProvider>().selectTab(index);
  }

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
            subtitle:
                'Advanced search, filters and campus discovery coming soon.',
            icon: Icons.explore_rounded,
          ),
          SizedBox.shrink(),
          TabPlaceholderScreen(
            title: 'Chats',
            subtitle:
                'Chat safely with buyers and sellers right inside DTU Bazaar.',
            icon: Icons.chat_bubble_rounded,
          ),
          HomePlaceholderScreen(),
        ],
      ),
      bottomNavigationBar: FloatingBottomBar(
        selectedIndex: selectedIndex,
        onSelect: (index) => _handleNavSelect(context, index),
      ),
    );
  }
}
