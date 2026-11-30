# MOBILE — تطبيقات الجوال (أندرويد و iOS)

> تطبيق Flutter واحد في `mobile/` يبني **أندرويد و iOS** من نفس الكود.
> الواجهة عربية أولًا، واتجاه من اليمين إلى اليسار (RTL).

---

## 🇸🇦 العربية

### 1. ما الذي أُضيف؟

| المكوّن | الوصف |
|---|---|
| `mobile/` | تطبيق Flutter كامل (Dart) — أندرويد و iOS |
| `mobile/lib/main.dart` | نقطة الدخول: عربي أولًا، RTL، تنقّل سفلي (محادثة / أدوات / تذكيرات / إعدادات) |
| `mobile/lib/models/` | `message.dart` (رسائل + استدعاءات أدوات)، `tool.dart` (الأدوات الخمس)، `permission.dart` (طلب الإذن بلغة بسيطة) |
| `mobile/lib/services/api_client.dart` | عميل الخادم + **الوضع التجريبي** بردود جاهزة محلية عند غياب الخادم |
| `mobile/lib/screens/` | `chat_screen.dart`، `tools_screen.dart`، `reminders_screen.dart`، `settings_screen.dart` |
| `mobile/android/` | `AndroidManifest.xml`، ‏`build.gradle`، ‏`MainActivity.kt` (حزمة `com.abdfaith.safeagent`) |
| `mobile/ios/` | `Info.plist`، ‏`AppDelegate.swift`، مشروع Xcode ‏(`Runner.xcodeproj`)، ‏`Podfile`، شاشة الإطلاق |
| `mobile/README.md` | دليل التطبيق (عربي ثم إنجليزي) |

### 2. المتطلبات

| المنصة | المطلوب |
|---|---|
| **عام** | Flutter SDK ‏(3.22+)، ‏Dart ‏(3.4+) |
| **أندرويد** | Android SDK + Android Studio؛ جهاز أو محاكي أندرويد |
| **iOS** | **macOS + Xcode ‏(15+) + CocoaPods** — بناء iOS لا يعمل إلا على macOS |
| **اختياري** | خادم وكيل بايثون على شبكتك (انظر القسم 4) |

### 3. البناء والتشغيل

```bash
cd mobile
flutter pub get
flutter analyze        # فحص ثابت للكود (اختياري لكن موصى به)

# --- أندرويد (يعمل على Linux / macOS / Windows) ---
flutter run -d <device-id>          # تشغيل تجريبي
flutter build apk --release         # APK للإصدار
flutter build appbundle --release   # AAB لمتجر Google Play

# --- iOS (على macOS فقط) ---
cd ios && pod install && cd ..
flutter run -d <iphone-id>          # تشغيل على آيفون أو محاكي
flutter build ios --release         # بناء؛ التوقيع والنشر من Xcode
open ios/Runner.xcworkspace         # لفتح المشروع في Xcode عند الحاجة
```

> **ملاحظة:** التطبيق **لم يُبنَ أو يُفحص هنا** — لا يوجد Flutter SDK ولا Xcode في هذه البيئة. الخطوات أعلاه هي ما يجب تنفيذه على جهاز فيه Flutter (و macOS لـ iOS).

### 4. عقد واجهة الخادم (API contract) — للربط بخادم بايثون

وكيل بايثون في الإصدار 0.1.0 يعمل في الطرفية فقط ولا يقدّم خادم HTTP بعد.
عند إضافة خادم HTTP إلى المشروع، على الخادم تقديم هذه النقاط ليتصل به التطبيق
(عنوان الخادم يُدخَل في التطبيق من شاشة الإعدادات):

| النقطة | الطلب | الرد |
|---|---|---|
| `POST /api/chat` | `{ "message": "..." }` | `{ "reply": "...", "tool_calls": [{"tool": "calendar", "summary_ar": "...", "summary_en": "...", "result": "..."?}], "permission_request": {"skill": "...", "action": "...", "reason": "...", "scope": "...", "risk": "...", "grant_key": "..."}? }` |
| `POST /api/permission` | `{ "grant_key": "...", "decision": "allowOnce" \| "allowAlways" \| "deny" }` | `{ "reply": "..." }` |
| `GET /api/tools` | — | `{ "tools": ["calendar", "files", "web_search", "notes", "reminders"] }` |
| `GET /api/reminders` | — | `{ "reminders": [{"id": "...", "text": "...", "at": "ISO-8601"}] }` |
| `POST /api/reminders` | `{ "text": "...", "at": "ISO-8601" }` | التذكير المنشأ |
| `GET /api/notes` | — | `{ "notes": [{"id": "...", "text": "...", "created_at": "ISO-8601"}] }` |
| `POST /api/notes` | `{ "text": "..." }` | الملاحظة المنشأة |

**بدون خادم:** يعمل التطبيق في **الوضع التجريبي** — ردود جاهزة آمنة محفوظة داخل التطبيق،
والتذكيرات والملاحظات تُحفَظ داخل التطبيق فقط. لا شبكة ولا بيانات تُرسَل.

### 5. التكافؤ مع نسخة بايثون (Feature parity)

