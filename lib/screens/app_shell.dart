import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/auth_state.dart';
import '../state/shop_state.dart';
import '../widgets/store_widgets.dart';
import 'community_screen.dart';
import 'home_screen.dart';
import 'live_chat_screen.dart';
import 'profile_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _currentAppVersion = '1.0.0';

  int _index = 0;
  bool _versionChecked = false;

  final _pages = const [
    HomeScreen(),
    LiveChatScreen(),
    CommunityScreen(),
    ProfileScreen(),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_versionChecked) {
      _versionChecked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkAppVersion());
    }
  }

  bool _isNewerVersion(String latest, String current) {
    final lParts = latest.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final cParts = current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final len = lParts.length > cParts.length ? lParts.length : cParts.length;
    for (var i = 0; i < len; i++) {
      final l = i < lParts.length ? lParts[i] : 0;
      final c = i < cParts.length ? cParts[i] : 0;
      if (l > c) return true;
      if (l < c) return false;
    }
    return false;
  }

  Future<void> _checkAppVersion() async {
    try {
      final api = context.read<AuthState>().api;
      final res = await api.checkVersion();
      if (!mounted) return;
      final latest = jsonString(res['latestVersion']);
      final downloadUrl = jsonString(res['downloadUrl']);
      if (latest.isEmpty || !_isNewerVersion(latest, _currentAppVersion)) {
        return;
      }
      final mm = context.read<ShopState>().isMyanmar;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            localizedText(mm, 'Update available', 'ဗားရှင်းအသစ် ရရှိနိုင်ပါပြီ'),
          ),
          content: Text(
            localizedText(
              mm,
              'Version $latest is available. Update now for the latest features and fixes.',
              'PontPont Bag Shop ဗားရှင်းအသစ် ($latest) ထွက်ရှိနေပါပြီ။ အသစ်ဆုံး feature များအတွက် Update လုပ်ပေးပါ။',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(localizedText(mm, 'Later', 'နောက်မှ')),
            ),
            if (downloadUrl.isNotEmpty)
              FilledButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: downloadUrl));
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        localizedText(
                          mm,
                          'Download link copied: $downloadUrl',
                          'Download link Copy ကူးပြီးပါပြီ',
                        ),
                      ),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                child: Text(
                  localizedText(mm, 'Copy link', 'Download Link ကူးရန်'),
                ),
              ),
          ],
        ),
      );
    } catch (_) {
      // Non-blocking version check
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: _index, children: _pages),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _index,
      onDestinationSelected: (index) => setState(() => _index = index),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.storefront_outlined),
          selectedIcon: Icon(Icons.storefront),
          label: 'Shop',
        ),
        NavigationDestination(
          icon: Icon(Icons.chat_bubble_outline_rounded),
          selectedIcon: Icon(Icons.chat_bubble_rounded),
          label: 'Live Chat',
        ),
        NavigationDestination(
          icon: Icon(Icons.groups_outlined),
          selectedIcon: Icon(Icons.groups),
          label: 'Community',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    ),
  );
}
