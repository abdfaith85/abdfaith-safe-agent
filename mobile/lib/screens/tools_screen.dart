/// شاشة الأدوات الخمس الآمنة + مفاتيح الصلاحيات بلغة بسيطة.
///
/// The five vetted tools screen. Each tool card states in plain Arabic
/// what the tool may do, its permission level, and whether it is
/// enabled. Disabling a tool here only affects this device; the server
/// registry remains the source of truth for what may run.
library;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../main.dart';
import '../models/tool.dart';
import '../services/api_client.dart';

class ToolsScreen extends StatefulWidget {
  const ToolsScreen({super.key, required this.apiClient});

  final ApiClient apiClient;

  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  Set<String> _disabledTools = {};
  Set<String> _serverTools = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final disabled = prefs.getStringList(AppPreferences.disabledToolsKey) ?? [];
    List<String> serverTools;
    try {
      serverTools = await widget.apiClient.fetchEnabledTools();
    } on ApiException {
      serverTools = SafeTool.all.map((t) => t.id).toList();
    }
    if (!mounted) return;
    setState(() {
      _disabledTools = disabled.toSet();
      _serverTools = serverTools.toSet();
      _loading = false;
    });
  }

  Future<void> _toggleTool(SafeTool tool, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (enabled) {
        _disabledTools.remove(tool.id);
      } else {
        _disabledTools.add(tool.id);
      }
    });
    await prefs.setStringList(
      AppPreferences.disabledToolsKey,
      _disabledTools.toList(),
    );
  }

  String _levelText(PermissionLevel level) {
    return switch (level) {
      PermissionLevel.readOnly => 'قراءة فقط — لا يغيّر أي بيانات',
      PermissionLevel.writesLocalData =>
        'يكتب بيانات محلية فقط — يحتاج إذنك قبل الكتابة',
      PermissionLevel.sensitive => 'حساس — إذن بلغة بسيطة في كل مرة',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الأدوات الآمنة')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'خمس أدوات موثّقة فقط. لا توجد أوامر نظام، ولا حذف جماعي، '
                      'ولا إرسال بيانات خارجية دون إذنك. أي أداة غير موثّقة تُرفَض تلقائيًا.',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                ...SafeTool.all.map((tool) {
                  final enabledOnServer = _serverTools.contains(tool.id);
                  final enabledHere = !_disabledTools.contains(tool.id);
                  final enabled = enabledOnServer && enabledHere;
                  return Card(
                    child: ListTile(
                      leading: Icon(tool.icon, size: 32),
                      title: Text('${tool.nameAr} (${tool.nameEn})'),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tool.descriptionAr),
                          const SizedBox(height: 4),
                          Text(
                            'الصلاحية: ${_levelText(tool.permissionLevel)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (!enabledOnServer)
                            Text(
                              'غير مفعّلة على الخادم حاليًا.',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                        ],
                      ),
                      isThreeLine: true,
                      trailing: Switch(
                        value: enabled,
                        onChanged: enabledOnServer
                            ? (value) => _toggleTool(tool, value)
                            : null,
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
                const Text(
                  'إيقاف أداة هنا يمنع هذا الجهاز من طلبها فقط. '
                  'سجل المهارات على الخادم هو المرجع النهائي لما يجوز تشغيله.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
    );
  }
}
