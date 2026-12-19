import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';
import '../services/api_session_client.dart';
import '../services/chat_api.dart';
import '../state/shop_state.dart';
import '../widgets/store_widgets.dart';
import 'product_detail_screen.dart';

class _LiveChatEntry {
  const _LiveChatEntry({
    required this.role,
    required this.text,
    required this.ts,
    required this.time,
    this.products = const [],
  });

  final String role; // 'user' | 'bot'
  final String text;
  final int ts;
  final String time;
  final List<JsonMap> products;

  JsonMap toJson() => {
    'role': role,
    'text': text,
    'ts': ts,
    'time': time,
    if (products.isNotEmpty) 'products': products,
  };

  factory _LiveChatEntry.fromJson(JsonMap json) => _LiveChatEntry(
    role: jsonString(json['role']) == 'user' ? 'user' : 'bot',
    text: jsonString(json['text']),
    ts: jsonNumber(json['ts']).round(),
    time: jsonString(json['time']),
    products: jsonMapList(json['products']),
  );
}

class LiveChatScreen extends StatefulWidget {
  const LiveChatScreen({super.key, this.showBackButton = false});

  final bool showBackButton;

  @override
  State<LiveChatScreen> createState() => _LiveChatScreenState();
}

class _LiveChatScreenState extends State<LiveChatScreen> {
  static const _historyKey = 'pontpont_live_chat_history';
  static const _sessionKey = 'pontpont_live_chat_session';
  static const _maxEntries = 40;
  static const _retentionMs = 7 * 24 * 60 * 60 * 1000;

  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  late final ChatApi _chatApi;

