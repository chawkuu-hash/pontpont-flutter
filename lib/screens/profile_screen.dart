import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/auth_state.dart';
import '../state/shop_state.dart';
import '../widgets/social_contact_bar.dart';
import '../widgets/store_widgets.dart';
import 'login_screen.dart';
import 'product_detail_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final shop = context.watch<ShopState>();
    final mm = shop.isMyanmar;

    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: Text(localizedText(mm, 'Profile', 'ပရိုဖိုင်'))),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 72,
                    color: Color(0xFF241407),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    localizedText(mm, 'Your profile', 'သင့်ပရိုဖိုင်'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    localizedText(
                      mm,
                      'Sign in to manage your account, orders, and community chats.',
                      'အော်ဒါများ၊ ပရိုဖိုင်နှင့် Community အသုံးပြုရန် အကောင့်ဝင်ပါ။',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF57534E)),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LoginScreen(),
                      ),
                    ),
                    child: Text(localizedText(mm, 'Sign in', 'အကောင့်ဝင်ရန်')),
                  ),
                  const SizedBox(height: 28),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                      child: Column(
                        children: [
                          Text(
                            localizedText(
                              mm,
                              'Contact & Follow Us',
                              'ဆက်သွယ်ရန်နှင့် Social Media',
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF57534E),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SocialContactBar(isMyanmar: mm, compact: true),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final user = auth.user!;
    return Scaffold(
      appBar: AppBar(
        title: Text(localizedText(mm, 'Profile', 'ပရိုဖိုင်')),
        actions: [
          IconButton(
            tooltip: localizedText(mm, 'Refresh', 'ပြန်စစ်ရန်'),
            onPressed: auth.isLoading ? null : auth.initialize,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => _showAvatarOptions(context, auth, mm),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _ProfileAvatar(
                          name: user.name,
                          avatarUrl: user.avatar,
                          size: 68,
                        ),
                        Positioned(
                          right: -4,
                          bottom: -4,
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: const Color(0xFF241407),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFFFC928),
                                width: 1.5,
                              ),
                            ),
                            child: const Icon(
                              Icons.camera_alt_rounded,
                              size: 13,
                              color: Color(0xFFFFDF76),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.name,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        if (user.email.isNotEmpty)
                          Text(
                            user.email,
                            style: const TextStyle(color: Color(0xFF57534E)),
                          ),
                        if (user.phone.isNotEmpty)
                          Text(
                            user.phone,
                            style: const TextStyle(color: Color(0xFF57534E)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(localizedText(mm, 'Edit profile', 'ပရိုဖိုင်ပြင်ရန်')),
            subtitle: Text(
              user.address.isEmpty
                  ? localizedText(
                      mm,
                      'Add delivery address',
                      'ပို့ဆောင်မည့်လိပ်စာ ထည့်ရန်',
                    )
                  : user.address,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _editProfile(context, auth, mm),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: Text(localizedText(mm, 'Orders', 'မှာယူထားသော အော်ဒါများ')),
            subtitle: Text(
              '${auth.orders.length} ${localizedText(mm, 'orders', 'ခု')}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showOrders(context, mm),
          ),
          ListTile(
            leading: const Icon(Icons.favorite_border),
            title: Text(
              localizedText(mm, 'Saved items', 'သိမ်းထားသော ပစ္စည်းများ'),
            ),
            subtitle: Text(
              '${shop.favoriteProducts.length} ${localizedText(mm, 'items', 'ခု')}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showFavorites(context, mm),
          ),
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(localizedText(mm, 'Language', 'ဘာသာစကား')),
            subtitle: Text(mm ? 'မြန်မာ' : 'English'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showLanguage(context),
          ),
          ListTile(
            leading: const Icon(Icons.support_agent_outlined),
            title: Text(
              localizedText(mm, 'Help & Support', 'အကူအညီနှင့် ဆက်သွယ်ရန်'),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showSupport(context, mm),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    localizedText(
                      mm,
                      'Contact & Follow Us',
                      'ဆက်သွယ်ရန်နှင့် Social Media',
                    ),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF57534E),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SocialContactBar(isMyanmar: mm, compact: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: auth.logout,
            icon: const Icon(Icons.logout),
            label: Text(localizedText(mm, 'Sign out', 'အကောင့်မှ ထွက်မည်')),
          ),
        ],
      ),
    );
  }

  Future<void> _showAvatarOptions(
    BuildContext context,
    AuthState auth,
    bool mm,
  ) async {
    final hasAvatar = auth.user?.avatar.isNotEmpty == true;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(
                localizedText(
                  mm,
                  'Choose profile photo',
                  'ပရိုဖိုင်ပုံ ရွေးချယ်တင်မည်',
                ),
              ),
              onTap: () async {
                Navigator.of(ctx).pop();
                try {
                  final picker = ImagePicker();
                  final picked = await picker.pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 82,
                    maxWidth: 900,
                  );
                  if (picked == null) return;
                  final ok = await auth.uploadAvatar(picked.path);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? localizedText(
                                  mm,
                                  'Profile photo updated',
                                  'ပရိုဖိုင်ပုံ တင်ပြီးပါပြီ',
                                )
                              : (auth.error ?? 'Upload failed'),
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                } on PlatformException {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          localizedText(
                            mm,
                            'Could not open gallery.',
                            'ဓာတ်ပုံပြခန်း ဖွင့်မရပါ။',
                          ),
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                }
              },
            ),
            if (hasAvatar)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: Color(0xFFDC2626),
                ),
                title: Text(
                  localizedText(
                    mm,
                    'Remove profile photo',
                    'ပရိုဖိုင်ပုံ ဖယ်ရှားမည်',
                  ),
                  style: const TextStyle(color: Color(0xFFDC2626)),
                ),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final ok = await auth.removeAvatar();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? localizedText(
                                  mm,
                                  'Profile photo removed',
                                  'ပရိုဖိုင်ပုံ ဖယ်ရှားပြီးပါပြီ',
                                )
                              : (auth.error ?? 'Failed'),
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showOrders(BuildContext context, bool mm) {
    final auth = context.read<AuthState>();
    final orders = auth.orders;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.78,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localizedText(mm, 'Orders', 'မှာယူထားသော အော်ဒါများ'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                if (orders.isEmpty)
                  Expanded(
                    child: Center(
                      child: Text(
                        localizedText(
                          mm,
                          'No orders found',
                          'မှာယူထားသော အော်ဒါ မရှိသေးပါ',
                        ),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.separated(
                      itemCount: orders.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (context, index) {
                        final order = orders[index];
                        final id = jsonString(
                          order['id'] ?? order['orderId'],
                          '-',
                        );
                        final status = jsonString(order['status'], 'Pending');
                        final total = jsonNumber(order['total']);
                        final createdAt = jsonString(order['createdAt']);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFF241407),
                            foregroundColor: Color(0xFFFFDF76),
                            child: Icon(Icons.receipt_long_outlined, size: 20),
                          ),
                          title: Text(
                            id,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            createdAt.isNotEmpty
                                ? '$status • ${createdAt.split('T').first}'
                                : status,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                formatMoney(total),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF31594A),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.chevron_right, size: 18),
                            ],
                          ),
                          onTap: () => _showOrderDetail(context, order, mm),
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

  void _showOrderDetail(BuildContext context, JsonMap order, bool mm) {
    final id = jsonString(order['id'] ?? order['orderId'], '-');
    final status = jsonString(order['status'], 'Pending');
    final payment = jsonString(order['paymentMethod']);
    final address = jsonString(order['address']);
    final phone = jsonString(order['phone']);
    final note = jsonString(order['note']);
    final subtotal = jsonNumber(order['subtotal']);
    final discount = jsonNumber(order['discount']);
    final total = jsonNumber(order['total']);

    List<JsonMap> items = jsonMapList(order['items']);
    if (items.isEmpty && order['itemsJson'] is String) {
      try {
        items = jsonMapList(jsonDecode(order['itemsJson'] as String));
      } catch (_) {}
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.8,
            ),
            child: ListView(
              shrinkWrap: true,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        id,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        status,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 20),
                if (payment.isNotEmpty)
                  _OrderInfoLine(
                    label: localizedText(mm, 'Payment', 'ငွေပေးချေမှု'),
                    value: payment,
                  ),
                if (phone.isNotEmpty)
                  _OrderInfoLine(
                    label: localizedText(mm, 'Phone', 'ဖုန်းနံပါတ်'),
                    value: phone,
                  ),
                if (address.isNotEmpty)
                  _OrderInfoLine(
                    label: localizedText(mm, 'Address', 'လိပ်စာ'),
                    value: address,
                  ),
                if (note.isNotEmpty)
                  _OrderInfoLine(
                    label: localizedText(mm, 'Note', 'မှတ်ချက်'),
                    value: note,
                  ),
                if (items.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    localizedText(mm, 'Items', 'မှာယူထားသော ပစ္စည်းများ'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...items.map((item) {
                    final code = jsonString(item['productCode']);
                    final name = mm && jsonString(item['nameMm']).isNotEmpty
                        ? jsonString(item['nameMm'])
                        : jsonString(item['nameEn'], 'Handbag');
                    final color = jsonString(item['selectedColor']);
                    final qty = jsonNumber(item['quantity']).round();
                    final price = jsonNumber(item['price']);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  code.isNotEmpty ? '[$code] $name' : name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  '${color.isNotEmpty ? '$color · ' : ''}x$qty',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF78716C),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            formatMoney(price * (qty <= 0 ? 1 : qty)),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
                const Divider(height: 20),
                if (subtotal > 0)
                  _OrderInfoLine(
                    label: localizedText(mm, 'Subtotal', 'ပစ္စည်းတန်ဖိုး'),
                    value: formatMoney(subtotal),
                  ),
                if (discount > 0)
                  _OrderInfoLine(
                    label: localizedText(mm, 'Discount', 'လျှော့ဈေး'),
                    value: '- ${formatMoney(discount)}',
                  ),
                _OrderInfoLine(
                  label: localizedText(mm, 'Total', 'စုစုပေါင်း'),
                  value: formatMoney(total),
                  bold: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showFavorites(BuildContext context, bool mm) {
    final shop = context.read<ShopState>();
    final favorites = shop.favoriteProducts;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.75,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  localizedText(mm, 'Saved items', 'သိမ်းထားသော ပစ္စည်းများ'),
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                if (favorites.isEmpty)
                  Expanded(
                    child: Center(
                      child: Text(
                        localizedText(
                          mm,
                          'No saved items',
                          'သိမ်းထားသော ပစ္စည်း မရှိသေးပါ',
                        ),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.separated(
                      itemCount: favorites.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (_, index) {
                        final product = favorites[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: SizedBox(
                            width: 48,
                            height: 48,
                            child: ProductImage(
                              path: product.image,
                              fit: BoxFit.cover,
                              borderRadius: 10,
                            ),
                          ),
                          title: Text(product.localizedName(mm)),
                          subtitle: Text('ID: ${product.displayId}'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    ProductDetailScreen(product: product),
                              ),
                            );
                          },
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

  void _showSupport(BuildContext context, bool mm) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                localizedText(mm, 'Help & Support', 'အကူအညီနှင့် ဆက်သွယ်ရန်'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              SocialContactBar(isMyanmar: mm, compact: false),
              const Divider(height: 20),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.access_time_outlined),
                title: Text('Daily 8:00 AM - 7:00 PM'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.location_on_outlined),
                title: Text('Mandalay branches'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editProfile(
    BuildContext context,
    AuthState auth,
    bool mm,
  ) async {
    final name = TextEditingController(text: auth.user?.name);
    final phone = TextEditingController(text: auth.user?.phone);
    final address = TextEditingController(text: auth.user?.address);
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.viewInsetsOf(ctx).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              localizedText(mm, 'Edit profile', 'ပရိုဖိုင်ပြင်ရန်'),
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: name,
              decoration: InputDecoration(
                labelText: localizedText(mm, 'Name', 'အမည်'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: localizedText(mm, 'Phone', 'ဖုန်းနံပါတ်'),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: address,
              decoration: InputDecoration(
                labelText: localizedText(mm, 'Address', 'လိပ်စာ'),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  final success = await auth.updateProfile(
                    name: name.text.trim(),
                    phone: phone.text.trim(),
                    city: auth.user?.city ?? '',
                    address: address.text.trim(),
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop(success);
                },
                child: Text(localizedText(mm, 'Save', 'သိမ်းမည်')),
              ),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    phone.dispose();
    address.dispose();
    if (ok == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            localizedText(mm, 'Profile updated', 'ပရိုဖိုင် သိမ်းပြီးပါပြီ'),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({
    required this.name,
    required this.avatarUrl,
    required this.size,
  });

  final String name;
  final String avatarUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().characters.first.toUpperCase();
    final fallback = CircleAvatar(
      radius: size / 2,
      backgroundColor: const Color(0xFF241407),
      child: Text(
        initial,
        style: TextStyle(
          color: const Color(0xFFFFDF76),
          fontSize: size * 0.38,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    if (avatarUrl.trim().isEmpty) return fallback;
    return ClipOval(
      child: Image.network(
        productImageUri(avatarUrl).toString(),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

class _OrderInfoLine extends StatelessWidget {
  const _OrderInfoLine({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: TextStyle(
              color: const Color(0xFF78716C),
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: bold ? const Color(0xFF31594A) : const Color(0xFF1C1917),
            ),
          ),
        ),
      ],
    ),
  );
}
