import 'package:flutter/material.dart';
import 'package:dash_chat_2/dash_chat_2.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:intl/intl.dart';
import 'ai_model.dart';

enum ChatStatus { loading, loaded, error }

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatUser user = ChatUser(id: "user");
  final ChatUser bot = ChatUser(id: "bot", firstName: "Gemma");

  final List<ChatMessage> _messages = [];
  ChatStatus _status = ChatStatus.loading;
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    _installModel();
  }

  Future<void> _installModel() async {
    try {
      await GemmaService.installModel();
      setState(() {
        _status = ChatStatus.loaded;
        _messages.add(
          ChatMessage(
            user: bot,
            createdAt: DateTime.now(),
            text: "Hello! I'm ready to chat. How can I help you today?",
          ),
        );
      });
    } catch (e) {
      setState(() {
        _status = ChatStatus.error;
        _messages.add(
          ChatMessage(
            user: bot,
            createdAt: DateTime.now(),
            text: "Error loading model: $e",
          ),
        );
      });
    }
  }

  Future<void> _sendMessage(ChatMessage msg) async {
    if (_status != ChatStatus.loaded || _isGenerating) return;

    setState(() {
      _messages.insert(0, msg);
      _isGenerating = true;
    });

    try {
      final response = await GemmaService.generateResponse(msg.text);
      setState(() {
        _messages.insert(
          0,
          ChatMessage(
            user: bot,
            createdAt: DateTime.now(),
            text: response,
          ),
        );
      });
    } catch (e) {
      setState(() {
        _messages.insert(
          0,
          ChatMessage(
            user: bot,
            createdAt: DateTime.now(),
            text: "Error: $e",
          ),
        );
      });
    } finally {
      setState(() => _isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Gemma Chat"),
        elevation: 1,
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
      ),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            if (_status == ChatStatus.loading)
              const LinearProgressIndicator(minHeight: 4),
            if (_status == ChatStatus.error)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  "Failed to load the model. Please restart the app.",
                  style: TextStyle(
                    color: colorScheme.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            Expanded(
              child: DashChat(
                currentUser: user,
                messages: _messages,

                onSend: _sendMessage,
                messageOptions: MessageOptions(
                  showTime: true,
                  timeFormat: DateFormat.Hm(),
                  messagePadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  messageDecorationBuilder: (msg, _, __) => BoxDecoration(
                    color: msg.user.id == user.id
                        ? colorScheme.primary
                        : colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 5,
                        offset: const Offset(1, 2),
                      ),
                    ],
                  ),
                  messageTextBuilder: (msg, _, __) =>
                      MessageBubble(msg: msg, isUser: msg.user.id == user.id),
                ),
                inputOptions: InputOptions(
                  alwaysShowSend: true,
                  inputDecoration: InputDecoration(
                    hintText: "Write a message...",
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    filled: true,
                    fillColor: colorScheme.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 20,
                    ),
                  ),
                  sendButtonBuilder: (onSend) {
                    if (_isGenerating) {
                      return const Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                      );
                    }
                    return IconButton(
                      icon: const Icon(Icons.send),
                      onPressed: onSend,
                      color: colorScheme.primary,
                      splashRadius: 24,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MessageBubble extends StatelessWidget {
  final ChatMessage msg;
  final bool isUser;

  const MessageBubble({required this.msg, required this.isUser, super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final bubbleColor = isUser ? colorScheme.primary : colorScheme.surfaceContainerHighest;
    final textColor = isUser ? colorScheme.onPrimary : colorScheme.onSurface;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(isUser ? 16 : 2),
          topRight: Radius.circular(isUser ? 2 : 16),
          bottomLeft: const Radius.circular(16),
          bottomRight: const Radius.circular(16),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 6,
            offset: const Offset(2, 3),
          ),
        ],
      ),
      child: isUser
          ? Text(
        msg.text,
        style: TextStyle(
          color: textColor,
          fontSize: 15,
          height: 1.3,
        ),
      )
          : MarkdownBody(
        data: msg.text,
        selectable: true,
        styleSheet: MarkdownStyleSheet(
          codeblockDecoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          a: TextStyle(
            color: colorScheme.primary,
            decoration: TextDecoration.underline,
          ),
          p: TextStyle(
            color: textColor,
            fontSize: 15,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}
