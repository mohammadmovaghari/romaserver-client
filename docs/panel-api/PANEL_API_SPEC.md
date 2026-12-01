# مشخصات API پنل برای اپ VPN

> این سند برای پیاده‌سازی APIهایی است که اپ کلاینت VPN از پنل صدا می‌زند.
> اپ دقیقاً همین آدرس‌ها، فیلدها و کدهای خطا را انتظار دارد؛ اسم فیلدها، نوع‌ها و کدهای HTTP را تغییر نده.
> هر جا نوشته «پیشنهاد»، مقدار قابل تغییر است؛ بقیه قرارداد است.

---

## ۰. پیش‌زمینه: صاحب پروژه چه خواسته و چه تصمیم‌هایی گرفته شده

این بخش برای این است که بدانی این API برای چه ساخته می‌شود و چرا این شکلی است.

### درخواست صاحب پروژه
صاحب پروژه یک **پنل VPN اختصاصی** دارد و می‌خواهد یک **اپ VPN اختصاصی** برای کاربرانش داشته باشد:
- کاربر در اپ **لاگین** می‌کند.
- اپ از پنل **همهٔ سرویس‌های فعال** کاربر را (چند سرور، هر کدام چند پروتکل) در یک JSON می‌گیرد.
- کاربر سرور و پروتکل را انتخاب می‌کند و با همان اپ **وصل می‌شود**.
- پنل باید بداند هر کاربر الان **لاگین است یا نه**، **چند دستگاه** می‌تواند داشته باشد، و اگر سقف **اتصال هم‌زمان** پر شد، **دستگاه بعدی نتواند وصل شود**.

### اپ از چه ساخته می‌شود
اپ فورکِ پروژهٔ متن‌باز **AmneziaVPN** است (C++ و Qt، برای اندروید، iOS، ویندوز، مک و لینوکس).
موتورهای اتصال WireGuard، AmneziaWG، OpenVPN و Xray از قبل در اپ هستند، و پارسرهای استاندارد
کانفیگ (`.conf`، `.ovpn`، لینک‌های `vless://`، `vmess://`، `trojan://`، `ss://` و JSON کامل Xray) هم آماده‌اند.
برای همین پنل باید **کانفیگ را دقیقاً به فرمت استاندارد هر پروتکل** بدهد؛ اپ خودش آن را می‌خواند.
ارتباط فعلی اپ با سرورهای خود Amnezia حذف می‌شود و اپ فقط با همین API پنل کار می‌کند.

### تصمیم‌های گرفته‌شده
| موضوع | تصمیم |
|---|---|
| پروتکل‌ها | WireGuard، AmneziaWG، OpenVPN، و Xray (VLESS، Trojan، VMess، Shadowsocks) |
| کنار گذاشته شده | IKEv2، L2TP و Cisco (اپ روی موبایل پشتیبانی نمی‌کند یا ارزش کار ندارد) |
| روش ورود | نام کاربری و رمز، **و** اسکن کیو‌آر (کد یک‌بارمصرف). روی دسکتاپ که دوربین ندارد، کد تایپ می‌شود |
| حذف از اپ | نصب پروتکل روی سرور از داخل اپ (SSH) و ایمپورت دستی کانفیگ؛ همه‌چیز فقط از پنل می‌آید |
| کانفیگ | برای **هر دستگاه جدا** (کلید/UUID/پسورد/گواهی جدا) تا خروج یک دستگاه بقیه را خراب نکند |
| سقف دستگاه | `max_devices`: تعداد دستگاه‌های لاگین |
| سقف اتصال هم‌زمان | `max_concurrent`: نسخهٔ **ساده**، فقط بر اساس سشن‌هایی که اپ گزارش می‌دهد (start / heartbeat / stop). کنترل سخت‌گیرانه از روی وضعیت واقعی سرورهای VPN فعلاً لازم نیست |
| پنل در دسترس نیست | قابل تنظیم از پنل با `allow_connect_when_api_unreachable` |
| فیلترینگ | کاربران احتمالاً پشت فیلترینگ هستند؛ API چند آدرس پشتیبان دارد و بهتر است پشت CDN و جدا از دامنهٔ سرورهای VPN باشد |

### سمت اپ چه کار می‌کند (برای اینکه رفتار پنل را درست بسازی)
- موقع باز شدن: `/app/config`، بعد اگر لاگین است `/servers` و `/account`.
- `access_token` منقضی → یک بار `/auth/refresh`؛ اگر باز `401` بود → کاربر را به صفحهٔ ورود می‌برد.
- قبل از اتصال: `/sessions/start`؛ در حالت وصل هر ۶۰ ثانیه heartbeat؛ موقع قطع `stop`.
- `403 subscription_expired` در هر جا → پیام «اشتراک تمام شده» و قطع اتصال.
- اگر سروری از `/servers` حذف شد، اپ هم پاکش می‌کند.
- کانفیگ‌های آخرین `/servers` در اپ ذخیره می‌شوند؛ اگر پنل موقتاً در دسترس نبود، اپ با همان‌ها کار می‌کند.

### کار تو
APIهای این سند را در پنل پیاده کن، به همراه تغییرات دیتابیس (بخش ۳)، ساخت/ابطال کانفیگ روی سرورهای VPN (بخش ۷)
و صفحه‌های مدیریتی بخش ۸. اگر پنل از قبل بخشی از این‌ها را دارد (کاربر، اشتراک، ساخت کانفیگ)، همان را استفاده کن
و فقط خروجی را با این قرارداد یکی کن. در پایان چک‌لیست بخش ۱۰ را اجرا کن.

