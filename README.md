<p align="center"><img src="res/icon.png" width="128" alt="SABIDESK"></p>
<h1 align="center">SABIDESK</h1>
<p align="center">کنترل از راه دور سیستم‌های خودت، فارسی و سه‌بعدی<br>Remote control for your own computers, in Persian and English</p>
<p align="center"><a href="https://github.com/sabi-karami/SABIDESK/releases/latest"><b>⬇️ دانلود / Download</b></a></p>
<p align="center"><img src="docs/sabidesk/home-fa-dark.png" width="860" alt="SABIDESK"></p>

<div dir="rtl">

## 🇮🇷 فارسی

نرم‌افزار دسترسی از راه دور برای ویندوز ۱۰ به بعد (۶۴ بیتی).

- 🎨 **ظاهر سه‌بعدی** در دو حالت تیره و روشن، کاملاً فارسی و راست‌چین یا انگلیسی
- 🏠 **سرور صابی** از همان اول فعال است و **سرور عمومی** هم با یک کلیک انتخاب می‌شود
- 🇮🇷 **سرور ایران** با یک تیک روشن و خاموش می‌شود
- 👤 **حساب کاربری** با کد دعوت: سیستم‌های ذخیره‌شده‌ات را روی هر کامپیوتری ببین
- 🔄 **به‌روزرسانی خودکار** با امضای دیجیتال، وقتی کسی وصل نیست
- 💌 **کپی شناسه و رمز** در یک سیستم و **چسباندن و اتصال** در سیستم دیگر
- 📁 انتقال فایل، 💻 ترمینال، 📷 دوربین و 🔌 تونل TCP
- 🚀 بعد از نصب همراه ویندوز بالا می‌آید، حتی پیش از ورود کاربر، و اگر از کار بیفتد دوباره راه می‌افتد

> هر کسی که رمز را داشته باشد دسترسی کامل می‌گیرد. از «تنظیمات > امنیت» می‌شود محدودش کرد.

### نصب

فایل را اجرا کن و «نصب کن» را بزن، یا بدون نصب از آن استفاده کن. نصب بی‌صدا:

</div>

```
SABIDESK-1.6.0-x64.exe --silent-install
```

<div dir="rtl">

فایل گواهی امضای کد ندارد، برای همین ممکن است SmartScreen هشدار بدهد. می‌توانی آن را با `SHA256SUMS.txt` همان نسخه مقایسه کنی.

### سرور خودت

از «تنظیمات > شبکه» نشانی و کلید سرورت را وارد کن، یا پیش از نصب نام فایل را به این شکل عوض کن:

</div>

```
SABIDESK-host=your.server.address,key=YOUR_PUBLIC_KEY,.exe
```

<div dir="rtl">

درگاه‌های TCP 21115 تا 21117 و UDP 21116 باید روی سرور باز باشند. سرویس حساب کاربری در پوشه `server` است.

</div>

## 🇬🇧 English

Remote desktop for Windows 10 and later (x64).

<p align="center"><img src="docs/sabidesk/home-en-light.png" width="860" alt="SABIDESK in English"></p>

- 🎨 **A 3D look** in dark and light, fully in Persian (right to left) or English
- 🏠 **Sabi server** by default, with the **public server** one click away
- 🇮🇷 **Iran server** behind a single tick
- 👤 **Accounts** by invite code: see your saved computers wherever you sign in
- 🔄 **Automatic updates**, signed, installed when nobody is connected
- 💌 **Copy ID and password** on one computer, **paste and connect** on the other
- 📁 Files, 💻 terminal, 📷 camera and 🔌 TCP tunnel
- 🚀 Starts with Windows, before anyone signs in, and comes back by itself after a crash

> Anyone with the password gets full access. You can limit this in Settings > Security.

### Install

Run the exe and choose Install, or use it without installing. For a silent install, see the command above. The exe is not code-signed, so SmartScreen may warn about it; compare it with `SHA256SUMS.txt` in the release.

### Your own server

Enter its address and key in Settings > Network, or rename the exe as shown above before installing. The server needs TCP 21115-21117 and UDP 21116 open. The account service is in the `server` folder.

### Build

`.github/workflows/sabidesk.yml` builds the exe, then runs, installs and crash-tests it on Windows. The design lives in `flutter/lib/sabi`.

## 📜 مجوز / Licence

[AGPL-3.0](LICENCE). Copyright notices of the original authors are kept in the source and on the app’s licences page. Vazirmatn: [OFL](flutter/assets/fonts/OFL.txt).
