/// شاشة التذكيرات والملاحظات — بيانات محلية فقط.
///
/// Reminders and notes screen. Data stays local (on the agent server
/// when connected, or inside the app in Demo Mode). Creating a reminder
/// or a note is a local write: it never leaves the device/server without
/// the user's explicit action.
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/api_client.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key, required this.apiClient});

  final ApiClient apiClient;

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  List<ReminderItem> _reminders = [];
  List<NoteItem> _notes = [];
  bool _loading = true;
  String? _error;

  final _reminderTextController = TextEditingController();
  final _noteTextController = TextEditingController();
  DateTime _reminderDate = DateTime.now().add(const Duration(hours: 1));

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _reminderTextController.dispose();
    _noteTextController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final reminders = await widget.apiClient.fetchReminders();
      final notes = await widget.apiClient.fetchNotes();
      if (!mounted) return;
      setState(() {
        _reminders = reminders;
        _notes = notes;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    }
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _reminderDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_reminderDate),
    );
    if (time == null) return;
    setState(() {
      _reminderDate = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _addReminder() async {
    final text = _reminderTextController.text.trim();
    if (text.isEmpty) return;
    try {
      await widget.apiClient.addReminder(text, _reminderDate);
      _reminderTextController.clear();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ التذكير محليًا.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر حفظ التذكير: ${e.message}')),
        );
      }
    }
  }

  Future<void> _addNote() async {
    final text = _noteTextController.text.trim();
    if (text.isEmpty) return;
    try {
      await widget.apiClient.addNote(text);
      _noteTextController.clear();
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ الملاحظة محليًا.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر حفظ الملاحظة: ${e.message}')),
        );
      }
    }
  }

  String _format(DateTime date) =>
      DateFormat('yyyy-MM-dd HH:mm', 'ar').format(date);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التذكيرات والملاحظات'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.alarm), text: 'التذكيرات'),
            Tab(icon: Icon(Icons.note_alt), text: 'الملاحظات'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('حدث خطأ: $_error'),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _load,
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildRemindersTab(),
                    _buildNotesTab(),
                  ],
                ),
    );
  }

  Widget _buildRemindersTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              TextField(
                controller: _reminderTextController,
                decoration: const InputDecoration(
                  labelText: 'نص التذكير',
                  hintText: 'مثال: الاتصال بالطبيب',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickDateTime,
                    icon: const Icon(Icons.schedule),
                    label: Text('الوقت: ${_format(_reminderDate)}'),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: _addReminder,
                    icon: const Icon(Icons.add_alarm),
                    label: const Text('إضافة تذكير'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _reminders.isEmpty
              ? const Center(child: Text('لا توجد تذكيرات بعد.'))
              : ListView.builder(
                  itemCount: _reminders.length,
                  itemBuilder: (context, index) {
                    final item = _reminders[index];
                    return ListTile(
                      leading: const Icon(Icons.alarm),
                      title: Text(item.text),
                      subtitle: Text(_format(item.at)),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildNotesTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _noteTextController,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظة جديدة',
                    hintText: 'اكتب ملاحظتك هنا…',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _addNote,
                child: const Text('حفظ'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _notes.isEmpty
              ? const Center(child: Text('لا توجد ملاحظات بعد.'))
              : ListView.builder(
                  itemCount: _notes.length,
                  itemBuilder: (context, index) {
                    final item = _notes[index];
                    return ListTile(
                      leading: const Icon(Icons.note_alt),
                      title: Text(item.text),
                      subtitle: Text(_format(item.createdAt)),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