---

## ۱. خلاصهٔ کار

اپ VPN کاربر را با **نام کاربری/رمز** یا **کد کیو‌آر** لاگین می‌کند، از پنل لیست سرورها و کانفیگ هر پروتکل را می‌گیرد و با آن‌ها وصل می‌شود. پنل باید:

1. کاربر و دستگاه‌هایش را احراز هویت و مدیریت کند (سقف تعداد دستگاه لاگین).
2. برای **هر دستگاه** کانفیگ جداگانهٔ هر پروتکل روی هر سرور را بسازد و برگرداند.
3. تعداد **اتصال هم‌زمان** را کنترل کند (سقف دستگاه‌های وصل در یک لحظه).
4. وضعیت لاگین/آنلاین بودن هر دستگاه را ثبت کند تا ادمین ببیند.

پروتکل‌هایی که اپ پشتیبانی می‌کند:
`wireguard`، `amneziawg`، `openvpn`، `vless`، `vmess`، `trojan`، `shadowsocks`

---

## ۲. قراردادهای کلی

| مورد | مقدار |
|---|---|
| پروتکل | فقط HTTPS |
| آدرس پایه | `https://<api-domain>/v1` (همهٔ مسیرهای زیر نسبت به این هستند) |
| فرمت | `Content-Type: application/json; charset=utf-8` در درخواست و پاسخ |
| احراز هویت | هدر `Authorization: Bearer <access_token>` برای APIهای «توکن‌دار» |
| زبان | اپ هدر `Accept-Language` (`fa` یا `en`) می‌فرستد. فیلد `message` خطاها را به همان زبان برگردان؛ اپ آن را مستقیم به کاربر نشان می‌دهد |
| زمان | همهٔ تاریخ‌ها ISO 8601 با UTC، مثل `2026-12-22T00:00:00Z` |
| حجم | همهٔ اعداد حجم به **بایت** و integer |
| شناسه‌ها | همه string هستند، حتی اگر در دیتابیس عدد باشند |
| CORS | لازم نیست (کلاینت اپ نیتیو است) |

### فرمت یکسان همهٔ خطاها

```json
{
  "error": {
    "code": "invalid_credentials",
    "message": "نام کاربری یا رمز اشتباه است"
  }
}
```

بعضی خطاها فیلد اضافه در سطح ریشه دارند (مثلاً `devices` یا `active_sessions`) که در هر API گفته شده.

### جدول کامل کدهای خطا

| HTTP | `code` | کی |
|---|---|---|
| 400 | `invalid_request` | بدنهٔ درخواست ناقص یا فیلد نامعتبر |
| 400 | `invalid_code` | کد کیو‌آر وجود ندارد |
| 401 | `invalid_credentials` | نام کاربری یا رمز غلط |
| 401 | `invalid_refresh_token` | refresh token نامعتبر، منقضی یا باطل‌شده |
| 401 | `unauthorized` | access token ندارد، منقضی یا دستگاه خارج شده |
| 403 | `account_disabled` | ادمین کاربر را غیرفعال کرده |
| 403 | `subscription_expired` | تاریخ اشتراک گذشته |
| 403 | `traffic_exhausted` | حجم تمام شده |
| 404 | `device_not_found` | دستگاه برای این کاربر نیست |
| 404 | `session_not_found` | سشن منقضی یا حذف شده |
| 409 | `device_limit_reached` | سقف دستگاه لاگین پر است |
| 409 | `concurrent_limit_reached` | سقف اتصال هم‌زمان پر است |
| 410 | `code_expired` | کد کیو‌آر منقضی شده |
| 410 | `code_already_used` | کد کیو‌آر قبلاً استفاده شده |
| 429 | `too_many_attempts` | تلاش زیاد برای ورود |
| 503 | `maintenance` | پنل در حالت تعمیر |
| 500 | `internal_error` | خطای داخلی |

---

## ۳. مدل دیتابیس (حداقل لازم)

اگر جدول کاربر/اشتراک از قبل در پنل هست، فقط فیلدهای کم را اضافه کن.

