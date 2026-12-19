typedef JsonMap = Map<String, dynamic>;

JsonMap jsonMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, value) => MapEntry(key.toString(), value));
  }
  return <String, dynamic>{};
}

String jsonString(Object? value, [String fallback = '']) {
  if (value == null) return fallback;
  return value.toString();
}

double jsonNumber(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(jsonString(value)) ?? 0;
}

bool jsonBool(Object? value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  return const {'true', '1', 'yes'}.contains(jsonString(value).toLowerCase());
}

List<JsonMap> jsonMapList(Object? value) {
  if (value is! List) return const [];
  return value.map(jsonMap).where((item) => item.isNotEmpty).toList();
}

class ProductColor {
  const ProductColor({
    required this.name,
    required this.hex,
    required this.outOfStock,
    required this.code,
    required this.image,
  });

  final String name;
  final String hex;
  final bool outOfStock;
  final String code;
  final String image;

  factory ProductColor.fromJson(JsonMap json) => ProductColor(
    name: jsonString(json['name']),
    hex: jsonString(json['hex']),
    outOfStock: jsonBool(json['outOfStock']),
    code: jsonString(json['code']),
    image: jsonString(json['image']),
  );
}

class Product {
  const Product({
    required this.id,
    this.productCode = '',
    required this.nameEn,
    required this.nameMm,
    required this.category,
    required this.categoryMm,
    required this.price,
    required this.originalPrice,
    required this.image,
    required this.colors,
    required this.descriptionEn,
    required this.descriptionMm,
    required this.outOfStock,
    required this.isPromotion,
    required this.hidePrice,
    required this.badge,
    required this.material,
    required this.dimensions,
    required this.stock,
  });

  final String id;
  final String productCode;
  final String nameEn;
  final String nameMm;
  final String category;
  final String categoryMm;
  final double price;
  final double? originalPrice;
  final String image;
  final List<ProductColor> colors;
  final String descriptionEn;
  final String descriptionMm;
  final bool outOfStock;
  final bool isPromotion;
  final bool hidePrice;
  final String badge;
  final String material;
  final String dimensions;
  final int? stock;

  factory Product.fromJson(JsonMap json) {
    final original = json['originalPrice'];
    return Product(
      id: jsonString(json['id']),
      productCode: jsonString(json['productCode']),
      nameEn: jsonString(json['nameEn']),
      nameMm: jsonString(json['nameMm']),
      category: jsonString(json['category']),
      categoryMm: jsonString(json['categoryMm']),
      price: jsonNumber(json['price']),
      originalPrice: original == null ? null : jsonNumber(original),
      image: jsonString(json['image']),
      colors: jsonMapList(json['colors'])
          .map(ProductColor.fromJson)
          .toList(growable: false),
      descriptionEn: jsonString(json['descriptionEn']),
      descriptionMm: jsonString(json['descriptionMm']),
      outOfStock: jsonBool(json['outOfStock']),
      isPromotion:
          jsonBool(json['isPromotion']) || jsonBool(json['isOnPromotion']),
      hidePrice: jsonBool(json['hidePrice']),
      badge: jsonString(json['badge']),
      material: jsonString(json['material']),
      dimensions: jsonString(json['dimensions']),
      stock: json['stock'] is num ? (json['stock'] as num).toInt() : null,
    );
  }

  String get displayId {
    if (productCode.trim().isNotEmpty) return productCode.trim();
    for (final c in colors) {
      if (c.code.trim().isNotEmpty) return c.code.trim();
    }
    return id;
  }

  String localizedName(bool myanmar) =>
      myanmar && nameMm.isNotEmpty ? nameMm : nameEn;

  String localizedDescription(bool myanmar) =>
      myanmar && descriptionMm.isNotEmpty ? descriptionMm : descriptionEn;
}

class ShopCategory {
  const ShopCategory({
    required this.id,
    required this.labelEn,
    required this.labelMm,
  });

  final String id;
  final String labelEn;
  final String labelMm;

  factory ShopCategory.fromJson(JsonMap json) => ShopCategory(
    id: jsonString(json['id']),
    labelEn: jsonString(json['labelEn']),
    labelMm: jsonString(json['labelMm']),
  );

  String localizedLabel(bool myanmar) =>
      myanmar && labelMm.isNotEmpty ? labelMm : labelEn;
}

class PaymentMethod {
  const PaymentMethod({
    required this.id,
    required this.code,
    required this.name,
    required this.nameMm,
    required this.accountName,
    required this.accountNumber,
    required this.instructions,
    required this.qrCodeUrl,
    required this.requiresSlip,
    required this.isActive,
  });

  final String id;
  final String code;
  final String name;
  final String nameMm;
  final String accountName;
  final String accountNumber;
  final String instructions;
  final String qrCodeUrl;
  final bool requiresSlip;
  final bool isActive;

  factory PaymentMethod.fromJson(JsonMap json) => PaymentMethod(
    id: jsonString(json['id']),
    code: jsonString(json['code']),
    name: jsonString(json['name']),
    nameMm: jsonString(json['nameMm']),
    accountName: jsonString(json['accountName']),
    accountNumber: jsonString(json['accountNumber']),
    instructions: jsonString(json['instructions']),
    qrCodeUrl: jsonString(json['qrCodeUrl']),
    requiresSlip: jsonBool(json['requiresSlip']),
    isActive: jsonBool(json['isActive']),
  );

  String localizedName(bool myanmar) =>
      myanmar && nameMm.isNotEmpty ? nameMm : name;
}

class DeliveryZone {
  const DeliveryZone({required this.name, required this.fee});

