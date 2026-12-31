<p align="center"><img src="res/icon.png" width="120" alt="SABIDESK"></p>
<h1 align="center">SABIDESK</h1>
<p align="center">کنترل از راه دور سیستم‌های خودت، با ظاهری از کاشی کاشان<br>Remote control for your own computers, dressed in Kashan tilework</p>

<p align="center"><img src="docs/sabidesk/home-fa-dark.png" width="860" alt="SABIDESK home page"></p>

SABIDESK is a customised build of [RustDesk](https://github.com/rustdesk/rustdesk) 1.5.5 for Windows (x64).

[Download the latest release](https://github.com/sabi-karami/SABIDESK/releases/latest)

## What is different from RustDesk

- A new home page: connection status, ID and password in one panel, with files, terminal, camera and TCP tunnel one click away. Dark and light themes, in Persian and English.
- **Copy ID and password** on one computer, **Paste and connect** on the other.
- Once installed, it starts with Windows, before anyone signs in, and Windows restarts the service if it crashes. It keeps trying to reach the server until it is online.
- Whoever passes the password or approval check gets full permissions by default. Change this in Settings > Security.
- 60 fps and direct UDP and IPv6 connections are on by default.

## Use your own server

Without a server of your own, SABIDESK uses RustDesk's public one. To use yours, open Settings > Network, or rename the exe before installing it:

```
SABIDESK-host=your.server.address,key=YOUR_PUBLIC_KEY,.exe
```

Your server needs TCP 21115-21117 and UDP 21116 open.

## Install without questions

```
SABIDESK-1.0.0-x64.exe --silent-install
```

The exe is not code-signed, so Windows SmartScreen may warn about it. Compare it with `SHA256SUMS.txt` in the release.

## Build

`.github/workflows/sabidesk.yml` builds the exe, then runs, installs and crash-tests it on Windows. The design lives in `flutter/lib/sabi`.

## Licence

[AGPL-3.0](LICENCE), like RustDesk. RustDesk is copyright Purslane Tech Pte. Ltd. and its contributors; SABIDESK is not affiliated with them. The Vazirmatn font is under the [OFL](flutter/assets/fonts/OFL.txt).
