# وكيل عبد الإيمان الآمن — Abdfaith Safe Agent

> وكيل شخصي آمن افتراضيًا: يعمل داخل صندوق رمل (Sandbox) افتراضيًا، ولا يستخدم إلا مهارات موثّقة، ويشرح كل صلاحية بلغة بسيطة قبل تنفيذها.

> A safe-by-default personal agent: sandboxed by default, vetted skills only, and every permission explained in plain language before it runs.

---

## 🇸🇦 العربية

### ما هذا المشروع؟

**وكيل عبد الإيمان الآمن** وكيل شخصي مفتوح المصدر يعمل على جهازك، يساعدك في مهامك اليومية — التقويم، الملفات، البحث على الويب، الملاحظات، والتذكيرات — عبر تيليجرام أو واتساب، وبواجهة عربية أولًا.

الفكرة بسيطة: **الأمان ليس خيارًا يُفعَّل لاحقًا، بل هو الوضع الافتراضي.**

### لماذا هو أكثر أمانًا؟

معظم الوكلاء الشخصيين اليوم يعملون بصلاحيات واسعة افتراضيًا، ويثبّتون مهارات من مصادر غير موثّقة، ويطلبون الموافقة بلغة تقنية غامضة. هذا المشروع يعكس المعادلة:

| المبدأ | كيف يطبَّق هنا |
|---|---|
| **صندوق رمل افتراضي** | كل أداة تعمل داخل حدود محددة؛ لا وصول للملفات أو الشبكة أو الأوامر إلا عبر تصريح صريح |
| **مهارات موثّقة فقط** | سجل مهارات (Skill Registry) لا يقبل إلا مهارة موقّعة ومُراجعة؛ أي مهارة غير موثّقة تُرفَض تلقائيًا |
| **صلاحيات بلغة بسيطة** | قبل أي إجراء حساس، يشرح الوكيل بلغة عربية واضحة: ماذا سيفعل، ولماذا، وما الخطر إن وافقت |
| **نطاق ضيق أولًا** | 5 أدوات آمنة فقط في الإصدار الأول — لا أوامر نظام، لا حذف جماعي، لا إرسال بيانات خارجية دون إذن |
| **بياناتك على جهازك** | الملاحظات والتذكيرات تُحفَظ محليًا؛ لا تُرسَل إلى أي خادم |

### المزايا (الإصدار 0.1.0)

- 🗓️ **التقويم** — عرض أحداث اليوم وإضافة حدث جديد (بموافقتك)
- 📁 **الملفات** — البحث داخل مجلد محدد فقط، وقراءة ملفات نصية
- 🔍 **البحث على الويب** — بحث للقراءة فقط عبر مزود بحث عام
- 📝 **الملاحظات** — إنشاء ملاحظات محلية والبحث فيها
- ⏰ **التذكيرات** — إنشاء تذكير بوقت محدد وتخزينه محليًا
- 🌐 **واجهة عربية أولًا** — كل الرسائل والصلاحيات بالعربية، مع ترجمة إنجليزية
- 🛡️ **نموذج صلاحيات بلغة بسيطة** — كل طلب إذن يوضح: الإجراء، السبب، النطاق، والمخاطر

### البدء السريع

```bash
# 1. استنساخ المشروع
git clone https://github.com/abdfaith85/abdfaith-safe-agent.git
cd abdfaith-safe-agent

# 2. إنشاء بيئة افتراضية وتثبيت الاعتماديات
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

# 3. نسخ ملف الإعدادات وتعديله
cp config.example.yaml config.yaml
# عدّل config.yaml: حدّد مجلد الملفات المسموح، ولغة الواجهة، وقناة المراسلة

# 4. تشغيل الوكيل (وضع تفاعلي في الطرفية)
python -m src.main

# أو تشغيل أمر واحد:
python -m src.main --once "ما أحداث اليوم؟"
```

> ⚠️ لا تضع أي مفتاح API أو كلمة سر في ملفات المشروع. ضعها في متغيرات بيئة أو في `config.yaml` المحلي (مُستثنى من Git).

### مثال على طلب صلاحية بلغة بسيطة