```sql
-- کاربر (احتمالاً موجود است)
users (
  id                 PK,
  username           UNIQUE NOT NULL,
  password_hash      NOT NULL,          -- bcrypt / argon2، هرگز رمز خام
  status             NOT NULL,          -- active | disabled
  plan_name          NULL,
  expires_at         NULL,              -- NULL = بدون محدودیت زمانی
  traffic_used_bytes BIGINT DEFAULT 0,
  traffic_limit_bytes BIGINT NULL,      -- NULL = نامحدود
  max_devices        INT NOT NULL DEFAULT 3,
  max_concurrent     INT NOT NULL DEFAULT 2
)

-- دستگاه‌های لاگین‌شده
devices (
  id                 PK,                -- همان device.id که اپ می‌فرستد (UUID)
  user_id            FK users,
  name, platform, os_version, app_version,
  logged_in_at       NOT NULL,
  last_seen_at       NOT NULL,
  revoked_at         NULL               -- پر = خارج شده
  -- UNIQUE (user_id, id)
)

-- refresh tokenها (یک یا چند ردیف به ازای دستگاه)
refresh_tokens (
  token_hash         PK,                -- SHA-256 توکن، نه خود توکن
  device_id          FK devices,
  expires_at         NOT NULL,
  revoked_at         NULL
)

-- کدهای ورود کیو‌آر
login_codes (
  code               PK,                -- بدون خط تیره، حروف بزرگ
  user_id            FK users,
  expires_at         NOT NULL,
  used_at            NULL
)

-- سرورهای VPN
vpn_servers (
  id                 PK,                -- مثل "de-fra-1"
  name               NOT NULL,          -- "آلمان - فرانکفورت"
  country_code       CHAR(2) NOT NULL,  -- ISO 3166-1 alpha-2، مثل "DE"
  city               NULL,
  host               NOT NULL,          -- دامنه یا IP عمومی
  sort_order         INT DEFAULT 0,
  is_recommended     BOOL DEFAULT false,
  is_active          BOOL DEFAULT true
)

-- پروتکل‌های هر سرور
vpn_services (
  id                 PK,                -- مثل "de-fra-1-awg"
  server_id          FK vpn_servers,
  protocol           NOT NULL,          -- wireguard|amneziawg|openvpn|vless|vmess|trojan|shadowsocks
  title              NOT NULL,          -- "AmneziaWG"، "VLESS Reality"
  format             NOT NULL,          -- wg-quick|ovpn|uri|xray-json
  is_default         BOOL DEFAULT false,-- حداکثر یکی در هر سرور
  settings           JSON               -- پارامترهای سرور: پورت، کلید عمومی، پارامترهای AWG، SNI، ...
)

-- دسترسی کاربر به سرورها (اگر همه به همه دسترسی دارند، لازم نیست)
user_servers (user_id, server_id)

-- کانفیگ صادرشده برای هر دستگاه روی هر سرویس
device_configs (
  device_id          FK devices,
  service_id         FK vpn_services,
  config             TEXT NOT NULL,     -- متن نهایی که در /servers برمی‌گردد
  credentials        JSON,              -- کلید خصوصی/UUID/پسورد/CN برای ابطال روی سرور
  created_at, revoked_at NULL,
  PRIMARY KEY (device_id, service_id)
)

-- سشن‌های اتصال هم‌زمان
sessions (
  id                 PK,                -- مثل "s_8f2a91"
  user_id            FK users,
  device_id          FK devices,
  server_id, service_id,
  started_at         NOT NULL,
  last_heartbeat_at  NOT NULL
)

-- تنظیمات عمومی اپ (یک ردیف یا فایل کانفیگ)
app_settings (
  min_app_version, latest_app_version,
  android_url, windows_url, linux_url, ios_url, release_notes,
  api_endpoints JSON,                   -- لیست آدرس‌های پایه
  maintenance_enabled BOOL, maintenance_message,
  allow_connect_when_api_unreachable BOOL DEFAULT true,
  support_telegram, support_email, support_website,
  terms_url, privacy_url
)
```

---

## ۴. توکن‌ها

| | پیشنهاد |
|---|---|
| `access_token` | JWT امضاشده (HS256 یا RS256) با `sub = user_id`، `did = device_id`، `exp` ۱ ساعت |
| `refresh_token` | رشتهٔ تصادفی ۳۲ بایتی (base64url)، فقط hash آن در دیتابیس، عمر ۹۰ روز |

قوانین اجباری:
- در هر درخواست توکن‌دار: اگر توکن نامعتبر/منقضی است، یا `devices.revoked_at` پر است → `401 unauthorized`.
  (یعنی حتی JWT معتبر هم بعد از خروج دستگاه رد شود؛ چک `revoked_at` لازم است.)
- در هر درخواست توکن‌دار: `devices.last_seen_at = now` (می‌شود حداکثر هر ۱ دقیقه یک بار نوشت).
- **Rotation:** هر `/auth/refresh` یک جفت جدید می‌دهد و refresh token قبلی را باطل می‌کند.

---

## ۵. APIها

| # | متد و مسیر | توکن |
|---|---|---|
| 1 | `GET /app/config` | ندارد |
| 2 | `POST /auth/login` | ندارد |
| 3 | `POST /auth/qr` | ندارد |
| 4 | `POST /auth/refresh` | ندارد |
| 5 | `POST /auth/logout` | دارد |
| 6 | `GET /account` | دارد |
| 7 | `GET /servers` | دارد |
| 8 | `GET /devices` | دارد |
| 9 | `DELETE /devices/{device_id}` | دارد |
| 10 | `POST /sessions/start` | دارد |
| 11 | `POST /sessions/{session_id}/heartbeat` | دارد |
| 12 | `POST /sessions/{session_id}/stop` | دارد |

---

### ۵.۱ `GET /app/config`

اپ هر بار که باز می‌شود صدا می‌زند. بدون توکن.

**پاسخ `200`:**
```json
{
  "min_app_version": "1.0.0",
  "latest_app_version": "1.2.0",
  "update": {
    "android_url": "https://dl.example.com/app-1.2.0.apk",
    "windows_url": "https://dl.example.com/app-1.2.0.exe",
    "linux_url": null,
    "ios_url": null,
    "release_notes": "رفع اشکال اتصال"
  },
  "api_endpoints": [
    "https://api1.example.com/v1",
    "https://api2.example.net/v1"
  ],
  "maintenance": { "enabled": false, "message": "" },
  "sessions": { "allow_connect_when_api_unreachable": true },
  "support": {
    "telegram": "https://t.me/support",
    "email": "support@example.com",
    "website": "https://example.com"
  },
  "terms_url": "https://example.com/terms",
  "privacy_url": "https://example.com/privacy"
}
```

