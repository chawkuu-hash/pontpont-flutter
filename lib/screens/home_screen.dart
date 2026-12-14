import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/shop_state.dart';
import '../widgets/store_widgets.dart';
import 'cart_screen.dart';
import 'product_detail_screen.dart';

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
          titleSpacing: 18,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                localizedText(state.isMyanmar, data.shopName, data.shopNameMm),
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (data.shopSubtitle.isNotEmpty)
                Text(
                  data.shopSubtitle,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: Colors.black54),
                ),
            ],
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
        body: RefreshIndicator(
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
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localizedText(
              isMyanmar,
              'A little something beautiful',
              'လှပမှုလေးတစ်ခုကို ရွေးချယ်လိုက်ပါ',
            ),
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700, height: 1.15),
          ),
          const SizedBox(height: 6),
          Text(
            localizedText(
              isMyanmar,
              'Handbags made for everyday moments.',
              'နေ့စဉ်ဘဝအတွက် အိတ်လှလှလေးများ။',
            ),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: Colors.black54),
          ),
          if (featured != null && featured.title.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF0E8DC),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.campaign_outlined, color: Color(0xFF31594A)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${featured.title}  ${featured.content}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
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
