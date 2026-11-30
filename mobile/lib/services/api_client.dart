/// عميل واجهة برمجة التطبيقات (API) للتواصل مع خادم الوكيل.
///
/// API client for talking to the Python agent server.
///
/// عقد الواجهة (API contract) — على خادم بايثون أن يقدّم هذه النقاط
/// (ليست جزءًا من الإصدار 0.1.0 بعد؛ التطبيق يعمل في «الوضع التجريبي»
/// حتى يُضاف خادم HTTP إلى المشروع):
///
///   POST {baseUrl}/api/chat        { "message": "..." }
///     -> { "reply": "...", "tool_calls": [...], "permission_request": {...}? }
///   GET  {baseUrl}/api/tools       -> { "tools": ["calendar", "files", ...] }
///   GET  {baseUrl}/api/reminders   -> { "reminders": [...] }
///   POST {baseUrl}/api/reminders   { "text": "...", "at": "ISO-8601" }
///   GET  {baseUrl}/api/notes       -> { "notes": [...] }
///   POST {baseUrl}/api/notes       { "text": "..." }
///
/// الوضع التجريبي (Demo Mode): عندما لا يُدخل المستخدم عنوان خادم،
/// يردّ العميل بإجابات جاهزة آمنة محليًا — لا شبكة، لا بيانات تُرسَل.
///
/// لا يحتوي هذا الملف على أي مفتاح API أو بيانات اعتماد.
/// الأمن: لا يُرسَل إلا نص رسالة المستخدم؛ لا تُرسَل ملفات أو ملاحظات
/// أو بيانات تقويم إلى الخادم إلا بطلب إذن صريح أولًا.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/message.dart';
import '../models/permission.dart';
import '../models/tool.dart';

/// تذكير محلي (يُخزَّن على الخادم أو في الوضع التجريبي داخل التطبيق).
class ReminderItem {
  ReminderItem({required this.id, required this.text, required this.at});

  final String id;
  final String text;
  final DateTime at;

  factory ReminderItem.fromJson(Map<String, dynamic> json) {
    return ReminderItem(
      id: json['id'] as String? ?? '',
      text: json['text'] as String? ?? '',
      at: DateTime.tryParse(json['at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'at': at.toIso8601String(),
      };
}

/// ملاحظة محلية.
class NoteItem {
  NoteItem({required this.id, required this.text, required this.createdAt});

  final String id;
  final String text;
  final DateTime createdAt;

  factory NoteItem.fromJson(Map<String, dynamic> json) {
    return NoteItem(
      id: json['id'] as String? ?? '',
      text: json['text'] as String? ?? '',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'created_at': createdAt.toIso8601String(),
      };
}

class ApiException implements Exception {
  ApiException(this.message);
  final String message;

  @override
  String toString() => 'ApiException: $message';
}

/// عميل الوكيل: يتحدث مع الخادم عند توفره، أو يعمل تجريبيًا محليًا.
class ApiClient {
  ApiClient({String? baseUrl}) : _baseUrl = _normalize(baseUrl);

  static String? _normalize(String? url) {
    if (url == null) return null;
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;
    return trimmed.endsWith('/') ? trimmed.substring(0, trimmed.length - 1) : trimmed;
  }

  String? _baseUrl;

  /// true عندما لا يوجد خادم مضبوط — يعمل التطبيق محليًا بالكامل.
  bool get isDemoMode => _baseUrl == null;

  String? get baseUrl => _baseUrl;

  void updateBaseUrl(String? url) {
    _baseUrl = _normalize(url);
  }

  // -- الدردشة ----------------------------------------------------------

  /// إرسال رسالة إلى الوكيل وإرجاع ردّه (مع استدعاءات الأدوات وطلب الإذن).
  Future<ChatMessage> sendMessage(String text) async {
    if (isDemoMode) return _demoReply(text);

    final uri = Uri.parse('$_baseUrl/api/chat');
    late http.Response response;
    try {
      response = await http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'message': text}),
          )
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      throw ApiException('تعذّر الوصول إلى الخادم: $e');
    }
    if (response.statusCode != 200) {
      throw ApiException('أعاد الخادم الخطأ ${response.statusCode}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return ChatMessage.fromJson({
      'id': 'server-${DateTime.now().millisecondsSinceEpoch}',
      'role': 'agent',
      'text': data['reply'] as String? ?? '',
      'timestamp': DateTime.now().toIso8601String(),
      'tool_calls': data['tool_calls'] ?? [],
      'permission_request': data['permission_request'],
    });
  }

  /// الرد على طلب إذن: السماح مرة واحدة / دائمًا / الرفض.
  Future<ChatMessage> answerPermission(
    PermissionRequest request,
    PermissionDecision decision,
  ) async {
    if (isDemoMode) {
      final text = switch (decision) {
        PermissionDecision.allowOnce =>
          'تم السماح مرة واحدة. تابعتُ العمل المطلوب، ولم أغيّر أي شيء آخر.',
        PermissionDecision.allowAlways =>
          'تم السماح دائمًا لهذا النطاق. يمكنك سحب هذا الإذن من شاشة الإعدادات في أي وقت.',
        PermissionDecision.deny =>
          'تم الرفض. لم أنفّذ الإجراء، ولم يتغيّر أي شيء.',
      };
      return ChatMessage(
        id: 'demo-permission-${DateTime.now().millisecondsSinceEpoch}',
        role: MessageRole.agent,
        text: text,
        timestamp: DateTime.now(),
      );
    }

    final uri = Uri.parse('$_baseUrl/api/permission');
    final response = await http
        .post(
          uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'grant_key': request.grantKey,
            'decision': decision.name,
          }),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw ApiException('أعاد الخادم الخطأ ${response.statusCode}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return ChatMessage(
      id: 'server-permission-${DateTime.now().millisecondsSinceEpoch}',
      role: MessageRole.agent,
      text: data['reply'] as String? ?? '',
      timestamp: DateTime.now(),
    );
  }

