/// شاشة المحادثة العربية — مع عرض استدعاءات الأدوات وطلبات الإذن.
///
/// Arabic chat screen. Tool calls are shown under the agent's reply,
/// and a plain-language permission request (action / reason / scope /
/// risk) appears as an in-chat card with three clear choices:
/// allow once, allow always for this scope, or deny.
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart';
import '../models/message.dart';
import '../models/permission.dart';
import '../services/api_client.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.apiClient});

  final ApiClient apiClient;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<ChatMessage> _messages = [];
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _messages.add(
      ChatMessage(
        id: 'welcome',
        role: MessageRole.agent,
        text: 'السلام عليكم! أنا وكيلك الآمن. أساعدك في التقويم، الملفات، '
            'البحث على الويب، الملاحظات، والتذكيرات — داخل صندوق رمل، '
            'ولا أفعل شيئًا حساسًا دون أن أشرحه لك أولًا وتوافق عليه.',
        timestamp: DateTime.now(),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    _controller.clear();
    setState(() {
      _messages.add(ChatMessage(
        id: 'user-${DateTime.now().millisecondsSinceEpoch}',
        role: MessageRole.user,
        text: text,
        timestamp: DateTime.now(),
      ));
      _messages.add(ChatMessage(
        id: 'pending-${DateTime.now().millisecondsSinceEpoch}',
        role: MessageRole.agent,
        text: '…',
        timestamp: DateTime.now(),
        isPending: true,
      ));
      _sending = true;
    });
    _scrollToBottom();

    try {
      final reply = await widget.apiClient.sendMessage(text);
      setState(() {
        _messages.removeWhere((m) => m.isPending);
        _messages.add(reply);
      });
    } on ApiException catch (e) {
      setState(() {
        _messages.removeWhere((m) => m.isPending);
        _messages.add(ChatMessage(
          id: 'error-${DateTime.now().millisecondsSinceEpoch}',
          role: MessageRole.agent,
          text: 'تعذّر إرسال الرسالة: ${e.message} — تأكد من عنوان الخادم في الإعدادات، أو تابع في الوضع التجريبي.',
          timestamp: DateTime.now(),
        ));
      });
    } finally {
      setState(() => _sending = false);
      _scrollToBottom();
    }
  }

  Future<void> _answerPermission(
    ChatMessage message,
    PermissionDecision decision,
  ) async {
    final request = message.permissionRequest;
    if (request == null) return;
    // «السماح دائمًا» يُحفَظ محليًا على الجهاز ليظهر في الإعدادات
    // ويمكن سحبه من هناك في أي وقت.
    if (decision == PermissionDecision.allowAlways &&
        request.grantKey.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      final grants =
          prefs.getStringList(AppPreferences.grantsKey) ?? <String>[];
      if (!grants.contains(request.grantKey)) {
        grants.add(request.grantKey);
        await prefs.setStringList(AppPreferences.grantsKey, grants);
      }
    }
    setState(() {
      final index = _messages.indexOf(message);
      if (index >= 0) {
        _messages[index] = message.copyWith(clearPermissionRequest: true);
      }
    });
    try {
      final reply =
          await widget.apiClient.answerPermission(request, decision);
      setState(() => _messages.add(reply));
    } on ApiException catch (e) {
      setState(() => _messages.add(ChatMessage(
            id: 'error-${DateTime.now().millisecondsSinceEpoch}',
            role: MessageRole.agent,
            text: 'تعذّر إرسال قرارك: ${e.message}',
            timestamp: DateTime.now(),
          )));
    }
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('وكيل عبد الإيمان الآمن'),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: Chip(
              avatar: Icon(
                widget.apiClient.isDemoMode ? Icons.science : Icons.cloud_done,
                size: 16,
              ),
              label: Text(
                widget.apiClient.isDemoMode ? 'وضع تجريبي' : 'متصل بالخادم',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (context, index) => _MessageBubble(
                message: _messages[index],
                onPermissionDecision: (decision) =>
                    _answerPermission(_messages[index], decision),
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(
                      hintText: 'اكتب طلبك… مثل: ما أحداث اليوم؟',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sending ? null : _send,
                  icon: const Icon(Icons.send),
                  tooltip: 'إرسال',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.onPermissionDecision});

  final ChatMessage message;
  final ValueChanged<PermissionDecision> onPermissionDecision;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = message.isUser;
    final alignment =
        isUser ? Alignment.centerLeft : Alignment.centerRight;

    return Align(
      alignment: alignment,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
        decoration: BoxDecoration(
          color: isUser
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.isPending)
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 8),
                  Text('يفكّر…'),
                ],
              )
            else
              Text(message.text),
            if (message.toolCalls.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...message.toolCalls.map(
                (call) => Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.build, size: 14),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'الأداة: ${call.toolId} — ${call.summaryAr}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (message.permissionRequest != null) ...[
              const SizedBox(height: 8),
              _PermissionCard(
                request: message.permissionRequest!,
                onDecision: onPermissionDecision,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// بطاقة طلب إذن بلغة بسيطة: ماذا / لماذا / النطاق / المخاطر.
class _PermissionCard extends StatelessWidget {
  const _PermissionCard({required this.request, required this.onDecision});

  final PermissionRequest request;
  final ValueChanged<PermissionDecision> onDecision;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.lock_outline, size: 18),
                SizedBox(width: 6),
                Text(
                  'طلب إذن — قبل أن أتابع',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _row('ماذا سأفعل:', request.action),
            _row('لماذا:', request.reason),
            _row('النطاق:', request.scope),
            _row('المخاطر:', request.risk),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: () => onDecision(PermissionDecision.allowOnce),
                  child: const Text('السماح مرة واحدة'),
                ),
                OutlinedButton(
                  onPressed: () => onDecision(PermissionDecision.allowAlways),
                  child: const Text('السماح دائمًا لهذا النطاق'),
                ),
                TextButton(
                  onPressed: () => onDecision(PermissionDecision.deny),
                  child: const Text('رفض'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text.rich(
        TextSpan(children: [
          TextSpan(
            text: '$label ',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          TextSpan(text: value),
        ]),
      ),
    );
  }
}
