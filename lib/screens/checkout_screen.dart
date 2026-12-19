import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../services/shop_api.dart';
import '../state/auth_state.dart';
import '../state/shop_state.dart';
import '../widgets/store_widgets.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  final _picker = ImagePicker();

  String? _selectedPaymentId;
  XFile? _slip;
  bool _submitting = false;
  bool _prefilledFromUser = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_prefilledFromUser) {
      _prefilledFromUser = true;
      final user = context.read<AuthState>().user;
      if (user != null) {
        if (_nameController.text.isEmpty && user.name.isNotEmpty) {
          _nameController.text = user.name;
        }
        if (_phoneController.text.isEmpty && user.phone.isNotEmpty) {
          _phoneController.text = user.phone;
        }
        if (_addressController.text.isEmpty && user.address.isNotEmpty) {
          _addressController.text = user.address;
        }
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _selectSlip() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1800,
      );
      if (mounted && image != null) setState(() => _slip = image);
    } on PlatformException {
      if (!mounted) return;
      _showMessage(
        localizedText(
          context.read<ShopState>().isMyanmar,
          'Could not open the photo gallery.',
          'ဓာတ်ပုံပြခန်းကို ဖွင့်မရပါ။',
        ),
      );
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _submit(ShopState state, PaymentMethod method) async {
    if (!_formKey.currentState!.validate()) return;
    if (method.requiresSlip && _slip == null) {
      _showMessage(
        localizedText(
          state.isMyanmar,
          'Please attach your payment slip.',
          'ငွေလွှဲပြေစာ ပုံတင်ပေးပါ။',
        ),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final result = await state.placeOrder(
        customerName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        paymentMethod: method,
        slipPath: _slip?.path,
        notes: _notesController.text.trim(),
      );
      if (!mounted) return;
      final message = result.orderId.isNotEmpty
          ? '${localizedText(state.isMyanmar, 'Order placed', 'မှာယူမှုအောင်မြင်ပါသည်')} · ${result.orderId}'
          : result.message.isNotEmpty
          ? result.message
          : localizedText(
              state.isMyanmar,
              'Your order has been placed.',
              'မှာယူမှု အောင်မြင်ပါသည်။',
            );
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(
            Icons.check_circle_outline,
            color: Color(0xFF31594A),
            size: 42,
          ),
          title: Text(
            localizedText(state.isMyanmar, 'Thank you!', 'ကျေးဇူးတင်ပါတယ်'),
          ),
          content: Text(message),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(localizedText(state.isMyanmar, 'Done', 'ပြီးပါပြီ')),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Consumer<ShopState>(
    builder: (context, state, _) {
      final mm = state.isMyanmar;
      final methods = state.paymentMethods;
      if (_selectedPaymentId == null && methods.isNotEmpty) {
        _selectedPaymentId = methods.first.id;
      }
      final method = methods
          .where((m) => m.id == _selectedPaymentId)
          .firstOrNull;
      final total = (state.subtotal - state.couponDiscount)
          .clamp(0, double.infinity)
          .toDouble();

      return Scaffold(
        appBar: AppBar(title: Text(localizedText(mm, 'Checkout', 'ဝယ်ယူရန်'))),
        body: methods.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    localizedText(
                      mm,
                      'No payment methods are currently available.',
                      'ငွေပေးချေမှုနည်းလမ်း မရှိသေးပါ။',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  children: [
                    _SectionHeading(
                      title: localizedText(
                        mm,
                        'Delivery information',
                        'ပို့ဆောင်ရန်အချက်အလက်',
                      ),
                    ),
                    TextFormField(
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: localizedText(mm, 'Full name', 'အမည်'),
                      ),
                      validator: (value) => _required(value, mm),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: localizedText(
                          mm,
                          'Phone number',
                          'ဖုန်းနံပါတ်',
                        ),
                      ),
                      validator: (value) => _required(value, mm),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addressController,
                      minLines: 2,
                      maxLines: 4,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: localizedText(
                          mm,
                          'Delivery address',
                          'ပို့ဆောင်မည့်လိပ်စာ',
                        ),
                        alignLabelWithHint: true,
                      ),
                      validator: (value) => _required(value, mm),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _notesController,
                      minLines: 1,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: localizedText(
                          mm,
                          'Order note (optional)',
                          'မှာယူမှုမှတ်ချက် (မဖြစ်မနေမဟုတ်ပါ)',
                        ),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _SectionHeading(
                      title: localizedText(
                        mm,
                        'Payment method',
                        'ငွေပေးချေမှုနည်းလမ်း',
                      ),
                    ),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedPaymentId,
                      decoration: InputDecoration(
                        labelText: localizedText(
                          mm,
                          'Select payment',
                          'ငွေပေးချေမှုရွေးပါ',
                        ),
                      ),
                      items: [
                        for (final item in methods)
                          DropdownMenuItem(
                            value: item.id,
                            child: Text(item.localizedName(mm)),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => _selectedPaymentId = value),
                    ),
                    if (method != null) ...[
                      const SizedBox(height: 12),
                      _PaymentDetails(method: method, isMyanmar: mm),
                      if (method.requiresSlip) ...[
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _submitting ? null : _selectSlip,
                          icon: const Icon(Icons.upload_file_outlined),
                          label: Text(
                            _slip == null
                                ? localizedText(
                                    mm,
                                    'Attach payment slip',
                                    'ငွေလွှဲပြေစာတင်ရန်',
                                  )
                                : localizedText(
                                    mm,
                                    'Change payment slip',
                                    'ပြေစာပုံပြောင်းရန်',
                                  ),
                          ),
                        ),
                        if (_slip != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: Image.file(
                                    File(_slip!.path),
                                    height: 180,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: IconButton.filled(
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.black.withValues(
                                        alpha: 0.65,
                                      ),
                                      foregroundColor: Colors.white,
                                    ),
                                    onPressed: _submitting
                                        ? null
                                        : () => setState(() => _slip = null),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                    const SizedBox(height: 22),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _TotalRow(
                              label: localizedText(
                                mm,
                                'Items',
                                'ပစ္စည်းတန်ဖိုး',
                              ),
                              amount: formatMoney(state.subtotal),
                            ),
                            if (state.couponDiscount > 0)
                              _TotalRow(
                                label: localizedText(
                                  mm,
                                  'Discount',
                                  'လျှော့ဈေး',
                                ),
                                amount:
                                    '- ${formatMoney(state.couponDiscount)}',
                              ),
                            const Divider(height: 22),
                            _TotalRow(
                              label: localizedText(mm, 'Total', 'စုစုပေါင်း'),
                              amount: formatMoney(total),
                              bold: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _submitting || method == null
                          ? null
                          : () => _submit(state, method),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                      ),
                      child: _submitting
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(localizedText(mm, 'Place order', 'မှာယူမည်')),
                    ),
                  ],
                ),
              ),
      );
    },
  );

  String? _required(String? value, bool isMyanmar) {
    if (value == null || value.trim().isEmpty) {
      return localizedText(
        isMyanmar,
        'This field is required.',
        'ဤအချက်အလက်ကို ဖြည့်ရန်လိုအပ်ပါသည်။',
      );
    }
    return null;
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      title,
      style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

class _PaymentDetails extends StatelessWidget {
  const _PaymentDetails({required this.method, required this.isMyanmar});

  final PaymentMethod method;
  final bool isMyanmar;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (method.accountName.isNotEmpty)
            _PaymentRow(
              label: localizedText(isMyanmar, 'Account name', 'အကောင့်အမည်'),
              value: method.accountName,
            ),
          if (method.accountNumber.isNotEmpty)
            _PaymentRow(
              label: localizedText(
                isMyanmar,
                'Account number',
                'အကောင့်နံပါတ်',
              ),
              value: method.accountNumber,
              copyable: true,
              isMyanmar: isMyanmar,
            ),
          if (method.instructions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(method.instructions),
            ),
          if (method.qrCodeUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            Center(
              child: SizedBox(
                width: 180,
                height: 180,
                child: ProductImage(
                  path: method.qrCodeUrl,
                  fit: BoxFit.contain,
                  borderRadius: 8,
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class _PaymentRow extends StatelessWidget {
  const _PaymentRow({
    required this.label,
    required this.value,
    this.copyable = false,
    this.isMyanmar = true,
  });

  final String label;
  final String value;
  final bool copyable;
  final bool isMyanmar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 130,
          child: Text(label, style: const TextStyle(color: Colors.black54)),
        ),
        Expanded(
          child: SelectableText(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        if (copyable)
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    localizedText(
                      isMyanmar,
                      'Account number copied',
                      'အကောင့်နံပါတ် Copy ကူးပြီးပါပြီ',
                    ),
                  ),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const Icon(Icons.copy_rounded, size: 15),
            label: Text(
              localizedText(isMyanmar, 'Copy', 'ကူးရန်'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
      ],
    ),
  );
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.amount,
    this.bold = false,
  });

  final String label;
  final String amount;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontWeight: bold ? FontWeight.w700 : null),
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            color: bold ? const Color(0xFF31594A) : null,
            fontWeight: bold ? FontWeight.w700 : null,
          ),
        ),
      ],
    ),
  );
}
