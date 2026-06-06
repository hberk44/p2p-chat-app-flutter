import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';

const int kBackendPort = 9090;

Future<void> startGoBackend(String identity) async {
  final appDir = await getApplicationSupportDirectory();
  final dataDir = '${appDir.path}/p2pchat';
  await Directory(dataDir).create(recursive: true);
  try {
    const channel = MethodChannel('p2pchat/native');
    final result = await channel.invokeMethod('startBackend', {
      'dataDir': dataDir,
      'identity': identity,
    });
    debugPrint('Backend start result: $result');
    await Future.delayed(const Duration(seconds: 3));
  } catch (e) {
    debugPrint('Failed to start Go backend: $e');
  }
}

Future<String?> _getSavedNickname() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('nickname');
}

Future<void> _saveNickname(String nick) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('nickname', nick);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final savedNick = await _getSavedNickname();
  if (savedNick != null && savedNick.isNotEmpty) {
    if (Platform.isAndroid) {
      await startGoBackend(savedNick);
    }
    runApp(MaterialApp(
      title: 'Ağdaş',
      debugShowCheckedModeBanner: false,
      home: _buildChatPage(),
    ));
  } else {
    runApp(const MaterialApp(
      title: 'Ağdaş',
      debugShowCheckedModeBanner: false,
      home: NicknamePage(),
    ));
  }
}

Widget _buildChatPage() {
  final uri = Uri.parse('ws://127.0.0.1:$kBackendPort/ws');
  final channel = WebSocketChannel.connect(uri);
  return ChatPage(channel: channel);
}

// ─────────────────────────────────────────────
// NICKNAME PAGE
// ─────────────────────────────────────────────
class NicknamePage extends StatefulWidget {
  const NicknamePage({super.key});
  @override
  State<NicknamePage> createState() => _NicknamePageState();
}

class _NicknamePageState extends State<NicknamePage> {
  final _nickCtrl = TextEditingController();
  bool _loading = false;
  String _error = '';

  void _save() async {
    final nick = _nickCtrl.text.trim();
    if (nick.isEmpty) {
      setState(() => _error = 'Bir mahlas ad gir');
      return;
    }
    if (nick.contains(' ')) {
      setState(() => _error = 'Mahlas ad boşluk içeremez');
      return;
    }
    setState(() {
      _loading = true;
      _error = '';
    });
    await _saveNickname(nick);
    if (Platform.isAndroid) await startGoBackend(nick);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => _buildChatPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1B3E),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.15),
                        blurRadius: 30,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset('assets/logo.png', fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'ağdaş',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Hoş geldin! Bir mahlas ad seç',
                  style: TextStyle(color: Color(0xFF8BA3CC), fontSize: 13),
                ),
                const SizedBox(height: 48),
                TextField(
                  controller: _nickCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    labelText: 'Mahlas Ad',
                    labelStyle: const TextStyle(color: Color(0xFF8BA3CC)),
                    hintText: 'örn: Ulubatlı',
                    hintStyle: const TextStyle(color: Color(0xFF3D5080)),
                    prefixIcon: const Icon(Icons.person, color: Color(0xFF8BA3CC)),
                    filled: true,
                    fillColor: const Color(0xFF1A2B50),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF2A3F6E)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF4A7FD4), width: 2),
                    ),
                  ),
                  onSubmitted: (_) => _save(),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1F6FEB),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFF1A3A6E),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text(
                            'Devam Et',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                  ),
                ),
                if (_error.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                      border:
                          Border.all(color: Colors.redAccent.withOpacity(0.5)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.error_outline,
                          color: Colors.redAccent, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_error,
                            style: const TextStyle(
                                color: Colors.redAccent, fontSize: 12)),
                      ),
                    ]),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nickCtrl.dispose();
    super.dispose();
  }
}