| الميزة في بايثون (0.1.0) | حالة الجوال |
|---|---|
| 5 مهارات موثّقة (تقويم، ملفات، بحث، ملاحظات، تذكيرات) | ✅ نفس الخمس أدوات، ونفس مستويات الصلاحيات |
| طلب إذن بلغة بسيطة (الإجراء/السبب/النطاق/المخاطر) | ✅ بطاقة داخل المحادثة بثلاثة خيارات |
| منح «السماح دائمًا» محفوظة محليًا وقابلة للسحب | ✅ في الإعدادات — سحب الكل |
| صندوق رمل افتراضي | ✅ الحالة معروضة في الإعدادات، مفعّل دائمًا، لا يمكن إيقافه |
| بيانات محلية (ملاحظات/تذكيرات/تقويم) | ✅ محلية؛ لا تُرسَل خارج جهازك/خادمك |
| تيليجرام / واتساب | ❌ غير موجودة في الجوال — القناتان مخطط لهما في خارطة الطريق (0.2.0) |
| توقيع المهارات + سجل التدقيق | ❌ مخطط لهما في (0.3.0) — التطبيق يعرض الأدوات الخمس الموثّقة فقط |

### 6. ملاحظات عربي أولًا و RTL

- `locale` الافتراضي `ar`، و`flutter_localizations` مفعّلة؛ الاتجاه من اليمين إلى اليسار تلقائيًا.
- كل النصوص في الواجهة عربية أولًا (مع الإنجليزية بين قوسين حيث يفيد).
- حقل عنوان الخادم (URL) يُكتب من اليسار إلى اليمين (`TextDirection.ltr`) لأنه عنوان تقني.
- اسم التطبيق على الشاشة الرئيسية عربي: «وكيل عبد الإيمان الآمن».

### 7. ملاحظات أمنية

- **لا يوجد أي مفتاح API أو كلمة سر في التطبيق** — لا في الكود ولا في الإعدادات. الخادم يحتفظ بأسراره هو (متغيرات بيئة / `config.yaml` محلي).
- **لا تُرسَل ملفاتك أو ملاحظاتك أو بيانات تقويمك** إلى أي خادم — فقط نص رسالتك يُرسَل إلى خادمك أنت، وفقط بعد أن تدخل عنوانه بنفسك.
- **الأذونات:** التطبيق لا يطلب كاميرا أو ميكروفون أو موقعًا أو جهات اتصال أو صورًا — لذلك لا توجد أوصاف استخدام (`NS*UsageDescription`) في `Info.plist`. إذ أضافت نسخة لاحقة صلاحية نظام، يجب إضافة وصفها بالعربية أولًا، وأن تمر عبر نموذج الإذن بلغة بسيطة.
- **أندرويد:** الصلاحية الوحيدة هي `INTERNET` (للوصول إلى خادمك)، و`usesCleartextTraffic` مغلق — استخدم `https` أو شبكة محلية موثوقة.
- **iOS:** معرّف الحزمة `com.abdfaith.safeagent`؛ التوقيع تلقائي (Automatic) — ضع فريق التطوير الخاص بك في Xcode قبل النشر.
- **الوضع التجريبي آمن بالكامل:** لا شبكة، لا بيانات تخرج من الجهاز.

---

## 🇬🇧 English

### What was added

A single Flutter app in `mobile/` that builds **Android and iOS** from one codebase — Arabic-first, RTL. See `mobile/README.md` for the full app guide.

### Requirements

- Flutter SDK 3.22+, Dart 3.4+
- **Android:** Android SDK + Android Studio; device or emulator.
- **iOS:** **macOS + Xcode 15+ + CocoaPods** — iOS builds only run on macOS.

### Build & run

```bash
cd mobile
flutter pub get
flutter run -d <device-id>            # Android
flutter build apk --release           # Android APK
flutter build appbundle --release     # Google Play AAB
cd ios && pod install && cd ..        # iOS (macOS only)
flutter build ios --release           # iOS release build
```

### Server API contract

The Python agent (v0.1.0) is terminal-only and has no HTTP server yet. When one is added, it must expose `POST /api/chat`, `POST /api/permission`, `GET /api/tools`, `GET/POST /api/reminders`, and `GET/POST /api/notes` as detailed in section 4 above (Arabic). Without a server the app runs in **Demo Mode** — safe canned local replies, no network, no data leaves the device.

### Feature parity

Same five vetted tools, same permission levels, same plain-language permission model (action / reason / scope / risk) with allow-once / allow-always / deny, locally stored revocable grants, and sandbox always on. Telegram/WhatsApp channels and skill signing + audit log are roadmap items (0.2.0 / 0.3.0) and are not in the mobile app yet.

### Security notes

- **No API key or password anywhere in the app.** The server keeps its own secrets.
- Only the user's message text is sent, and only to the server address the user enters themselves.
- The app requests no camera, microphone, location, contacts, or photo access (no `NS*UsageDescription` in `Info.plist`).
- Android requests only `INTERNET`; cleartext traffic is disabled.
- The app was **not compiled here** — no Flutter SDK or Xcode in this environment. Build on a machine with Flutter (and macOS for iOS).

