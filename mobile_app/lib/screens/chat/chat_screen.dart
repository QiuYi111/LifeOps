import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../services/ai_service.dart';
import '../../providers/database_provider.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  late final TextEditingController _messageController;
  late final ScrollController _scrollController;
  final List<ChatMessage> _messages = [];

  bool _isTyping = false;
  String _weekday = '';
  String _date = '';

  // AI Service (replace with your actual API key)
  late final AIService _aiService;
  TaskManager? _taskManager;

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
    _scrollController = ScrollController();

    // Initialize AI Service
    // TODO: Move API key to secure storage
    _aiService = AIService(
      apiKey: const String.fromEnvironment('CLAUDE_API_KEY', defaultValue: ''),
    );

    // Initialize TaskManager
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _taskManager = TaskManager(ref, aiService: _aiService);
    });

    // Cache date strings once during initialization
    final now = DateTime.now();
    final weekdays = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    _weekday = weekdays[now.weekday - 1];
    _date = '${now.month}月${now.day}日';

    // Delay adding welcome message to avoid blocking initial render
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        setState(() {
          _messages.add(ChatMessage(
            role: ChatRole.assistant,
            content: '你好！我是 LifeOps AI 智能助手。👋\n\n我可以帮你：\n\n✨ **添加日程**\n"明天上午10点开个会"\n\n🔍 **查询安排**\n"今天有什么任务？"\n\n🛡️ **智能保护**\n你的 P0 (生存) 和 P1 (深度工作) 任务会被我严格保护。\n\n现在就开始吧！告诉我你的计划。',
            timestamp: DateTime.now(),
          ));
        });
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(
        role: ChatRole.user,
        content: text,
        timestamp: DateTime.now(),
      ));
      _isTyping = true;
    });

    _messageController.clear();
    _scrollToBottom();

    // Use TaskManager to process request
    try {
      if (_taskManager == null) {
        throw Exception('TaskManager not initialized');
      }

      final result = await _taskManager!.processRequest(text);
      if (!mounted) return;

      setState(() {
        _messages.add(ChatMessage(
          role: ChatRole.assistant,
          content: result.message,
          timestamp: DateTime.now(),
        ));
        _isTyping = false;
      });

      _scrollToBottom();
    } catch (e) {
      // Fallback to simulated response if something fails
      _simulateAIResponse(text);
    }
  }

  void _simulateAIResponse(String userMessage) {
    String response;
    final lowerMessage = userMessage.toLowerCase();

    if (lowerMessage.contains('今天') || lowerMessage.contains('安排')) {
      response = '📅 **今天的安排**\n\n今天暂无任务。\n\n💡 你可以对我说："明天下午3点开个会"';
    } else if (lowerMessage.contains('添加') || lowerMessage.contains('加')) {
      response = '✅ **收到！我帮你添加这个日程**\n\n请告诉我：\n\n1. 具体时间？（例如：明天下午3点）\n2. 任务内容？\n3. 优先级？（P0生存 / P1深度工作 / P2协作 / P3其他）\n\n我会智能检查是否与现有任务冲突。🛡️';
    } else if (lowerMessage.contains('p0') || lowerMessage.contains('p1')) {
      response = '🛡️ **宪法级保护**\n\n你的 P0 和 P1 任务受到严格保护：\n\n• **P0 (生存任务)** - 绝对不可移动，关乎生存\n• **P1 (深度工作)** - 不可分割，保持专注\n\n任何新添加的任务，如果与这些时段冲突，都会被智能拒绝或建议重新安排。\n\n这就是 LifeOps 的核心原则：保护你最重要的时间。⚡';
    } else {
      response = '收到！我在思考中... 💭\n\n这是一个很有意思的请求。让我帮你分析一下最佳的安排方式。';
    }

    setState(() {
      _messages.add(ChatMessage(
        role: ChatRole.assistant,
        content: response,
        timestamp: DateTime.now(),
      ));
      _isTyping = false;
    });

    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            _buildHeader(context),
            // Messages
            Expanded(child: _buildMessagesList()),
            // Input
            _buildInputArea(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'LifeOps',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              const Spacer(),
              _buildGlassIcon(Icons.calendar_today, () {
                // Navigate to calendar
              }),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _weekday,
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.1,
            ),
          ),
          Text(
            _date,
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.5),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassIcon(IconData icon, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withOpacity(0.15),
            width: 1,
          ),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _buildMessagesList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _messages.length + (_isTyping ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _messages.length) {
          return _buildTypingIndicator();
        }
        return _buildMessageBubble(_messages[index]);
      },
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final isUser = message.role == ChatRole.user;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (!isUser)
            Padding(
              padding: const EdgeInsets.only(bottom: 6, left: 4),
              child: _buildAIAvatar(),
            ),
          Row(
            mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isUser) const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: isUser
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF0A84FF), Color(0xFF5E5CE6)],
                          )
                        : null,
                    color: isUser
                        ? null
                        : Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: !isUser
                        ? Border.all(
                            color: Colors.white.withOpacity(0.15),
                            width: 1,
                          )
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        message.content,
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.5,
                          color: Colors.white.withOpacity(0.95),
                          fontWeight: isUser ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        DateFormat.Hm().format(message.timestamp),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (isUser) const SizedBox(width: 8),
              if (isUser) _buildUserAvatar(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAIAvatar() {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0A84FF), Color(0xFF5E5CE6)],
        ),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.auto_awesome,
        size: 14,
        color: Colors.white,
      ),
    );
  }

  Widget _buildUserAvatar() {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: const Icon(
        Icons.person,
        size: 16,
        color: Colors.white,
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Container(
      margin: const EdgeInsets.only(left: 40, bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              valueColor: AlwaysStoppedAnimation<Color>(
                Colors.white.withOpacity(0.5),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'LifeOps 正在思考...',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Colors.white.withOpacity(0.1),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withOpacity(0.1),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                      decoration: const InputDecoration(
                        hintText: '告诉 LifeOps 你的计划...',
                        hintStyle: TextStyle(
                          color: Color(0x80FFFFFF),
                          fontSize: 16,
                        ),
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.calendar_today, size: 18),
                    color: Colors.white.withOpacity(0.5),
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: _sendMessage,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0A84FF), Color(0xFF5E5CE6)],
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_upward,
                size: 20,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum ChatRole { user, assistant }

class ChatMessage {
  final ChatRole role;
  final String content;
  final DateTime timestamp;

  ChatMessage({
    required this.role,
    required this.content,
    required this.timestamp,
  });
}
