# شرح مختصر للمناقشة — Member 1

## فكرتي في المشروع
CarCare تطبيق Flutter. دوري مش إدارة السيارة أو الحسابات الذكية؛ دوري تجهيز الأساس
اللي باقي الفريق هيستخدمه: Authentication، قاعدة البيانات، Provider، UI،
Security Rules، Storage، Offline Cache، FCM وCloud Functions.

التدفق:
User → Login/Register → Firebase Auth → UID → Firestore User Profile
→ Dashboard / Profile / Settings → Team Modules.

## أهم الملفات
- main.dart: يبدأ Bootstrap ويشغل Firebase.initializeApp، يحمل اختيار الثيم،
  ويجهز MultiProvider. AuthGate يستمع لحالة تسجيل الدخول ويختار الشاشة.
  لا توجد بيانات تجريبية معروضة على أنها حقيقية.
- auth_screen.dart: ثلاثة أوضاع Login / Register / Reset، مع Form وGlobalKey،
  TextFormField وvalidator. تأكيد كلمة المرور يقارن النصين؛ dispose يحرر controllers.
- auth_provider.dart: ChangeNotifier يحمل user وbusy وerror. عند تغيير الحالة
  notifyListeners يخلي الـUI يحدث نفسه. stream subscription يتم إلغاؤه عند dispose.
- auth_service.dart: ينفذ FirebaseAuth وFirestore. UID هو المعرف الفريد. بعد التسجيل
  ينشئ profile بداخل users/UID؛ transaction لا يستبدل ملف حساب قديم.
- user_model.dart: يحول بيانات Firestore Map إلى object؛ role لا يكون mechanic
  إلا بعد موافقة مسؤول المشروع. requestedRole مجرد طلب.
- app_theme.dart / app_colors.dart: تصميم Material 3 وألوان مشتركة.
- theme_provider.dart: يخزن اختيار النظام أو الداكن أو الفاتح باستخدام
  SharedPreferencesAsync؛ مش مكان لتخزين Password أو بيانات سرية.
- dashboard_screen.dart: StreamBuilder يستمع لتغير السيارات والمصاريف والتقييم
  والتذكيرات. يظهر Loading أو Error أو Empty أو بيانات فعلية. لا يحسب الـHealth Score
  بنفسه لأنه مسؤولية Member 4.
- home_shell.dart: Bottom Navigation فيه Home/Profile/Settings؛ فتح باقي الشاشات عن
  طريق AppRoutes بعد ربط أعضاء الفريق.
- profile_screen.dart: يعرض الاسم والإيميل والدور والصورة؛ يسمح بتعديل البيانات المسموحة.
- settings_screen.dart: Theme، Notifications، Logout. الـLogout ينظف تسجيل الجهاز
  للإشعارات قبل إنهاء الجلسة.
- storage_service.dart: يتحقق مبدئياً من النوع والحجم ويرفع الصور إلى مسارات خاصة.
  يحفظ الـpath بدل public URL. قواعد Storage تعيد التحقق على السيرفر.
- notification_service.dart: يطلب إذن Android، يحصل على FCM token، يحفظه في
  users/UID/devices ويحدثه عند تغييره، ويمسحه عند إيقاف الإشعارات أو تسجيل الخروج.
- firestore.rules / storage.rules: ليست حماية UI؛ Firebase يطبقها قبل السماح
  بالمستند أو الملف. المستخدم العادي لا يغير role المعتمد.
- functions/index.js: وظيفة مجدولة كل خمس دقائق تختار Reminder مستحق،
  تعمل claim transaction بمهلة زمنية، ترسل FCM للأجهزة المسجلة، ثم تحفظ الحالة.
  لا تضمن exactly-once delivery، ولا تحتوي على private admin key.
- reminder_logic.js: منطق بسيط لتحديد موعد الاستحقاق وعدد المحاولات والحالة النهائية.

## أسئلة متوقعة
**الفرق بين Auth وFirestore؟** Auth يثبت هوية المستخدم ويعطي UID.
Firestore يخزن بياناته في documents وcollections.

**ليه Provider وsetState مع بعض؟** Provider للحالة المشتركة مثل theme/auth،
setState لحالة شاشة واحدة مثل إظهار كلمة المرور والتبويب.

**ليه StreamBuilder؟** علشان الـDashboard يتحدث لما بيانات Firestore تتغير،
ويستقبل snapshots من الكاش لو البيانات كانت متاحة قبل انقطاع الانترنت.

**ليه mechanic approval؟** لو الحساب يقدر يختار الدور لنفسه من غير موافقة،
ممكن يحصل على صلاحيات مش من حقه. طلب الدور ليس موافقة.

**هل كل شيء يعمل Offline؟** لا. البيانات المخزنة سابقاً وبعض الكتابات العادية
تتزامن عند عودة الشبكة. إنشاء الحساب، إرسال FCM، Storage والـtransactions تتطلب اتصال.

**إزاي الإشعار يوصل؟** Member 4 يحفظ dueAt في Firestore، الوظيفة المجدولة تقرأ
المستحقات، تعرف UID من مسار التذكير وتستخدم أجهزة المستخدم فقط، وFCM يوصل
للجهاز. في foreground نعرض Snackbar، في background نظام Android يعرض notification.

**هل تم اختبار الـAPK هنا؟** لا. اختبارات Node الفعلية موثقة، لكن Flutter وFirebase
الحقيقي لازم يتجربوا على جهاز التطوير قبل الادعاء إن كل شيء شغال.
