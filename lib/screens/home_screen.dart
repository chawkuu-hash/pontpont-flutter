import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/shop_state.dart';
import '../widgets/store_widgets.dart';
import 'cart_screen.dart';
import 'product_detail_screen.dart';
import 'community_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Consumer<ShopState>(
    builder: (context, state, _) {
      final data = state.bootstrap;
      if (data == null) {
        if (state.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return Scaffold(
          body: SafeArea(
            child: ErrorNotice(
              message:
                  state.loadError ??
                  localizedText(
                    state.isMyanmar,
                    'Unable to load the shop.',
                    'ဆိုင်အချက်အလက်များ မဖွင့်နိုင်ပါ။',
                  ),
              isMyanmar: state.isMyanmar,
              onRetry: state.load,
            ),
          ),
        );
      }
      return Scaffold(
        appBar: AppBar(
          titleSpacing: 12,
          leading: Builder(
            builder: (context) => IconButton(
              tooltip: 'Menu',
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: const Icon(Icons.menu_rounded),
            ),
          ),
          title: SizedBox(
            height: 48,
            child: Image.asset(
              'assets/images/pontpont_logo.jpg',
              fit: BoxFit.contain,
              alignment: Alignment.centerLeft,
            ),
          ),
          actions: [
            TextButton(
              onPressed: state.toggleLanguage,
              child: Text(state.isMyanmar ? 'EN' : 'မြန်မာ'),
            ),
            IconButton(
              tooltip: localizedText(
                state.isMyanmar,
                'Shopping bag',
                'ဈေးခြင်း',
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const CartScreen()),
              ),
              icon: _CartIcon(count: state.cartItemCount),
            ),
            const SizedBox(width: 6),
          ],
        ),
        drawer: Drawer(
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
                  child: Image.asset(
                    'assets/images/pontpont_logo.jpg',
                    height: 64,
                    fit: BoxFit.contain,
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.storefront_outlined),
                  title: const Text('Shop'),
                  onTap: () {
                    state.showAll();
                    Navigator.of(context).pop();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.local_fire_department_outlined),
                  title: const Text('Promotions'),
                  onTap: () {
                    state.showPromotions();
                    Navigator.of(context).pop();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.grid_view_rounded),
                  title: const Text('Categories'),
                  onTap: () {
                    Navigator.of(context).pop();
                    showModalBottomSheet<void>(
                      context: context,
                      builder: (_) => SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Categories', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                              const SizedBox(height: 10),
                              ...data.categories.map((category) => ListTile(
                                title: Text(category.localizedLabel(state.isMyanmar)),
                                onTap: () {
                                  state.setCategory(category.id);
                                  Navigator.of(context).pop();
                                },
                              )),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.shopping_bag_outlined),
                  title: const Text('Cart'),
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const CartScreen(),
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.groups_outlined),
                  title: const Text('Community'),
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const CommunityScreen()),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Profile'),
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.support_agent_outlined),
                  title: const Text('Help & Support'),
                  onTap: () {
                    Navigator.of(context).pop();
                    showModalBottomSheet<void>(
                      context: context,
                      builder: (_) => const SafeArea(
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
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              color: const Color(0xFF292524),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: const Text(
                'PONTPONT10 ကူပွန်ဖြင့် 10% OFF • ၁ သိန်းအထက် Free Delivery',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFE7E5E4), fontSize: 11),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: state.load,
                child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _IntroSection(
                  isMyanmar: state.isMyanmar,
                  announcements: data.announcements,
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                  child: TextField(
                    onChanged: state.setSearchQuery,
                    decoration: InputDecoration(
                      hintText: localizedText(
                        state.isMyanmar,
                        'Search bags and accessories',
                        'အိတ်နှင့်အသုံးအဆောင်များ ရှာရန်',
                      ),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: state.searchQuery.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () => state.setSearchQuery(''),
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _CategoryStrip(
                  categories: data.categories,
                  selected: state.selectedCategory,
                  isMyanmar: state.isMyanmar,
                  onSelected: state.setCategory,
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                sliver: state.visibleProducts.isEmpty
                    ? SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(36),
                          child: Center(
                            child: Text(
                              localizedText(
                                state.isMyanmar,
                                'No products found.',
                                'ပစ္စည်းမတွေ့ပါ။',
                              ),
                            ),
                          ),
                        ),
                      )
                    : SliverLayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.crossAxisExtent;
                          final columns = width >= 700
                              ? 4
                              : width >= 480
                              ? 3
                              : 2;
                          return SliverGrid(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  mainAxisExtent: 285,
                                ),
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              final product = state.visibleProducts[index];
                              return ProductCard(
                                product: product,
                                isMyanmar: state.isMyanmar,
                                isFavorite: state.favoriteIds.contains(product.id),
                                onFavorite: () => state.toggleFavorite(product.id),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        ProductDetailScreen(product: product),
                                  ),
                                ),
                              );
                            }, childCount: state.visibleProducts.length),
                          );
                        },
                      ),
              ),
            ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _CartIcon extends StatelessWidget {
  const _CartIcon({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Badge(
    isLabelVisible: count > 0,
    label: Text('$count'),
    child: const Icon(Icons.shopping_bag_outlined),
  );
}

class _IntroSection extends StatelessWidget {
  const _IntroSection({required this.isMyanmar, required this.announcements});

  final bool isMyanmar;
  final List<Announcement> announcements;

  @override
  Widget build(BuildContext context) {
    final featured = announcements.isEmpty ? null : announcements.first;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF292524), Color(0xFF44403C), Color(0xFF78350F)],
          ),
          boxShadow: const [
            BoxShadow(color: Color(0x26000000), blurRadius: 18, offset: Offset(0, 8)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              localizedText(isMyanmar, 'Pont Pont Bag Shop', 'Pont Pont Bag Shop'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              localizedText(
                isMyanmar,
                'Everyday handbags, shoulder bags and backpacks — choose from three Mandalay branches.',
                'ရုံးတက်၊ ကျောင်းတက်၊ ပွဲတက်နှင့် နေ့စဉ်သုံး လက်ကိုင်အိတ်၊ ဘေးလွယ်အိတ်၊ ကျောပိုးအိတ်များကို မန္တလေးမြို့ ဆိုင်ခွဲ (၃) ဆိုင်မှ လက်လီ/လက်ကား ရွေးချယ်မှာယူနိုင်ပါသည်။',
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFFD6D3D1),
                    height: 1.35,
                  ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: const [
                _HeroChip(icon: Icons.local_shipping_outlined, label: 'ကားဂိတ်ပို့'),
                _HeroChip(icon: Icons.inventory_2_outlined, label: 'လက်ကား (၅) လုံး+'),
                _HeroChip(icon: Icons.payments_outlined, label: 'KPay / Wave / COD'),
              ],
            ),
            if (featured != null && featured.title.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                '${featured.title}  ${featured.content}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFFFCD34D), fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFF44403C),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: const Color(0xFFFBBF24)),
            const SizedBox(width: 5),
            Text(label, style: const TextStyle(color: Color(0xFFFDE68A), fontSize: 10, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({
    required this.categories,
    required this.selected,
    required this.isMyanmar,
    required this.onSelected,
  });

  final List<ShopCategory> categories;
  final String? selected;
  final bool isMyanmar;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 43,
    child: ListView(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      scrollDirection: Axis.horizontal,
      children: [
        _CategoryChip(
          label: localizedText(isMyanmar, 'All', 'အားလုံး'),
          selected: selected == null,
          onTap: () => onSelected(null),
        ),
        for (final category in categories)
          _CategoryChip(
            label: category.localizedLabel(isMyanmar),
            selected: selected == category.id,
            onTap: () => onSelected(category.id),
          ),
      ],
    ),
  );
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      labelStyle: TextStyle(
        color: selected ? Colors.white : const Color(0xFF40463F),
        fontWeight: FontWeight.w600,
      ),
      selectedColor: const Color(0xFF31594A),
      backgroundColor: Colors.white,
      side: BorderSide(
        color: selected ? const Color(0xFF31594A) : const Color(0xFFE4E0D8),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
  );
}