| فیلد | توضیح |
|---|---|
| `min_app_version` | اپ قدیمی‌تر از این، کاربر را مجبور به آپدیت می‌کند |
| `api_endpoints` | اپ اگر آدرس فعلی جواب نداد، بعدی را امتحان می‌کند. حداقل یکی |
| `maintenance.enabled` | `true` → اپ `message` را نشان می‌دهد |
| `sessions.allow_connect_when_api_unreachable` | اگر `/sessions/start` به هیچ آدرسی نرسید: `true` = وصل شو، `false` = وصل نشو |

---

### ۵.۲ `POST /auth/login`

**درخواست:**
```json
{
  "username": "ali",
  "password": "secret",
  "device": {
    "id": "c1b7e0b2-5d1e-4a6f-9a77-2f3c0e1d9b10",
    "name": "Samsung S23",
    "platform": "android",
    "os_version": "14",
    "app_version": "1.0.0"
  },
  "replace_device_id": null
}
```

| فیلد | الزامی | توضیح |
|---|---|---|
| `device.id` | بله | UUID که اپ یک بار می‌سازد و ثابت نگه می‌دارد |
| `device.platform` | بله | `android` \| `ios` \| `windows` \| `macos` \| `linux` |
| `replace_device_id` | خیر | بعد از `409 device_limit_reached`، کاربر یک دستگاه را انتخاب می‌کند تا خارج شود و این دستگاه جایش بیاید |

**منطق (به همین ترتیب):**
1. rate limit: بیش از ۵ تلاش ناموفق برای یک `username` یا یک IP در ۱۵ دقیقه → `429 too_many_attempts`.
2. کاربر نیست یا رمز غلط → `401 invalid_credentials` (پیام یکسان برای هر دو).
3. `status = disabled` → `403 account_disabled`؛ `expires_at < now` → `403 subscription_expired`؛ حجم تمام → `403 traffic_exhausted`.
4. اگر `replace_device_id` آمده و متعلق به همین کاربر است → آن دستگاه را **خارج کن** (بخش ۶).
5. اگر `device.id` قبلاً برای همین کاربر ثبت شده و `revoked_at` خالی است → همان رکورد را به‌روز کن (name، versions) و برو مرحلهٔ ۷. لاگین دوبارهٔ همان دستگاه، دستگاه جدید حساب **نمی‌شود**.
6. تعداد دستگاه‌های فعال (`revoked_at IS NULL`) ≥ `max_devices` → `409 device_limit_reached`.
   اگر رکورد قدیمیِ revoked با همین `device.id` هست، آن را دوباره فعال کن (`revoked_at = NULL`، `logged_in_at = now`)؛ وگرنه ردیف جدید بساز.
7. توکن‌ها را بساز و برگردان.

**پاسخ `200`:**
```json
{
  "access_token": "eyJhbGciOi...",
  "refresh_token": "q9X2...",
  "expires_in": 3600,
  "user": { "id": "123", "username": "ali" }
}
```

**پاسخ `409 device_limit_reached`:**
```json
{
  "error": { "code": "device_limit_reached", "message": "حداکثر ۳ دستگاه مجاز است" },
  "devices": [
    {
      "id": "a1...", "name": "iPhone 15", "platform": "ios", "app_version": "1.0.0",
      "is_current": false, "is_online": true, "connected_server_id": "de-fra-1",
      "logged_in_at": "2026-11-01T10:00:00Z", "last_seen_at": "2026-11-22T09:59:00Z"
    }
  ]
}
```
(ساختار هر دستگاه همان ساختار `GET /devices` است.)

---

### ۵.۳ `POST /auth/qr`

پنل در پنل کاربری/ادمین یک **کد یک‌بارمصرف** می‌سازد و به شکل کیو‌آر نشان می‌دهد.

**ساخت کد (سمت پنل، اپ صدا نمی‌زند):**
- طول حداقل ۱۲ کاراکتر تصادفی امن (CSPRNG) از `A-Z0-9` (بدون `O`، `0`، `I`، `1` برای خوانایی پیشنهاد می‌شود).
- انقضا: ۱۰ دقیقه. یک‌بارمصرف.
- با ساخت کد جدید برای یک کاربر، کدهای استفاده‌نشدهٔ قبلی‌اش را باطل کن.
- محتوای کیو‌آر دقیقاً: `romavpn://login?code=7F3A9K2DQX81`
  (`romavpn` موقت است تا اسم نهایی اپ؛ قابل تنظیم نگه دار.)
- برای نمایش متنی می‌شود با خط تیره نشان داد: `7F3A-9K2D-QX81`.

**درخواست:**
```json
{
  "code": "7F3A9K2DQX81",
  "device": { "id": "...", "name": "iPhone 15", "platform": "ios", "os_version": "18.1", "app_version": "1.0.0" },
  "replace_device_id": null
}
```
اپ قبل از ارسال، خط تیره و فاصله را حذف و حروف را بزرگ می‌کند. پنل هم همین نرمال‌سازی را انجام دهد.

**منطق:**
1. rate limit: بیش از ۱۰ کد غلط از یک IP در ۱۵ دقیقه → `429`.
2. کد نیست → `400 invalid_code`؛ `used_at` پر → `410 code_already_used`؛ `expires_at < now` → `410 code_expired`.
3. کاربرِ کد را بگیر و **مراحل ۳ تا ۷ لاگین** را اجرا کن.
4. فقط اگر لاگین موفق بود، `used_at = now`. (اگر `409 device_limit_reached` شد، کد مصرف **نشود** تا کاربر با `replace_device_id` دوباره بفرستد.)

