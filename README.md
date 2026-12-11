# 🎮 Mc-server — سيرفر ماين كرافت على GitHub بدون أي استضافة

سيرفر **Minecraft Java Edition** كامل يعمل داخل **GitHub Actions**، ويدخل عليه اللاعبون عبر نفق
**playit.gg** — أي **بدون VPS، بدون فتح منافذ، وبدون بطاقة بنكية**. كل ما تحتاجه: حساب GitHub
وحساب مجاني في playit.gg.

> الفكرة: GitHub Actions يوفّر لك جهازًا (runner) بذاكرة 16GB لمدة تصل إلى ~5.5 ساعة لكل تشغيل.
> نشغّل عليه سيرفر **Paper 1.21.3** (Java 21)، ونربطه بالإنترنت عبر نفق، والعالم يُحفظ كـ artifact
> لتُرجع نفس عالمك في التشغيل القادم — وسلسلة إعادة تشغيل تلقائية تجعل الجلسة متصلة لساعات طويلة.

---

## 📋 المحتويات

| المسار | الوصف |
|---|---|
| `.github/workflows/minecraft.yml` | 🔥 سيرفر Paper + نفق playit.gg (التشغيل الرئيسي) |
| `.github/workflows/server-control.yml` | 🎛️ لوحة تحكّم: جدولة يومية + إيقاف/تمديد عن بُعد |
| `scripts/download-server.sh` | تنزيل Paper / Purpur / Vanilla من المصادر الرسمية |
| `scripts/configure-server.sh` | توليد `server.properties` + تنزيل البلجنات |
| `scripts/start-tunnel.sh` / `stop-tunnel.sh` / `show-address.sh` | إدارة نفق playit وإظهار عنوان الانضمام |
| `scripts/run-server.sh` | تشغيل + مراقبة + إيقاف آمن + إعادة تشغيل عند الانهيار |
| `scripts/rcon.py` | عميل RCON بلا مكتبات خارجية (للأوامر الآمنة) |
| `scripts/collect-world.sh` / `restore-world.sh` | ضغط/استعادة العالم |
| `scripts/setup-secrets.sh` | إعداد الأسرار من سطر الأوامر بـ `gh` |
| `templates/` | قوالب `server.properties`، قائمة البلجنات، `ops.json.example` |
| `docker-compose.yml` | 🖥️ نفس السيرفر محليًا (جهازك أو VPS) — بديل دائم |

---

## ⚡ البدء السريع (٥ دقائق)

### 1) حساب playit.gg (مجاني)
1. سجّل في <https://playit.gg> عبر GitHub/Discord.
2. من **Setup Wizard → Docker** أنشئ **Secret Key** وانسخه.
3. من **Tunnels → Add Tunnel**: النوع **Minecraft Java**، الوجهة `127.0.0.1:25565`، ثم احفظ.
   ستحصل على عنوان ثابت مثل `tiger-42.joinmc.link`.

### 2) أضف السرّ إلى المستودع
**Settings → Secrets and variables → Actions → New repository secret**
الاسم: `PLAYIT_SECRET` — القيمة: مفتاح playit.

أو من سطر الأوامر:

```bash
gh secret set PLAYIT_SECRET --repo <user>/<repo> --body '<secret-key>'
```

### 3) شغّل السيرفر
**Actions → Minecraft Server → Run workflow**

اختر: المدة (5–330 دقيقة) • حسابات أصلية فقط (true/false) • عدد اللاعبين • حفظ العالم.

### 4) انضم
بعد ~2–3 دقائق سيظهر في **Summary**:

```
## 🎮 السيرفر جاهز
عنوان الانضمام: tiger-42.joinmc.link
```

في لعبة Minecraft **Java Edition 26.3** → Multiplayer → Add Server → الصق العنوان.

---

## 🧠 مميزات ما تقدّمه هذه النسخة

