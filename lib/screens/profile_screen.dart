import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/auth_state.dart';
import '../state/shop_state.dart';
import 'login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    if (!auth.isAuthenticated) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.person_outline, size: 72, color: Color(0xFF31594A)),
                const SizedBox(height: 16),
                Text('Your profile', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                const Text('Sign in to manage your account and orders.', textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LoginScreen())), child: const Text('Sign in')),
              ]),
            ),
          ),
        ),
      );
    }
    final user = auth.user!;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(children: [
                CircleAvatar(radius: 34, backgroundColor: const Color(0xFF31594A), child: Text(user.name.isEmpty ? '?' : user.name.characters.first.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 26))),
                const SizedBox(width: 16),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(user.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  Text(user.email),
                  Text(user.phone),
                ])),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          ListTile(leading: const Icon(Icons.person_outline), title: const Text('Edit profile'), subtitle: Text(user.address.isEmpty ? 'Add delivery address' : user.address), trailing: const Icon(Icons.chevron_right), onTap: () => _editProfile(context, auth)),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: const Text('Orders'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showOrders(context),
          ),
          ListTile(
            leading: const Icon(Icons.favorite_border),
            title: const Text('Saved items'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showFavorites(context),
          ),
          ListTile(
            leading: const Icon(Icons.language),
            title: const Text('Language'),
            subtitle: Text(context.watch<ShopState>().isMyanmar ? 'မြန်မာ' : 'English'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showLanguage(context),
          ),
          ListTile(
            leading: const Icon(Icons.support_agent_outlined),
            title: const Text('Help & Support'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showSupport(context),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(onPressed: auth.logout, icon: const Icon(Icons.logout), label: const Text('Sign out')),
        ],
      ),
    );
  }

  void _showOrders(BuildContext context) {
    final auth = context.read<AuthState>();
    final orders = auth.orders;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Orders', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                if (orders.isEmpty)
                  const Expanded(child: Center(child: Text('No orders found')))
                else
                  Expanded(
                    child: ListView.separated(
                      itemCount: orders.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (context, index) {
                        final order = orders[index];
                        final id = order['id']?.toString() ?? order['orderId']?.toString() ?? '-';
                        final status = order['status']?.toString() ?? 'Pending';
                        final total = order['total']?.toString();
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(child: Icon(Icons.receipt_long_outlined)),
                          title: Text(id),
                          subtitle: Text(status),
                          trailing: total == null ? null : Text('Ks $total'),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showFavorites(BuildContext context) {
    final shop = context.read<ShopState>();
    final favorites = shop.favoriteProducts;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Saved items', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                if (favorites.isEmpty)
                  const Expanded(child: Center(child: Text('No saved items')))
                else
                  Expanded(
                    child: ListView.separated(
                      itemCount: favorites.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (context, index) {
                        final product = favorites[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(child: Icon(Icons.favorite_border)),
                          title: Text(product.localizedName(shop.isMyanmar)),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showLanguage(BuildContext context) {
    final shop = context.read<ShopState>();
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.language),
              title: const Text('မြန်မာ'),
              trailing: shop.isMyanmar ? const Icon(Icons.check) : null,
              onTap: () {
                if (!shop.isMyanmar) shop.toggleLanguage();
                Navigator.of(context).pop();
              },
            ),
            ListTile(
              leading: const Icon(Icons.language),
              title: const Text('English'),
              trailing: !shop.isMyanmar ? const Icon(Icons.check) : null,
              onTap: () {
                if (shop.isMyanmar) shop.toggleLanguage();
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showSupport(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => const SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Help & Support', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              SizedBox(height: 12),
              ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.phone_outlined), title: Text('09-963000502')),
              ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.access_time_outlined), title: Text('Daily 8:00 AM - 7:00 PM')),
              ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.location_on_outlined), title: Text('Mandalay branches')),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editProfile(BuildContext context, AuthState auth) async {
    final name = TextEditingController(text: auth.user?.name);
    final phone = TextEditingController(text: auth.user?.phone);
    final city = TextEditingController(text: auth.user?.city);
    final address = TextEditingController(text: auth.user?.address);
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Edit profile', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 12),
          TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone')),
          const SizedBox(height: 12),
          TextField(controller: city, decoration: const InputDecoration(labelText: 'City')),
          const SizedBox(height: 12),
          TextField(controller: address, decoration: const InputDecoration(labelText: 'Address'), maxLines: 2),
          const SizedBox(height: 18),
          FilledButton(onPressed: () async {
            final success = await auth.updateProfile(name: name.text.trim(), phone: phone.text.trim(), city: city.text.trim(), address: address.text.trim());
            if (context.mounted) Navigator.of(context).pop(success);
          }, child: const Text('Save')),
        ]),
      ),
    );
    name.dispose();
    phone.dispose();
    city.dispose();
    address.dispose();
    if (ok == true && context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated')));
  }
}
