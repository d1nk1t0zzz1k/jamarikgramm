import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

void main() => runApp(const JamarikgrammApp());

class JamarikgrammApp extends StatelessWidget {
  const JamarikgrammApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jamarikgramm',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6558D3),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF101116),
      ),
      home: const MessengerHome(),
    );
  }
}

class ChatMessage {
  ChatMessage(this.sender, this.text, this.time, {this.mine = false});
  final String sender;
  final String text;
  final DateTime time;
  final bool mine;
}

class MessengerHome extends StatefulWidget {
  const MessengerHome({super.key});
  @override
  State<MessengerHome> createState() => _MessengerHomeState();
}

class _MessengerHomeState extends State<MessengerHome> {
  final _input = TextEditingController();
  final _name = TextEditingController(text: 'Гость');
  final _server = TextEditingController(text: 'ws://localhost:8080');
  final List<ChatMessage> _messages = [];
  WebSocketChannel? _channel;
  String _status = 'Не подключено';
  String _activeChat = 'Общий чат';

  void _connect() {
    try {
      _channel?.sink.close();
      final channel = WebSocketChannel.connect(Uri.parse(_server.text.trim()));
      _channel = channel;
      setState(() => _status = 'Подключение…');
      channel.stream.listen((event) {
        try {
          final data = jsonDecode(event as String) as Map<String, dynamic>;
          if (data['type'] == 'chat') {
            setState(() => _messages.add(ChatMessage(
              (data['sender'] ?? 'Гость').toString(),
              (data['text'] ?? '').toString(),
              DateTime.tryParse((data['sentAt'] ?? '').toString()) ?? DateTime.now(),
              mine: data['sender'] == _name.text.trim(),
            )));
          } else if (data['type'] == 'system') {
            setState(() => _status = 'Подключено');
          }
        } catch (_) {}
      }, onError: (_) {
        if (mounted) setState(() => _status = 'Ошибка подключения');
      }, onDone: () {
        if (mounted) setState(() => _status = 'Отключено');
      });
      setState(() => _status = 'Подключение…');
    } catch (_) {
      setState(() => _status = 'Проверьте адрес сервера');
    }
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    final channel = _channel;
    if (channel == null) {
      setState(() => _messages.add(ChatMessage(
        _name.text.trim().isEmpty ? 'Гость' : _name.text.trim(),
        text, DateTime.now(), mine: true,
      )));
    } else {
      channel.sink.add(jsonEncode({
        'type': 'chat',
        'sender': _name.text.trim().isEmpty ? 'Гость' : _name.text.trim(),
        'text': text,
      }));
    }
    _input.clear();
  }

