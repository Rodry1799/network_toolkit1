# Network Toolkit 2 — أدوات شبكة لأندرويد وويندوز

تطبيق Flutter واحد بواجهة عربية كاملة (RTL، Material 3، وضع ليلي/نهاري) يعمل على **أندرويد** و**ويندوز** من نفس الشيفرة. كل الأدوات تعمل على الجهاز نفسه، بلا سيرفر خاص بنا ولا بيانات وهمية.

## الأدوات

| الأداة | ما تفعله | أندرويد | ويندوز |
| --- | --- | --- | --- |
| حاسبة الشبكات | CIDR: الشبكة، البث، القناع، القناع المعاكس، أول/آخر مضيف، عدد المضيفين، الفئة، خاص/عام | ✅ | ✅ |
| Ping | ping النظام، نتيجة لكل حزمة (زمن + TTL) وخلاصة (مرسل، مستلم، فقدان، أدنى/متوسط/أعلى) | ✅ | ✅ |
| Traceroute | `traceroute` أو `tracert` أو ping مع TTL متزايد، مع ذكر الطريقة | ✅ | ✅ |
| فحص المنافذ | /24 محلية، 11 منفذاً شائعاً، TCP، نتائج فورية، إيقاف | ✅ | ✅ |
| معلومات الواي فاي | SSID، BSSID، IP، IPv6، البوابة، القناع، البث، قوة الإشارة، التردد، السرعة | ✅ | ✅ (حسب ما يوفّره النظام) |
| DNS | سجلات A و AAAA عبر محلّل النظام | ✅ | ✅ |
| حاسبة IPv6 | الصيغة الكاملة والمضغوطة، الشبكة، أول/آخر عنوان، النوع، معنى القناع | ✅ | ✅ |
| تقسيم الشبكة | شبكات فرعية متساوية بعدد الشبكات أو بعدد المضيفين، مع المدى والبث لكل شبكة | ✅ | ✅ |
| قياس السرعة | سرعة تنزيل فعلية بوحدة Mbit/s من `speed.cloudflare.com`، مع إلغاء | ✅ | ✅ |
| الأجهزة المتصلة (ARP) | جدول ARP بعد فحص ping اختياري | ⛔ رسالة واضحة | ✅ |

الميزات المشتركة: **زر نسخ في كل بطاقة نتيجة** مع تأكيد، **سجل لآخر 20 عملية** (الأداة، المدخل، ملخص النتيجة، الوقت) مع فتح المدخل من جديد وزر حذف، ثيم فاتح/غامق/تلقائي، وتخطيط يتكيّف: قائمة جانبية عريضة على ويندوز والشاشات الكبيرة، وشبكة أدوات على الهاتف.

اسم الحزمة: `com.mohamedbazza.networktoolkit` — اسم التطبيق: **Network Toolkit**.

## المتطلبات

- Flutter **3.50.3** (Dart 3.14.3) أو أحدث. المشروع يستعمل حزمة `material_ui` الرسمية بديل `package:flutter/material.dart`، وهي تتطلّب Flutter 3.47+.
- **أندرويد:** JDK 17+ و Android SDK.
- **ويندوز:** ويندوز 10/11 64-بت، Visual Studio 2022 مع حِمل «تطوير سطح المكتب بـ C++» (Desktop development with C++)، و«Desktop development with C++» كافٍ لتوفير MSVC و CMake. راجع `flutter doctor` للتأكد.

```bash
flutter --version
flutter doctor
```

## بناء أندرويد