**پاسخ‌ها:** دقیقاً مثل `/auth/login`.

---

### ۵.۴ `POST /auth/refresh`

**درخواست:**
```json
{ "refresh_token": "q9X2..." }
```

**منطق:**
1. hash توکن را پیدا کن. نبود، منقضی، `revoked_at` پر، یا دستگاهش revoked → `401 invalid_refresh_token`.
2. **تشخیص سرقت:** اگر توکنی که قبلاً rotate و باطل شده دوباره استفاده شد، همهٔ refresh tokenهای آن دستگاه را باطل کن و `401` بده.
3. کاربر disabled/expired → `403` مربوط.
4. توکن فعلی را باطل کن، جفت جدید بساز.

**پاسخ `200`:** همان فرمت `/auth/login`.

---

### ۵.۵ `POST /auth/logout`

بدنه ندارد. دستگاهِ توکن را **خارج کن** (بخش ۶). پاسخ: `204` بدون بدنه.

---

### ۵.۶ `GET /account`

**پاسخ `200`:**
```json
{
  "username": "ali",
  "plan_name": "یک‌ماهه",
  "status": "active",
  "expires_at": "2026-12-22T00:00:00Z",
  "traffic": {
    "used_bytes": 16106127360,
    "limit_bytes": 53687091200
  },
  "limits": { "max_devices": 3, "max_concurrent": 2 },
  "usage": { "logged_in_devices": 3, "online_devices": 1 }
}
```

| فیلد | مقدار |
|---|---|
| `status` | `active` \| `expired` \| `disabled` \| `traffic_exhausted` |
| `expires_at` | `null` = بدون محدودیت زمانی |
| `traffic.limit_bytes` | `null` = نامحدود |
| `usage.logged_in_devices` | دستگاه‌های با `revoked_at IS NULL` |
| `usage.online_devices` | سشن‌های با `last_heartbeat_at > now - 180s` |

این API برای کاربر منقضی هم `200` برمی‌گرداند (با `status` مربوط) تا اپ وضعیت را نشان دهد؛ `403` نمی‌دهد.

---

### ۵.۷ `GET /servers` ⭐

مهم‌ترین API. لیست سرورهایی که کاربر به آن‌ها دسترسی دارد، با کانفیگ آمادهٔ هر پروتکل **مخصوص همین دستگاه**.

**درخواست:** هدر اختیاری `If-None-Match: "a8f3c2"`.

**منطق:**
1. کاربر disabled/expired/traffic_exhausted → `403` مربوط.
2. سرورهای فعال قابل دسترس کاربر را بگیر (`is_active = true`).
3. برای هر سرویس، از `device_configs` کانفیگ این دستگاه را بخوان؛ نبود → **بساز**، روی سرور VPN اعمال کن، ذخیره کن (بخش ۷).
4. `revision` = hash محتوای پاسخ (مثلاً ۸ کاراکتر اول SHA-256). در هدر `ETag` هم بفرست.
5. اگر `If-None-Match` برابر `revision` بود → `304` بدون بدنه.

**پاسخ `200`:**
```json
{
  "revision": "a8f3c2",
  "servers": [
    {
      "id": "de-fra-1",
      "name": "آلمان - فرانکفورت",
      "country_code": "DE",
      "city": "Frankfurt",
      "host": "de1.example.com",
      "sort_order": 1,
      "is_recommended": true,
      "load": 35,
      "services": [
        {
          "id": "de-fra-1-awg",
          "protocol": "amneziawg",
          "title": "AmneziaWG",
          "format": "wg-quick",
          "is_default": true,
          "config": "[Interface]\nPrivateKey = <device-private-key>\nAddress = 10.8.0.5/32\nDNS = 1.1.1.1, 1.0.0.1\nJc = 4\nJmin = 40\nJmax = 70\nS1 = 52\nS2 = 81\nH1 = 1234567891\nH2 = 1234567892\nH3 = 1234567893\nH4 = 1234567894\n\n[Peer]\nPublicKey = <server-public-key>\nPresharedKey = <psk>\nEndpoint = de1.example.com:51820\nAllowedIPs = 0.0.0.0/0, ::/0\nPersistentKeepalive = 25\n"
        },
        {
          "id": "de-fra-1-wg",
          "protocol": "wireguard",
          "title": "WireGuard",
          "format": "wg-quick",
          "is_default": false,
          "config": "[Interface]\nPrivateKey = ...\nAddress = 10.9.0.5/32\nDNS = 1.1.1.1\n\n[Peer]\nPublicKey = ...\nEndpoint = de1.example.com:51821\nAllowedIPs = 0.0.0.0/0, ::/0\nPersistentKeepalive = 25\n"
        },
        {
          "id": "de-fra-1-ovpn",
          "protocol": "openvpn",
          "title": "OpenVPN",
          "format": "ovpn",
          "is_default": false,
          "config": "client\ndev tun\nproto udp\nremote de1.example.com 1194\nresolv-retry infinite\nnobind\npersist-key\npersist-tun\nremote-cert-tls server\ncipher AES-256-GCM\nverb 3\n<ca>\n-----BEGIN CERTIFICATE-----\n...\n-----END CERTIFICATE-----\n</ca>\n<cert>\n...\n</cert>\n<key>\n...\n</key>\n<tls-crypt>\n...\n</tls-crypt>\n"
        },
        {
          "id": "de-fra-1-vless",
          "protocol": "vless",
          "title": "VLESS Reality",
          "format": "uri",
          "is_default": false,
          "config": "vless://<device-uuid>@de1.example.com:443?encryption=none&security=reality&sni=www.microsoft.com&fp=chrome&pbk=<public-key>&sid=<short-id>&type=tcp&flow=xtls-rprx-vision#DE-VLESS"
        },
        {
          "id": "de-fra-1-trojan",
          "protocol": "trojan",
          "title": "Trojan",
          "format": "uri",
          "is_default": false,
          "config": "trojan://<device-password>@de1.example.com:8443?security=tls&sni=de1.example.com&type=ws&path=%2Ftrojan#DE-Trojan"
        },
        {
          "id": "de-fra-1-vmess",
          "protocol": "vmess",
          "title": "VMess",
          "format": "uri",
          "is_default": false,
          "config": "vmess://<base64 of standard v2rayN JSON>"
        },
        {
          "id": "de-fra-1-ss",
          "protocol": "shadowsocks",
          "title": "Shadowsocks",
          "format": "uri",
          "is_default": false,
          "config": "ss://<base64url(method:password)>@de1.example.com:8388#DE-SS"
        }
      ]
    }
  ]
}
```

