import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pont_pont_shop/models.dart';
import 'package:pont_pont_shop/services/shop_api.dart';
import 'package:pont_pont_shop/state/shop_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  group('ShopBootstrap', () {
    test('parses products, category labels, payment methods, and delivery', () {
      final bootstrap = ShopBootstrap.fromJson({
        'products': [
          {
            'id': 'bag-1',
            'nameEn': 'Daily Tote',
            'nameMm': 'နေ့စဉ်သုံးအိတ်',
            'price': '25000',
            'colors': [
              {
                'name': 'Black',
                'hex': '#222222',
                'outOfStock': false,
                'code': 'black',
              },
            ],
          },
        ],
        'categories': [
          {'id': 'tote', 'labelEn': 'Tote', 'labelMm': 'လက်ကိုင်အိတ်'},
          {'id': 'All', 'labelEn': 'All Bags', 'labelMm': 'အိတ်အားလုံး'},
        ],
        'paymentMethods': [
          {
            'id': 'pay-1',
            'code': 'wallet',
            'name': 'Wallet',
            'nameMm': 'ပိုက်ဆံအိတ်',
            'isActive': true,
          },
          {
            'id': 'pay-2',
            'code': 'inactive',
            'name': 'Inactive',
            'isActive': false,
          },
        ],
        'deliveryZones': [
          {'name': 'Yangon', 'fee': '3000'},
        ],
        'deliveryConfig': {'freeEnabled': true, 'freeThreshold': 50000},
        'settings': {'shop_name': 'Pont Pont', 'shop_name_mm': 'ပွင့်ပွင့်'},
      });

      expect(bootstrap.products.single.price, 25000);
      expect(bootstrap.products.single.colors.single.code, 'black');
      expect(bootstrap.categories, hasLength(1));
      expect(bootstrap.categories.single.localizedLabel(true), 'လက်ကိုင်အိတ်');
      expect(bootstrap.paymentMethods.single.code, 'wallet');
      expect(bootstrap.deliveryZones.single.fee, 3000);
      expect(bootstrap.freeDeliveryEnabled, isTrue);
      expect(bootstrap.freeDeliveryThreshold, 50000);
    });
  });

  group('ShopApi', () {
    test(
      'loads the storefront bootstrap from the configured endpoint',
      () async {
        late http.Request captured;
        final api = ShopApi(
          client: MockClient((request) async {
            captured = request;
            return http.Response(
              '{"products":[],"categories":[],"settings":{}}',
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        );
        addTearDown(api.close);

        final result = await api.fetchBootstrap();

        expect(captured.method, 'GET');
        expect(captured.url.host, 'pontpontbagshop.com');
        expect(captured.url.path, '/api/shop.php');
        expect(captured.url.queryParameters['action'], 'BOOTSTRAP');
        expect(result.products, isEmpty);
      },
    );

    test(
      'sends checkout fields and reports a rejected server request',
      () async {
        late http.Request captured;
        final api = ShopApi(
          client: MockClient((request) async {
            captured = request;
            return http.Response(
              '{"success":true,"orderId":"PP-1"}',
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        );
        addTearDown(api.close);

        final result = await api.createOrder(
          items: [
            {'productId': 'bag-1', 'quantity': 1},
          ],
          customerName: 'Test',
          phone: '09123456789',
          city: 'Yangon',
          address: 'Test address',
          paymentMethod: 'wallet',
        );
        final requestBody = jsonMap(jsonDecode(captured.body));

        expect(result.orderId, 'PP-1');
        expect(requestBody['action'], 'CREATE_ORDER');
        final order = jsonMap(requestBody['order']);
        expect(order['items'], hasLength(1));
        expect(order['paymentMethod'], 'wallet');

        final rejectedApi = ShopApi(
          client: MockClient(
            (_) async => http.Response('<html>Not Acceptable</html>', 406),
          ),
        );
        addTearDown(rejectedApi.close);

        await expectLater(
          rejectedApi.createOrder(
            items: const [],
            customerName: 'Test',
            phone: '09123456789',
            city: 'Yangon',
            address: 'Test address',
            paymentMethod: 'wallet',
          ),
          throwsA(
            isA<ApiException>().having(
              (error) => error.message,
              'message',
              contains('HTTP 406'),
            ),
          ),
        );
      },
    );
  });

  group('ShopState cart', () {
    late ShopState state;

    setUp(() {
      state = ShopState(
        ShopApi(client: MockClient((_) async => http.Response('{}', 200))),
      );
    });

    tearDown(() => state.dispose());

    test('adds matching product/color lines together and updates totals', () {
      const product = Product(
        id: 'bag-1',
        nameEn: 'Daily Tote',
        nameMm: 'နေ့စဉ်သုံးအိတ်',
        category: 'tote',
        categoryMm: 'လက်ကိုင်အိတ်',
        price: 25000,
        originalPrice: null,
        image: '',
        colors: [],
        descriptionEn: '',
        descriptionMm: '',
        outOfStock: false,
        isPromotion: false,
        hidePrice: false,
        badge: '',
        material: '',
        dimensions: '',
        stock: 5,
      );
      const black = ProductColor(
        name: 'Black',
        hex: '#000000',
        outOfStock: false,
        code: 'black',
        image: '',
      );

      state.addToCart(product, color: black);
      state.addToCart(product, color: black);

      expect(state.cartItemCount, 2);
      expect(state.cartLines, hasLength(1));
      expect(state.subtotal, 50000);

      state.updateQuantity(state.cartLines.single, 1);
      expect(state.cartItemCount, 1);
      expect(state.subtotal, 25000);
    });

    test('does not add hidden-price or unavailable products', () {
      const product = Product(
        id: 'hidden',
        nameEn: 'Special item',
        nameMm: '',
        category: '',
        categoryMm: '',
        price: 10000,
        originalPrice: null,
        image: '',
        colors: [],
        descriptionEn: '',
        descriptionMm: '',
        outOfStock: false,
        isPromotion: false,
        hidePrice: true,
        badge: '',
        material: '',
        dimensions: '',
        stock: null,
      );

      state.addToCart(product);
      expect(state.cartLines, isEmpty);
      expect(state.cartItemCount, 0);
    });
  });
}