```bash
flutter pub get
flutter build apk --release
# الملف: build/app/outputs/flutter-apk/app-release.apk
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

## بناء ويندوز

```bash
flutter config --enable-windows-desktop   # مرة واحدة
flutter pub get
flutter build windows --release
```

النتيجة في:

```
build\windows\x64\runner\Release\
```

شغّل `networktoolkit.exe` من ذلك المجلد. لنقل التطبيق إلى جهاز آخر انسخ **المجلد كاملاً** (`networktoolkit.exe` + `flutter_windows.dll` + مجلد `data`)، وليس الملف التنفيذي وحده.

للتشغيل أثناء التطوير: `flutter run -d windows`.

### توقيع أندرويد للاستعمال الشخصي

المشروع يوقّع نسخة release بمفتاح debug حتى يعمل `flutter build apk --release` مباشرة. لمفتاح خاص:

```bash
keytool -genkey -v -keystore ~/network-toolkit.jks -keyalg RSA -keysize 2048 -validity 10000 -alias networktoolkit
```

ثم أنشئ `android/key.properties`:

```properties
storePassword=كلمة_السر
keyPassword=كلمة_السر
keyAlias=networktoolkit
storeFile=/home/اسم_المستخدم/network-toolkit.jks
```

وعدّل `android/app/build.gradle.kts`:

```kotlin
import java.util.Properties
import java.io.FileInputStream

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
        }
    }
    buildTypes {
        release { signingConfig = signingConfigs.getByName("release") }
    }
}
```

## الصلاحيات (أندرويد)

| الصلاحية | السبب |
| --- | --- |
| `INTERNET` | ping، traceroute، فحص المنافذ، DNS، قياس السرعة. |
| `ACCESS_NETWORK_STATE` | حالة الشبكة. |
| `ACCESS_WIFI_STATE` | SSID، BSSID، عنوان الواي فاي. |
| `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` | أندرويد 8.1+ يطلبها لعرض اسم الشبكة وعنوان الراوتر. لا نجمع موقعك ولا نرسله. |

ويندوز لا يحتاج صلاحيات مثبّتة، لكن جدار الحماية قد يسأل عند أول ping/فحص منافذ.

## الحدود المعروفة

1. **ARP على أندرويد:** ممنوع على التطبيقات منذ أندرويد 10، لذلك تظهر رسالة توضيحية بدل شاشة معطّلة. على ويندوز يعمل عبر `arp -a`.
2. **ping (ICMP):** بعض أجهزة أندرويد تمنع ICMP للتطبيقات؛ يُعرض الخطأ وتُقترح البدائل. ويندوز يعمل عادةً بلا مشاكل.
3. **traceroute:** غير موجود في كل أنظمة أندرويد؛ البديل ping مع TTL متزايد. على ويندوز نستعمل `tracert`.
4. **SSID/BSSID:** يحتاج صلاحية الموقع وخدمة الموقع مفعّلة. على ويندوز يعتمد على ما يسمح به النظام.
5. **قوة الإشارة:** من `WifiManager` على أندرويد؛ تُعرض «غير متاح» إذا لم يرجعها الجهاز.
6. **فحص المنافذ:** TCP فقط، شبكة /24 واحدة، 11 منفذاً. افحص فقط الشبكات التي تملكها.
7. **قياس السرعة:** تنزيل فقط، 25 ميغابايت لكل قياس، من خادم Cloudflare العام. لا يوجد قياس رفع لأنه يحتاج خادماً يستقبل البيانات بحساب، ولن نخترع نتيجة.
8. **DNS:** عبر محلّل النظام، وقد تكون النتيجة محفوظة مؤقتاً.
9. **حاسبة الشبكات:** IPv4 فقط. التقسيم يعطي شبكات متساوية الحجم؛ VLSM بأحجام مختلفة لكل شبكة يحتاج تخطيطاً يدوياً.

## بنية المشروع

```
lib/
  main.dart                  نقطة البداية (MaterialApp + الثيم + العربية/RTL)
  src/shell.dart             التخطيط المتكيّف: قائمة جانبية (ويندوز/عريض) أو شبكة (هاتف)
  src/tool_catalog.dart      قائمة الأدوات المشتركة بين الشريط الجانبي والشبكة والسجل
  src/platform.dart          كشف النظام
  src/history.dart           السجل المحلي في shared_preferences (آخر 20)
  src/proc.dart              تشغيل أوامر النظام وبثّ مخرجاتها
  src/subnet.dart            حساب IPv4/CIDR
  src/subnet_split.dart      تقسيم الشبكات
  src/ipv6.dart              حاسبة IPv6
  src/native.dart            قناة أندرويد (قوة الإشارة، إعدادات الموقع)
  src/widgets.dart           بطاقات، أسطر قيمة، تنبيهات، أزرار نسخ
  src/screens/               شاشة لكل أداة + السجل
