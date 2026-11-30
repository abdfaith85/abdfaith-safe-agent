/// نماذج رسائل المحادثة.
///
/// Chat message models for the Abdfaith Safe Agent mobile app.
/// A message may carry tool calls and/or a plain-language permission
/// request (action / reason / scope / risk) — see `permission.dart`.
library;

import 'permission.dart';

/// من أرسل الرسالة.
enum MessageRole { user, agent }

/// استدعاء أداة واحدة ضمن ردّ الوكيل.
class ToolCall {
  const ToolCall({
    required this.toolId,
    required this.summaryAr,
    required this.summaryEn,
    this.result,
  });

  /// معرّف الأداة، مثل `calendar` أو `files` (يطابق سجل المهارات في بايثون).
  final String toolId;

  /// وصف موجز لما فعلته الأداة بالعربية.
  final String summaryAr;

  /// وصف موجز لما فعلته الأداة بالإنجليزية.
  final String summaryEn;

  /// نتيجة الأداة كنص (اختياري).
  final String? result;

  factory ToolCall.fromJson(Map<String, dynamic> json) {
    return ToolCall(
      toolId: json['tool'] as String? ?? '',
      summaryAr: json['summary_ar'] as String? ?? '',
      summaryEn: json['summary_en'] as String? ?? '',
      result: json['result'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'tool': toolId,
        'summary_ar': summaryAr,
        'summary_en': summaryEn,
        if (result != null) 'result': result,
      };
}

/// رسالة واحدة في المحادثة.
class ChatMessage {
  ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.timestamp,
    this.toolCalls = const [],
    this.permissionRequest,
    this.isPending = false,
  });

  final String id;
  final MessageRole role;

  /// نص الرسالة (عربي أولًا).
  final String text;
  final DateTime timestamp;

  /// استدعاءات الأدوات التي نفّذها الوكيل للرد على هذه الرسالة.
  final List<ToolCall> toolCalls;

  /// طلب إذن بلغة بسيطة، إن كان الرد يتطلب موافقة قبل المتابعة.
  final PermissionRequest? permissionRequest;

  /// true أثناء انتظار ردّ الوكيل (مؤشر تحميل).
  final bool isPending;

  bool get isUser => role == MessageRole.user;

  ChatMessage copyWith({
    String? text,
    List<ToolCall>? toolCalls,
    PermissionRequest? permissionRequest,
    bool clearPermissionRequest = false,
    bool? isPending,
  }) {
    return ChatMessage(
      id: id,
      role: role,
      text: text ?? this.text,
      timestamp: timestamp,
      toolCalls: toolCalls ?? this.toolCalls,
      permissionRequest: clearPermissionRequest
          ? null
          : (permissionRequest ?? this.permissionRequest),
      isPending: isPending ?? this.isPending,
    );
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String? ?? '',
      role: json['role'] == 'user' ? MessageRole.user : MessageRole.agent,
      text: json['text'] as String? ?? '',
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      toolCalls: (json['tool_calls'] as List<dynamic>? ?? [])
          .map((e) => ToolCall.fromJson(e as Map<String, dynamic>))
          .toList(),
      permissionRequest: json['permission_request'] == null
          ? null
          : PermissionRequest.fromJson(
              json['permission_request'] as Map<String, dynamic>),
    );
  }
}
