import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../chat/providers/chat_provider.dart';
import '../../chat/screens/chats_tab_screen.dart';
import '../../listing/screens/sell_screen.dart';
import '../../profile/screens/profile_tab_screen.dart';
import '../providers/home_provider.dart';
import '../widgets/floating_bottom_bar.dart';
import 'explore_tab_screen.dart';
import 'home_tab_screen.dart';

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
    final unreadCount = context.select<ChatProvider, int>(
      (chat) => chat.totalUnreadCount,
    );

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: selectedIndex,
        children: const [
          HomeTabScreen(),
          ExploreTabScreen(),
          SizedBox.shrink(),
          ChatsTabScreen(),
          ProfileTabScreen(),
        ],
      ),
      bottomNavigationBar: FloatingBottomBar(
        selectedIndex: selectedIndex,
        chatUnreadCount: unreadCount,
        onSelect: (index) => _handleNavSelect(context, index),
      ),
    );
  }
}