```
🔐 طلب إذن — قبل أن أتابع:

أريد قراءة الملف: notes/shopping.txt
السبب: طلبتَ البحث عن "قائمة التسوق".
النطاق: قراءة فقط، هذا الملف فقط، لا تعديل ولا حذف.
المخاطر: لا شيء — لن أغيّر أي ملف ولن أرسل محتواه لأي مكان.

[السماح مرة واحدة]  [السماح دائمًا لهذا المجلد]  [رفض]
```

### خارطة الطريق

- [x] **0.1.0** — الهيكل الأساسي: صندوق الرمل، نموذج الصلاحيات، 5 مهارات آمنة، واجهة طرفية
- [ ] **0.2.0** — قناة تيليجرام (بوت رسمي عبر Bot API) + واتساب (عبر مزود رسمي)
- [ ] **0.3.0** — توقيع المهارات والتحقق منها (Vetting + Signatures) وسجل تدقيق (Audit Log)
- [ ] **0.4.0** — وضع "الموافقة المسبقة" لمهام متكررة موثوقة + لوحة تحكم ويب محلية
- [ ] **1.0.0** — إصدار مستقر: اختبارات كاملة، توثيق عربي/إنجليزي، حزم تثبيت

### المساهمة

المساهمات مرحّب بها. اقرأ `SECURITY.md` قبل إضافة أي مهارة جديدة — كل مهارة يجب أن تمرّ بقائمة التحقق الأمنية.

### الترخيص

MIT — انظر ملف `LICENSE`.

---

## 🇬🇧 English

### What is this?

**Abdfaith Safe Agent** is an open-source personal agent that runs on your own machine and helps with everyday tasks — calendar, files, web search, notes, and reminders — via Telegram or WhatsApp, with an Arabic-first interface.

The idea is simple: **safety is not an option you turn on later; it is the default.**

### Why is it safer?

Most personal agents today run with broad permissions by default, install skills from unverified sources, and ask for consent in vague technical language. This project reverses that:

| Principle | How it is applied here |
|---|---|
| **Sandboxed by default** | Every tool runs inside defined limits; no file, network, or shell access except through an explicit grant |
| **Vetted skills only** | A skill registry accepts only signed, reviewed skills; any unverified skill is rejected automatically |
| **Plain-language permissions** | Before any sensitive action, the agent explains in clear Arabic: what it will do, why, its scope, and the risk if you approve |
| **Narrow scope first** | Only 5 safe tools in v0.1 — no shell commands, no bulk deletion, no sending data outside without permission |
| **Your data stays on your device** | Notes and reminders are stored locally; nothing is sent to any server |

### Features (v0.1.0)

- 🗓️ **Calendar** — view today's events and add a new event (with your approval)
- 📁 **Files** — search inside one allowed folder only, read text files
- 🔍 **Web search** — read-only search via a public search provider
- 📝 **Notes** — create local notes and search them
- ⏰ **Reminders** — create a timed reminder, stored locally
- 🌐 **Arabic-first UI** — all messages and permissions in Arabic, with English translation
- 🛡️ **Plain-language permission model** — every permission request states: the action, the reason, the scope, and the risks

### Quick start

```bash
# 1. Clone the project
git clone https://github.com/abdfaith85/abdfaith-safe-agent.git
cd abdfaith-safe-agent

# 2. Create a virtual environment and install dependencies
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

# 3. Copy the config and edit it
cp config.example.yaml config.yaml
# Edit config.yaml: set the allowed files folder, UI language, messaging channel

# 4. Run the agent (interactive terminal mode)
python -m src.main

# Or run a single command:
python -m src.main --once "What are today's events?"
```

> ⚠️ Never put API keys or passwords in project files. Use environment variables or your local `config.yaml` (excluded from Git).

### Roadmap

- [x] **0.1.0** — Core skeleton: sandbox, permission model, 5 safe skills, terminal UI
- [ ] **0.2.0** — Telegram channel (official Bot API) + WhatsApp (via an official provider)
- [ ] **0.3.0** — Skill signing and verification (vetting + signatures) and an audit log
- [ ] **0.4.0** — "Pre-approval" mode for trusted recurring tasks + local web dashboard
- [ ] **1.0.0** — Stable release: full tests, Arabic/English docs, install packages

### Contributing

Contributions are welcome. Read `SECURITY.md` before adding any new skill — every skill must pass the security checklist.

### License

MIT — see `LICENSE`.