| الميزة | التفصيل |
|---|---|
| **بدون استضافة** | يعمل على runners مجانية لـ GitHub (public repo: 4 vCPU / 16GB RAM) |
| **Paper 1.21.3** | أسرع سيرفر PaperMC، متوافق مع بلجنات Bukkit/Spigot، مع Java 21 |
| **كل إصدارات العملاء** | ViaVersion + ViaBackwards + ViaRewind: يدخل من 1.7 حتى أحدث نسخة |
| **سلسلة تشغيلات** | عند انتهاء المدة يبدأ تشغيل جديد **بنفس العالم** تلقائيًا (حتى 8 جلسات ≈ 40 ساعة) |
| **مساحة قرص 32GB** | حذف أدوات الـ runner غير المستخدمة لتحرير ~30GB قبل التشغيل |
| **نفق playit.gg** | عنوان ثابت يدخل منه اللاعبون، دون فتح منافذ في الراوتر |
| **إيقاف آمن** | `save-all flush` ثم `stop` قبل كل إغلاق — لا تلف للعالم |
| **حفظ العالم** | العالم يُضغط ويُرفع كـ artifact (7 أيام)، وتستعيده في التشغيل القادم |
| **إعادة تشغيل تلقائي** | لو انهار السيرفر يعيد نفسه حتى 3 مرات + كشف التعليق |
| **مراقبة لحظية** | السجل يُبَث مباشرة في صفحة Actions، وملخّص كل 5 دقائق (`list`) |
| **تحكّم عن بُعد** | إيقاف/تمديد من GitHub بدون لمس الـ runner (`Server Control`) |
| **جدولة يومية** | يشغّل نفسه كل يوم من الساعة 8 إلى 23 (قابلة للتغيير) |
| **بلجنات تلقائية** | `spark` + `ViaVersion`/`ViaBackwards` افتراضيًا، وتضيف غيرها بسطر واحد |
| **أوامر RCON** | التواصل الآمن مع السيرفر بدل كتابة stdin يدويًا |
| **إعدادات محسّنة** | Aikar's JVM flags + `view-distance` و`simulation-distance` موزونة |
| **نسخة محلية** | `docker-compose.yml` لتشغيله 24/7 على جهازك بنفس الإعدادات |

---

## 🔧 المواصفات التقنية

| العنصر | القيمة |
|---|---|
| إصدار اللعبة | Minecraft Java **1.21.3** (قابل للتغيير عبر `MC_VERSION`) |
| نوع السيرفر | **Paper** (أو `PURPUR` / `VANILLA`) |
| Java | **Temurin 21** — يُختار تلقائيًا حسب نسخة اللعبة (1.21.x→21، 26.x→25، 1.17–1.20.4→17) |
| الذاكرة | **10G** افتراضيًا (`MEMORY`) مع Aikar flags + ضبط إضافي للذاكرة الكبيرة |
| المعالج | 4 vCPU (runner عام) |
| القرص | **~32GB حرة** بعد تنظيف أدوات الـ runner (الهدف مضبوط في `FREE_DISK_GB`) |
| الرؤية/المحاكاة | `view-distance=7` و`simulation-distance=5` (موزونة للأداء) |
| المنفذ الداخلي | `25565` — و`25575` لـ RCON (داخلي فقط) |
| المدة | جلسة واحدة حتى 330 دقيقة، وسلسلة تلقائية حتى **8 جلسات** (`MAX_CHAIN`) |
| التخزين | مؤقّت لكل تشغيل → العالم/الحفظ عبر artifacts |
| الترخيص | سكربتات هذا المستودع: MIT • Paper: GPL-3.0 |

> 🧮 **لماذا 330 دقيقة وليس 24/7؟** لأن GitHub يفرض حدًا أقصى ~6 ساعات للتشغيل الواحد.
> لذلك أضفنا **السلسلة**: عند الإغلاق يبدأ تشغيل جديد تلقائيًا بنفس العالم (حتى 8 جلسات ≈ 40 ساعة
> متصلة)، وتُوقفها بإلغاء التشغيلات القادمة أو من `Server Control` بـ action=`stop`.
> للحصول على سيرفر دائم بلا انقطاع استخدم `docker-compose.yml` على جهازك أو VPS مجاني
> (Oracle Cloud Free Tier مثلًا) — نفس الملفات تعمل حرفيًا.