  @override
  void dispose() {
    _input.dispose();
    _name.dispose();
    _server.dispose();
    _channel?.sink.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Row(children: [
          if (MediaQuery.sizeOf(context).width > 650)
            SizedBox(width: 290, child: _sidebar()),
          Expanded(child: Column(children: [
            _header(),
            if (MediaQuery.sizeOf(context).width <= 650)
              SizedBox(height: 76, child: _mobileChats()),
            Expanded(child: _chatBody()),
            _composer(),
          ])),
        ]),
      ),
      drawer: MediaQuery.sizeOf(context).width <= 650
          ? Drawer(child: _sidebar()) : null,
    );
  }

  Widget _sidebar() => Container(
    decoration: const BoxDecoration(
      color: Color(0xFF181A22),
      border: Border(right: BorderSide(color: Color(0xFF292B36))),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 24, 16, 8),
        child: Row(children: [
          Icon(Icons.forum_rounded, color: Color(0xFF9B91FF), size: 30),
          SizedBox(width: 10),
          Text('Jamarikgramm', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ]),
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 18),
        child: Text('ТВОИ СООБЩЕНИЯ', style: TextStyle(fontSize: 11, letterSpacing: 1.4, color: Colors.white54)),
      ),
      _chatTile('Общий чат', Icons.groups_rounded),
      _chatTile('Личные сообщения', Icons.person_outline_rounded),
      const Spacer(),
      Padding(
        padding: const EdgeInsets.all(14),
        child: TextField(
          controller: _name,
          decoration: const InputDecoration(labelText: 'Твоё имя', prefixIcon: Icon(Icons.account_circle_outlined)),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
        child: Column(children: [
          TextField(controller: _server, decoration: const InputDecoration(labelText: 'WebSocket-сервер')),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: _connect,
            icon: const Icon(Icons.link),
            label: const Text('Подключиться'),
          ),
        ]),
      ),
    ]),
  );

  Widget _chatTile(String title, IconData icon) => ListTile(
    selected: _activeChat == title,
    leading: CircleAvatar(
      backgroundColor: const Color(0xFF302D50),
      child: Icon(icon, color: const Color(0xFFB8B1FF)),
    ),
    title: Text(title),
    subtitle: const Text('Открыть переписку', maxLines: 1),
    onTap: () => setState(() => _activeChat = title),
  );

  Widget _mobileChats() => ListView(
    scrollDirection: Axis.horizontal,
    children: [
      Padding(padding: const EdgeInsets.all(8), child: ChoiceChip(
        label: const Text('Общий чат'), selected: _activeChat == 'Общий чат',
        onSelected: (_) => setState(() => _activeChat = 'Общий чат'),
      )),
      Padding(padding: const EdgeInsets.all(8), child: ChoiceChip(
        label: const Text('Личные сообщения'), selected: _activeChat == 'Личные сообщения',
        onSelected: (_) => setState(() => _activeChat = 'Личные сообщения'),
      )),
    ],
  );

  Widget _header() => Container(
    height: 72,
    padding: const EdgeInsets.symmetric(horizontal: 20),
    decoration: const BoxDecoration(
      color: Color(0xFF181A22),
      border: Border(bottom: BorderSide(color: Color(0xFF292B36))),
    ),
    child: Row(children: [
      if (MediaQuery.sizeOf(context).width <= 650)
        Builder(builder: (context) => IconButton(
          onPressed: () => Scaffold.of(context).openDrawer(),
          icon: const Icon(Icons.menu),
        )),
      const CircleAvatar(backgroundColor: Color(0xFF302D50), child: Icon(Icons.forum, color: Color(0xFFB8B1FF))),
      const SizedBox(width: 12),
      Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_activeChat, style: const TextStyle(fontWeight: FontWeight.w600)),
        Text(_status, style: const TextStyle(fontSize: 12, color: Colors.white54)),
      ])),
      const Icon(Icons.more_vert),
    ]),
  );

  Widget _chatBody() => _messages.isEmpty
      ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: const [
          Icon(Icons.chat_bubble_outline, size: 48, color: Colors.white30),
          SizedBox(height: 12),
          Text('Пока нет сообщений', style: TextStyle(color: Colors.white70, fontSize: 17)),
          SizedBox(height: 4),
          Text('Напиши первое сообщение ниже', style: TextStyle(color: Colors.white38)),
        ]))
      : ListView.builder(
          padding: const EdgeInsets.all(18),
          itemCount: _messages.length,
          itemBuilder: (context, index) {
            final m = _messages[index];
            return Align(
              alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 520),
                margin: const EdgeInsets.symmetric(vertical: 5),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: m.mine ? const Color(0xFF5549B8) : const Color(0xFF242631),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (!m.mine) Text(m.sender, style: const TextStyle(color: Color(0xFFB8B1FF), fontSize: 12, fontWeight: FontWeight.bold)),
                  Text(m.text),
                  const SizedBox(height: 3),
                  Text('${m.time.hour.toString().padLeft(2, '0')}:${m.time.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontSize: 10, color: Colors.white54)),
                ]),
              ),
            );
          },
        );

  Widget _composer() => Container(
    padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
    decoration: const BoxDecoration(
      color: Color(0xFF181A22),
      border: Border(top: BorderSide(color: Color(0xFF292B36))),
    ),
    child: Row(children: [
      IconButton(onPressed: () {}, icon: const Icon(Icons.attach_file), tooltip: 'Вложения — в разработке'),
      Expanded(child: TextField(
        controller: _input,
        minLines: 1,
        maxLines: 4,
        onSubmitted: (_) => _send(),
        decoration: InputDecoration(
          hintText: 'Написать сообщение…',
          filled: true,
          fillColor: const Color(0xFF242631),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
      )),
      const SizedBox(width: 8),
      IconButton.filled(onPressed: _send, icon: const Icon(Icons.send_rounded)),
    ]),
  );
}
