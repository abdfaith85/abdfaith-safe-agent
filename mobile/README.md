# تطبيق وكيل عبد الإيمان الآمن للجوال — Abdfaith Safe Agent Mobile

> تطبيق Flutter واحد يبني **أندرويد و iOS** من نفس الكود. واجهة عربية أولًا، واتجاه من اليمين إلى اليسار (RTL).

---

## 🇸🇦 العربية

### ما هذا التطبيق؟

تطبيق جوال لوكيل عبد الإيمان الآمن — نفس الوكيل الآمن الموجود في هذا المشروع (بايثون)، لكن على هاتفك. يعمل داخل صندوق رمل افتراضيًا، ولا يستخدم إلا الأدوات الخمس الموثّقة، ويشرح كل صلاحية بلغة عربية بسيطة قبل تنفيذها.

### المزايا

- **المحادثة** — دردشة عربية مع الوكيل، مع عرض استدعاءات الأدوات تحت كل ردّ.
- **الأدوات الخمس** — التقويم، الملفات، البحث على الويب، الملاحظات، التذكيرات — مع مفتاح تفعيل/إيقاف لكل أداة وشرح صلاحيتها بلغة بسيطة.
- **التذكيرات والملاحظات** — إنشاء تذكير بوقت محدد وملاحظات محلية.
- **طلب إذن بلغة بسيطة** — قبل أي إجراء حساس تظهر بطاقة: ماذا سأفعل؟ لماذا؟ ما النطاق؟ ما المخاطر؟ مع ثلاثة خيارات: السماح مرة واحدة، السماح دائمًا لهذا النطاق، الرفض.
- **الوضع التجريبي** — يعمل التطبيق بدون خادم، بردود جاهزة آمنة محلية، حتى تصل خادم الوكيل الخاص بك.
- **الإعدادات** — عنوان الخادم، حالة صندوق الرمل (مفعّل دائمًا ولا يمكن إيقافه)، سحب كل الصلاحيات الدائمة.

### نموذج الأمان

| المبدأ | كيف يطبَّق في التطبيق |
|---|---|
| **صندوق رمل افتراضي** | لا أوامر نظام، لا وصول للملفات إلا عبر الخادم وبتصريح؛ الحالة معروضة في الإعدادات ولا يمكن إيقافها |
| **مهارات موثّقة فقط** | 5 أدوات فقط، مطابقة لسجل المهارات في `src/skills/registry.py`؛ أي أداة أخرى تُرفَض |
| **صلاحيات بلغة بسيطة** | كل طلب إذن يعرض الإجراء والسبب والنطاق والمخاطر بالعربية قبل التنفيذ |
| **بياناتك على جهازك** | الملاحظات والتذكيرات محلية؛ لا تُرسَل إلا نص رسالتك إلى خادمك أنت |
| **لا مفاتيح في التطبيق** | لا يوجد أي مفتاح API أو كلمة سر في الكود؛ الخادم يحتفظ بأسراره هو |

### المتطلبات

- **Flutter SDK** ‏(3.22 أو أحدث) + **Dart** ‏(3.4 أو أحدث)
- **أندرويد:** Android SDK + Android Studio، وجهاز أو محاكي أندرويد
- **iOS:** ‏**macOS + Xcode** ‏(15 أو أحدث) + CocoaPods — البناء لـ iOS لا يعمل إلا على macOS
- **اختياري:** خادم وكيل بايثون يعمل على شبكتك (انظر `../MOBILE.md` لعقد الواجهة)

### البناء والتشغيل

```bash
cd mobile
flutter pub get

# --- أندرويد ---
flutter run -d <device-id>          # تشغيل على جهاز/محاكي أندرويد
flutter build apk --release         # حزمة APK للإصدار
flutter build appbundle --release   # حزمة AAB لمتجر Google Play

# --- iOS (على macOS فقط) ---
cd ios && pod install && cd ..
flutter run -d <iphone-id>          # تشغيل على آيفون/محاكي
flutter build ios --release         # بناء iOS (يُوقَّع من Xcode)
```