### 🔑 ما هو «السر» `PLAYIT_SECRET`؟
هو **مفتاح وكيل (Agent Key)** من playit.gg — سلسلة عشوائية تشبه `7f3a…c91d` (حوالي 32 حرفًا).
وظيفته أن برنامج النفق على الـ runner يُعرّف نفسه لحسابك في playit.gg، فيعرف إلى أي عنوان
(`tiger-42.joinmc.link`) يوجّه الزوّار. هو **ليس** عنوان السيرفر ولا كلمة مرور ماين كرافت.

* **من أين تجلبه؟** playit.gg → تسجيل الدخول → Setup Wizard → **Docker** → انسخ **Secret Key**.
* **أين تضعه؟** Settings → Secrets and variables → Actions → New repository secret → الاسم
  `PLAYIT_SECRET` (أو `gh secret set PLAYIT_SECRET --body '...'`).
* **لماذا لا أستطيع إنشاءه لك؟** لأنه مرتبط بحساب playit.gg الخاص بك، ومشاركته في محادثة =
  تسريب مفتاح. أنشئه بنفسك ولا تضعه في أي ملف داخل المستودع (`secrets` فقط).

---

## 🎛️ التحكّم والجدولة

`Server Control` workflow يعمل تلقائيًا **كل 30 دقيقة** ويقرأ متغيّرات المستودع
(Settings → Secrets and variables → Actions → **Variables**):

| المتغيّر | الافتراضي | الوظيفة |
|---|---|---|
| `TIMER_ENABLED` | `false` | تفعيل التشغيل المجدول |
| `TIMER_TZ` | `Africa/Algiers` | المنطقة الزمنية |
| `TIMER_START_HOUR` | `8` | ساعة البدء اليومي |
| `TIMER_STOP_HOUR` | `23` | لا يبدأ تشغيل جديد بعد هذه الساعة |
| `TIMER_MAX_MINUTES` | `330` | إلغاء قسري للتشغيلات الأطول |
| `TIMER_DURATION` | `300` | مدة كل تشغيل |
| `TIMER_ONLINE_MODE` | `true` | حسابات أصلية فقط |
| `TIMER_MAX_PLAYERS` | `10` | عدد اللاعبين |

الإجراءات اليدوية من **Actions → Server Control → Run workflow**:

| action | النتيجة |
|---|---|
| `status` | يطبع حالة السيرفر الحالية (يعمل؟ منذ متى؟) |
| `start` | يشغّل تشغيلًا جديدًا بالمدة المحددة |
| `stop` | إغلاق آمن خلال ~دقيقة (يحفظ العالم) |
| `extend` | يمدّد الجلسة الحالية 120 دقيقة |

يمكنك عمل كل ذلك بدون الجدولة: شغّل `minecraft.yml` يدويًا، وأوقف/مدّد من `Server Control`.

---

## 💾 حفظ العالم واستعادته

* عند انتهاء كل تشغيل تُضغط العوالم (`world`, `world_nether`, `world_the_end`) في
  artifact باسم `world-<run-id>`. مدة الاحتفاظ: 7 أيام.
* للتشغيل القادم بنفس العالم: **Run workflow** ← خانة `restore_world_artifact`
  ← اكتب `world-<الرقم السابق>`.
* لتنزيله على جهازك: صفحة التشغيل ← قسم **Artifacts**.

> ⚠️ العالم **لا يُحفظ تلقائيًا في المستودع** (لتجنّب تضخّم Git). الـ artifacts هي الوسيلة.

---

## 🧩 إضافة بلجنات

عدّل `templates/plugins.txt`:

```text
modrinth:spark
modrinth:viaversion
modrinth:luckperms
modrinth:essentialsx
url:https://example.com/plugin.jar
```

* `modrinth:<slug>` → أحدث إصدار متوافق مع Paper (يُختار تلقائيًا حسب نسخة السيرفر).
* لو البلجن لا يدعم النسخة، يُتجاهل مع تحذير واضح في السجل.

**قائمة مختارة تعمل على Paper 26.x**: `spark` (أداء) • `ViaVersion`/`ViaBackwards` (دعم إصدارات
عملاء مختلفة) • `Chunky` (توليد مسبق للعالم) • `LuckPerms` (صلاحيات) • `EssentialsX` (أوامر
اللاعبين) • `WorldGuard`/`WorldEdit` (حماية) • `Geyser`+`Floodgate` (دخول عملاء Bedrock — يحتاج
منفذ UDP إضافيًا، غير مدعوم عبر النفق TCP افتراضيًا).