**قوانین فیلدها:**

| فیلد | نوع | الزامی | توضیح |
|---|---|---|---|
| `servers[].id` | string | بله | پایدار؛ عوض نشود (اپ با آن سرور انتخابی را به خاطر می‌سپارد) |
| `name` | string | بله | اسم نمایشی |
| `country_code` | string(2) | بله | ISO، حروف بزرگ. پرچم را اپ خودش نشان می‌دهد |
| `city` | string | خیر | |
| `host` | string | بله | |
| `sort_order` | int | خیر | کوچک‌تر = بالاتر |
| `is_recommended` | bool | خیر | |
| `load` | int 0..100 | خیر | |
| `services` | array | بله | حداقل یک مورد؛ سرور بدون سرویس را نفرست |
| `services[].id` | string | بله | پایدار |
| `services[].protocol` | enum | بله | یکی از ۷ پروتکل |
| `services[].format` | enum | بله | جدول پایین |
| `services[].config` | string | بله | متن کامل کانفیگ |
| `services[].is_default` | bool | خیر | حداکثر یک `true` در هر سرور |

**`format` مجاز برای هر `protocol`:**

| protocol | format | محتوا |
|---|---|---|
| `wireguard` | `wg-quick` | متن `[Interface]` / `[Peer]` |
| `amneziawg` | `wg-quick` | مثل WireGuard + پارامترهای `Jc`، `Jmin`، `Jmax`، `S1`، `S2`، `H1`..`H4` در `[Interface]` (برای AWG 2.0: `S3`، `S4`، `I1`..`I5` هم مجاز است) |
| `openvpn` | `ovpn` | فایل کامل `.ovpn` با همهٔ گواهی‌ها inline |
| `vless`، `vmess`، `trojan`، `shadowsocks` | `uri` | لینک استاندارد |
| `vless`، `vmess`، `trojan`، `shadowsocks` | `xray-json` | کانفیگ کامل کلاینت Xray (JSON با `inbounds` و `outbounds`) |

**محدودیت‌های اپ که باید رعایت شوند:**
- **OpenVPN:** دو روش احراز هویت پشتیبانی می‌شود:
  1. **فقط گواهی:** `<cert>` و `<key>` داخل فایل.
  2. **نام کاربری و رمز (قرارداد نهایی پنل):** `config` شامل یک خط `auth-user-pass` بدون فایل است و نام کاربری/رمز جدا در فیلد `auth` سرویس می‌آید: `"auth": {"username": "...", "password": "..."}` (فقط برای `format=ovpn`). اپ خودش این‌ها را به کانفیگ اضافه و رمزنگاری‌شده ذخیره می‌کند و موقع اتصال به موتور OpenVPN می‌دهد.
  - این دستورها ممنوع‌اند (اپ کانفیگ را خطرناک تشخیص می‌دهد): `up`، `down`، `tls-verify`، `ipchange`، `client-connect`، `client-disconnect`، `route-up`، `route-pre-down`، `learn-address`، `auth-user-pass-verify`.
- **لینک‌های `uri`:** ترنسپورت‌ها `tcp`، `ws`، `grpc`، `http`، `kcp`، `quic`؛ امنیت `none`، `tls`، `reality`.
  ترنسپورت **`xhttp`** در لینک پشتیبانی **نمی‌شود** → برای xhttp از `format: "xray-json"` استفاده کن.
- **Shadowsocks:** باید داخل Xray و **چندکاربره** باشد (هر دستگاه پسورد جدا)، نه shadowsocks-libev با یک پسورد مشترک.
- کانفیگ‌ها کامل و مستقل باشند؛ اپ چیزی به آن‌ها اضافه نمی‌کند.

**پایداری کانفیگ:** همان دستگاه در هر درخواست **همان** کانفیگ را بگیرد (کلید جدید نساز). کانفیگ فقط با خروج دستگاه یا تغییر تنظیمات سرور عوض می‌شود.

---

### ۵.۸ `GET /devices`

**پاسخ `200`:**
```json
{
  "devices": [
    {
      "id": "c1b7e0b2-...",
      "name": "Samsung S23",
      "platform": "android",
      "app_version": "1.0.0",
      "is_current": true,
      "is_online": true,
      "connected_server_id": "de-fra-1",
      "logged_in_at": "2026-11-20T08:00:00Z",
      "last_seen_at": "2026-11-22T10:00:00Z"
    }
  ]
}
```

