import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../state/shop_state.dart';
import '../widgets/store_widgets.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({required this.product, super.key});

  final Product product;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _selectedColor = 0;

  @override
  Widget build(BuildContext context) => Consumer<ShopState>(
    builder: (context, state, _) {
      final product = widget.product;
      final color = product.colors.isEmpty
          ? null
          : product.colors[_selectedColor.clamp(0, product.colors.length - 1)];
      final image = color != null && color.image.isNotEmpty
          ? color.image
          : product.image;
      final activeCode = (color != null && color.code.trim().isNotEmpty)
          ? color.code.trim()
          : product.displayId;
      final unavailable = product.outOfStock || (color?.outOfStock ?? false);
      return Scaffold(
        appBar: AppBar(
          title: Text(
            localizedText(
              state.isMyanmar,
              'Product details',
              'ပစ္စည်းအချက်အလက်',
            ),
          ),
          actions: [
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        body: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final height = width < 600
                      ? width * 0.86
                      : (width * 0.48).clamp(360, 560).toDouble();
                  return SizedBox(
                    height: height,
                    width: double.infinity,
                    child: GestureDetector(
                      onTap: () => _openImageZoom(context, image, activeCode),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          ColoredBox(
                            color: Colors.white,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: ProductImage(path: image),
                            ),
                          ),
                          Positioned(
                            right: 12,
                            bottom: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.62),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.zoom_in_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    localizedText(
                                      state.isMyanmar,
                                      'Zoom',
                                      'ချဲ့ကြည့်ရန်',
                                    ),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (activeCode.isNotEmpty)
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: activeCode));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    localizedText(
                                      state.isMyanmar,
                                      'Copied ID: $activeCode',
                                      'ID: $activeCode ကို Copy ကူးပြီးပါပြီ',
                                    ),
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF241407),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFFFC928),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'ID: $activeCode',
                                    style: const TextStyle(
                                      color: Color(0xFFFFDF76),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  const Icon(
                                    Icons.copy_rounded,
                                    size: 12,
                                    color: Color(0xFFFFDF76),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (activeCode.isNotEmpty && product.badge.isNotEmpty)
                          const SizedBox(width: 10),
                        if (product.badge.isNotEmpty)
                          Text(
                            product.badge.toUpperCase(),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: const Color(0xFF8B6B42),
                                  letterSpacing: 1.1,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      product.localizedName(state.isMyanmar),
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    if (product.hidePrice)
                      Text(
                        localizedText(
                          state.isMyanmar,
                          'Contact for price',
                          'ဈေးနှုန်းမေးမြန်းရန်',
                        ),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: const Color(0xFF31594A),
                              fontWeight: FontWeight.w700,
                            ),
                      )
                    else
                      Row(
                        children: [
                          Text(
                            formatMoney(product.price),
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: const Color(0xFF31594A),
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          if (product.originalPrice != null &&
                              product.originalPrice! > product.price) ...[
                            const SizedBox(width: 10),
                            Text(
                              formatMoney(product.originalPrice!),
                              style: const TextStyle(
                                color: Colors.grey,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ],
                        ],
                      ),
                    if (product.colors.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      Text(
                        localizedText(
                          state.isMyanmar,
                          'Choose a color',
                          'အရောင်ရွေးချယ်ပါ',
                        ),
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          for (
                            var index = 0;
                            index < product.colors.length;
                            index++
                          )
                            _ColorOption(
                              color: product.colors[index],
                              selected: index == _selectedColor,
                              onTap: () =>
                                  setState(() => _selectedColor = index),
                            ),
                        ],
                      ),
                    ],
                    if (product
                        .localizedDescription(state.isMyanmar)
                        .isNotEmpty) ...[
                      const SizedBox(height: 22),
                      Text(
                        localizedText(
                          state.isMyanmar,
                          'About this item',
                          'ပစ္စည်းအကြောင်း',
                        ),
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        product.localizedDescription(state.isMyanmar),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                    if (product.material.isNotEmpty ||
                        product.dimensions.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      if (product.material.isNotEmpty)
                        _DetailRow(
                          label: localizedText(
                            state.isMyanmar,
                            'Material',
                            'ပစ္စည်းအမျိုးအစား',
                          ),
                          value: product.material,
                        ),
                      if (product.dimensions.isNotEmpty)
                        _DetailRow(
                          label: localizedText(
                            state.isMyanmar,
                            'Dimensions',
                            'အရွယ်အစား',
                          ),
                          value: product.dimensions,
                        ),
                    ],
                    if (unavailable) ...[
                      const SizedBox(height: 18),
                      Text(
                        localizedText(
                          state.isMyanmar,
                          'This item or selected color is currently unavailable.',
                          'ဤပစ္စည်း သို့မဟုတ် ရွေးထားသောအရောင်မှာ လက်ကျန်မရှိပါ။',
                        ),
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: product.hidePrice
            ? null
            : SafeArea(
                minimum: const EdgeInsets.fromLTRB(18, 10, 18, 14),
                child: FilledButton.icon(
                  onPressed: unavailable
                      ? null
                      : () {
                          state.addToCart(product, color: color);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                localizedText(
                                  state.isMyanmar,
                                  'Added to your bag',
                                  'ဈေးခြင်းထဲ ထည့်ပြီးပါပြီ',
                                ),
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          Navigator.of(context).pop();
                        },
                  icon: const Icon(Icons.shopping_bag_outlined),
                  label: Text(
                    localizedText(
                      state.isMyanmar,
                      'Add to bag',
                      'ဈေးခြင်းထဲထည့်ရန်',
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                ),
              ),
      );
    },
  );
  void _openImageZoom(BuildContext context, String imagePath, String code) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: ProductImage(path: imagePath, fit: BoxFit.contain),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    if (code.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFFC928)),
                        ),
                        child: Text(
                          'ID: $code',
                          style: const TextStyle(
                            color: Color(0xFFFFDF76),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    const Spacer(),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorOption extends StatelessWidget {
  const _ColorOption({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final ProductColor color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final parsed = int.tryParse(color.hex.replaceFirst('#', ''), radix: 16);
    final swatch = parsed == null
        ? const Color(0xFFE8E2D9)
        : Color(0xFF000000 | parsed);
    return InkWell(
      onTap: color.outOfStock ? null : onTap,
      borderRadius: BorderRadius.circular(30),
      child: Opacity(
        opacity: color.outOfStock ? 0.45 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: selected
                  ? const Color(0xFF31594A)
                  : const Color(0xFFE4E0D8),
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(radius: 8, backgroundColor: swatch),
              const SizedBox(width: 7),
              Text(color.name),
              if (color.outOfStock) ...[
                const SizedBox(width: 5),
                const Icon(Icons.block, size: 13),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      children: [
        SizedBox(
          width: 120,
          child: Text(label, style: const TextStyle(color: Colors.black54)),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}