---

## 🖥️ تشغيله على جهازك / VPS (دائم)

```bash
cp .env.example .env          # املأ PLAYIT_SECRET
docker compose up -d          # السيرفر + النفق
docker compose logs -f minecraft
```

* البيانات في `./data` — احتفظ بها كما هي، والعالم يستمر بين التشغيلات.
* أوقف: `docker compose down` (انتظار حتى 60 ثانية لحفظ العالم).
* على VPS مجاني (Oracle/Google) يمكنك أيضًا الاستغناء عن النفق وفتح منفذ 25565 مباشرة.

---

## 🩺 حلّ المشكلات

| المشكلة | السبب المحتمل | الحل |
|---|---|---|
| `السر PLAYIT_SECRET غير مضاف` | Secret مفقود | أضفه ثم أعد التشغيل |
| لا يظهر عنوان في الـ Summary | النفق لم يبدأ / لا يوجد tunnel في playit | تحقّق من `Tunnels` في playit.gg، وادخل `playit.gg/account/tunnels` |
| `UnsupportedClassVersionError` | Java أقدم من 25 | لا تغيّر `JAVA_VERSION`؛ Paper 26.x يحتاج 25 |
| فشل تنزيل Paper | نسخة غير متاحة | جرّب `26.2` أو `MC_VERSION: 1.21.11` (Java 21) |
| السيرفر يعمل لكن لا أحد يدخل | online-mode / عنوان خاطئ | استخدم العنوان بدون منفذ، وتأكد أن اللاعبين على نفس النسخة |
| `server.jar صغير جدًا` | رابط خاطئ من API | أعد التشغيل، والسكربت يجرّب قناة STABLE كبديل |
| الجلسة أُلغيت مبكرًا | تجاوز 350 دقيقة | أنقص `duration_minutes`؛ السلسلة تتكفّل بالاستمرار |
| عميل بإصدار قديم لا يدخل | نسيان بلجن الدعم | تأكد من وجود `viaversion`+`viabackwards`+`viarewind` في `plugins.txt` |
| توقف الـ tick / لاق مع 10G | ذاكرة كبيرة على 4 vCPU | أنقص `MEMORY` إلى `8G` أو أنقص `view-distance` |
| المساحة أقل من 32GB | خطوة التنظيف لم تُنفّذ | تأكد أن `free-disk-space` نجحت في السجل |
| السلسلة لا تتوقف | تشغيلات مجدولة كثيرة | ألغِ التشغيلات من Actions، أو `Server Control` بـ `stop` |

---

## 🔐 ملاحظات أمنية

* **لا تضع أسرارًا في الملفات** — استخدم Secrets دائمًا.
* `online-mode=false` يسمح بأي اسم (مناسب للاختبار فقط؛ يمنع انتحال الهوية عند `true`).
* لا تفعّل `ops` مع `online-mode=false` على سيرفر عام.
* الـ runner مؤقّت: أي شيء خارج `data/`/artifacts يُفقد عند نهاية التشغيل.

---

## 🗺️ خطوات لاحقة مقترحة

- [ ] لقطة عالم كل ساعة أثناء التشغيل (نسخ احتياطي وسط الجلسة)
- [ ] إشعار Discord/Telegram عند الجاهزية أو الانهيار
- [ ] لوحة `panel` صغيرة (mcstatus) لعرض حالة السيرفر على GitHub Pages
- [ ] دعم Bedrock عبر `Geyser` + نفق UDP
- [ ] نشر تلقائي لسجل السيرفر على GitHub Pages

---

## 📄 الترخيص

سكربتات وملفات هذا المستودع: **MIT**.
Minecraft علامة تجارية لـ Mojang Studios، وPaper جزء من PaperMC (GPL-3.0). هذا المشروع غير مرتبط بهم.
باستخدامك للسيرفر فأنت توافق على [EULA](https://aka.ms/MinecraftEULA).