| فیلد | منبع |
|---|---|
| لیست | دستگاه‌های کاربر با `revoked_at IS NULL` |
| `is_current` | `id` برابر دستگاهِ توکن |
| `is_online` | سشنی با `last_heartbeat_at > now - 180s` دارد |
| `connected_server_id` | `server_id` همان سشن، وگرنه `null` |

---

### ۵.۹ `DELETE /devices/{device_id}`

دستگاه دیگری از همین کاربر را خارج می‌کند (بخش ۶). دستگاه متعلق به کاربر نیست → `404 device_not_found`. موفق → `204`.
(حذف دستگاه فعلی با این API هم مجاز است و معادل logout است.)

---

### ۵.۱۰ `POST /sessions/start`

اپ قبل از **هر** اتصال صدا می‌زند.

**درخواست:**
```json
{ "server_id": "de-fra-1", "service_id": "de-fra-1-awg" }
```

**منطق (داخل یک تراکنش با قفل روی ردیف کاربر، تا دو درخواست هم‌زمان هر دو قبول نشوند):**
1. کاربر disabled/expired/traffic_exhausted → `403` مربوط.
2. `server_id`/`service_id` نامعتبر یا بدون دسترسی → `400 invalid_request`.
3. سشن‌های این کاربر با `last_heartbeat_at < now - 180s` را پاک کن.
4. سشن قبلی **همین دستگاه** را پاک کن (وصل شدن دوبارهٔ یک دستگاه، خودش را بلاک نکند).
5. تعداد سشن‌های باقی‌مانده ≥ `max_concurrent` → `409 concurrent_limit_reached`.
6. سشن جدید با `started_at = last_heartbeat_at = now`.

**پاسخ `200`:**
```json
{
  "session_id": "s_8f2a91",
  "heartbeat_interval_sec": 60,
  "active_sessions": 1,
  "max_concurrent": 2
}
```

**پاسخ `409`:**
```json
{
  "error": { "code": "concurrent_limit_reached", "message": "حداکثر ۲ اتصال هم‌زمان مجاز است" },
  "active_sessions": [
    {
      "device_id": "a1...",
      "device_name": "Samsung S23",
      "platform": "android",
      "server_name": "آلمان - فرانکفورت",
      "connected_since": "2026-11-22T09:10:00Z"
    }
  ]
}
```

---

### ۵.۱۱ `POST /sessions/{session_id}/heartbeat`

اپ در حالت وصل هر `heartbeat_interval_sec` ثانیه می‌فرستد. بدنه ندارد.

**منطق:**
1. سشن نیست، یا متعلق به این دستگاه نیست → `404 session_not_found`.
2. کاربر disabled/expired/traffic_exhausted → `403` مربوط (اپ قطع می‌کند).
3. `last_heartbeat_at = now` → `204`.

رفتار اپ: با `404` دوباره `/sessions/start` می‌زند؛ اگر `409` گرفت قطع می‌کند.

---

### ۵.۱۲ `POST /sessions/{session_id}/stop`

کاربر قطع کرد. سشن را پاک کن → `204`. اگر سشن نبود هم `204`.
این درخواست ممکن است هرگز نرسد؛ برای همین سشن بدون heartbeat بعد از ۱۸۰ ثانیه خودش منقضی می‌شود.

---

## ۶. عملیات «خروج دستگاه»

در `/auth/logout`، `DELETE /devices/{id}` و `replace_device_id` یکسان اجرا شود:

1. `devices.revoked_at = now`.
2. همهٔ refresh tokenهای دستگاه را باطل کن.
3. سشن‌های دستگاه را پاک کن.
4. همهٔ `device_configs` دستگاه را روی سرورهای VPN **ابطال** کن (بخش ۷) و `revoked_at` بزن.

ابطال روی سرور VPN اگر خطا داد، در صف retry بگذار؛ پاسخ API را معطل نکن.

---

## ۷. ساخت و ابطال کانفیگ روی سرورهای VPN

برای هر دستگاه × هر سرویس، **یک هویت جدا** روی سرور VPN:

| پروتکل | ساخت | ابطال | `credentials` ذخیره‌شده |
|---|---|---|---|
| WireGuard / AmneziaWG | جفت‌کلید جدید (`wg genkey`)، IP آزاد از رنج، PSK؛ افزودن peer: `wg set <if> peer <pub> preshared-key <file> allowed-ips <ip>/32` و ذخیره در کانفیگ دائمی | `wg set <if> peer <pub> remove` + آزاد کردن IP | private/public key، IP، PSK |
| VLESS / VMess | UUID جدید؛ افزودن کاربر به inbound با `email = <device_id>@<service_id>` (Xray API `HandlerService.AlterInbound` یا ویرایش کانفیگ + reload) | حذف همان کاربر | UUID، email |
| Trojan | پسورد تصادفی ۲۴ کاراکتری؛ افزودن کاربر مثل بالا | حذف کاربر | password، email |
| Shadowsocks (در Xray، چندکاربره، مثل `2022-blake3-aes-128-gcm`) | پسورد/کلید جدید؛ افزودن کاربر | حذف کاربر | password، email |
| OpenVPN (گواهی) | گواهی کلاینت با `CN = <device_id>-<service_id>` با easy-rsa | revoke و به‌روزرسانی CRL | CN |
| OpenVPN (نام کاربری و رمز) | یک نام کاربری و رمز تصادفی جدا برای هر دستگاه در سیستم احراز هویت سرور OpenVPN (مثلاً plugin یا `auth-user-pass-verify` سمت **سرور**) | غیرفعال کردن همان نام کاربری + `kill <username>` در management interface سرور | username، password |