  final String name;
  final double fee;

  factory DeliveryZone.fromJson(JsonMap json) => DeliveryZone(
    name: jsonString(json['name']),
    fee: jsonNumber(json['fee']),
  );
}

class Announcement {
  const Announcement({
    required this.title,
    required this.content,
    required this.image,
  });

  final String title;
  final String content;
  final String image;

  factory Announcement.fromJson(JsonMap json) => Announcement(
    title: jsonString(json['title']),
    content: jsonString(json['content']),
    image: jsonString(json['image']),
  );
}

class ChatbotConfig {
  const ChatbotConfig({
    required this.enabled,
    required this.botName,
    required this.welcomeMessageMm,
    required this.welcomeMessageEn,
  });

  final bool enabled;
  final String botName;
  final String welcomeMessageMm;
  final String welcomeMessageEn;

  factory ChatbotConfig.fromJson(JsonMap json) => ChatbotConfig(
    enabled: json.containsKey('enabled') ? jsonBool(json['enabled']) : true,
    botName: jsonString(json['botName']),
    welcomeMessageMm: jsonString(json['welcomeMessageMm']),
    welcomeMessageEn: jsonString(json['welcomeMessageEn']),
  );
}

class ShopBootstrap {
  const ShopBootstrap({
    required this.products,
    required this.categories,
    required this.announcements,
    required this.paymentMethods,
    required this.deliveryZones,
    required this.shopName,
    required this.shopNameMm,
    required this.shopSubtitle,
    required this.freeDeliveryEnabled,
    required this.freeDeliveryThreshold,
    this.orders = const [],
    this.chatbotConfig,
    this.myChatHistory = const [],
    this.shopPhone = '09-963000502',
  });

  final List<Product> products;
  final List<ShopCategory> categories;
  final List<Announcement> announcements;
  final List<PaymentMethod> paymentMethods;
  final List<DeliveryZone> deliveryZones;
  final String shopName;
  final String shopNameMm;
  final String shopSubtitle;
  final bool freeDeliveryEnabled;
  final double freeDeliveryThreshold;
  final List<JsonMap> orders;
  final ChatbotConfig? chatbotConfig;
  final List<JsonMap> myChatHistory;
  final String shopPhone;

  factory ShopBootstrap.fromJson(JsonMap json) {
    final settings = jsonMap(json['settings']);
    final deliveryConfig = jsonMap(json['deliveryConfig']);
    final zoneData = json['deliveryZones'] ?? deliveryConfig['zones'];
    final products = jsonMapList(json['products'])
        .map(Product.fromJson)
        .where((product) => product.id.isNotEmpty)
        .toList(growable: false);
    final categories = jsonMapList(json['categories'])
        .map(ShopCategory.fromJson)
        .where(
          (category) =>
              category.id.isNotEmpty && category.id.toLowerCase() != 'all',
        )
        .toList(growable: false);
    final announcements = jsonMapList(json['announcements'])
        .map(Announcement.fromJson)
        .toList(growable: false);
    final paymentMethods = jsonMapList(json['paymentMethods'])
        .map(PaymentMethod.fromJson)
        .where((method) => method.isActive)
        .toList(growable: false);
    final deliveryZones = jsonMapList(zoneData)
        .map(DeliveryZone.fromJson)
        .where((zone) => zone.name.isNotEmpty)
        .toList(growable: false);
    final orders = jsonMapList(json['orders']);
    final rawChatbot = jsonMap(json['chatbotConfig']);
    final chatbotConfig = rawChatbot.isNotEmpty
        ? ChatbotConfig.fromJson(rawChatbot)
        : null;
    final myChatHistory = jsonMapList(json['myChatHistory']);
    final phone = jsonString(
      settings['contact_phone'] ?? settings['shop_phone'] ?? settings['phone'],
      '09-963000502',
    );
    return ShopBootstrap(
      products: products,
      categories: categories,
      announcements: announcements,
      paymentMethods: paymentMethods,
      deliveryZones: deliveryZones,
      shopName: jsonString(settings['shop_name'], 'Pont Pont'),
      shopNameMm: jsonString(settings['shop_name_mm'], 'ပွင့်ပွင့်'),
      shopSubtitle: jsonString(settings['shop_subtitle']),
      freeDeliveryEnabled: jsonBool(
        deliveryConfig['freeEnabled'] ?? settings['free_delivery_enabled'],
      ),
      freeDeliveryThreshold: jsonNumber(
        deliveryConfig['freeThreshold'] ?? settings['free_delivery_threshold'],
      ),
      orders: orders,
      chatbotConfig: chatbotConfig,
      myChatHistory: myChatHistory,
      shopPhone: phone.isNotEmpty ? phone : '09-963000502',
    );
  }
}

class CouponValidation {
  const CouponValidation({
    required this.valid,
    required this.discount,
    required this.message,
  });

  final bool valid;
  final double discount;
  final String message;

  factory CouponValidation.fromJson(JsonMap json) {
    final valid = json.containsKey('valid')
        ? jsonBool(json['valid'])
        : jsonBool(json['success']);
    return CouponValidation(
      valid: valid,
      discount: jsonNumber(
        json['discountAmount'] ?? json['discount'] ?? json['amount'],
      ),
      message: jsonString(json['message']),
    );
  }
}

class OrderResult {
  const OrderResult({required this.orderId, required this.message});

  final String orderId;
  final String message;

  factory OrderResult.fromJson(JsonMap json) => OrderResult(
    orderId: jsonString(json['orderId'] ?? json['id']),
    message: jsonString(json['message']),
  );
}
