import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../services/api_session_client.dart';
import '../services/chat_api.dart';
import '../state/auth_state.dart';
import '../widgets/store_widgets.dart';
import 'login_screen.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  static const _tabs = ['groups', 'friends', 'requests', 'discover'];

  late final ChatApi _api;
  bool _initialized = false;
  bool _socialLoadStarted = false;
  bool _loading = true;
  bool _busyAction = false;

  String? _error;
  bool _isBanned = false;
  bool _communityDisabled = false;
  String _banReason = '';

  String _activeTab = 'groups';
  final _discoverSearchController = TextEditingController();
  String _discoverQuery = '';

  JsonMap _currentUser = {};
  List<JsonMap> _friends = [];
  List<JsonMap> _incomingRequests = [];
  List<JsonMap> _outgoingRequests = [];
  List<JsonMap> _discoverUsers = [];
  List<JsonMap> _groups = [];
  int _unreadTotal = 0;

  Timer? _bootstrapPoller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _api = ChatApi(context.read<ApiSessionClient>());
    }
    final auth = context.watch<AuthState>();
    if (!auth.isAuthenticated) {
      _socialLoadStarted = false;
      _bootstrapPoller?.cancel();
      _bootstrapPoller = null;
    }
    if (auth.isAuthenticated && !_socialLoadStarted) {
      _socialLoadStarted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _load(showSpinner: true);
        _startPolling();
      });
    }
  }

  @override
  void dispose() {
    _bootstrapPoller?.cancel();
    _discoverSearchController.dispose();
    super.dispose();
  }

  void _startPolling() {
    _bootstrapPoller?.cancel();
    _bootstrapPoller = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _load(showSpinner: false),
    );
  }

  void _applyBootstrap(JsonMap data) {
    setState(() {
      _currentUser = jsonMap(data['currentUser']);
      _friends = jsonMapList(data['friends']);
      _incomingRequests = jsonMapList(data['incomingRequests']);
      _outgoingRequests = jsonMapList(data['outgoingRequests']);
      _discoverUsers = jsonMapList(data['discoverUsers']);
      _groups = jsonMapList(data['groups']);
      _unreadTotal = jsonNumber(data['unreadTotal']).round();
      _error = null;
      _isBanned = false;
      _communityDisabled = false;
      _banReason = '';
    });
  }

  Future<void> _load({bool showSpinner = false}) async {
    if (!mounted) return;
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final data = await _api.social('GET_BOOTSTRAP');
      if (!mounted) return;
      _applyBootstrap(data);
    } on SocialApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isBanned = e.banned;
        _communityDisabled = e.communityDisabled;
        _banReason = e.banReason;
      });
    } catch (e) {
      if (!mounted) return;
      if (showSpinner) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted && showSpinner) {
        setState(() => _loading = false);
      }
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? const Color(0xFFB91C1C) : const Color(0xFF1C1917),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _sendFriendRequest(String targetUserId) async {
    if (_busyAction) return;
    setState(() => _busyAction = true);
    try {
      final res = await _api.social('SEND_FRIEND_REQUEST', {
        'targetUserId': targetUserId,
      });
      final bootstrap = jsonMap(res['bootstrap']);
      if (mounted && bootstrap.isNotEmpty) {
        _applyBootstrap(bootstrap);
      }
      _showSnack('Friend request ပို့ပြီးပါပြီ');
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _respondFriendRequest(
    String targetUserId,
    String decision,
  ) async {
    if (_busyAction) return;
    setState(() => _busyAction = true);
    try {
      final res = await _api.social('RESPOND_FRIEND_REQUEST', {
        'targetUserId': targetUserId,
        'decision': decision,
      });
      final bootstrap = jsonMap(res['bootstrap']);
      if (mounted && bootstrap.isNotEmpty) {
        _applyBootstrap(bootstrap);
      }
      _showSnack(
        decision == 'accept'
            ? 'သူငယ်ချင်းအဖြစ် လက်ခံပြီးပါပြီ'
            : 'Request ကို ငြင်းပယ်ပြီးပါပြီ',
      );
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _removeFriend(String targetUserId, {String name = ''}) async {
    final prompt = name.isNotEmpty
        ? '"$name" ကို Friend စာရင်းမှ ဖယ်ရှားမည်လား?'
        : 'Request ကို ပယ်ဖျက်မည်လား?';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('အတည်ပြုပါ'),
        content: Text(prompt),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('မလုပ်တော့ပါ'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('ဖယ်ရှားမည်'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyAction = true);
    try {
      final res = await _api.social('REMOVE_FRIEND', {
        'targetUserId': targetUserId,
      });
      final bootstrap = jsonMap(res['bootstrap']);
      if (mounted && bootstrap.isNotEmpty) {
        _applyBootstrap(bootstrap);
      }
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _openCreateGroupDialog() async {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    final selectedFriendIds = <String>{};

    final created = await showModalBottomSheet<JsonMap>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Group Chat အသစ် ဖန်တီးမည်',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1C1917),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),
                const Text(
                  'Group အမည် *',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: nameController,
                  maxLength: 100,
                  decoration: const InputDecoration(
                    hintText: 'ဥပမာ - Yangon Bag Lovers',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'အကြောင်းအရာ (Optional)',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: descController,
                  maxLength: 250,
                  decoration: const InputDecoration(
                    hintText: 'Group အကြောင်း အတိုချုပ်...',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'သူငယ်ချင်းများ ထည့်သွင်းရန်',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Container(
                  constraints: const BoxConstraints(maxHeight: 180),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAF9),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE7E5E4)),
                  ),
                  child: _friends.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: Text(
                            'သူငယ်ချင်း မရှိသေးပါ (Group ဖန်တီးပြီးမှလည်း ဖိတ်ခေါ်နိုင်ပါသည်)',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF78716C),
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: _friends.length,
                          itemBuilder: (_, i) {
                            final f = _friends[i];
                            final fid = jsonString(f['id']);
                            final checked = selectedFriendIds.contains(fid);
                            return CheckboxListTile(
                              dense: true,
                              value: checked,
                              activeColor: const Color(0xFFD97706),
                              title: Text(
                                jsonString(f['name'], 'Member'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onChanged: (val) {
                                setModalState(() {
                                  if (val == true) {
                                    selectedFriendIds.add(fid);
                                  } else {
                                    selectedFriendIds.remove(fid);
                                  }
                                });
                              },
                            );
                          },
                        ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFD97706),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      final name = nameController.text.trim();
                      if (name.isEmpty) return;
                      Navigator.of(ctx).pop({
                        'name': name,
                        'description': descController.text.trim(),
                        'memberIds': selectedFriendIds.toList(),
                      });
                    },
                    child: const Text(
                      'Group ဖန်တီးမည်',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    nameController.dispose();
    descController.dispose();

    if (created == null || !mounted) return;
    setState(() => _busyAction = true);
    try {
      final res = await _api.social('CREATE_GROUP', created);
      final bootstrap = jsonMap(res['bootstrap']);
      if (mounted && bootstrap.isNotEmpty) {
        _applyBootstrap(bootstrap);
      }
      final newGroupId = jsonString(res['groupId']);
      if (mounted && newGroupId.isNotEmpty) {
        final grp = _groups.firstWhere(
          (g) => jsonString(g['id']) == newGroupId,
          orElse: () => {
            'id': newGroupId,
            'name': created['name'],
            'description': created['description'],
            'memberCount': 1,
          },
        );
        await _openGroupChat(grp);
      }
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _openGroupChat(JsonMap group) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _SocialChatScreen(
          api: _api,
          chatType: 'group',
          targetId: jsonString(group['id']),
          title: jsonString(group['name'], 'Group'),
          subtitle:
              '${jsonNumber(group['memberCount']).round()} Members • ${jsonString(group['description']).isNotEmpty ? jsonString(group['description']) : 'Group Chat'}',
          friends: _friends,
          currentUser: _currentUser,
          onBootstrapUpdated: _applyBootstrap,
        ),
      ),
    );
    if (mounted) _load(showSpinner: false);
  }

  Future<void> _openPrivateChatById(String friendId) async {
    JsonMap? friend;
    for (final f in _friends) {
      if (jsonString(f['id']) == friendId) {
        friend = f;
        break;
      }
    }
    if (friend == null) return;
    final online = jsonBool(friend['online']);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _SocialChatScreen(
          api: _api,
          chatType: 'private',
          targetId: friendId,
          title: jsonString(friend!['name'], 'Member'),
          subtitle: online ? '● Online • Private Chat' : 'Offline • Private Chat',
          avatarUrl: jsonString(friend['avatar']),
          isOnline: online,
          friends: _friends,
          currentUser: _currentUser,
          onBootstrapUpdated: _applyBootstrap,
        ),
      ),
    );
    if (mounted) _load(showSpinner: false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    if (!auth.isAuthenticated) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pont Pont Community')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.groups_outlined,
                  size: 68,
                  color: Color(0xFF241407),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Community အသုံးပြုရန် အကောင့်ဝင်ပေးပါ။',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LoginScreen(),
                    ),
                  ),
                  child: const Text('အကောင့်ဝင်ရန်'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F4),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1C1917),
        foregroundColor: const Color(0xFFFCD34D),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pont Pont Community',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFFFCD34D),
              ),
            ),
            Text(
              'Group Chat • Friends • Private Chat',
              style: TextStyle(fontSize: 10, color: Color(0xFFA8A29E)),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => _load(showSpinner: true),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFD97706)),
            )
          : (_isBanned || _communityDisabled)
          ? _buildRestrictedNotice()
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => _load(showSpinner: true),
                      child: const Text('ပြန်လည်ကြိုးစားမည်'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                _buildTabBar(),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => _load(showSpinner: false),
                    child: switch (_activeTab) {
                      'groups' => _buildGroupsPanel(),
                      'friends' => _buildFriendsPanel(),
                      'requests' => _buildRequestsPanel(),
                      _ => _buildDiscoverPanel(),
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildRestrictedNotice() {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFFECACA)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _isBanned ? '🚫' : '🔒',
              style: const TextStyle(fontSize: 40),
            ),
            const SizedBox(height: 10),
            Text(
              _error ?? 'Access Restricted',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFFB91C1C),
              ),
            ),
            if (_banReason.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFEE2E2)),
                ),
                child: Text(
                  _banReason,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF57534E),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1C1917),
                foregroundColor: Colors.white,
              ),
              onPressed: () => _load(showSpinner: true),
              child: const Text('ပြန်စစ်မည်'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: const BoxDecoration(
        color: Color(0xFFFAFAF9),
        border: Border(bottom: BorderSide(color: Color(0xFFE7E5E4))),
      ),
      child: Row(
        children: [
          _buildTabButton(
            id: _tabs[0],
            icon: Icons.forum_outlined,
            label: 'Groups',
          ),
          const SizedBox(width: 6),
          _buildTabButton(
            id: _tabs[1],
            icon: Icons.how_to_reg_outlined,
            label: 'Friends',
            badgeCount: _unreadTotal,
            badgeColor: const Color(0xFFE11D48),
          ),
          const SizedBox(width: 6),
          _buildTabButton(
            id: _tabs[2],
            icon: Icons.notifications_none_rounded,
            label: 'Requests',
            badgeCount: _incomingRequests.length,
            badgeColor: const Color(0xFFD97706),
          ),
          const SizedBox(width: 6),
          _buildTabButton(
            id: _tabs[3],
            icon: Icons.person_add_alt_1_outlined,
            label: 'Find',
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required String id,
    required IconData icon,
    required String label,
    int badgeCount = 0,
    Color badgeColor = const Color(0xFFE11D48),
  }) {
    final active = _activeTab == id;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _activeTab = id),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          decoration: BoxDecoration(
            color: active ? const Color(0xFF1C1917) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: active
                        ? const Color(0xFFFCD34D)
                        : const Color(0xFF57534E),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: active
                          ? const Color(0xFFFCD34D)
                          : const Color(0xFF57534E),
                    ),
                  ),
                ],
              ),
              if (badgeCount > 0)
                Positioned(
                  top: -4,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$badgeCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGroupsPanel() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Group Chats',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF44403C),
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: _busyAction ? null : _openCreateGroupDialog,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD97706),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add, size: 16),
              label: const Text(
                'Group အသစ်',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (_groups.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36),
            child: Center(
              child: Text(
                'Group မရှိသေးပါ။',
                style: TextStyle(color: Color(0xFF78716C), fontSize: 13),
              ),
            ),
          )
        else
          ..._groups.map((g) {
            final name = jsonString(g['name'], 'Group');
            final memberCount = jsonNumber(g['memberCount']).round();
            final subtitle = jsonString(g['lastMessage']).isNotEmpty
                ? jsonString(g['lastMessage'])
                : (jsonString(g['description']).isNotEmpty
                      ? jsonString(g['description'])
                      : 'Tap to open group chat');
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFFE7E5E4)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _openGroupChat(g),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1C1917),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          '#',
                          style: TextStyle(
                            color: Color(0xFFFCD34D),
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF1C1917),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '$memberCount 👥',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF78716C),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF78716C),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildFriendsPanel() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'သူငယ်ချင်းများ (Private Chat)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF44403C),
                ),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => _activeTab = 'discover'),
              child: const Text(
                '+ သူငယ်ချင်းရှာမည်',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFB45309),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (_friends.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 36, horizontal: 16),
            child: Center(
              child: Text(
                'သူငယ်ချင်း မရှိသေးပါ။ "Find" tab မှ သူငယ်ချင်း ထည့်သွင်းပါ။',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF78716C), fontSize: 13),
              ),
            ),
          )
        else
          ..._friends.map((f) {
            final id = jsonString(f['id']);
            final name = jsonString(f['name'], 'Member');
            final online = jsonBool(f['online']);
            final unread = jsonNumber(f['unreadCount']).round();
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFFE7E5E4)),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _openPrivateChatById(id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      _MemberAvatar(
                        name: name,
                        avatarUrl: jsonString(f['avatar']),
                        size: 42,
                        showOnlineDot: true,
                        online: online,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF1C1917),
                                    ),
                                  ),
                                ),
                                if (unread > 0) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE11D48),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '$unread',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              online ? '● Online' : 'Offline',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: online
                                    ? const Color(0xFF059669)
                                    : const Color(0xFFA8A29E),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Unfriend',
                        onPressed: _busyAction
                            ? null
                            : () => _removeFriend(id, name: name),
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: Color(0xFFA8A29E),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildRequestsPanel() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(14),
      children: [
        const Text(
          'ဝင်လာသော Friend Requests',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: Color(0xFF78716C),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        if (_incomingRequests.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text(
              'Request အသစ် မရှိပါ။',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFFA8A29E),
                fontStyle: FontStyle.italic,
              ),
            ),
          )
        else
          ..._incomingRequests.map((u) {
            final uid = jsonString(u['id']);
            final name = jsonString(u['name'], 'Member');
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                children: [
                  _MemberAvatar(
                    name: name,
                    avatarUrl: jsonString(u['avatar']),
                    size: 38,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'Friend ဖြစ်ရန် တောင်းဆိုထားသည်',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: _busyAction
                        ? null
                        : () => _respondFriendRequest(uid, 'accept'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'လက်ခံ',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: _busyAction
                        ? null
                        : () => _respondFriendRequest(uid, 'reject'),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFE7E5E4),
                      minimumSize: const Size(32, 32),
                    ),
                    icon: const Icon(Icons.close, size: 15),
                  ),
                ],
              ),
            );
          }),
        const Divider(height: 28),
        const Text(
          'ပို့ထားသော Requests (Pending)',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: Color(0xFF78716C),
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        if (_outgoingRequests.isEmpty)
          const Text(
            'ပို့ထားသော Request မရှိပါ။',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFFA8A29E),
              fontStyle: FontStyle.italic,
            ),
          )
        else
          ..._outgoingRequests.map((u) {
            final uid = jsonString(u['id']);
            final name = jsonString(u['name'], 'Member');
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE7E5E4)),
              ),
              child: Row(
                children: [
                  _MemberAvatar(
                    name: name,
                    avatarUrl: jsonString(u['avatar']),
                    size: 36,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: _busyAction ? null : () => _removeFriend(uid),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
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
    );
  }

  Widget _buildDiscoverPanel() {
    final q = _discoverQuery.trim().toLowerCase();
    final filtered = _discoverUsers.where((u) {
      if (q.isEmpty) return true;
      return jsonString(u['name']).toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: TextField(
            controller: _discoverSearchController,
            onChanged: (val) => setState(() => _discoverQuery = val),
            decoration: InputDecoration(
              hintText: 'အမည်ဖြင့် ရှာဖွေရန်...',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _discoverQuery.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _discoverSearchController.clear();
                        setState(() => _discoverQuery = '');
                      },
                      icon: const Icon(Icons.close, size: 18),
                    ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text(
                    'အသုံးပြုသူ မတွေ့ရှိပါ။',
                    style: TextStyle(color: Color(0xFF78716C), fontSize: 13),
                  ),
                )
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final u = filtered[i];
                    final uid = jsonString(u['id']);
                    final name = jsonString(u['name'], 'Member');
                    final role = jsonString(u['role'], 'customer');
                    final online = jsonBool(u['online']);
                    final rel = jsonString(u['relationStatus'], 'none');

                    Widget trailing;
                    if (rel == 'friend') {
                      trailing = OutlinedButton(
                        onPressed: () => _openPrivateChatById(uid),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFFECFDF5),
                          foregroundColor: const Color(0xFF047857),
                          side: const BorderSide(color: Color(0xFFA7F3D0)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          '💬 Chat',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    } else if (rel == 'pending_out') {
                      trailing = Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F4),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'Pending',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF78716C),
                          ),
                        ),
                      );
                    } else if (rel == 'pending_in') {
                      trailing = FilledButton(
                        onPressed: _busyAction
                            ? null
                            : () => _respondFriendRequest(uid, 'accept'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFD97706),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Accept',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    } else {
                      trailing = FilledButton(
                        onPressed: _busyAction
                            ? null
                            : () => _sendFriendRequest(uid),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF1C1917),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          '+ Add Friend',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    }

                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: Color(0xFFE7E5E4)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            _MemberAvatar(
                              name: name,
                              avatarUrl: jsonString(u['avatar']),
                              size: 40,
                              showOnlineDot: true,
                              online: online,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    role == 'admin'
                                        ? '👑 Shop Admin'
                                        : (online ? '● Online' : 'Member'),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: online && role != 'admin'
                                          ? const Color(0xFF059669)
                                          : const Color(0xFF78716C),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            trailing,
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _SocialChatScreen extends StatefulWidget {
  const _SocialChatScreen({
    required this.api,
    required this.chatType,
    required this.targetId,
    required this.title,
    required this.subtitle,
    required this.friends,
    required this.currentUser,
    required this.onBootstrapUpdated,
    this.avatarUrl = '',
    this.isOnline = false,
  });

  final ChatApi api;
  final String chatType; // 'group' | 'private'
  final String targetId;
  final String title;
  final String subtitle;
  final String avatarUrl;
  final bool isOnline;
  final List<JsonMap> friends;
  final JsonMap currentUser;
  final ValueChanged<JsonMap> onBootstrapUpdated;

  @override
  State<_SocialChatScreen> createState() => _SocialChatScreenState();
}

class _SocialChatScreenState extends State<_SocialChatScreen> {
  static const _quickEmojis = ['👋', '👜', '❤️', '👍', '✨', '😊'];

  final _inputController = TextEditingController();
  final _scrollController = ScrollController();

  List<JsonMap> _messages = [];
  int _lastMessageId = 0;
  bool _loading = true;
  bool _sending = false;
  Timer? _poller;

  bool get _isGroup => widget.chatType == 'group';

  @override
  void initState() {
    super.initState();
    _loadMessages(fullReset: true);
    _poller = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _loadMessages(fullReset: false),
    );
  }

  @override
  void dispose() {
    _poller?.cancel();
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages({required bool fullReset}) async {
    try {
      final action = _isGroup ? 'GET_GROUP_MESSAGES' : 'GET_PRIVATE_MESSAGES';
      final payload = _isGroup
          ? {
              'groupId': widget.targetId,
              'afterId': fullReset ? 0 : _lastMessageId,
            }
          : {
              'friendId': widget.targetId,
              'afterId': fullReset ? 0 : _lastMessageId,
            };
      final data = await widget.api.social(action, payload);
      if (!mounted) return;
      final incoming = jsonMapList(data['messages']);
      if (fullReset) {
        var maxId = 0;
        for (final m in incoming) {
          final id = jsonNumber(m['id']).round();
          if (id > maxId) maxId = id;
        }
        setState(() {
          _messages = incoming;
          _lastMessageId = maxId;
          _loading = false;
        });
        _scrollToBottom(jump: true);
      } else if (incoming.isNotEmpty) {
        final existingIds = _messages
            .map((m) => jsonNumber(m['id']).round())
            .toSet();
        final fresh = <JsonMap>[];
        var maxId = _lastMessageId;
        for (final m in incoming) {
          final id = jsonNumber(m['id']).round();
          if (id > maxId) maxId = id;
          if (!existingIds.contains(id)) {
            fresh.add(m);
          }
        }
        if (fresh.isNotEmpty) {
          final nearBottom =
              !_scrollController.hasClients ||
              (_scrollController.position.maxScrollExtent -
                      _scrollController.position.pixels) <
                  100;
          setState(() {
            _messages = [..._messages, ...fresh];
            _lastMessageId = maxId;
          });
          if (nearBottom) _scrollToBottom();
        }
      }
    } catch (_) {
      if (mounted && fullReset) {
        setState(() => _loading = false);
      }
    }
  }

  void _scrollToBottom({bool jump = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final maxExtent = _scrollController.position.maxScrollExtent;
      if (jump) {
        _scrollController.jumpTo(maxExtent);
      } else {
        _scrollController.animateTo(
          maxExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _inputController.text.trim();
    if (text.isEmpty || _sending) return;
    _inputController.clear();
    setState(() => _sending = true);
    try {
      final action = _isGroup ? 'SEND_GROUP_MESSAGE' : 'SEND_PRIVATE_MESSAGE';
      final payload = _isGroup
          ? {'groupId': widget.targetId, 'message': text}
          : {'friendId': widget.targetId, 'message': text};
      await widget.api.social(action, payload);
      await _loadMessages(fullReset: false);
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        _inputController.text = text;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: const Color(0xFFB91C1C),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openInviteSheet() async {
    final invitedIds = <String>{};
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Group ထဲ သူငယ်ချင်း ဖိတ်ခေါ်မည်',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const Divider(),
                if (widget.friends.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      'ဖိတ်ခေါ်ရန် သူငယ်ချင်း မရှိသေးပါ။',
                      style: TextStyle(
                        color: Color(0xFF78716C),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 300),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: widget.friends.length,
                      itemBuilder: (_, i) {
                        final f = widget.friends[i];
                        final fid = jsonString(f['id']);
                        final name = jsonString(f['name'], 'Member');
                        final invited = invitedIds.contains(fid);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFAFAF9),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE7E5E4)),
                          ),
                          child: Row(
                            children: [
                              _MemberAvatar(
                                name: name,
                                avatarUrl: jsonString(f['avatar']),
                                size: 36,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              FilledButton(
                                onPressed: invited
                                    ? null
                                    : () async {
                                        try {
                                          final res = await widget.api.social(
                                            'INVITE_TO_GROUP',
                                            {
                                              'groupId': widget.targetId,
                                              'targetUserId': fid,
                                            },
                                          );
                                          final bs = jsonMap(res['bootstrap']);
                                          if (bs.isNotEmpty) {
                                            widget.onBootstrapUpdated(bs);
                                          }
                                          setModalState(
                                            () => invitedIds.add(fid),
                                          );
                                        } catch (e) {
                                          if (ctx.mounted) {
                                            ScaffoldMessenger.of(
                                              ctx,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(e.toString()),
                                              ),
                                            );
                                          }
                                        }
                                      },
                                style: FilledButton.styleFrom(
                                  backgroundColor: invited
                                      ? const Color(0xFFD1FAE5)
                                      : const Color(0xFFD97706),
                                  foregroundColor: invited
                                      ? const Color(0xFF047857)
                                      : Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  minimumSize: Size.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: Text(
                                  invited ? 'Invited ✓' : 'Invite',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _reportMessage(JsonMap msg) async {
    final reasonController = TextEditingController(
      text: 'ရိုင်းစိုင်းသော အပြုအမူ / စကားလုံး',
    );
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('မက်ဆေ့ချ် တိုင်ကြားမည်'),
        content: TextField(
          controller: reasonController,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'တိုင်ကြားလိုသည့် အကြောင်းပြချက်',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('မလုပ်တော့ပါ'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(reasonController.text.trim()),
            child: const Text('တိုင်ကြားမည်'),
          ),
        ],
      ),
    );
    reasonController.dispose();
    if (reason == null || !mounted) return;

    try {
      final rawText = jsonString(msg['message']);
      await widget.api.social('REPORT_USER', {
        'targetUserId': jsonString(msg['senderId']),
        'messageType': widget.chatType,
        'messageId': jsonNumber(msg['id']).round(),
        'messagePreview': rawText.length > 120
            ? rawText.substring(0, 120)
            : rawText,
        'reason': reason.isEmpty ? 'ရိုင်းစိုင်းသော စကားလုံး' : reason,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Admin ထံသို့ တိုင်ကြားပြီးပါပြီ။ ကျေးဇူးတင်ပါသည် 🙏'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  String _formatIsoTime(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final h12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h12:$m $period';
  }

  @override
  Widget build(BuildContext context) {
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
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  if (_isGroup)
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0x33F59E0B),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0x66FBBF24)),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        '#',
                        style: TextStyle(
                          color: Color(0xFFFCD34D),
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    )
                  else
                    _MemberAvatar(
                      name: widget.title,
                      avatarUrl: widget.avatarUrl,
                      size: 38,
                      showOnlineDot: true,
                      online: widget.isOnline,
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          widget.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xCCFDE68A),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isGroup)
                    FilledButton.icon(
                      onPressed: _openInviteSheet,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFD97706),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        minimumSize: Size.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.person_add_alt_1, size: 14),
                      label: const Text(
                        'Invite',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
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
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFFD97706)),
                  )
                : _messages.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'မက်ဆေ့ချ် မရှိသေးပါ။ နှုတ်ဆက်စကား စတင်ပေးပို့လိုက်ပါ 👋',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFFA8A29E),
                          fontSize: 13,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(14),
                    itemCount: _messages.length,
                    itemBuilder: (_, index) {
                      final m = _messages[index];
                      final mine = jsonBool(m['isMine']);
                      final senderName = jsonString(m['senderName'], 'Member');
                      final senderRole = jsonString(m['senderRole']);
                      final senderAvatar = jsonString(m['senderAvatar']);
                      final timeText = _formatIsoTime(
                        jsonString(m['createdAt']),
                      );

                      if (mine) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 300),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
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
                                    jsonString(m['message']),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      height: 1.4,
                                    ),
                                  ),
                                  if (timeText.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      timeText,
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

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _MemberAvatar(
                              name: senderName,
                              avatarUrl: senderAvatar,
                              size: 32,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Container(
                                constraints: const BoxConstraints(
                                  maxWidth: 300,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(18),
                                    topRight: Radius.circular(18),
                                    bottomRight: Radius.circular(18),
                                    bottomLeft: Radius.circular(4),
                                  ),
                                  border: Border.all(
                                    color: const Color(0xFFE7E5E4),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            senderName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF92400E),
                                            ),
                                          ),
                                        ),
                                        if (senderRole == 'admin') ...[
                                          const SizedBox(width: 5),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 5,
                                              vertical: 1,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFEF3C7),
                                              borderRadius:
                                                  BorderRadius.circular(5),
                                            ),
                                            child: const Text(
                                              'Admin',
                                              style: TextStyle(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF92400E),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      jsonString(m['message']),
                                      style: const TextStyle(
                                        color: Color(0xFF292524),
                                        fontSize: 13,
                                        height: 1.4,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          timeText,
                                          style: const TextStyle(
                                            color: Color(0xFFA8A29E),
                                            fontSize: 10,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        InkWell(
                                          onTap: () => _reportMessage(m),
                                          child: const Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 3,
                                            ),
                                            child: Text(
                                              '🚩',
                                              style: TextStyle(fontSize: 11),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          // Quick Emojis + Input bar
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFE7E5E4))),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 30,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _quickEmojis.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 6),
                        itemBuilder: (_, i) {
                          final emoji = _quickEmojis[i];
                          return InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () {
                              _inputController.text += emoji;
                              _inputController.selection =
                                  TextSelection.collapsed(
                                    offset: _inputController.text.length,
                                  );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5F5F4),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                emoji,
                                style: const TextStyle(fontSize: 15),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _inputController,
                            maxLength: 1000,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendMessage(),
                            decoration: InputDecoration(
                              hintText: 'မက်ဆေ့ချ် ရေးသားပါ...',
                              counterText: '',
                              filled: true,
                              fillColor: const Color(0xFFFAFAF9),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: Color(0xFFD6D3D1),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: _sending ? null : _sendMessage,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFD97706),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.send_rounded, size: 16),
                          label: const Text(
                            'ပို့မည်',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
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

class _MemberAvatar extends StatelessWidget {
  const _MemberAvatar({
    required this.name,
    required this.avatarUrl,
    required this.size,
    this.showOnlineDot = false,
    this.online = false,
  });

  final String name;
  final String avatarUrl;
  final double size;
  final bool showOnlineDot;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty
        ? name.trim()[0].toUpperCase()
        : 'U';
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFD97706), Color(0xFFF43F5E)],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    final avatar = avatarUrl.trim().isEmpty
        ? fallback
        : ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              productImageUri(avatarUrl).toString(),
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            ),
          );

    if (!showOnlineDot) return avatar;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: online ? const Color(0xFF10B981) : const Color(0xFFD6D3D1),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}
