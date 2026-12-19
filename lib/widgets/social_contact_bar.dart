import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'store_widgets.dart';

class SocialLinkItem {
  const SocialLinkItem({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.url,
    required this.fallbackCopy,
  });

  final String id; // 'tiktok' | 'facebook' | 'viber' | 'messenger' | 'phone'
  final String label;
  final String subtitle;
  final String url;
  final String fallbackCopy;
}

const List<SocialLinkItem> pontPontSocialLinks = [
  SocialLinkItem(
    id: 'tiktok',
    label: 'TikTok',
    subtitle: '@pontpontbagshopmdy',
    url: 'https://www.tiktok.com/@pontpontbagshopmdy/',
    fallbackCopy: 'https://www.tiktok.com/@pontpontbagshopmdy/',
  ),
  SocialLinkItem(
    id: 'facebook',
    label: 'Facebook',
    subtitle: 'Pont Pont Bag Shop',
    url: 'https://www.facebook.com/yourlittleshopclothing',
    fallbackCopy: 'https://www.facebook.com/yourlittleshopclothing',
  ),
  SocialLinkItem(
    id: 'viber',
    label: 'Viber',
    subtitle: '+95 9 750 072 752',
    url: 'viber://chat?number=+959750072752',
    fallbackCopy: '09750072752',
  ),
  SocialLinkItem(
    id: 'messenger',
    label: 'Messenger',
    subtitle: 'm.me/yourlittleshopclothing',
    url: 'https://m.me/yourlittleshopclothing',
    fallbackCopy: 'https://m.me/yourlittleshopclothing',
  ),
  SocialLinkItem(
    id: 'phone',
    label: 'Call',
    subtitle: '09-750072752',
    url: 'tel:09750072752',
    fallbackCopy: '09750072752',
  ),
];

Future<void> launchSocialLink(
  BuildContext context,
  SocialLinkItem item, {
  bool isMyanmar = true,
}) async {
  final uri = Uri.parse(item.url);
  try {
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (launched) return;
  } catch (_) {}

  await Clipboard.setData(ClipboardData(text: item.fallbackCopy));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        localizedText(
          isMyanmar,
          'Could not open ${item.label}. Copied: ${item.fallbackCopy}',
          '${item.label} ဖွင့်မရပါ။ ${item.fallbackCopy} ကို Copy ကူးပေးထားပါသည်။',
        ),
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

class SocialContactBar extends StatelessWidget {
  const SocialContactBar({
    super.key,
    required this.isMyanmar,
    this.compact = true,
  });

  final bool isMyanmar;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (!compact) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in pontPontSocialLinks)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _BrandIconBadge(id: item.id, size: 40),
              title: Text(
                item.id == 'phone'
                    ? localizedText(isMyanmar, 'Phone Call', 'ဖုန်းခေါ်ရန်')
                    : item.label,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              subtitle: Text(
                item.subtitle,
                style: const TextStyle(fontSize: 12, color: Color(0xFF78716C)),
              ),
              trailing: const Icon(Icons.open_in_new_rounded, size: 18),
              onTap: () =>
                  launchSocialLink(context, item, isMyanmar: isMyanmar),
            ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final item in pontPontSocialLinks)
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () =>
                  launchSocialLink(context, item, isMyanmar: isMyanmar),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _BrandIconBadge(id: item.id, size: 42),
                    const SizedBox(height: 5),
                    Text(
                      item.id == 'phone'
                          ? localizedText(isMyanmar, 'Call', 'ဖုန်း')
                          : item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF44403C),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _BrandIconBadge extends StatelessWidget {
  const _BrandIconBadge({required this.id, required this.size});

  final String id;
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.28);
    switch (id) {
      case 'tiktok':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFF0F0F0F),
            borderRadius: radius,
          ),
          alignment: Alignment.center,
          child: CustomPaint(
            size: Size(size * 0.56, size * 0.56),
            painter: _TikTokIconPainter(),
          ),
        );
      case 'facebook':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFF1877F2),
            borderRadius: radius,
          ),
          alignment: Alignment.center,
          child: Text(
            'f',
            style: TextStyle(
              color: Colors.white,
              fontSize: size * 0.66,
              fontWeight: FontWeight.w900,
              height: 1.0,
            ),
          ),
        );
      case 'viber':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFF7360F2),
            borderRadius: radius,
          ),
          alignment: Alignment.center,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.chat_bubble_rounded,
                color: Colors.white.withValues(alpha: 0.22),
                size: size * 0.64,
              ),
              Icon(
                Icons.phone_in_talk_rounded,
                color: Colors.white,
                size: size * 0.48,
              ),
            ],
          ),
        );
      case 'messenger':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
              colors: [
                Color(0xFF00B2FF),
                Color(0xFF006AFF),
                Color(0xFFA033FF),
              ],
            ),
            borderRadius: radius,
          ),
          alignment: Alignment.center,
          child: CustomPaint(
            size: Size(size * 0.58, size * 0.58),
            painter: _MessengerIconPainter(),
          ),
        );
      default: // phone
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: const Color(0xFF059669),
            borderRadius: radius,
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.call_rounded,
            color: Colors.white,
            size: size * 0.52,
          ),
        );
    }
  }
}

class _TikTokIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    void drawNote(Offset offset, Color color) {
      final stroke = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.17
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final path = Path()
        ..moveTo(w * 0.56 + offset.dx, h * 0.14 + offset.dy)
        ..lineTo(w * 0.56 + offset.dx, h * 0.68 + offset.dy);
      canvas.drawPath(path, stroke);

      final hook = Path()
        ..moveTo(w * 0.56 + offset.dx, h * 0.17 + offset.dy)
        ..quadraticBezierTo(
          w * 0.60 + offset.dx,
          h * 0.36 + offset.dy,
          w * 0.84 + offset.dx,
          h * 0.38 + offset.dy,
        );
      canvas.drawPath(hook, stroke);

      final loopRect = Rect.fromCircle(
        center: Offset(w * 0.37 + offset.dx, h * 0.68 + offset.dy),
        radius: w * 0.19,
      );
      canvas.drawArc(loopRect, -1.3, 4.9, false, stroke);
    }

    drawNote(Offset(-w * 0.05, -h * 0.04), const Color(0xFF25F4EE));
    drawNote(Offset(w * 0.05, h * 0.04), const Color(0xFFFE2C55));
    drawNote(Offset.zero, Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MessengerIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bubblePaint = Paint()..color = Colors.white;
    canvas.drawOval(
      Rect.fromLTWH(w * 0.05, h * 0.05, w * 0.90, h * 0.82),
      bubblePaint,
    );
    final tail = Path()
      ..moveTo(w * 0.24, h * 0.78)
      ..lineTo(w * 0.20, h * 0.98)
      ..lineTo(w * 0.42, h * 0.84)
      ..close();
    canvas.drawPath(tail, bubblePaint);

    final boltPaint = Paint()..color = const Color(0xFF006AFF);
    final bolt = Path()
      ..moveTo(w * 0.24, h * 0.56)
      ..lineTo(w * 0.45, h * 0.34)
      ..lineTo(w * 0.55, h * 0.45)
      ..lineTo(w * 0.76, h * 0.34)
      ..lineTo(w * 0.55, h * 0.57)
      ..lineTo(w * 0.45, h * 0.46)
      ..close();
    canvas.drawPath(bolt, boltPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
