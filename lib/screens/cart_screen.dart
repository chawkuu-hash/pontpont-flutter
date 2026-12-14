import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/shop_api.dart';
import '../state/shop_state.dart';
import '../widgets/store_widgets.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _couponController = TextEditingController();

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  Future<void> _applyCoupon(ShopState state) async {
    try {
      final result = await state.applyCoupon(_couponController.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.message.isNotEmpty
                ? result.message
                : localizedText(
                    state.isMyanmar,
                    'Coupon applied',
                    'ကူပွန်အသုံးပြုပြီးပါပြီ',
                  ),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Consumer<ShopState>(
    builder: (context, state, _) {
      final mm = state.isMyanmar;
      return Scaffold(
        appBar: AppBar(title: Text(localizedText(mm, 'Your bag', 'ဈေးခြင်း'))),
        body: state.cartLines.isEmpty
            ? _EmptyCart(isMyanmar: mm)
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  for (final line in state.cartLines)
                    _CartLineTile(
                      line: line,
                      isMyanmar: mm,
                      onDecrease: () =>
                          state.updateQuantity(line, line.quantity - 1),
                      onIncrease: () =>
                          state.updateQuantity(line, line.quantity + 1),
                      onRemove: () => state.removeFromCart(line),
                    ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _couponController,
                              textCapitalization: TextCapitalization.characters,
                              decoration: InputDecoration(
                                hintText: localizedText(
                                  mm,
                                  'Coupon code',
                                  'ကူပွန်ကုဒ်',
                                ),
                                prefixIcon: const Icon(
                                  Icons.local_offer_outlined,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: state.isCheckingCoupon
                                ? null
                                : () => _applyCoupon(state),
                            child: state.isCheckingCoupon
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(localizedText(mm, 'Apply', 'သုံးရန်')),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (state.couponCode != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
                      child: Text(
                        '${localizedText(mm, 'Coupon', 'ကူပွန်')}: ${state.couponCode}',
                        style: const TextStyle(
                          color: Color(0xFF31594A),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  _SummaryRow(
                    label: localizedText(mm, 'Subtotal', 'ပစ္စည်းတန်ဖိုး'),
                    value: formatMoney(state.subtotal),
                  ),
                  if (state.couponDiscount > 0)
                    _SummaryRow(
                      label: localizedText(mm, 'Discount', 'လျှော့ဈေး'),
                      value: '- ${formatMoney(state.couponDiscount)}',
                      valueColor: const Color(0xFF31594A),
                    ),
                  const Divider(height: 26),
                  _SummaryRow(
                    label: localizedText(mm, 'Total', 'စုစုပေါင်း'),
                    value: formatMoney(
                      (state.subtotal - state.couponDiscount)
                          .clamp(0, double.infinity)
                          .toDouble(),
                    ),
                    isBold: true,
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const CheckoutScreen(),
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: Text(
                      localizedText(mm, 'Continue to checkout', 'ဝယ်ယူရန်'),
                    ),
                  ),
                ],
              ),
      );
    },
  );
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart({required this.isMyanmar});

  final bool isMyanmar;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.shopping_bag_outlined,
            size: 60,
            color: Color(0xFF9AA092),
          ),
          const SizedBox(height: 14),
          Text(
            localizedText(
              isMyanmar,
              'Your bag is empty',
              'ဈေးခြင်းထဲမှာ ပစ္စည်းမရှိသေးပါ',
            ),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 18),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              localizedText(isMyanmar, 'Continue shopping', 'ဆက်လက်ကြည့်ရန်'),
            ),
          ),
        ],
      ),
    ),
  );
}

class _CartLineTile extends StatelessWidget {
  const _CartLineTile({
    required this.line,
    required this.isMyanmar,
    required this.onDecrease,
    required this.onIncrease,
    required this.onRemove,
  });

  final CartLine line;
  final bool isMyanmar;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          SizedBox(
            width: 86,
            height: 96,
            child: ProductImage(
              path: line.color?.image.isNotEmpty == true
                  ? line.color!.image
                  : line.product.image,
              borderRadius: 12,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.product.localizedName(isMyanmar),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (line.color != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      line.color!.name,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: Colors.black54),
                    ),
                  ),
                const SizedBox(height: 7),
                Text(
                  formatMoney(line.product.price * line.quantity),
                  style: const TextStyle(
                    color: Color(0xFF31594A),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _QuantityButton(icon: Icons.remove, onTap: onDecrease),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text('${line.quantity}'),
                    ),
                    _QuantityButton(icon: Icons.add, onTap: onIncrease),
                    const Spacer(),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: localizedText(isMyanmar, 'Remove', 'ဖယ်ရှားရန်'),
                      onPressed: onRemove,
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE4E0D8)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Icon(icon, size: 16),
    ),
  );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.w700 : FontWeight.normal,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}