بعد التثبيت، افتح **الإعدادات** في التطبيق وأدخل عنوان خادم الوكيل، مثل: `http://192.168.1.10:8000`. اتركه فارغًا للعمل في الوضع التجريبي.

### هيكل المجلدات

```
mobile/
├── pubspec.yaml            # اعتماديات Flutter (http, shared_preferences, intl)
├── lib/
│   ├── main.dart           # نقطة الدخول: عربي أولًا، RTL، تنقّل سفلي بأربع شاشات
│   ├── models/
│   │   ├── message.dart    # رسائل المحادثة + استدعاءات الأدوات
│   │   ├── tool.dart       # الأدوات الخمس الموثّقة ومستويات صلاحياتها
│   │   └── permission.dart # طلب الإذن بلغة بسيطة (الإجراء/السبب/النطاق/المخاطر)
│   ├── services/
│   │   └── api_client.dart # عميل الخادم + الوضع التجريبي بردود جاهزة محلية
│   └── screens/
│       ├── chat_screen.dart      # المحادثة + بطاقات طلب الإذن
│       ├── tools_screen.dart     # الأدوات الخمس + مفاتيح الصلاحيات
│       ├── reminders_screen.dart # التذكيرات والملاحظات
│       └── settings_screen.dart  # عنوان الخادم + الصلاحيات + حالة صندوق الرمل
├── android/                # إعدادات بناء أندرويد (Manifest, Gradle, MainActivity.kt)
└── ios/                    # إعدادات بناء iOS (Info.plist, AppDelegate.swift, Xcode project)
```

---

## 🇬🇧 English

### What is this app?

A Flutter mobile app for the Abdfaith Safe Agent — the same safe agent in this project (Python), on your phone. Sandboxed by default, only the five vetted tools, and every permission explained in plain Arabic before it runs. One codebase builds **Android and iOS**.

### Features

- **Chat** — Arabic chat with the agent; tool calls shown under each reply.
- **Five tools** — calendar, files, web search, notes, reminders — each with an enable/disable toggle and a plain-language explanation of its permission.
- **Reminders & notes** — create a timed reminder and local notes.
- **Plain-language permission requests** — before any sensitive action, a card shows: what, why, scope, risks — with three choices: allow once, allow always for this scope, deny.
- **Demo Mode** — works with no server, using safe canned local replies, until you connect your own agent server.
- **Settings** — server URL, sandbox status (always on, cannot be disabled), revoke all permanent grants.

### Safety model

| Principle | How it applies in the app |
|---|---|
| **Sandboxed by default** | No shell commands, no file access except via the server and with a grant; status shown in Settings and cannot be turned off |
| **Vetted skills only** | Exactly 5 tools, matching `src/skills/registry.py`; any other tool is rejected |
| **Plain-language permissions** | Every request shows action, reason, scope, and risk in Arabic before running |
| **Your data stays on your device** | Notes and reminders are local; only your message text goes to your own server |
| **No keys in the app** | No API key or password anywhere in the code; the server keeps its own secrets |

### Requirements

- **Flutter SDK** (3.22+) + **Dart** (3.4+)
- **Android:** Android SDK + Android Studio, device or emulator
- **iOS:** **macOS + Xcode** (15+) + CocoaPods — iOS builds only run on macOS
- **Optional:** a Python agent server on your network (see `../MOBILE.md` for the API contract)

### Build & run

```bash
cd mobile
flutter pub get

# --- Android ---
flutter run -d <device-id>
flutter build apk --release
flutter build appbundle --release

# --- iOS (macOS only) ---
cd ios && pod install && cd ..
flutter run -d <iphone-id>
flutter build ios --release
```

After installing, open **Settings** in the app and enter your agent server URL, e.g. `http://192.168.1.10:8000`. Leave it empty to stay in Demo Mode.

### Notes

- The app was **not compiled in this environment** (no Flutter SDK / Xcode here). See `../MOBILE.md` for what was and wasn't verified.
- The Python agent in v0.1.0 has no HTTP server yet, so the app talks to the server API defined in `../MOBILE.md` — implement that API on the server, or use Demo Mode.

