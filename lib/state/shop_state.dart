import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    'nameEn': product.nameEn,
    'nameMm': product.nameMm,
    'selectedColor': color?.name ?? 'Default',
    'price': product.price,
    'quantity': quantity,
  };
}

class ShopState extends ChangeNotifier {
  ShopState(this.api) {
    _restorePreferences();
  }

  final ShopApi api;

  ShopBootstrap? bootstrap;
  bool isLoading = false;
  bool isMyanmar = true;
  String? loadError;
  static const int pageSize = 20;

  String? selectedCategory;
  String searchQuery = '';
  bool promotionsOnly = false;
  int currentPage = 1;

  final Map<String, CartLine> _cart = {};
  String? couponCode;
  double couponDiscount = 0;
  bool isCheckingCoupon = false;
  final Set<String> favoriteIds = {};

  Future<void> _restorePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    isMyanmar = prefs.getBool('pontpont_language_myanmar') ?? true;
    favoriteIds
      ..clear()
      ..addAll(prefs.getStringList('pontpont_favorites') ?? const []);
    notifyListeners();
  }

  Future<void> toggleFavorite(String productId) async {
    if (favoriteIds.contains(productId)) {
      favoriteIds.remove(productId);
    } else {
      favoriteIds.add(productId);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('pontpont_favorites', favoriteIds.toList());
    notifyListeners();
  }

  List<Product> get favoriteProducts =>
      products.where((product) => favoriteIds.contains(product.id)).toList();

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
          if (promotionsOnly && !product.isPromotion) return false;
          final matchesCategory =
              selectedCategory == null ||
              product.category == selectedCategory ||
              product.categoryMm == selectedCategory;
          final matchesSearch =
              query.isEmpty ||
              product.id.toLowerCase().contains(query) ||
              product.productCode.toLowerCase().contains(query) ||
              product.colors.any((c) => c.code.toLowerCase().contains(query)) ||
              product.nameEn.toLowerCase().contains(query) ||
              product.nameMm.toLowerCase().contains(query) ||
              product.category.toLowerCase().contains(query) ||
              product.categoryMm.toLowerCase().contains(query);
          return matchesCategory && matchesSearch;
        })
        .toList(growable: false);
  }

  int get totalPages {
    final count = visibleProducts.length;
    if (count == 0) return 1;
    return (count / pageSize).ceil();
  }

  List<Product> get pagedProducts {
    final all = visibleProducts;
    if (all.isEmpty) return const [];
    final safePage = currentPage.clamp(1, totalPages);
    final start = (safePage - 1) * pageSize;
    final end = (start + pageSize).clamp(0, all.length);
    return all.sublist(start, end);
  }

  void setPage(int page) {
    final next = page.clamp(1, totalPages);
    if (next == currentPage) return;
    currentPage = next;
    notifyListeners();
  }

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    notifyListeners();
    try {
      bootstrap = await api.fetchBootstrap();
      currentPage = 1;
    } on ApiException catch (error) {
      loadError = error.message;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleLanguage() async {
    isMyanmar = !isMyanmar;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pontpont_language_myanmar', isMyanmar);
    notifyListeners();
  }

  void setCategory(String? category) {
    selectedCategory = category;
    promotionsOnly = false;
    currentPage = 1;
    notifyListeners();
  }

  void showPromotions() {
    selectedCategory = null;
    promotionsOnly = true;
    currentPage = 1;
    notifyListeners();
  }

  void showAll() {
    selectedCategory = null;
    promotionsOnly = false;
    currentPage = 1;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    searchQuery = query;
    currentPage = 1;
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
    String city = '',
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
      paymentSlip: slipUrl,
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