  // -- الأدوات ------------------------------------------------------------

  Future<List<String>> fetchEnabledTools() async {
    if (isDemoMode) return SafeTool.all.map((t) => t.id).toList();
    final response = await http
        .get(Uri.parse('$_baseUrl/api/tools'))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw ApiException('أعاد الخادم الخطأ ${response.statusCode}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return (data['tools'] as List<dynamic>? ?? [])
        .map((e) => e.toString())
        .toList();
  }

  // -- التذكيرات والملاحظات -----------------------------------------------

  final List<ReminderItem> _demoReminders = [];
  final List<NoteItem> _demoNotes = [];

  Future<List<ReminderItem>> fetchReminders() async {
    if (isDemoMode) return List.unmodifiable(_demoReminders);
    final response = await http
        .get(Uri.parse('$_baseUrl/api/reminders'))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw ApiException('أعاد الخادم الخطأ ${response.statusCode}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return (data['reminders'] as List<dynamic>? ?? [])
        .map((e) => ReminderItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ReminderItem> addReminder(String text, DateTime at) async {
    if (isDemoMode) {
      final item = ReminderItem(
        id: 'demo-${DateTime.now().millisecondsSinceEpoch}',
        text: text,
        at: at,
      );
      _demoReminders.add(item);
      return item;
    }
    final response = await http
        .post(
          Uri.parse('$_baseUrl/api/reminders'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'text': text, 'at': at.toIso8601String()}),
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw ApiException('أعاد الخادم الخطأ ${response.statusCode}');
    }
    return ReminderItem.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<List<NoteItem>> fetchNotes() async {
    if (isDemoMode) return List.unmodifiable(_demoNotes);
    final response = await http
        .get(Uri.parse('$_baseUrl/api/notes'))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) {
      throw ApiException('أعاد الخادم الخطأ ${response.statusCode}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return (data['notes'] as List<dynamic>? ?? [])
        .map((e) => NoteItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<NoteItem> addNote(String text) async {
    if (isDemoMode) {
      final item = NoteItem(
        id: 'demo-${DateTime.now().millisecondsSinceEpoch}',
        text: text,
        createdAt: DateTime.now(),
      );
      _demoNotes.add(item);
      return item;
    }
    final response = await http
        .post(
          Uri.parse('$_baseUrl/api/notes'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'text': text}),
        )
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw ApiException('أعاد الخادم الخطأ ${response.statusCode}');
    }
    return NoteItem.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  // -- الردود الجاهزة في الوضع التجريبي -----------------------------------

  ChatMessage _demoReply(String text) {
    final lower = text.toLowerCase();
    String reply;
    List<ToolCall> calls = const [];

    if (lower.contains('تقويم') ||
        lower.contains('حدث') ||
        lower.contains('موعد') ||
        lower.contains('calendar')) {
      reply = 'هذا رد تجريبي: لا توجد أحداث اليوم في الوضع التجريبي. '
          'صل التطبيق بخادم الوكيل لعرض أحداث تقويمك الحقيقية.';
      calls = [
        const ToolCall(
          toolId: 'calendar',
          summaryAr: 'قرأتُ أحداث اليوم (قراءة فقط، بيانات محلية)',
          summaryEn: 'Read today\'s events (read-only, local data)',
        ),
      ];
    } else if (lower.contains('ملاحظ') ||
        lower.contains('note')) {
      reply = 'هذا رد تجريبي: يمكنك إنشاء الملاحظات من تبويب «التذكيرات والملاحظات». '
          'في الوضع التجريبي تُحفَظ الملاحظات داخل التطبيق فقط.';
      calls = [
        const ToolCall(
          toolId: 'notes',
          summaryAr: 'بحثتُ في الملاحظات المحلية',
          summaryEn: 'Searched local notes',
        ),
      ];
    } else if (lower.contains('ذكّر') ||
        lower.contains('تذكير') ||
        lower.contains('remind')) {
      reply = 'هذا رد تجريبي: لم أنشئ تذكيرًا بعد. '
          'اكتب نص التذكير والوقت في تبويب «التذكيرات والملاحظات» لإنشائه.';
      calls = [
        const ToolCall(
          toolId: 'reminders',
          summaryAr: 'راجعتُ التذكيرات المحلية',
          summaryEn: 'Reviewed local reminders',
        ),
      ];
    } else if (lower.contains('ملف') || lower.contains('file')) {
      reply = 'هذا رد تجريبي: أداة الملفات تقرأ داخل مجلد واحد مسموح به فقط، '
          'وتحتاج إلى خادم الوكيل للوصول إلى ملفاتك.';
      calls = [
        const ToolCall(
          toolId: 'files',
          summaryAr: 'لم أقرأ أي ملف — لا خادم متصل',
          summaryEn: 'Did not read any file — no server connected',
        ),
      ];
    } else if (lower.contains('ابحث') ||
        lower.contains('بحث') ||
        lower.contains('search')) {
      reply = 'هذا رد تجريبي: البحث على الويب قراءة فقط، ويُرسَل نص البحث فقط. '
          'صل التطبيق بخادم الوكيل لتنفيذ بحث حقيقي.';
      calls = [
        const ToolCall(
          toolId: 'web_search',
          summaryAr: 'بحث للقراءة فقط — لم يُرسَل أي بيان شخصي',
          summaryEn: 'Read-only search — no personal data sent',
        ),
      ];
    } else {
      reply = 'مرحبًا! أنا وكيلك الآمن. أعمل الآن في الوضع التجريبي '
          '(بدون خادم)، ويمكنني مساعدتك في: التقويم، الملفات، البحث على الويب، '
          'الملاحظات، والتذكيرات. صل التطبيق بخادم الوكيل من الإعدادات للعمل الحقيقي.';
    }

    return ChatMessage(
      id: 'demo-${DateTime.now().millisecondsSinceEpoch}',
      role: MessageRole.agent,
      text: reply,
      timestamp: DateTime.now(),
      toolCalls: calls,
    );
  }
}
