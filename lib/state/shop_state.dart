import 'package:flutter/foundation.dart';

import '../models.dart';
import '../services/shop_api.dart';

class CartLine {
  const CartLine({
    required this.product,
    required this.quantity,
    required this.color,
  });

  final Product product;
  final int quantity;
  final ProductColor? color;

  String get key => '${product.id}:${color?.code ?? ''}';

  CartLine withQuantity(int next) =>
      CartLine(product: product, quantity: next, color: color);

  JsonMap toOrderJson() => {
    'productId': product.id,
    'name': product.nameEn,
    'price': product.price,
    'quantity': quantity,
    if (color != null) 'color': color!.name,
  };
}

class ShopState extends ChangeNotifier {
  ShopState(this.api);

  final ShopApi api;

  ShopBootstrap? bootstrap;
  bool isLoading = false;
  bool isMyanmar = true;
  String? loadError;
  String? selectedCategory;
  String searchQuery = '';

  final Map<String, CartLine> _cart = {};
  String? couponCode;
  double couponDiscount = 0;
  bool isCheckingCoupon = false;

  List<Product> get products => bootstrap?.products ?? const [];
  List<ShopCategory> get categories => bootstrap?.categories ?? const [];
  List<PaymentMethod> get paymentMethods =>
      bootstrap?.paymentMethods ?? const [];
  List<DeliveryZone> get deliveryZones => bootstrap?.deliveryZones ?? const [];
  List<CartLine> get cartLines => _cart.values.toList(growable: false);
  int get cartItemCount =>
      _cart.values.fold(0, (total, line) => total + line.quantity);
  double get subtotal => _cart.values.fold(
    0,
    (total, line) => total + line.product.price * line.quantity,
  );
  bool get hasLoaded => bootstrap != null;

  List<Product> get visibleProducts {
    final query = searchQuery.trim().toLowerCase();
    return products
        .where((product) {
          final matchesCategory =
              selectedCategory == null ||
              product.category == selectedCategory ||
              product.categoryMm == selectedCategory;
          final matchesSearch =
              query.isEmpty ||
              product.nameEn.toLowerCase().contains(query) ||
              product.nameMm.toLowerCase().contains(query) ||
              product.category.toLowerCase().contains(query) ||
              product.categoryMm.toLowerCase().contains(query);
          return matchesCategory && matchesSearch;
        })
        .toList(growable: false);
  }

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    notifyListeners();
    try {
      bootstrap = await api.fetchBootstrap();
    } on ApiException catch (error) {
      loadError = error.message;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void toggleLanguage() {
    isMyanmar = !isMyanmar;
    notifyListeners();
  }

  void setCategory(String? category) {
    selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    searchQuery = query;
    notifyListeners();
  }

  void addToCart(Product product, {ProductColor? color}) {
    if (product.hidePrice ||
        product.outOfStock ||
        (color?.outOfStock ?? false)) {
      return;
    }
    final line = CartLine(product: product, quantity: 1, color: color);
    final existing = _cart[line.key];
    _cart[line.key] = existing == null
        ? line
        : existing.withQuantity(existing.quantity + 1);
    _resetCoupon();
    notifyListeners();
  }

  void updateQuantity(CartLine line, int quantity) {
    if (quantity <= 0) {
      _cart.remove(line.key);
    } else {
      _cart[line.key] = line.withQuantity(quantity);
    }
    _resetCoupon();
    notifyListeners();
  }

  void removeFromCart(CartLine line) {
    _cart.remove(line.key);
    _resetCoupon();
    notifyListeners();
  }

  Future<CouponValidation> applyCoupon(String code) async {
    if (_cart.isEmpty) {
      throw const ApiException('Add an item to your cart first.');
    }
    isCheckingCoupon = true;
    notifyListeners();
    try {
      final result = await api.validateCoupon(code: code, subtotal: subtotal);
      couponCode = code.trim();
      couponDiscount = result.discount.clamp(0, subtotal).toDouble();
      return result;
    } finally {
      isCheckingCoupon = false;
      notifyListeners();
    }
  }

  Future<OrderResult> placeOrder({
    required String customerName,
    required String phone,
    required String city,
    required String address,
    required PaymentMethod paymentMethod,
    String? slipPath,
    String? notes,
  }) async {
    if (_cart.isEmpty) {
      throw const ApiException('Your cart is empty.');
    }
    String? slipUrl;
    if (slipPath != null) {
      slipUrl = await api.uploadSlip(slipPath);
    }
    final result = await api.createOrder(
      items: _cart.values.map((line) => line.toOrderJson()).toList(),
      customerName: customerName,
      phone: phone,
      city: city,
      address: address,
      paymentMethod: paymentMethod.code.isNotEmpty
          ? paymentMethod.code
          : paymentMethod.name,
      slipUrl: slipUrl,
      couponCode: couponCode,
      notes: notes,
    );
    _cart.clear();
    _resetCoupon();
    notifyListeners();
    return result;
  }

  void _resetCoupon() {
    couponCode = null;
    couponDiscount = 0;
  }

  @override
  void dispose() {
    api.close();
    super.dispose();
  }
}
