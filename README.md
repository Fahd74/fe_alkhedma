# سوق الخدمات المنزلية

تطبيق Flutter لمنصة سوق خدمات منزلية. نطاق التطبيق الحالي Android فقط، وواجهة المستخدم عربية باتجاه RTL. يستخدم التطبيق BLoC/Cubit لإدارة حالة الواجهة، وGoRouter للتنقل، وGetIt لحقن الاعتماديات.

## Flutter app

### Project structure

```text
lib/
  core/
    bloc/       # تطبيقات BlocObserver المشتركة
    config/     # إعدادات وقت البناء
    di/         # تسجيل الاعتماديات
    network/    # عميل API والعقود والأخطاء المشتركة
    router/     # مسارات التطبيق
    storage/    # التخزين المحلي المشترك
    theme/      # ربط رموز التصميم بـ ThemeData
    tokens/     # الألوان والمسافات والطباعة والأبعاد
    widgets/    # المكونات والحالات المشتركة
  features/
    <feature>/
      application/ # Bloc/Cubit وحالات الواجهة وتنسيق الاستخدامات
      data/        # المستودعات ومصادر البيانات وتحويل DTO
      domain/      # النماذج والتحقق المساعد وحالات الاستخدام
      presentation/ # الشاشات ومكونات الميزة
```

هذا التقسيم يتبع طبقات التطبيق المعتمدة؛ لا تضع قواعد العمل أو التخزين أو طلبات الشبكة داخل بناء Widgets. يظل Backend هو المرجع للتحقق من العمليات وتفويضها.

### Navigation and dependency injection

- أضف مسارات التطبيق في `lib/core/router/app_router.dart`، وعرّف لكل مسار ثابتًا في `AppRoutes`.
- يستخدم التطبيق مسارًا عربيًا عامًا عند تعذر فتح مسار، ولا يعرض تفاصيل الاستثناء للمستخدم.
- سجّل الخدمات المشتركة في `lib/core/di/injection_container.dart`، ثم استخدم `sl<T>()` عند إنشاء Bloc/Cubit أو مستهلك الخدمة. اختر عمر التسجيل وفق عمر الاعتمادية.
- هيّئ الاعتماديات قبل `runApp` من `main.dart`.

### BLoC/Cubit and error-state conventions

- يحتفظ كل Bloc/Cubit بحالة واضحة للتحميل والنجاح/البيانات والفراغ والتحقق والفشل، وبحالات عدم الاتصال/البيانات القديمة والتعارض عند انطباقها.
- حوّل أخطاء `ApiException` إلى رسائل عربية مفهومة وحالات مناسبة؛ لا تعرض الاستثناء الخام أو تفاصيل تقنية للمستخدم.
- استخدم `AppLoadingState` و`AppEmptyState` و`AppErrorState` من `lib/core/widgets/app_state_view.dart` للحالات المشتركة، مع ربط إعادة المحاولة بالفعل الذي يملكه Bloc/Cubit.
- لا تعرض نجاح أي تغيير قبل تأكيد Backend. أخطاء `409` تحتاج عرض الحالة الحالية ومراجعة المستخدم، ولا تُعاد المحاولة تلقائيًا.
- لا تسجل كلمات المرور أو رموز المصادقة أو محتوى الرسائل أو البيانات الشخصية. يطبع `AppBlocObserver` الأخطاء في وضع Debug فقط.

### Environment configuration

يقرأ التطبيق إعدادات وقت البناء باستخدام --dart-define عبر AppConfig وFirebaseConfiguration:

- APP_ENV (افتراضي: dev): بيئة التشغيل الحالية (مثل dev أو staging).
- API_BASE_URL (الافتراضي: فارغ): عنوان أصل Backend الأساسي (origin/host فقط، مثل http://127.0.0.1:5000 بدون بادئة /api/v1 لأن مسارات الطلبات تضيفها).
- FIREBASE_API_KEY (افتراضي: فارغ): مفتاح مشروع Firebase.
- FIREBASE_APP_ID (افتراضي: فارغ): معرف تطبيق Firebase.
- FIREBASE_PROJECT_ID (افتراضي: فارغ): معرف مشروع Firebase.
- FIREBASE_MESSAGING_SENDER_ID (افتراضي: فارغ): معرف المرسل في Firebase Cloud Messaging.

لا تضع كلمات مرور أو أسرارًا حساسة في --dart-define، ولا تُرفع ملفات المفاتيح إلى المستودع.

### Run and verify

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

لتشغيل التطبيق على جهاز أو محاكي Android متصل:

```powershell
flutter run --dart-define=APP_ENV=dev --dart-define="API_BASE_URL=<non-production-api-base-url>"
```

## Repository and workspace

- GitHub repository: https://github.com/Fahd74/fe_alkhedma
- Default branch: `main`
- Use a dedicated `task/<WBS-ID>-<short-slug>` branch and open a Pull Request targeting `main`.
- Request reviewer `Fahd74`, `RamezKhaled77` or `unseenameer` (any one review is final; never the PR author) on task Pull Requests authored by other team members and leave them open for human review. Fahd-, Ramez- and Amir-authored PRs require no reviewer; each may approve and merge their own PRs, including PRs they fixed.
- `lib/`, `android/`, and `ios/` contain the Flutter application; `backend/` contains the Flask Backend.
- `docs/agent/` contains execution guidance.

## Run the Backend locally

The Backend requires Python 3.9 or newer. From the repository root, create and activate a virtual environment, then install development dependencies:

```powershell
py -3 -m venv backend/.venv
backend/.venv/Scripts/Activate.ps1
python -m pip install -r backend/requirements-dev.txt
```

Copy `backend/.env.example` to `backend/.env` for local overrides. Do not put real credentials in `.env.example` or commit `.env`.

From `backend/`, start the local development server:

```powershell
python -m flask --app wsgi:app run
```

The operational health check is available at `http://127.0.0.1:5000/health`.
Flask's development server is for local development only; hosting and production runtime choices are handled by their own tasks.

From `backend/`, run the Backend smoke tests:

```powershell
python -m pytest
```