نکته‌ها:
- اگر سرور VPN در لحظهٔ ساخت در دسترس نبود، آن سرویس را **از پاسخ `/servers` حذف کن** (کانفیگ ناقص نفرست) و بعداً دوباره تلاش کن.
- قبل از ساخت کانفیگ جدید، اگر کاربر حجم/زمان ندارد، نساز.
- تغییر تنظیمات عمومی یک سرویس (پورت، SNI، کلید سرور، پارامترهای AWG) → `device_configs` آن سرویس را بازسازی کن تا `revision` عوض شود و اپ کانفیگ جدید را بگیرد.

---

## ۸. وضعیت کاربران برای پنل ادمین

پنل ادمین برای هر کاربر این‌ها را نشان دهد:

| ستون | منبع |
|---|---|
| دستگاه‌های لاگین | `devices` با `revoked_at IS NULL` (اسم، پلتفرم، نسخهٔ اپ، زمان ورود) |
| آخرین فعالیت | `devices.last_seen_at` |
| آنلاین الان | سشن با `last_heartbeat_at > now - 180s`، همراه سرور و پروتکل |
| سقف‌ها | `max_devices`، `max_concurrent` (قابل ویرایش) |
| دکمه‌ها | «خروج دستگاه» (بخش ۶)، «ساخت کد ورود کیو‌آر» (بخش ۵.۳) |

---

## ۹. الزامات امنیتی

- رمزها فقط با bcrypt یا argon2 ذخیره شوند.
- refresh token و کد کیو‌آر با CSPRNG ساخته شوند؛ refresh token فقط به شکل hash ذخیره شود.
- مقایسهٔ توکن/کد با زمان ثابت (constant-time).
- **لاگ‌ها:** رمز، توکن، کلید خصوصی و متن کانفیگ هرگز لاگ نشوند.
- rate limit روی `/auth/login`، `/auth/qr`، `/auth/refresh`.
- API فقط روی HTTPS با گواهی معتبر.
- پیشنهاد: API پشت CDN و روی دامنه‌ای جدا از دامنهٔ سرورهای VPN، تا با فیلتر شدن یکی، دیگری کار کند.

---

## ۱۰. چک‌لیست تست قبول

**ورود**
- [ ] رمز درست → `200`؛ رمز غلط → `401 invalid_credentials`؛ کاربر ناموجود → همان `401`
- [ ] کاربر غیرفعال → `403 account_disabled`؛ منقضی → `403 subscription_expired`
- [ ] ۶ تلاش غلط پشت سر هم → `429`
- [ ] لاگین دوبارهٔ همان `device.id` → تعداد دستگاه‌ها زیاد نمی‌شود
- [ ] دستگاه چهارم با `max_devices = 3` → `409` با لیست؛ همان درخواست با `replace_device_id` → `200` و دستگاه انتخابی خارج شده

**کیو‌آر**
- [ ] کد درست → `200`؛ استفادهٔ دوباره → `410 code_already_used`
- [ ] بعد از ۱۰ دقیقه → `410 code_expired`؛ کد ساختگی → `400 invalid_code`
- [ ] `7f3a-9k2d-qx81` (کوچک با خط تیره) همان کد `7F3A9K2DQX81` حساب می‌شود
- [ ] کد با `409 device_limit_reached` مصرف نمی‌شود

**توکن**
- [ ] access token منقضی → `401 unauthorized`
- [ ] refresh → جفت جدید؛ refresh token قبلی دیگر کار نمی‌کند
- [ ] استفادهٔ دوباره از refresh token باطل‌شده → همهٔ توکن‌های آن دستگاه باطل
- [ ] بعد از logout، access token قبلی (هنوز منقضی‌نشده) → `401`

**سرورها**
- [ ] دو دستگاه یک کاربر → کلید/UUID/پسورد متفاوت
- [ ] یک دستگاه دو بار → کانفیگ یکسان
- [ ] `If-None-Match` با revision فعلی → `304`
- [ ] هر کانفیگ برگشتی واقعاً وصل می‌شود (با کلاینت رسمی هر پروتکل تست شود)
- [ ] بعد از logout، کانفیگ‌های آن دستگاه روی سرور VPN دیگر وصل نمی‌شوند

**سشن‌ها** (`max_concurrent = 2`)
- [ ] دستگاه A و B `start` → `200`؛ دستگاه C → `409` با لیست A و B
- [ ] B `stop` → C `start` → `200`
- [ ] B بدون `stop` و بدون heartbeat → بعد از ۱۸۰ ثانیه C `start` → `200`
- [ ] A دو بار پشت سر هم `start` → هر دو `200` (خودش را بلاک نمی‌کند)
- [ ] heartbeat روی سشن پاک‌شده → `404`
- [ ] دو `start` هم‌زمان از C و D وقتی یک جا خالی است → فقط یکی `200`

---

## ۱۱. خارج از محدودهٔ این نسخه

این‌ها را فعلاً پیاده نکن:
- کنترل اتصال هم‌زمان از روی وضعیت واقعی سرورهای VPN (فعلاً فقط بر اساس سشن‌های اپ)
- ثبت‌نام و خرید از داخل اپ
- API آمار اتصال (`/events`)
- پروتکل‌های IKEv2، L2TP و Cisco
