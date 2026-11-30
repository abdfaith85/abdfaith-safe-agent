/// نموذج الأداة الآمنة — الأدوات الخمس الموثّقة في الوكيل.
///
/// Safe tool model — the five vetted tools of the agent
/// (see `src/skills/registry.py` in the Python project).
/// Only these five tools exist; no other tool can be added from the app.
library;

import 'package:flutter/material.dart';

/// مستوى الصلاحية، كما في سجل المهارات في بايثون.
enum PermissionLevel {
  /// قراءة فقط — لا يغيّر أي بيانات.
  readOnly,

  /// يكتب بيانات محلية فقط (ملاحظات، تذكيرات، أحداث تقويم).
  writesLocalData,

  /// حساس — يتطلب إذنًا بلغة بسيطة في كل مرة.
  sensitive,
}

/// إحدى الأدوات الخمس الآمنة.
class SafeTool {
  const SafeTool({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.descriptionAr,
    required this.descriptionEn,
    required this.permissionLevel,
    required this.icon,
  });

  /// معرّف الأداة كما في سجل المهارات، مثل `calendar`.
  final String id;

  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final String descriptionEn;
  final PermissionLevel permissionLevel;
  final IconData icon;

  /// هل تتطلب هذه الأداة إذنًا بلغة بسيطة قبل كل إجراء كتابة؟
  bool get needsPermissionBeforeWrite =>
      permissionLevel != PermissionLevel.readOnly;

  /// الأدوات الخمس الموثّقة — لا غير.
  static const List<SafeTool> all = [
    SafeTool(
      id: 'calendar',
      nameAr: 'التقويم',
      nameEn: 'Calendar',
      descriptionAr: 'عرض أحداث اليوم وإضافة حدث جديد بموافقتك. البيانات محلية فقط.',
      descriptionEn: 'View today\'s events and add a new event with your approval. Local data only.',
      permissionLevel: PermissionLevel.writesLocalData,
      icon: Icons.calendar_month,
    ),
    SafeTool(
      id: 'files',
      nameAr: 'الملفات',
      nameEn: 'Files',
      descriptionAr: 'البحث داخل مجلد واحد مسموح به فقط، وقراءة الملفات النصية. قراءة فقط.',
      descriptionEn: 'Search inside one allowed folder only and read text files. Read-only.',
      permissionLevel: PermissionLevel.readOnly,
      icon: Icons.folder_open,
    ),
    SafeTool(
      id: 'web_search',
      nameAr: 'البحث على الويب',
      nameEn: 'Web search',
      descriptionAr: 'بحث للقراءة فقط. يُرسَل نص البحث فقط، ولا تُرسَل أي بيانات شخصية.',
      descriptionEn: 'Read-only search. Only the query text is sent; no personal data is sent.',
      permissionLevel: PermissionLevel.readOnly,
      icon: Icons.search,
    ),
    SafeTool(
      id: 'notes',
      nameAr: 'الملاحظات',
      nameEn: 'Notes',
      descriptionAr: 'إنشاء ملاحظات محلية والبحث فيها. تُحفَظ على جهازك فقط.',
      descriptionEn: 'Create local notes and search them. Stored on your device only.',
      permissionLevel: PermissionLevel.writesLocalData,
      icon: Icons.note_alt,
    ),
    SafeTool(
      id: 'reminders',
      nameAr: 'التذكيرات',
      nameEn: 'Reminders',
      descriptionAr: 'إنشاء تذكير بوقت محدد وتخزينه محليًا. لا يُرسَل لأي خادم.',
      descriptionEn: 'Create a timed reminder, stored locally. Never sent to any server.',
      permissionLevel: PermissionLevel.writesLocalData,
      icon: Icons.alarm,
    ),
  ];

  static SafeTool? byId(String id) {
    for (final tool in all) {
      if (tool.id == id) return tool;
    }
    return null;
  }
}
