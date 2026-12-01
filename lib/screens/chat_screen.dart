import 'package:flutter/material.dart';

import '../services/chat_service.dart';
import '../services/dress_service.dart';
import '../theme.dart';

/// Chat con el asistente de compras (IA) que conoce todo el catálogo.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _service = ChatService();
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatMessage> _messages = [];

  String? _systemPrompt;
  String? _loadError;
  bool _sending = false;

  static const _suggestions = [
    '¿Cuál es el vestido más barato?',
    'Recomiéndame 3 vestidos que cuesten menos de \$1,500',
    '¿Qué vestidos tienes en color negro?',
    '¿Qué hay en la categoría Fiesta?',
  ];

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // Se descarga el catálogo para inyectarlo como contexto del chatbot
  Future<void> _loadCatalog() async {
    setState(() => _loadError = null);
    try {
      final dresses = await DressService().getAll();
      if (!mounted) return;
      setState(() => _systemPrompt = ChatService.buildSystemPrompt(dresses));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loadError = e.unavailable
          ? 'Servidor no disponible. Enciende Spring Boot e intenta de nuevo.'
          : e.message);
    }
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _sending || _systemPrompt == null) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _messages.add(ChatMessage(text, fromUser: true));
      _sending = true;
      _input.clear();
    });
    _scrollDown();

    try {
      final answer = await _service.ask(
        systemPrompt: _systemPrompt!,
        history: List.of(_messages),
      );
      if (!mounted) return;
      setState(() => _messages.add(ChatMessage(answer, fromUser: false)));
    } on ChatException catch (e) {
      if (!mounted) return;
      setState(() =>
          _messages.add(ChatMessage(e.message, fromUser: false, isError: true)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
    _scrollDown();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.ink),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.pink,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.smart_toy_rounded,
                  color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            const Text('Asistente Cherry',
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: AppColors.ink)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(child: _buildBody()),
          _buildInput(),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 52, color: AppColors.pink),
              const SizedBox(height: 12),
              Text(_loadError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 16),
              FilledButton.icon(
                style:
                    FilledButton.styleFrom(backgroundColor: AppColors.pink),
                onPressed: _loadCatalog,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }
    if (_systemPrompt == null) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.pink));
    }
    if (_messages.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 12),
          const Icon(Icons.smart_toy_rounded, size: 56, color: AppColors.pink),
          const SizedBox(height: 12),
          const Text('¡Hola! Soy tu asistente de compras',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink)),
          const SizedBox(height: 6),
          const Text(
              'Conozco todo el catálogo. Pregúntame por precios, colores, tallas o recomendaciones.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, height: 1.4)),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final s in _suggestions)
                ActionChip(
                  label: Text(s),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: AppColors.pink),
                  labelStyle: const TextStyle(color: AppColors.pinkDark),
                  onPressed: () => _send(s),
                ),
            ],
          ),
        ],
      );
    }
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: _messages.length + (_sending ? 1 : 0),
      itemBuilder: (_, i) {
        if (i == _messages.length) return const _TypingBubble();
        return _Bubble(message: _messages[i]);
      },
    );
  }

  Widget _buildInput() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _input,
                enabled: _systemPrompt != null,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: 'Pregúntame sobre los vestidos',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide:
                        const BorderSide(color: AppColors.pink, width: 2),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: AppColors.pink,
                minimumSize: const Size(52, 52),
              ),
              onPressed: _sending ? null : () => _send(),
              icon: const Icon(Icons.send_rounded, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  const _Bubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final user = message.fromUser;
    final Color bg = user
        ? AppColors.pink
        : (message.isError ? const Color(0xFFFFEBEE) : Colors.white);
    final Color fg = user
        ? Colors.white
        : (message.isError ? Colors.red.shade700 : AppColors.ink);

    return Align(
      alignment: user ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(user ? 18 : 4),
            bottomRight: Radius.circular(user ? 4 : 18),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.pink.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(message.text,
            style: TextStyle(color: fg, height: 1.35, fontSize: 15)),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: AppColors.pink),
            ),
            SizedBox(width: 10),
            Text('Pensando…', style: TextStyle(color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}