android/ windows/            منصّات البناء
```

## ما تم التحقّق منه فعلياً

على Flutter 3.50.3 / Dart 3.14.3، JDK 21، Gradle 9.5، AGP 9.0، Android SDK 36:

- `flutter analyze` → **No issues found**.
- `flutter test` → **10 اختبارات ناجحة**: حساب /24 و/31 و/32، أخطاء الإدخال، IPv6 (مضغوط/كامل، الأنواع، IPv4 مُضمَّن، أخطاء)، التقسيم بعدد الشبكات وحسب المضيفين وأخطاؤه، بناء الشاشة الرئيسية، والتخطيط العريض بالقائمة الجانبية.
- `./gradlew :app:compileDebugKotlin` → **BUILD SUCCESSFUL**: كود Kotlin، وكل إضافات أندرويد (`shared_preferences`, `network_info_plus`, `permission_handler`)، والمانيفست والموارد وفحص AAR metadata.
- **لم يكتمل** تجميع APK كامل داخل بيئة الفحص (حدّ ذاكرة 1 غيغا يوقف Gradle في خطوة تجميع Dart)، و**لم يُترجم** مشروع ويندوز لأن بيئة الفحص لينكس بلا MSVC. المشروعان يحتاجان بناءً على جهازك؛ هذا أول بناء حقيقي لهما.

### ملاحظات إصدارات

- `compileSdk` الافتراضي لـ Flutter (36)، ولهذا ثُبّتت `permission_handler` على 12.x. ترقيتها إلى 13.x تتطلّب `compileSdk = 37`.
- `network_info_plus` يستعمل واجهة Gradle القديمة، ولهذا يبقى `android.newDsl=false` في `android/gradle.properties`.

---

## Version française (résumé)

**Network Toolkit 2** est une application Flutter unique (Android + Windows) en arabe, avec dix outils réseau qui fonctionnent en local : calculateur IPv4/CIDR, ping, traceroute, scan de ports TCP, informations Wi-Fi, DNS (A/AAAA), calculateur IPv6, découpage de sous-réseaux, test de débit descendant et table ARP (Windows uniquement, car Android bloque l'ARP depuis Android 10).

Chaque bloc de résultat a un bouton de copie, et les 20 dernières opérations sont conservées localement (`shared_preferences`) avec un écran d'historique. L'interface s'adapte : rail latéral sur Windows et grands écrans, grille sur téléphone.

Prérequis : Flutter 3.50.3+ (`material_ui` exige 3.47+), JDK 17+ et Android SDK pour Android ; Visual Studio 2022 avec la charge « Desktop development with C++ » pour Windows.

```bash
flutter pub get
flutter build apk --release        # build/app/outputs/flutter-apk/app-release.apk
flutter config --enable-windows-desktop
flutter build windows --release    # build\windows\x64\runner\Release\
```

Limites : ARP indisponible sur Android (message explicite), ICMP parfois bloqué sur Android, `traceroute` absent sur certains appareils (repli TTL), SSID/BSSID soumis à l'autorisation de localisation, scan TCP limité à un /24 et 11 ports, test de débit en téléchargement uniquement (25 Mo par essai, via Cloudflare), DNS mis en cache possible, calculateur IPv4 seulement et découpage à tailles égales.

Vérifié : `flutter analyze` sans erreur, 10 tests réussis, compilation Kotlin/Android réussie. La compilation Windows et l'APK complet n'ont pas pu être produits dans mon environnement (Linux sans MSVC, 1 Go de RAM).