  bool _initialized = false;
  bool _syncedServerHistory = false;
  bool _isTyping = false;
  String _sessionId = '';
  List<_LiveChatEntry> _messages = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _chatApi = ChatApi(context.read<ApiSessionClient>());
      _restoreLocalHistory();
    }
    final bootstrap = context.watch<ShopState>().bootstrap;
    if (!_syncedServerHistory &&
        bootstrap != null &&
        bootstrap.myChatHistory.isNotEmpty) {
      _syncedServerHistory = true;
      _syncServerHistoryIfNeeded(bootstrap.myChatHistory);
    }
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _formatTime(DateTime dt) {
    final local = dt.toLocal();
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final min = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$min $period';
  }

  Future<String> _getOrCreateSessionId() async {
    if (_sessionId.isNotEmpty) return _sessionId;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_sessionKey);
    final now = DateTime.now().millisecondsSinceEpoch;
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonMap(jsonDecode(raw));
        final id = jsonString(decoded['id']);
        final ts = jsonNumber(decoded['ts']).round();
        if (id.isNotEmpty && (now - ts) < _retentionMs) {
          _sessionId = id;
          return id;
        }
      } catch (_) {}
    }
    final rand = Random().nextInt(999999).toString().padLeft(6, '0');
    final sid = 'app-$now-$rand';
    _sessionId = sid;
    await prefs.setString(_sessionKey, jsonEncode({'id': sid, 'ts': now}));
    return sid;
  }

  List<_LiveChatEntry> _prune(List<_LiveChatEntry> list) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final valid = list
        .where(
          (item) =>
              item.text.isNotEmpty &&
              (item.ts <= 0 || (now - item.ts) <= _retentionMs),
        )
        .toList();
    if (valid.length > _maxEntries) {
      return valid.sublist(valid.length - _maxEntries);
    }
    return valid;
  }

  Future<void> _restoreLocalHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonMapList(jsonDecode(raw))
          .map(_LiveChatEntry.fromJson)
          .toList();
      final pruned = _prune(list);
      if (mounted) {
        setState(() => _messages = pruned);
        _scrollToBottom();
      }
      if (pruned.length != list.length) {
        await prefs.setString(
          _historyKey,
          jsonEncode(pruned.map((e) => e.toJson()).toList()),
        );
      }
    } catch (_) {}
  }

  Future<void> _syncServerHistoryIfNeeded(List<JsonMap> serverTurns) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw != null && raw.isNotEmpty && raw != '[]') return;
    if (_messages.isNotEmpty) return;

    final converted = <_LiveChatEntry>[];
    String? lastSid;
    for (final turn in serverTurns) {
      final sid = jsonString(turn['sessionId']);
      if (sid.isNotEmpty) lastSid = sid;
      final createdRaw = jsonString(turn['createdAt']);
      final parsedDt = DateTime.tryParse(createdRaw) ?? DateTime.now();
      final ts = parsedDt.millisecondsSinceEpoch;
      final timeLabel = _formatTime(parsedDt);
      final userMsg = jsonString(turn['userMessage']).trim();
      final botReply = jsonString(turn['botReply']).trim();
      if (userMsg.isNotEmpty) {
        converted.add(
          _LiveChatEntry(role: 'user', text: userMsg, ts: ts, time: timeLabel),
        );
      }
      if (botReply.isNotEmpty) {
        converted.add(
          _LiveChatEntry(role: 'bot', text: botReply, ts: ts, time: timeLabel),
        );
      }
    }
    final capped = _prune(converted);
    if (capped.isEmpty) return;
    await prefs.setString(
      _historyKey,
      jsonEncode(capped.map((e) => e.toJson()).toList()),
    );
    if (lastSid != null) {
      _sessionId = lastSid;
      await prefs.setString(
        _sessionKey,
        jsonEncode({
          'id': lastSid,
          'ts': DateTime.now().millisecondsSinceEpoch,
        }),
      );
    }
    if (mounted) {
      setState(() => _messages = capped);
      _scrollToBottom();
    }
  }

  Future<void> _persistHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final capped = _prune(_messages);
    await prefs.setString(
      _historyKey,
      jsonEncode(capped.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
    await prefs.remove(_sessionKey);
    _sessionId = '';
    if (mounted) {
      setState(() => _messages = []);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage([String? preset]) async {
    final text = (preset ?? _inputController.text).trim();
    if (text.isEmpty || _isTyping) return;
    if (preset == null) _inputController.clear();

    final historyForAi = _messages
        .take(_messages.length)
        .toList()
        .reversed
        .take(8)
        .toList()
        .reversed
        .map((m) => {'role': m.role, 'text': m.text})
        .toList();

    final shopState = context.read<ShopState>();
    final botCfg = shopState.bootstrap?.chatbotConfig;
    final isMm = shopState.isMyanmar;

    final now = DateTime.now();
    setState(() {
      _messages = _prune([
        ..._messages,
        _LiveChatEntry(
          role: 'user',
          text: text,
          ts: now.millisecondsSinceEpoch,
          time: _formatTime(now),
        ),
      ]);
      _isTyping = true;
    });
    _scrollToBottom();
    await _persistHistory();

    try {
      String replyText = '';
      List<JsonMap> products = const [];

      if (botCfg == null || botCfg.enabled) {
        final sid = await _getOrCreateSessionId();
        final data = await _chatApi.sendLiveChatMessage(
          message: text,
          sessionId: sid,
          history: historyForAi,
        );
        replyText = jsonString(data['reply']).trim();
        products = jsonMapList(data['products']);
      }

      if (replyText.isEmpty && products.isEmpty) {
        replyText = _fallbackReply(text, shopState, isMm);
      }

      if (!mounted) return;
      final replyNow = DateTime.now();
      setState(() {
        _messages = _prune([
          ..._messages,
          _LiveChatEntry(
            role: 'bot',
            text: replyText,
            ts: replyNow.millisecondsSinceEpoch,
            time: _formatTime(replyNow),
            products: products,
          ),
        ]);
        _isTyping = false;
      });
      _scrollToBottom();
      await _persistHistory();
    } catch (_) {
      if (!mounted) return;
      final replyNow = DateTime.now();
      setState(() {
        _messages = _prune([
          ..._messages,
          _LiveChatEntry(
            role: 'bot',
            text: _fallbackReply(text, shopState, isMm),
            ts: replyNow.millisecondsSinceEpoch,
            time: _formatTime(replyNow),
          ),
        ]);
        _isTyping = false;
      });
      _scrollToBottom();
      await _persistHistory();
    }
  }

  String _fallbackReply(String query, ShopState shopState, bool isMm) {
    final phone = shopState.bootstrap?.shopPhone ?? '09-963000502';
    final lower = query.toLowerCase();
    if (lower.contains('ဖုန်း') || lower.contains('phone')) {
      return isMm
          ? 'ဆက်သွယ်ရန် ဖုန်းနံပါတ်: **$phone**\nနေ့စဉ် နံနက် 8:00 AM မှ ညနေ 7:00 PM အထိ ဆက်သွယ်နိုင်ပါတယ်ရှင်။'
          : 'Contact Phone: **$phone**\nOpen daily 8:00 AM - 7:00 PM.';
    }
    if (lower.contains('ပို့ဆောင်') || lower.contains('delivery')) {
      final zones = shopState.deliveryZones;
      if (zones.isNotEmpty) {
        final summary = zones
            .take(5)
            .map((z) => '• ${z.name}: ${formatMoney(z.fee)}')
            .join('\n');
        return isMm
            ? 'ပို့ဆောင်ခ နှုန်းထားများ:\n$summary\n\nအသေးစိတ်မေးမြန်းရန် $phone သို့ ဆက်သွယ်နိုင်ပါတယ်ရှင်။'
            : 'Delivery fees:\n$summary\n\nContact $phone for details.';
      }
    }
    return isMm
        ? 'လက်ရှိ Live Chat ဆာဗာနှင့် ချိတ်ဆက်မရဖြစ်နေပါသည်။ အမြန်ဆုံး အကူအညီရယူရန် **$phone** သို့ ဆက်သွယ်ပေးပါရှင်။'
        : 'Live Chat is temporarily unavailable. Please contact **$phone** for immediate assistance.';
  }

  String _welcomeText(ShopState state) {
    final cfg = state.bootstrap?.chatbotConfig;
    if (state.isMyanmar) {
      if (cfg != null && cfg.welcomeMessageMm.trim().isNotEmpty) {
        return cfg.welcomeMessageMm.trim();
      }
      return 'မင်္ဂလာပါရှင် 👋 ပုံ့ပုံ့ အိတ်ဆိုင် Live Chat မှ ကြိုဆိုပါတယ်။ အိတ်ဒီဇိုင်းများ၊ ဈေးနှုန်း၊ ပို့ဆောင်ခ၊ ဆိုင်လိပ်စာနှင့် ဖုန်းနံပါတ်များ စိတ်ကြိုက်မေးမြန်းနိုင်ပါတယ်ရှင်။';
    }
    if (cfg != null &&
        cfg.welcomeMessageEn.trim().isNotEmpty &&
        !cfg.welcomeMessageEn.startsWith(
          'Hello! Welcome to Pont Pont Handbag Shop Mandalay.',
        )) {
      return cfg.welcomeMessageEn.trim();
    }
    return 'Hello! 👋 Welcome to Pont Pont Handbag Shop Live Chat. Feel free to ask about bag designs, prices, delivery fees, branch addresses, or wholesale orders.';
  }

  String _headerTitle(ShopState state) {
    final customName = state.bootstrap?.chatbotConfig?.botName.trim() ?? '';
    if (!state.isMyanmar) return 'Live Chat • Pont Pont Shop';
    return customName.isNotEmpty
        ? 'Live Chat • $customName'
        : 'Live Chat • ပုံ့ပုံ့ အိတ်ဆိုင်';
  }

  void _openSuggestedProduct(JsonMap rawProduct) {
    final shopState = context.read<ShopState>();
    final id = jsonString(rawProduct['id']);
    Product? found;
    for (final p in shopState.products) {
      if (p.id == id) {
        found = p;
        break;
      }
    }
    final product = found ?? Product.fromJson(rawProduct);
    if (product.id.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(product: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shopState = context.watch<ShopState>();
    final isMm = shopState.isMyanmar;
    final phone = shopState.bootstrap?.shopPhone ?? '09-963000502';

    final quickPrompts = <(String label, String prompt)>[
      (
        isMm ? '📍 ပင်မဆိုင်လိပ်စာ' : '📍 Main Address',
        isMm ? '📍 ပင်မဆိုင်လိပ်စာ' : '📍 Main store address',
      ),
      (
        isMm ? '👜 အိတ်ပုံများ ကြည့်မည်' : '👜 Browse Bags',
        isMm
            ? '👜 အိတ်ပုံများနှင့် ဒီဇိုင်းများ ကြည့်မည်'
            : '👜 Show me bag designs and photos',
      ),
      (
        isMm ? '🚚 ပို့ဆောင်ခ' : '🚚 Delivery Fees',
        isMm ? '🚚 ပို့ဆောင်ခနှင့် ကားဂိတ်' : '🚚 Delivery fees & bus gate shipping',
      ),
      (
        isMm ? '📞 ဖုန်းနံပါတ်' : '📞 Phone',
        isMm ? '📞 ဆက်သွယ်ရန်ဖုန်း' : '📞 Contact phone numbers',
      ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1C1917), Color(0xFF292524), Color(0xFF451A03)],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  if (widget.showBackButton)
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0x33F59E0B),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0x66FBBF24)),
                    ),
                    child: const Icon(
                      Icons.chat_bubble_rounded,
                      color: Color(0xFFFBBF24),
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _headerTitle(shopState),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: Color(0xFF34D399),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                isMm
                                    ? 'အွန်လိုင်းရှိပါသည် • မေးမြန်းနိုင်ပါသည်'
                                    : 'Online • Ask us anything',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF34D399),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: isMm ? 'စကားဝိုင်းအသစ်စမည်' : 'Start New Conversation',
                    onPressed: _clearHistory,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xFFD6D3D1),
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              children: [
                // Welcome bubble (always at top like web)
                _BotBubble(
                  text: _welcomeText(shopState),
                  time: '',
                  products: const [],
                  isMyanmar: isMm,
                  shopPhone: phone,
                  onOpenProduct: _openSuggestedProduct,
                ),
                ..._messages.map((entry) {
                  if (entry.role == 'user') {
                    return _UserBubble(text: entry.text, time: entry.time);
                  }
                  return _BotBubble(
                    text: entry.text,
                    time: entry.time,
                    products: entry.products,
                    isMyanmar: isMm,
                    shopPhone: phone,
                    onOpenProduct: _openSuggestedProduct,
                  );
                }),
                if (_isTyping)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE7E5E4)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFD97706),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isMm
                                  ? 'Live Chat စာပြန်နေပါသည်...'
                                  : 'Typing reply...',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF78716C),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Quick Prompts bar
          Container(
            color: const Color(0xFFF5F5F4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: SizedBox(
              height: 32,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: quickPrompts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final item = quickPrompts[index];
                  return ActionChip(
                    label: Text(
                      item.$1,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF44403C),
                      ),
                    ),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xFFE7E5E4)),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onPressed: () => _sendMessage(item.$2),
                  );
                },
              ),
            ),
          ),
          // Input bar
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE7E5E4))),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inputController,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: InputDecoration(
                          hintText: isMm
                              ? 'အိတ်များ၊ ဆိုင်လိပ်စာ၊ ပို့ဆောင်ခ မေးပါ...'
                              : 'Ask about bags, address, or delivery...',
                          hintStyle: const TextStyle(fontSize: 13),
                          filled: true,
                          fillColor: const Color(0xFFF5F5F4),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFE7E5E4),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _isTyping ? null : () => _sendMessage(),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFD97706),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Send',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.text, required this.time});

  final String text;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 300),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: const BoxDecoration(
            color: Color(0xFF1C1917),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                text,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              if (time.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  time,
                  style: const TextStyle(
                    color: Color(0xFFA8A29E),
                    fontSize: 10,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BotBubble extends StatelessWidget {
  const _BotBubble({
    required this.text,
    required this.time,
    required this.products,
    required this.isMyanmar,
    required this.shopPhone,
    required this.onOpenProduct,
  });

  final String text;
  final String time;
  final List<JsonMap> products;
  final bool isMyanmar;
  final String shopPhone;
  final ValueChanged<JsonMap> onOpenProduct;

  @override
  Widget build(BuildContext context) {
    final imageRegex = RegExp(
      r'!\[([^\]]*)\]\((https?://[^\s)]+|assets/[^\s)]+)\)',
    );
    final imageMatches = imageRegex.allMatches(text).toList();
    final cleanedText = text.replaceAll(imageRegex, '').trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFD97706), Color(0xFFF59E0B)],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: const Text(
              'PP',
              style: TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 320),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomRight: Radius.circular(18),
                  bottomLeft: Radius.circular(4),
                ),
                border: Border.all(color: const Color(0xFFE7E5E4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (cleanedText.isNotEmpty) _RichBoldText(cleanedText),
                  ...imageMatches.map((m) {
                    final alt = m.group(1) ?? '';
                    final url = m.group(2) ?? '';
                    if (url.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              height: 160,
                              width: double.infinity,
                              child: ProductImage(path: url, fit: BoxFit.cover),
                            ),
                            if (alt.isNotEmpty)
                              Container(
                                width: double.infinity,
                                color: const Color(0xFFFAFAF9),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 5,
                                ),
                                child: Text(
                                  alt,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF57534E),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
                  if (products.isNotEmpty) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(height: 1),
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome,
                          size: 14,
                          color: Color(0xFFD97706),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isMyanmar
                              ? 'ဆိုင်ရှိ အိတ်ပုံများနှင့် ဈေးနှုန်းများ'
                              : 'Available Bags & Prices',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...products.map((p) {
                      final nameEn = jsonString(p['nameEn']);
                      final nameMm = jsonString(p['nameMm']);
                      final title = isMyanmar && nameMm.isNotEmpty
                          ? nameMm
                          : (nameEn.isNotEmpty ? nameEn : nameMm);
                      final hidePrice = jsonBool(p['hidePrice']);
                      final price = jsonNumber(p['price']);
                      final originalPrice = p['originalPrice'] != null
                          ? jsonNumber(p['originalPrice'])
                          : 0.0;
                      final wholesalePrice = p['wholesalePrice'] != null
                          ? jsonNumber(p['wholesalePrice'])
                          : 0.0;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFAF9),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE7E5E4)),
                        ),
                        child: Row(
                          children: [
                            GestureDetector(
                              onTap: () => onOpenProduct(p),
                              child: SizedBox(
                                width: 56,
                                height: 56,
                                child: ProductImage(
                                  path: jsonString(p['image']),
                                  fit: BoxFit.cover,
                                  borderRadius: 10,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1C1917),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  if (hidePrice)
                                    Text(
                                      'စျေးနှုန်းမေးရန် • 📞 $shopPhone',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF92400E),
                                      ),
                                    )
                                  else ...[
                                    Wrap(
                                      spacing: 6,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          formatMoney(price),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFFB45309),
                                          ),
                                        ),
                                        if (originalPrice > price)
                                          Text(
                                            formatMoney(originalPrice),
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: Color(0xFFA8A29E),
                                              decoration:
                                                  TextDecoration.lineThrough,
                                            ),
                                          ),
                                      ],
                                    ),
                                    if (wholesalePrice > 0)
                                      Container(
                                        margin: const EdgeInsets.only(top: 3),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF3E8FF),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Text(
                                          isMyanmar
                                              ? 'လက်ကား ${formatMoney(wholesalePrice)}'
                                              : 'Wholesale ${formatMoney(wholesalePrice)}',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF6B21A8),
                                          ),
                                        ),
                                      ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            FilledButton(
                              onPressed: () => onOpenProduct(p),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFD97706),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                isMyanmar ? 'ကြည့်မည်' : 'View',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  if (time.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      time,
                      style: const TextStyle(
                        color: Color(0xFFA8A29E),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RichBoldText extends StatelessWidget {
  const _RichBoldText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final regex = RegExp(r'\*\*([^*]+)\*\*');
    final spans = <TextSpan>[];
    var start = 0;
    for (final match in regex.allMatches(text)) {
      if (match.start > start) {
        spans.add(TextSpan(text: text.substring(start, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: Color(0xFF1C1917),
          ),
        ),
      );
      start = match.end;
    }
    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start)));
    }
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          color: Color(0xFF292524),
          fontSize: 13,
          height: 1.45,
        ),
        children: spans,
      ),
    );
  }
}