// ─────────────────────────────────────────────
// CHAT PAGE
// ─────────────────────────────────────────────
class ChatPage extends StatefulWidget {
  final WebSocketChannel channel;
  const ChatPage({super.key, required this.channel});
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  String nodeId = '';
  String nodeNick = '';
  String nodeAddr = '';
  List<Map<String, dynamic>> peers = [];
  String? activePeerId;
  String? activePeerName;
  List<Map<String, dynamic>> pendingRequests = [];
  List<Map<String, dynamic>> trustedPeers = [];
  final Map<String, List<Map<String, dynamic>>> messages = {};
  final Map<String, Map<String, dynamic>> offlinePeers = {};
  final Set<String> _recentlyConnected = {};
  String? reconnectStatus; // 'searching' | 'connecting' | 'failed' | null
  String reconnectMessage = '';
  List<Map<String, dynamic>> discoveredPeers = [];
  String discoveryStatus = '';
  bool discovering = false;

  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  StreamSubscription? _sub;

  // ─── Peer rengi: tam ID'ye göre sabit, her peer farklı ───────
  Color _peerColor(String id) {
    const colors = [
      Color(0xFF6C63FF),
      Color(0xFF00B894),
      Color(0xFFE17055),
      Color(0xFF0984E3),
      Color(0xFFE84393),
      Color(0xFF00CEC9),
      Color(0xFFFDAB01),
      Color(0xFF8E44AD),
      Color(0xFF27AE60),
      Color(0xFF2980B9),
    ];
    int hash = 0;
    for (final c in id.codeUnits) {
      hash = (hash * 31 + c) & 0xFFFFFFFF;
    }
    return colors[hash.abs() % colors.length];
  }

  @override
  void initState() {
    super.initState();
    final broadcastStream = widget.channel.stream.asBroadcastStream();
    _sub = broadcastStream.listen(
      _onMessage,
      onDone: _onDisconnect,
      onError: (_) => _onDisconnect(),
    );
  }

