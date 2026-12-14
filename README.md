# Pont Pont Shop

A Flutter Android storefront for Pont Pont Handbag Shop. The app loads the
catalog from the shop API and supports Burmese/English browsing, product
search and categories, a shopping bag, coupon validation, delivery/payment
details, payment-slip upload, and guest checkout.

## Run

```sh
flutter pub get
flutter run
```

Build an Android APK with:

```sh
flutter build apk --release
```

## API

The API endpoint is configured in `lib/services/shop_api.dart`:

```text
https://pontpontbagshop.com/api/shop.php
```

The app uses the `BOOTSTRAP`, `VALIDATE_COUPON`, `UPLOAD_SLIP`, and
`CREATE_ORDER` actions. Checkout is guest-based; login, community, and admin
features are not part of this initial storefront.
