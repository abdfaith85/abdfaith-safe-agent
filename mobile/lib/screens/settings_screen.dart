/// شاشة الإعدادات: عنوان الخادم، الصلاحيات، وحالة صندوق الرمل.
///
/// Settings screen: agent server URL, permissions (plain-language
/// grants), and sandbox status. No API key or password is ever entered
/// or stored here — the server keeps its own secrets, and the app only
/// stores the server address and local "always allow" grants.
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart';
import '../models/permission.dart';
import '../services/api_client.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.apiClient,
    required this.onServerChanged,
  });

  final ApiClient apiClient;
  final VoidCallback onServerChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _serverController = TextEditingController();
  List<StoredGrant> _grants = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _serverController.text = widget.apiClient.baseUrl ?? '';
    _loadGrants();
  }

  @override
  void dispose() {
    _serverController.dispose();
    super.dispose();
  }

  Future<void> _loadGrants() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(AppPreferences.grantsKey) ?? [];
    if (!mounted) return;
    setState(() {
      _grants = raw
          .map((e) => StoredGrant(
                grantKey: e,
                grantedAt: DateTime.now(),
              ))
          .toList();
    });
  }

  Future<void> _saveServerUrl() async {
    setState(() => _saving = true);
    final prefs = await SharedPreferences.getInstance();
    final url = _serverController.text.trim();
    if (url.isEmpty) {
      await prefs.remove(AppPreferences.serverUrlKey);
      widget.apiClient.updateBaseUrl(null);
    } else {
      await prefs.setString(AppPreferences.serverUrlKey, url);
      widget.apiClient.updateBaseUrl(url);
    }
    widget.onServerChanged();
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            url.isEmpty
                ? 'تم التبديل إلى الوضع التجريبي (بدون خادم).'
                : 'تم حفظ عنوان الخادم.',
          ),
        ),
      );
    }
  }

  Future<void> _revokeAllGrants() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('سحب كل الصلاحيات الدائمة؟'),
        content: const Text(
          'سيتوقف الوكيل عن استخدام أي «سماح دائمًا» منحته سابقًا، '
          'وسيطلب إذنك من جديد قبل كل إجراء حساس.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('سحب الكل'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppPreferences.grantsKey);
    if (mounted) {
      setState(() => _grants = []);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم سحب كل الصلاحيات الدائمة.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          // حالة صندوق الرمل — مفعّل دائمًا، ولا يمكن إيقافه من التطبيق.
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.shield),
                      SizedBox(width: 8),
                      Text(
                        'صندوق الرمل: مفعّل دائمًا',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  SizedBox(height: 6),
                  Text(
                    'يعمل الوكيل داخل حدود محددة افتراضيًا: لا أوامر نظام، '
                    'ولا وصول للملفات إلا عبر تصريح، ولا إرسال بيانات خارجية دون إذن. '
                    'لا يمكن إيقاف صندوق الرمل من التطبيق.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'عنوان خادم الوكيل',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 4),
          const Text(
            'اتركه فارغًا لتعمل في الوضع التجريبي (ردود جاهزة محلية، بدون شبكة). '
            'أدخل عنوان خادم بايثون الخاص بك عند تشغيله، مثل: http://192.168.1.10:8000',
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _serverController,
            keyboardType: TextInputType.url,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              hintText: 'http://…:8000',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _saving ? null : _saveServerUrl,
            child: Text(_saving ? 'جارٍ الحفظ…' : 'حفظ عنوان الخادم'),
          ),
          const SizedBox(height: 4),
          Text(
            widget.apiClient.isDemoMode
                ? 'الحالة الحالية: الوضع التجريبي — لا يوجد خادم متصل.'
                : 'الحالة الحالية: متصل بالخادم ${widget.apiClient.baseUrl}',
          ),
          const SizedBox(height: 24),
          const Text(
            'الصلاحيات الدائمة (سماح دائمًا)',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 4),
          const Text(
            'هذه الصلاحيات منحتها سابقًا وتُحفَظ على جهازك فقط. '
            'يمكنك سحبها كلها في أي وقت، وسيطلب الوكيل إذنك من جديد.',
          ),
          const SizedBox(height: 8),
          if (_grants.isEmpty)
            const Card(
              child: ListTile(
                leading: Icon(Icons.lock_open),
                title: Text('لا توجد صلاحيات دائمة ممنوحة.'),
              ),
            )
          else
            ..._grants.map(
              (grant) => Card(
                child: ListTile(
                  leading: const Icon(Icons.verified_user),
                  title: Text(grant.grantKey),
                ),
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _grants.isEmpty ? null : _revokeAllGrants,
            icon: const Icon(Icons.delete_forever),
            label: const Text('سحب كل الصلاحيات الدائمة'),
          ),
          const SizedBox(height: 24),
          const Text(
            'الأمان',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 4),
          const Text(
            '• لا يُدخَل أي مفتاح API أو كلمة سر في هذا التطبيق.\n'
            '• لا تُرسَل ملفاتك أو ملاحظاتك أو بيانات تقويمك إلى أي خادم إلا بطلب إذن صريح.\n'
            '• بياناتك محلية: الملاحظات والتذكيرات على جهازك أو على خادمك الخاص فقط.\n'
            '• الإصدار: 0.1.0 (تطبيق جوال).',
          ),
        ],
      ),
    );
  }
}
