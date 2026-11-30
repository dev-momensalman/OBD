# 📜 RULES.md — دستور ومعايير هندسة الكود ومكافحة الأوفر إنجنير والهلوسة

> **المشروع:** Intelligent OBD-II Vehicle Fault Diagnosis & Health Monitoring Platform  
> **الهدف:** القضاء على الأوفر إنجنير (Over-engineering)، والهلوسة البرمجية (Hallucinations)، وضمان كتابة كود فلاتر قياسي ومستقر بنسبة 100%.  
> **المرجعية الإلزامية:** وثائق المشروع الرسمية (`SRS_Vehicle_Health_Diagnosis.pdf` و `PRD modified.pdf`) ونموذج **Google Elephant-Goldfish Model (EGM)**.

---

## 🛑 1. القواعد الذهبية لمنع الأوفر إنجنير (Anti-Overengineering)

1. **مبدأ YAGNI الصارم (You Aren't Gonna Need It):**
   - ممنوع إنشاء كلاسات، أو Interfaces، أو طبقات وسيطة لميزة غير مطلوبة حالياً.
   - إذا كانت الدالة تُنفذ منطقاً بسيطاً ومباشراً، لا تقم بإنشاء 4 كلاسات للتفاف حولها.
2. **استبعاد عناصر محاكاة الأجهزة والـ StatusBar (No Mockup System Overlays):**
   - في تصاميم Figma توجد طبقات محاكاة للأجهزة المحمولة مثل (`StatusBar`, `Right Side` [بطارية، واي فاي، شبكة]، `Left Side` [الساعة]، `HomeIndicator` [شريط الإيماءات السفلي]، `NavBar`).
   - هذه الطبقات هي مجرد ديكور ومحاكاة للكانفاس في فيجما؛ يمنع منعاً باتاً تحويلها إلى Widgets أو تضمينها في واجهات الشاشات.
   - نعتمد حصراً على نظام التشغيل الحقيقي في الهاتف للتعامل مع شريط الحالة وشريط التنقل عبر `SafeArea` و `SystemUiOverlayStyle`.
3. **استخدام Cubit المباشر وتجنب تعقيدات Bloc غير الضرورية:**
   - نستخدم **`Cubit`** لمعظم الحالات (`AuthCubit`, `VehicleCubit`, `DashboardCubit`, `WorkshopsCubit`, `ProfileCubit`) لتحديث الحالة بدوال نظيفة ومباشرة (`emit`).
   - نلجأ إلى `Bloc` فقط إذا كنا بحاجة ماسة لمعالجة متقدمة لتدفقات الأحداث (`Event Transformers / Debounce`).
4. **ممنوع المكتبات الخارجية المجهولة (No Bloated Dependencies):**
   - الاعتماد التام على المكتبات المعتمدة في `pubspec.yaml` فقط (`flutter_bloc`, `get_it`, `equatable`, `google_fonts`, `supabase_flutter`, `dio`, `flutter_svg`, `audioplayers`, `shared_preferences`, `flutter_blue_plus`) وتجنب الحزم غير المبررة أو المهجورة مثل `dartz` أو `firebase_*`.
   - ممنوع تنزيل حزم UI غريبة يمكن كتابتها في 10 أسطر كود بـ `Container` أو `CustomPainter`.
4. **البساطة والوضوح أولاً (Keep It Simple & Explicit):**
   - الكود المقروء الذي يفهمه أي مطور في دقيقة واحدة أفضل 100 مرة من كود معقد ومليء بالـ Generics المجردة غير المبررة.

---

## 🚫 2. القواعد الصارمة لمنع الهلوسة (Anti-Hallucination Guardrails)

1. **الالتزام الحرفي بالـ 49 وظيفة الموثقة في الـ SRS:**
   - أي ميزة تضاف في الكود يجب أن ترتبط بكود متطلب رسمي (مثل `FR-DAQ-001` للحساسات أو `FR-DIA-001` لفحص الأعطال).
   - ممنوع اختراع أي شاشات، أو أزرار، أو ميزات تخرج عن نطاق الـ PRD و الـ SRS.
2. **بروتوكول السيارات SAE J1979 القياسي فقط:**
   - ممنوع اختراع PIDs أو أوامر غير قياسية؛ نلتزم بمعادلات الـ OBD-II الرسمية:
     * سرعة المحرك (RPM): `010C` ➔ `((A * 256) + B) / 4`
     * سرعة السيارة (Speed): `010D` ➔ `A`
     * حرارة الموتور (Coolant): `0105` ➔ `A - 40`
     * فولتية البطارية: `0142` ➔ `((A * 256) + B) / 1000`
3. **الفصل الصارم بين الواقع المقاس واستنتاج الذكاء الاصطناعي (Safety Rule 1):**
   - قراءات الحساسات الفعلية تُعرض كـ **حقائق مادية مقاسة** (`Direct Sensor Measurement`).
   - تشخيصات الـ AI تُعرض دائماً كـ **احتمالات وترجيحات** (`Probabilistic Inference`) مرفقة بـ Disclaimer أمان قانوني.
   - ممنوع التأكيد القاطع على عطل ميكانيكي دون فحص بشري في ورشة معتمدة.

---

## 🐘🐟 3. بروتوكول Elephant-Goldfish Model (EGM) من Google لمنع الأخطاء مبكراً

تم تضمين نموذج **`google/elephant-goldfish-model`** رسميًا كمنهجية تدقيق معماري تمنع الأخطاء قبل كتابة الكود:

### أ) دور الفيل (The Elephant - ذاكرة السياق الكبرى):
- الاحتفاظ بالرؤية المعمارية الشاملة للمشروع دون كتابة كود عشوائي.
- صياغة وتحديث المواصفات التقنية الدقيقة داخل مجلد `docs/` ومصفوفة التتبع `TRACEABILITY_MATRIX.md`.

### ب) دور السمكة الذهبية (The Goldfish - مراجع محايد بلا انحياز):
- إطلاق مراجعات منبثقة بـ Zero-Context (وكيل فرعي منفصل بدون ذاكرة سابقة للجلسة) لفحص الكود والتصميم بعين ناقدة ومحايدة تماماً.
- البحث المتعمد عن الثغرات، وحالات الحافة (Edge Cases)، والتناقضات، ونقاط الفشل المحتملة.

### ج) قواعد EGM الإلزامية في البرمجة:
1. **الصرامة والموضوعية (Default to Stress-Testing):** رفض أي افتراض لم يتم إثباته باختبار أو معادلة فيزيائية موثقة.
2. **كشف الانحراف (Drift Detection):** مراجعة مستمرة عبر `egm-drift-report` لمقارنة الكود البرمجي المنفذ مع مواصفات الـ PRD/SRS المعتمدة للتأكد من عدم حدوث أي انحراف عن المتطلبات.
3. **مكافحة المجاملة وتزييف النجاح (No Glazing / No False Claims):** لا يُقال عن ميزة أنها "تعمل" أو "مكتملة" إلا إذا اجتازت دليلاً حاسماً عبر سطر الأوامر (`flutter test` و `flutter analyze`).

---

## 🏛️ 4. معايير معمارية الكود النظيف (Clean Architecture Standards)

```
lib/
├── core/                  # الأدوات المشتركة (AppEnv، الألوان، الثيم، الشبكة، Result<S, F>، PidDecoder)
└── features/              # هيكل Feature-First لكل نطاق (auth, diagnostics, history, home, onboarding, profile, settings, splash, vehicle, workshops)
    └── <feature>/
        ├── domain/        # قلب المنطق (Pure Dart): الكيانات وعقود المستودعات والـ UseCases
        ├── data/          # مصادر البيانات (Supabase / Vercel AI / BLE FFE0 / Mock) والـ Models والـ Repositories
        └── presentation/  # الشاشات والـ Cubits والمكونات التفاعلية
```

1. **قاعدة الـ Pure Domain:**
   - مجلدات `domain/` داخل أي Feature ممنوع أن تحتوي على أي `import 'package:flutter/...'` أو `supabase_flutter` أو `dio` أو `flutter_blue_plus`.
2. **نمط التبديل الفوري بالـ Mock (Feature Toggle):**
   - يجب أن يدعم التطبيق التبديل بين `MockObdDataSource` و `BleObdDataSource` (ESP32 BLE `0000FFE0`) ومصادر `Supabase` عبر إعدادات `injection_container.dart` و `AppEnv`، مع منع هلوسة أو تصنيع أي أسباب عطل عند انقطاع الإنترنت.
3. **أمان الـ Immutability والنتائج الآمنة:**
   - جميع كائنات الـ Entities وحالات الـ States يجب أن ترث من `Equatable` وتكون `const` ومحمية من التعديل العشوائي، وتعتمد المستودعات على `Result<S, F>` في `lib/core/utils/result.dart`.

---

## 🎨 5. معايير التصميم والـ UI/UX القياسي

1. **نظام التصميم الفاتح (Light Figma Palette) وثيمات مقصورة القيادة المزدوجة:**
   - خلفية التطبيق العامة (`AppTheme.lightTheme`): Surface Light (`#F8FAFC`) والبطاقات البيضاء (`#FFFFFF`) مع حدود `borderLight` (`#E2E8F0`) وخط `Inter` (`GoogleFonts.interTextTheme`).
   - ألوان الهوية: Brand Primary (`#114AA6`), Brand Medium (`#003FB8`), Header Gradient (`#000C24` ➔ `#002F8A`).
   - الحالات الدلالية (`AppColors`): Success (`#16A34A`), Warning Amber (`#F59E0B`), Critical Error (`#DC2626`).
   - العداد التفاعلي (`CockpitClusterView`): سكن فاتح (`cockpit_cluster_skin_light.png`) داخل بطاقة `#FFFFFF` في الشاشة الرئيسية، مع دعم الوضع الليلي (`cockpit_cluster_skin.png`) داخل شاشة `CockpitHudPage`.
2. **سلاسة الأداء ومعدل الإطارات:**
   - معدل تحديث العدادات اللحظية يجب أن لا يقل عن 60 FPS مع استهلاك ذاكرة منخفض.
   - حظر العمليات الحسابية الثقيلة داخل دالة `build()` لأي Widget.

---

## ✅ 6. الفحص الإلزامي قبل تسليم أو اعتماد أي كود (Verification Checklist)

قبل اعتبار أي مهمة أو ميزة مكتملة، يجب اجتياز هذا الفحص الصارم عبر التيرمينال:

1. **الفحص الساكن (Static Analysis):**
   ```bash
   flutter analyze
   ```
   *النتيجة المقبولة:* `No issues found!` (صفر تحذيرات وصفر أخطاء).
2. **فحص الاختبارات (Unit & Widget Tests):**
   ```bash
   flutter test
   ```
   *النتيجة المقبولة:* نجاح 100% لجميع اختبارات الوحدة والواجهة.
3. **عدم كسر الهيكل:**
   التأكد من أن الكود الجديد لم يخلط بين طبقة الواجهة وقواعد البيانات أو مصادر البلوتوث.
