import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../services/api_session_client.dart';
import '../services/chat_api.dart';
import '../state/auth_state.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  bool _loading = true;
  bool _initialized = false;
  String? _error;
  JsonMap _data = {};
  late final ChatApi _api;
  Timer? _poller;
  bool _socialLoadStarted = false;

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
    }
    if (auth.isAuthenticated && !_socialLoadStarted) {
      _socialLoadStarted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  @override
  void dispose() {
    _poller?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() { _loading = true; _error = null; });
    try {
      final data = await _api.social('GET_BOOTSTRAP');
      if (mounted) setState(() => _data = data);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    if (!auth.isAuthenticated) {
      return const Scaffold(body: Center(child: Text('Community အသုံးပြုရန် အကောင့်ဝင်ပါ')));
    }
    final friends = jsonMapList(_data['friends']);
    final groups = jsonMapList(_data['groups']);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Community'),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center)))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text('Friends', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    if (friends.isEmpty) const Card(child: ListTile(title: Text('သူငယ်ချင်း မရှိသေးပါ'))),
                    ...friends.map((friend) => Card(
                          child: ListTile(
                            leading: const CircleAvatar(child: Icon(Icons.person)),
                            title: Text(jsonString(friend['name'], 'Member')),
                            subtitle: Text(jsonString(friend['status'], 'Friend')),
                            trailing: const Icon(Icons.chat_bubble_outline),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => _PrivateChatScreen(
                                  api: _api,
                                  friendId: jsonString(friend['id']),
                                  friendName: jsonString(friend['name'], 'Member'),
                                ),
                              ),
                            ),
                          ),
                        )),
                    const SizedBox(height: 18),
                    Text('Groups', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    if (groups.isEmpty) const Card(child: ListTile(title: Text('Group မရှိသေးပါ'))),
                    ...groups.map((group) => Card(
                          child: ListTile(
                            leading: const CircleAvatar(child: Icon(Icons.groups_outlined)),
                            title: Text(jsonString(group['name'], 'Group')),
                            subtitle: Text(jsonString(group['description'])),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => _GroupChatScreen(
                                  api: _api,
                                  groupId: jsonString(group['id']),
                                  groupName: jsonString(group['name'], 'Group'),
                                ),
                              ),
                            ),
                          ),
                        )),
                  ],
                ),
    );
  }
}

class _PrivateChatScreen extends StatefulWidget {
  const _PrivateChatScreen({required this.api, required this.friendId, required this.friendName});
  final ChatApi api;
  final String friendId;
  final String friendName;

  @override
  State<_PrivateChatScreen> createState() => _PrivateChatScreenState();
}

class _PrivateChatScreenState extends State<_PrivateChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  List<JsonMap> _messages = [];
  Timer? _poller;

  @override
  void initState() {
    super.initState();
    _load();
    _poller = Timer.periodic(const Duration(seconds: 5), (_) => _load());
  }

  @override
  void dispose() {
    _poller?.cancel();
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await widget.api.social('GET_PRIVATE_MESSAGES', {'friendId': widget.friendId});
      if (!mounted) return;
      setState(() => _messages = jsonMapList(data['messages']));
    } catch (_) {}
  }

  Future<void> _send() async {
    final message = _controller.text.trim();
    if (message.isEmpty) return;
    _controller.clear();
    await widget.api.social('SEND_PRIVATE_MESSAGE', {'friendId': widget.friendId, 'message': message});
    await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.friendName)),
        body: Column(children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final mine = jsonBool(message['isMine']);
                return Align(
                  alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 320),
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: mine ? const Color(0xFFD4A353) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE7E5E4)),
                    ),
                    child: Text(jsonString(message['message']), style: TextStyle(color: mine ? Colors.white : Colors.black87)),
                  ),
                );
              },
            ),
          ),
          SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [
            Expanded(child: TextField(controller: _controller, decoration: const InputDecoration(hintText: 'မက်ဆေ့ချ်ရေးပါ'))),
            const SizedBox(width: 8),
            IconButton.filled(onPressed: _send, icon: const Icon(Icons.send)),
          ]))),
        ]),
      );
}

class _GroupChatScreen extends StatefulWidget {
  const _GroupChatScreen({required this.api, required this.groupId, required this.groupName});
  final ChatApi api;
  final String groupId;
  final String groupName;

  @override
  State<_GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<_GroupChatScreen> {
  final _controller = TextEditingController();
  List<JsonMap> _messages = [];
  Timer? _poller;

  @override
  void initState() {
    super.initState();
    _load();
    _poller = Timer.periodic(const Duration(seconds: 5), (_) => _load());
  }

  @override
  void dispose() {
    _poller?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final data = await widget.api.social('GET_GROUP_MESSAGES', {'groupId': widget.groupId});
      if (!mounted) return;
      setState(() => _messages = jsonMapList(data['messages']));
    } catch (_) {}
  }

  Future<void> _send() async {
    final message = _controller.text.trim();
    if (message.isEmpty) return;
    _controller.clear();
    await widget.api.social('SEND_GROUP_MESSAGE', {'groupId': widget.groupId, 'message': message});
    await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.groupName)),
        body: Column(children: [
          Expanded(child: ListView.builder(padding: const EdgeInsets.all(12), itemCount: _messages.length, itemBuilder: (context, index) {
            final message = _messages[index];
            final mine = jsonBool(message['isMine']);
            return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: Container(
              constraints: const BoxConstraints(maxWidth: 320),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(color: mine ? const Color(0xFFD4A353) : Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE7E5E4))),
              child: Text(jsonString(message['message']), style: TextStyle(color: mine ? Colors.white : Colors.black87)),
            ));
          })),
          SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [
            Expanded(child: TextField(controller: _controller, decoration: const InputDecoration(hintText: 'မက်ဆေ့ချ်ရေးပါ'))),
            const SizedBox(width: 8),
            IconButton.filled(onPressed: _send, icon: const Icon(Icons.send)),
          ]))),
        ]),
      );
}
