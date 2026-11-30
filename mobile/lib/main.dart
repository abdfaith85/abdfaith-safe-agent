/// نقطة دخول تطبيق وكيل عبد الإيمان الآمن (أندرويد و iOS).
///
/// Entry point of the Abdfaith Safe Agent mobile app (Android & iOS).
/// Arabic-first, RTL. The app works in local Demo Mode until the user
/// enters their own agent server URL in Settings — no API keys are
/// stored in the app.
library;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/chat_screen.dart';
import 'screens/reminders_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/tools_screen.dart';
import 'services/api_client.dart';

void main() {
  runApp(const SafeAgentApp());
}

/// مفاتيح التخزين المحلي في التطبيق.
class AppPreferences {
  static const String serverUrlKey = 'server_url';
  static const String disabledToolsKey = 'disabled_tools';
  static const String grantsKey = 'always_allow_grants';
}

class SafeAgentApp extends StatefulWidget {
  const SafeAgentApp({super.key});

  @override
  State<SafeAgentApp> createState() => _SafeAgentAppState();
}

class _SafeAgentAppState extends State<SafeAgentApp> {
  late final ApiClient _apiClient;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _apiClient = ApiClient();
    _loadSavedServerUrl();
  }

  Future<void> _loadSavedServerUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(AppPreferences.serverUrlKey);
    if (saved != null && saved.isNotEmpty) {
      setState(() => _apiClient.updateBaseUrl(saved));
    }
  }

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      ChatScreen(apiClient: _apiClient),
      ToolsScreen(apiClient: _apiClient),
      RemindersScreen(apiClient: _apiClient),
      SettingsScreen(
        apiClient: _apiClient,
        onServerChanged: () => setState(() {}),
      ),
    ];

    return MaterialApp(
      title: 'وكيل عبد الإيمان الآمن',
      debugShowCheckedModeBanner: false,
      // عربي أولًا، واتجاه من اليمين إلى اليسار.
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E), // أخضر مائل للزرقة — لون الأمان
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: null, // خط النظام؛ يدعم العربية على أندرويد و iOS
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: Scaffold(
        body: IndexedStack(index: _currentIndex, children: screens),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) =>
              setState(() => _currentIndex = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline),
              selectedIcon: Icon(Icons.chat_bubble),
              label: 'المحادثة',
            ),
            NavigationDestination(
              icon: Icon(Icons.build_outlined),
              selectedIcon: Icon(Icons.build),
              label: 'الأدوات',
            ),
            NavigationDestination(
              icon: Icon(Icons.alarm_outlined),
              selectedIcon: Icon(Icons.alarm),
              label: 'التذكيرات',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'الإعدادات',
            ),
          ],
        ),
      ),
    );
  }
}
