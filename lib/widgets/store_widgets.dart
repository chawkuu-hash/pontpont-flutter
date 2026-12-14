import 'package:material_ui/material_ui.dart';

import '../models.dart';

String localizedText(bool myanmar, String english, String myanmarText) =>
    myanmar && myanmarText.isNotEmpty ? myanmarText : english;

String formatMoney(double amount) {
  final digits = amount.round().toString();
  return 'Ks ${digits.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')}';
}

Uri productImageUri(String path) {
  final parsed = Uri.tryParse(path);
  if (parsed != null && parsed.hasScheme) return parsed;
  return Uri.parse('https://pontpontbagshop.com/').resolve(path);
}

class ProductImage extends StatelessWidget {
  const ProductImage({
    required this.path,
    this.fit = BoxFit.cover,
    this.borderRadius = 0,
    super.key,
  });

  final String path;
  final BoxFit fit;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final image = path.trim();
    final fallback = Container(
      color: const Color(0xFFF2EEE6),
      alignment: Alignment.center,
      child: const Icon(
        Icons.shopping_bag_outlined,
        size: 38,
        color: Color(0xFF8A927F),
      ),
    );
    if (image.isEmpty) return fallback;
    final content = Image.network(
      productImageUri(image).toString(),
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: const Color(0xFFF2EEE6),
          alignment: Alignment.center,
          child: const SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
    );
    if (borderRadius == 0) return content;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: content,
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    required this.product,
    required this.isMyanmar,
    required this.onTap,
    super.key,
  });

  final Product product;
  final bool isMyanmar;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ProductImage(path: product.image),
                  if (product.outOfStock)
                    Container(
                      color: Colors.black.withValues(alpha: 0.38),
                      alignment: Alignment.center,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          child: Text(
                            localizedText(
                              isMyanmar,
                              'Sold out',
                              'ပစ္စည်းပြတ်နေသည်',
                            ),
                            style: textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    )
                  else if (product.isPromotion)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFF31594A),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Text(
                            localizedText(isMyanmar, 'SALE', 'လျှော့ဈေး'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.localizedName(isMyanmar),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 7),
                  if (product.hidePrice)
                    Text(
                      localizedText(
                        isMyanmar,
                        'Contact for price',
                        'ဈေးနှုန်းမေးမြန်းရန်',
                      ),
                      style: textTheme.labelLarge?.copyWith(
                        color: const Color(0xFF31594A),
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  else
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            formatMoney(product.price),
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelLarge?.copyWith(
                              color: const Color(0xFF31594A),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (product.originalPrice != null &&
                            product.originalPrice! > product.price) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              formatMoney(product.originalPrice!),
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: Colors.grey,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ),
                        ],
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
}

class ErrorNotice extends StatelessWidget {
  const ErrorNotice({
    required this.message,
    required this.onRetry,
    required this.isMyanmar,
    super.key,
  });

  final String message;
  final VoidCallback onRetry;
  final bool isMyanmar;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 48,
            color: Color(0xFF7E887A),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(
              localizedText(isMyanmar, 'Try again', 'ထပ်ကြိုးစားရန်'),
            ),
          ),
        ],
      ),
    ),
  );
}