  void _onDisconnect() {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => _buildChatPage()),
    );
  }

  bool _isPeerOnline(String? peerId) =>
      peerId != null && peers.any((p) => p['id'] == peerId);

  void _onMessage(dynamic raw) {
    try {
      final decoded = jsonDecode(raw as String);
      final type = decoded['type'] as String;
      var payload = decoded['payload'];
      if (payload is String) {
        try {
          payload = jsonDecode(payload);
        } catch (_) {}
      }
      if (!mounted) return;

      if (type == 'connection_request') {
        final peerId = (payload as Map?)?['peerId'] as String? ?? '';
        final shortId = (payload as Map?)?['shortId'] as String? ?? '';
        final nickname = (payload as Map?)?['nickname'] as String? ?? shortId;
        setState(() {
          if (!pendingRequests.any((r) => r['peerId'] == peerId)) {
            pendingRequests.add({
              'peerId': peerId,
              'shortId': shortId,
              'nickname': nickname,
            });
          }
        });
        return;
      }

      if (type == 'connection_rejected') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bağlantı isteğin reddedildi'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (type == 'peer_disconnected') {
        final peerId = (payload as Map?)?['peerId'] as String? ?? '';
        final nickname = (payload as Map?)?['nickname'] as String? ?? '';
        final shortId = (payload as Map?)?['shortId'] as String? ?? '';
        if (peerId.isNotEmpty) {
          _recentlyConnected.remove(peerId);
          setState(() {
            offlinePeers[peerId] = {
              'peerId': peerId,
              'nickname': nickname,
              'shortId': shortId,
            };
          });
          if (peerId == activePeerId) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(
                  '"${nickname.isNotEmpty ? nickname : shortId}" çevrimdışı oldu'),
              backgroundColor: Colors.grey.shade700,
              duration: const Duration(seconds: 2),
            ));
          }
        }
        return;
      }

      if (type == 'reconnect_status') {
        final peerId = (payload as Map?)?['peerId'] as String? ?? '';
        final status = (payload as Map?)?['status'] as String? ?? '';
        final message = (payload as Map?)?['message'] as String? ?? '';
        if (peerId == activePeerId) {
          setState(() {
            reconnectStatus = status == 'connected' ? null : status;
            reconnectMessage = message;
            if (status == 'connected') {
              offlinePeers.remove(peerId);
            }
          });
        }
        return;
      }

      setState(() {
        switch (type) {
          case 'node_info':
            nodeId = payload['id'] as String? ?? '';
            nodeNick = payload['nickname'] as String? ?? '';
            final addrs = payload['addresses'] as List<dynamic>? ?? [];
            nodeAddr = addrs.isNotEmpty ? addrs[0] as String : '';
            break;

          case 'peers_list':
            final newPeers = payload != null
                ? (payload as List<dynamic>)
                    .map((e) => Map<String, dynamic>.from(e as Map))
                    .toList()
                : <Map<String, dynamic>>[];

            for (final op in peers) {
              final id = op['id'] as String? ?? '';
              if (!newPeers.any((p) => p['id'] == id)) {
                final hasHistory = messages.containsKey(id) &&
                    (messages[id]?.isNotEmpty ?? false);
                if (hasHistory) {
                  offlinePeers.putIfAbsent(
                      id,
                      () => {
                            'peerId': id,
                            'nickname': op['nickname'] as String? ?? '',
                            'shortId': op['shortId'] as String? ?? '',
                          });
                }
              }
            }

            for (final p in newPeers) {
              final id = p['id'] as String? ?? '';
              offlinePeers.remove(id);
              if (activePeerId == id) reconnectStatus = null;
            }

            for (final np in newPeers) {
              final id = np['id'] as String? ?? '';
              if (!peers.any((p) => p['id'] == id)) {
                _recentlyConnected.add(id);
                final nick = np['nickname'] as String? ?? _shortId(id);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text('"$nick" bağlandı'),
                      backgroundColor: Colors.green.shade700,
                      duration: const Duration(seconds: 2),
                    ));
                  }
                });
              }
            }

            peers = newPeers;
            break;

          case 'new_message':
            final msg = Map<String, dynamic>.from(payload as Map);
            final isOwn = msg['isOwn'] as bool? ?? false;
            final peerId = isOwn ? activePeerId : msg['from'] as String?;
            if (peerId != null) {
              messages.putIfAbsent(peerId, () => []);
              messages[peerId]!.add(msg);
            }
            break;

          case 'peer_history':
            final peerId = (payload as Map?)?['peerId'] as String? ?? '';
            final peerMsgs =
                (payload as Map?)?['messages'] as List<dynamic>? ?? [];
            if (peerId.isNotEmpty && peerMsgs.isNotEmpty) {
              messages[peerId] = peerMsgs
                  .map((e) => Map<String, dynamic>.from(e as Map))
                  .toList();
              final isSaved = trustedPeers.any((tp) => tp['peerId'] == peerId);
              final isConnected = peers.any((p) => p['id'] == peerId);
              if (!isSaved &&
                  !isConnected &&
                  !_recentlyConnected.contains(peerId)) {
                String nick = '';
                for (final m in peerMsgs.reversed) {
                  final msg = Map<String, dynamic>.from(m as Map);
                  final isOwn = msg['isOwn'] as bool? ?? false;
                  if (!isOwn) {
                    nick = msg['fromName'] as String? ?? '';
                    break;
                  }
                }
                final short = peerId.length > 8
                    ? peerId.substring(peerId.length - 8)
                    : peerId;
                if (nick.isEmpty) nick = short;
                offlinePeers.putIfAbsent(
                    peerId,
                    () => {
                          'peerId': peerId,
                          'nickname': nick,
                          'shortId': short,
                        });
              }
            }
            break;

          case 'trusted_peers_list':
            trustedPeers = payload != null
                ? (payload as List<dynamic>)
                    .map((e) => Map<String, dynamic>.from(e as Map))
                    .toList()
                : [];
            break;

          case 'discovery_status':
            discoveryStatus = (payload as Map?)?['status'] as String? ?? '';
            break;

          case 'discovered_peer':
            final dp = Map<String, dynamic>.from(payload as Map);
            if (!discoveredPeers.any((p) => p['id'] == dp['id'])) {
              discoveredPeers.add(dp);
            }
            discoveryStatus = 'Bulundu: ${discoveredPeers.length} peer';
            break;

          case 'discovery_complete':
            discoveryStatus =
                'Tamamlandı: ${(payload as Map?)?['count'] ?? 0} peer';
            discovering = false;
            break;
        }
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollCtrl.hasClients) {
          _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
        }
      });
    } catch (_) {}
  }

  void _send(String type, [Map<String, dynamic>? payload]) {
    try {
      widget.channel.sink.add(jsonEncode({'type': type, 'payload': payload}));
    } catch (_) {}
  }

  void _sendMessage() {
    final content = _msgCtrl.text.trim();
    if (content.isEmpty || activePeerId == null) return;
    if (!_isPeerOnline(activePeerId)) return;
    _send('send_message', {'to': activePeerId, 'content': content});
    _msgCtrl.clear();
  }

  void _discover() {
    setState(() {
      discoveredPeers.clear();
      discovering = true;
      discoveryStatus = 'Arama başlıyor...';
    });
    _send('discover_peers');
  }

  void _connectPeer(String address) {
    _send('connect_peer', {'address': address});
    setState(() {
      discoveredPeers.clear();
      discoveryStatus = 'Bağlanılıyor...';
    });
  }

  void _reconnectPeer(String peerId) {
    setState(() {
      reconnectStatus = 'searching';
      reconnectMessage = 'Aranıyor...';
    });
    _send('reconnect_peer', {'peerId': peerId});
  }

  void _showConnectDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Peer Bağla'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Multiaddress',
            hintText: '/ip4/192.168.1.x/tcp/12345/p2p/...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                _connectPeer(ctrl.text.trim());
                Navigator.pop(ctx);
              }
            },
            child: const Text('Bağlan'),
          ),
        ],
      ),
    );
  }

  void _showNodeInfoDialog() {
    if (!mounted) return;
    final fullAddr = '$nodeAddr/p2p/$nodeId';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          nodeNick,
          style: GoogleFonts.changaOne(
              fontSize: 22, color: Colors.black, letterSpacing: 0.5),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Adresin',
                  style: TextStyle(fontSize: 11, color: Colors.grey)),
              const SizedBox(height: 8),
              SelectableText(fullAddr, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Kapat')),
          ElevatedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: fullAddr));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Adres kopyalandı'),
                    duration: Duration(seconds: 2)),
              );
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Kopyala'),
          ),
        ],
      ),
    );
  }

  void _showSavePeerDialog(String peerId, String defaultNick) {
    final ctrl = TextEditingController(text: defaultNick);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Peer Kaydet'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Mahlas',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () {
              final nick = ctrl.text.trim();
              if (nick.isNotEmpty) {
                _send('save_peer', {'peerId': peerId, 'nickname': nick});
                Navigator.pop(ctx);
              }
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  void _showPeerInfoDialog(String peerId, String peerName) {
    if (!mounted) return;
    final short =
        peerId.length > 8 ? peerId.substring(peerId.length - 8) : peerId;
    final isSaved = trustedPeers.any((tp) => tp['peerId'] == peerId);
    final savedNick = isSaved
        ? (trustedPeers.firstWhere((tp) => tp['peerId'] == peerId)['nickname']
                as String? ??
            peerName)
        : peerName;
    final isOnline = _isPeerOnline(peerId);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(savedNick),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              CircleAvatar(
                  radius: 5,
                  backgroundColor:
                      isOnline ? Colors.green : Colors.grey.shade400),
              const SizedBox(width: 6),
              Text(isOnline ? 'Çevrimiçi' : 'Çevrimdışı',
                  style: TextStyle(
                      fontSize: 12,
                      color: isOnline ? Colors.green : Colors.grey)),
            ]),
            const SizedBox(height: 14),
            const Text('Peer ID',
                style: TextStyle(fontSize: 11, color: Colors.grey)),
            const SizedBox(height: 4),
            Row(children: [
              Text(short,
                  style:
                      const TextStyle(fontSize: 13, fontFamily: 'monospace')),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: peerId));
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Peer ID kopyalandı'),
                    duration: Duration(seconds: 2),
                  ));
                },
                child: Icon(Icons.copy, size: 14, color: Colors.grey.shade500),
              ),
            ]),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _confirmClearHistory(peerId, savedNick);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sohbeti Temizle'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _showSavePeerDialog(peerId, savedNick);
            },
            child: Text(isSaved ? 'Yeniden Adlandır' : 'Kaydet'),
          ),
        ],
      ),
    );
  }

  void _confirmClearHistory(String peerId, String peerName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sohbeti Temizle'),
        content:
            Text('"$peerName" ile olan sohbet geçmişi silinecek. Emin misin?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () {
              _send('clear_history', {'peerId': peerId});
              setState(() => messages[peerId] = []);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Sil', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _shortId(String id) =>
      id.length > 8 ? id.substring(id.length - 8) : id;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 600;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: ClipOval(
              child: Image.asset('assets/logo.png', fit: BoxFit.cover)),
        ),
        title: GestureDetector(
          onTap: _showNodeInfoDialog,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                peers.isNotEmpty
                    ? '${nodeNick.isNotEmpty ? nodeNick : 'ağdaş'} (${peers.length})'
                    : (nodeNick.isNotEmpty ? nodeNick : 'ağdaş'),
                style: GoogleFonts.changaOne(
                    fontSize: 22, color: Colors.black, letterSpacing: 0.5),
              ),
              if (nodeId.isNotEmpty)
                Text(_shortId(nodeId), style: const TextStyle(fontSize: 11)),
            ],
          ),
        ),
        actions: [
          if (!Platform.isAndroid)
            IconButton(
                icon: const Icon(Icons.link),
                tooltip: 'Peer Bağla',
                onPressed: _showConnectDialog),
          IconButton(
            icon: const Icon(Icons.radar),
            tooltip: 'Discover',
            onPressed: discovering ? null : _discover,
          ),
        ],
      ),
      body: SafeArea(
        child: isWide ? _wideLayout() : _narrowLayout(),
      ),
    );
  }

  Widget _wideLayout() => Row(children: [
        SizedBox(width: 260, child: _sidebar()),
        const VerticalDivider(width: 1),
        Expanded(child: _chatArea()),
      ]);

  Widget _narrowLayout() => activePeerId == null ? _sidebar() : _chatArea();

  // ─── Renkli peer satırı widget'ı ─────────────────────────────
  Widget _peerRow({
    required String id,
    required String nick,
    required String shortId,
    required bool isActive,
    required VoidCallback onTap,
    Widget? trailing,
    bool isOffline = false,
    Widget? statusDot,
  }) {
    final color = _peerColor(id);
    final bgColor = isActive
        ? color.withOpacity(0.18)
        : isOffline
            ? color.withOpacity(0.06)
            : color.withOpacity(0.10);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border(
              left: BorderSide(
                  color: isOffline ? color.withOpacity(0.3) : color, width: 3)),
        ),
        child: Row(children: [
          Stack(children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: isOffline ? color.withOpacity(0.3) : color,
              child: Text(
                nick.isNotEmpty ? nick[0].toUpperCase() : '?',
                style: TextStyle(
                  color: isOffline ? Colors.white54 : Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ),
            if (statusDot != null)
              Positioned(right: 0, bottom: 0, child: statusDot),
          ]),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nick,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isOffline ? Colors.grey.shade500 : Colors.black87,
                    )),
                Text(shortId,
                    style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ]),
      ),
    );
  }

  Widget _sidebar() {
    return Column(children: [
      if (nodeAddr.isNotEmpty)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          color: Colors.grey.shade100,
          child: Text(nodeAddr,
              style: const TextStyle(fontSize: 10),
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
        ),

      // Bağlantı istekleri
      if (pendingRequests.isNotEmpty)
        Container(
          color: Colors.orange.shade50,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(children: [
                  const Icon(Icons.person_add, size: 16, color: Colors.orange),
                  const SizedBox(width: 6),
                  Text(
                    'Bağlantı İstekleri (${pendingRequests.length})',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Colors.orange),
                  ),
                ]),
              ),
              ...pendingRequests.asMap().entries.map((entry) {
                final i = entry.key + 1;
                final req = entry.value;
                return Container(
                  margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: Colors.orange.shade100,
                      child: Text('$i',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('"${req['nickname']}"',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 13)),
                          Text('[${req['shortId']}]',
                              style: const TextStyle(
                                  fontSize: 10, color: Colors.grey)),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _send('connection_response',
                            {'peerId': req['peerId'], 'accepted': false});
                        setState(() => pendingRequests.removeAt(entry.key));
                      },
                      style: TextButton.styleFrom(
                          foregroundColor: Colors.red,
                          padding: const EdgeInsets.symmetric(horizontal: 8)),
                      child:
                          const Text('Reddet', style: TextStyle(fontSize: 12)),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        _send('connection_response',
                            {'peerId': req['peerId'], 'accepted': true});
                        setState(() => pendingRequests.removeAt(entry.key));
                      },
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(60, 32)),
                      child:
                          const Text('Kabul', style: TextStyle(fontSize: 12)),
                    ),
                  ]),
                );
              }),
              const Divider(height: 1),
            ],
          ),
        ),

      Expanded(
        child: ListView(children: [
          // Kaydedilenler
          if (trustedPeers.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Text('Kaydedilenler',
                  style: TextStyle(
                      fontSize: 11,
                      color: Colors.amber.shade700,
                      fontWeight: FontWeight.bold)),
            ),
            ...trustedPeers.map((tp) {
              final id = tp['peerId'] as String? ?? '';
              final nick = tp['nickname'] as String? ?? '';
              final short = id.length > 8 ? id.substring(id.length - 8) : id;
              final isConnected = peers.any((p) => p['id'] == id);
              final isActive = activePeerId == id;
              return _peerRow(
                id: id,
                nick: nick,
                shortId: short,
                isActive: isActive,
                isOffline: !isConnected,
                statusDot: CircleAvatar(
                  radius: 5,
                  backgroundColor:
                      isConnected ? Colors.green : Colors.grey.shade400,
                ),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.bookmark, size: 14, color: Colors.amber.shade600),
                  IconButton(
                    icon: Icon(Icons.bookmark_remove,
                        color: Colors.amber.shade600, size: 18),
                    tooltip: 'Kaldır',
                    onPressed: () => _send('remove_peer', {'peerId': id}),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ]),
                onTap: () => setState(() {
                  activePeerId = id;
                  activePeerName = nick;
                  messages.putIfAbsent(id, () => []);
                }),
              );
            }),
            const Divider(height: 8),
          ],

          // Bağlı peerlar
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Text('Peerlar (${peers.length})',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 13)),
          ),

          if (peers.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text("Peer yok\nDiscover'a bas",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey)),
            )
          else
            ...peers.map((p) {
              final id = p['id'] as String? ?? '';
              final nick = p['nickname'] as String? ?? _shortId(id);
              final isActive = activePeerId == id;
              final isSaved = trustedPeers.any((tp) => tp['peerId'] == id);
              return _peerRow(
                id: id,
                nick: nick,
                shortId: _shortId(id),
                isActive: isActive,
                trailing: IconButton(
                  icon: Icon(
                    isSaved ? Icons.bookmark : Icons.bookmark_border,
                    color: Colors.amber.shade600,
                    size: 18,
                  ),
                  tooltip: isSaved ? 'Kaydedildi' : 'Kaydet',
                  onPressed:
                      isSaved ? null : () => _showSavePeerDialog(id, nick),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                onTap: () => setState(() {
                  activePeerId = id;
                  activePeerName = nick;
                  messages.putIfAbsent(id, () => []);
                }),
              );
            }),

          // Çevrimdışı
          if (offlinePeers.isNotEmpty) ...[
            const Divider(height: 8),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
              child: Text('Çevrimdışı',
                  style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade500,
                      fontWeight: FontWeight.bold)),
            ),
            ...offlinePeers.values
                .where((p) =>
                    messages.containsKey(p['peerId']) &&
                    (messages[p['peerId']]?.isNotEmpty ?? false))
                .map((p) {
              final id = p['peerId'] as String? ?? '';
              final nick = p['nickname'] as String? ?? '';
              final short = p['shortId'] as String? ?? _shortId(id);
              final isActive = activePeerId == id;
              return _peerRow(
                id: id,
                nick: nick,
                shortId: short,
                isActive: isActive,
                isOffline: true,
                onTap: () => setState(() {
                  activePeerId = id;
                  activePeerName = nick;
                  messages.putIfAbsent(id, () => []);
                }),
              );
            }),
          ],
        ]),
      ),

      const Divider(height: 1),

      if (discoveryStatus.isNotEmpty)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          color: Colors.blue.shade50,
          child: Row(children: [
            if (discovering)
              const Padding(
                padding: EdgeInsets.only(right: 6),
                child: SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(strokeWidth: 2)),
              ),
            Expanded(
                child: Text(discoveryStatus,
                    style: const TextStyle(fontSize: 11))),
          ]),
        ),

      if (discoveredPeers.isNotEmpty)
        Container(
          height: 220,
          decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey.shade300))),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(children: [
                const Text('Bulunanlar:',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                const Spacer(),
                GestureDetector(
                  onTap: () => setState(() => discoveredPeers.clear()),
                  child: const Icon(Icons.close, size: 16),
                ),
              ]),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: discoveredPeers.length,
                itemBuilder: (_, i) {
                  final dp = discoveredPeers[i];
                  final id = dp['id'] as String? ?? '';
                  final address = dp['address'] as String? ?? '';
                  final color = _peerColor(id);
                  return Container(
                    margin: const EdgeInsets.fromLTRB(6, 0, 6, 4),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border(left: BorderSide(color: color, width: 3)),
                    ),
                    child: Row(children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: color,
                        child: Text(
                          _shortId(id).substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                              fontSize: 11, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_shortId(id),
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w600)),
                            Text(address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 9, color: Colors.grey)),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () => _connectPeer(address),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          minimumSize: const Size(60, 28),
                          textStyle: const TextStyle(fontSize: 11),
                        ),
                        child: const Text('Bağlan'),
                      ),
                    ]),
                  );
                },
              ),
            ),
          ]),
        ),
    ]);
  }

  Widget _chatArea() {
    if (activePeerId == null) {
      return const Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.chat_bubble_outline, size: 48, color: Colors.grey),
          SizedBox(height: 12),
          Text('Sol taraftan bir peer seç',
              style: TextStyle(color: Colors.grey)),
        ]),
      );
    }

    final isOnline = _isPeerOnline(activePeerId);
    final isOffline = offlinePeers.containsKey(activePeerId);
    final msgs = messages[activePeerId] ?? [];

    return Column(children: [
      Container(
        color: Colors.grey.shade100,
        child: ListTile(
          leading: MediaQuery.of(context).size.width <= 600
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => setState(() {
                    activePeerId = null;
                    activePeerName = null;
                    reconnectStatus = null;
                  }),
                )
              : null,
          title: GestureDetector(
            onTap: () =>
                _showPeerInfoDialog(activePeerId!, activePeerName ?? ''),
            child: Row(children: [
              Text(activePeerName ?? '',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 6),
              Icon(Icons.info_outline, size: 14, color: Colors.grey.shade500),
            ]),
          ),
          trailing: isOnline
              ? IconButton(
                  icon: const Icon(Icons.mobile_off_rounded, color: Colors.red, size: 20),
                  tooltip: 'Bağlantıyı Kes',
                  onPressed: () =>
                      _send('disconnect_peer', {'peerId': activePeerId}),
                )
              : null,
        ),
      ),

      if (isOffline)
        Container(
          color: Colors.grey.shade100,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(children: [
            Icon(Icons.wifi_off, size: 14, color: Colors.grey.shade600),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                reconnectStatus == null ? 'Çevrimdışı' : reconnectMessage,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ),
            if (reconnectStatus == 'searching' ||
                reconnectStatus == 'connecting')
              const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2))
            else if (reconnectStatus == 'failed')
              Row(children: [
                Text('Bulunamadı',
                    style: TextStyle(fontSize: 11, color: Colors.red.shade400)),
                const SizedBox(width: 6),
                TextButton(
                  onPressed: () => _reconnectPeer(activePeerId!),
                  style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 30)),
                  child: const Text('Tekrar Dene'),
                ),
              ])
            else
              TextButton(
                onPressed: () => _reconnectPeer(activePeerId!),
                style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 30)),
                child: const Text('Yeniden Bağlan'),
              ),
          ]),
        ),

      Expanded(
        child: msgs.isEmpty
            ? const Center(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                    Icon(Icons.message_outlined, size: 40, color: Colors.grey),
                    SizedBox(height: 8),
                    Text('Henüz mesaj yok',
                        style: TextStyle(color: Colors.grey)),
                  ]))
            : ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.all(12),
                itemCount: msgs.length,
                itemBuilder: (_, i) {
                  final m = msgs[i];
                  final isOwn = m['isOwn'] as bool? ?? false;
                  final content = m['content'] as String? ?? '';
                  return Align(
                    alignment: isOwn
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      constraints: BoxConstraints(
                          maxWidth:
                              MediaQuery.of(context).size.width * 0.65),
                      decoration: BoxDecoration(
                        color: isOwn
                            ? Colors.blue.shade100
                            : Colors.grey.shade200,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(12),
                          topRight: const Radius.circular(12),
                          bottomLeft: Radius.circular(isOwn ? 12 : 2),
                          bottomRight: Radius.circular(isOwn ? 2 : 12),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(content,
                              style: const TextStyle(fontSize: 14)),
                          const SizedBox(height: 4),
                          Text(
                            () {
                              final ts = m['timestamp'];
                              if (ts != null) {
                                final dt =
                                    DateTime.tryParse(ts.toString());
                                if (dt != null) {
                                  final local = dt.toLocal();
                                  return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
                                }
                              }
                              return '';
                            }(),
                            style: TextStyle(
                              fontSize: 10,
                              color: isOwn
                                  ? Colors.blue.shade300
                                  : Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),

      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade300)),
        ),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _msgCtrl,
              enabled: isOnline,
              decoration: InputDecoration(
                hintText: isOnline ? 'Mesaj yaz...' : 'Peer çevrimdışı',
                hintStyle: TextStyle(
                    color: isOnline ? null : Colors.grey.shade400),
                border: const OutlineInputBorder(),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: isOnline ? _sendMessage : null,
            icon: const Icon(Icons.send, size: 18),
            label: const Text('Gönder'),
          ),
        ]),
      ),
    ]);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    widget.channel.sink.close();
    super.dispose();
  }
}