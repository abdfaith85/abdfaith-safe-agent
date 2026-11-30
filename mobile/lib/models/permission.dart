/// نموذج طلب الإذن بلغة بسيطة.
///
/// Plain-language permission model — mirrors `PermissionRequest` in
/// `src/permissions.py` of the Python project:
///   action — what exactly will happen
///   reason — why the agent wants to do it
///   scope  — the narrow limits (which file, which folder, read-only, ...)
///   risk   — what could go wrong if the user approves
library;

/// قرار المستخدم على طلب إذن.
enum PermissionDecision {
  /// السماح مرة واحدة فقط.
  allowOnce,

  /// السماح دائمًا لهذا النطاق (يُحفَظ محليًا ويمكن سحبه).
  allowAlways,

  /// الرفض — لا يُنفَّذ الإجراء.
  deny,
}

/// طلب إذن واحد بلغة بسيطة، قبل أي إجراء حساس.
class PermissionRequest {
  const PermissionRequest({
    required this.skill,
    required this.action,
    required this.reason,
    required this.scope,
    required this.risk,
    this.grantKey = '',
  });

  /// الأداة التي تطلب الإذن، مثل `files`.
  final String skill;

  /// ماذا سيفعل بالضبط، مثل: «قراءة الملف notes/shopping.txt».
  final String action;

  /// لماذا يريد فعله، مثل: «طلبتَ البحث عن قائمة التسوق».
  final String reason;

  /// النطاق الضيق، مثل: «قراءة فقط، هذا الملف فقط».
  final String scope;

  /// ما الخطر إن وافقت، مثل: «لا شيء — لن أغيّر أي ملف».
  final String risk;

  /// مفتاح ثابت لتذكّر «السماح دائمًا»، مثل `files:read:notes`.
  final String grantKey;

  factory PermissionRequest.fromJson(Map<String, dynamic> json) {
    return PermissionRequest(
      skill: json['skill'] as String? ?? '',
      action: json['action'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      scope: json['scope'] as String? ?? '',
      risk: json['risk'] as String? ?? '',
      grantKey: json['grant_key'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'skill': skill,
        'action': action,
        'reason': reason,
        'scope': scope,
        'risk': risk,
        'grant_key': grantKey,
      };
}

/// منحة «سماح دائمًا» محفوظة محليًا على الجهاز (قابلة للسحب).
class StoredGrant {
  const StoredGrant({required this.grantKey, required this.grantedAt});

  final String grantKey;
  final DateTime grantedAt;

  Map<String, dynamic> toJson() => {
        'grant_key': grantKey,
        'granted_at': grantedAt.toIso8601String(),
      };

  factory StoredGrant.fromJson(Map<String, dynamic> json) {
    return StoredGrant(
      grantKey: json['grant_key'] as String? ?? '',
      grantedAt:
          DateTime.tryParse(json['granted_at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
