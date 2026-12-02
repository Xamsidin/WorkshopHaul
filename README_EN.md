<p align="center">
  <img src="workshop_haul/assets/icons/icon_256.png" width="128" alt="WorkshopHaul">
</p>

# WorkshopHaul

A Steam Workshop downloader without the Steam client. Works on Windows, Linux and Android.

[![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20Linux%20%7C%20Android-blue)]()
[![Flutter](https://img.shields.io/badge/built%20with-Flutter-02569B?logo=flutter)]()
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Release](https://img.shields.io/github/v/release/Xamsidin/WorkshopHaul?include_prereleases)](https://github.com/Xamsidin/WorkshopHaul/releases)

[中文 README](README.md)

## 📦 Download

Grab the file for your platform from the [Releases page](https://github.com/Xamsidin/WorkshopHaul/releases/latest):

| Platform | File | How to use |
|----------|------|------------|
| Windows | `WorkshopHaul-x86_64-Windows-Setup.exe` | Double-click to install (Win10/11 64-bit). A shortcut is created automatically. |
| Linux | `WorkshopHaul-x86_64-Linux.AppImage` | `chmod +x` then run. |
| Android | `WorkshopHaul-arm64-v8a-Android.apk` | Copy to your phone and install (enable "Unknown sources"). Android 5.0+ |

Android architecture pick: modern phones → `arm64-v8a`, old devices → `armeabi-v7a`, emulators → `x86_64`.

> Desktop builds are **64-bit only** (x86_64). Flutter does not provide 32-bit Windows/Linux desktop builds, so no x86 versions exist.

## 🚀 Usage

### 1. Search games by AppID
Type the game name (Chinese and English supported). Shows the game icon, name and AppID — tap any row to auto-fill the download tab.

### 2. Parse Workshop URLs
Many formats recognized:
- `https://steamcommunity.com/sharedfiles/filedetails/?id=XXX`
- `https://steamcommunity.com/workshop/filedetails/?id=XXX`
- `https://steamcommunity.com/app/APPID/workshop/`
- A raw WorkshopID number
- `AppID,WorkshopID` format

### 3. Download items
Direct Steam Web API download — no Steam client or SteamCMD needed. Real-time progress and logs are shown.

### 4. Download history
Grouped by game, with preview thumbnails, timestamp and file size. Supports re-download and delete. Stored locally.

## 🛠 Build from source

Requirements: Flutter 3.24.5+, Dart 3.5.4+

```bash
git clone https://github.com/Xamsidin/WorkshopHaul.git
cd WorkshopHaul/workshop_haul
flutter pub get

# Linux (needs clang cmake ninja-build libgtk-3-dev libwebkit2gtk-4.1-dev)
flutter build linux --release

# Windows (needs Visual Studio 2022 C++ Desktop workload)
flutter build windows --release

# Android (needs Android SDK + Java 17)
flutter build apk --release --split-per-abi
```

Pushing to `main` triggers GitHub Actions to build all three platforms and publish a Release.

<details>
<summary>📁 Project structure</summary>

```
workshop_haul/
├── lib/
│   ├── main.dart                 # Entry point
│   ├── screens/                  # UI (Search / Download / Me)
│   ├── services/                 # Steam API + history storage
│   └── utils/theme.dart          # Theme
├── assets/icons/                 # App icons
├── android/                      # Android platform
├── linux/                        # Linux platform
└── windows/                      # Windows platform
```
</details>

## ⚠️ Notes

- You need access to Steam API. A proxy may be required from China.
- Some items require a Steam account login (desktop and Android both support login). Private items cannot be downloaded.
- Downloads are in Steam's raw format (.vpk, .zip, etc.). On Android you'll generally want to copy them to a PC afterwards.
- Large files (>500 MB) may fail on mobile.

## ⚖️ Disclaimer

This app is generated entirely by AI.

This tool is for personal learning and backing up content you have already purchased. Downloaded content belongs to its original authors and Valve — do not redistribute or use it commercially. Users are responsible for complying with the Steam Subscriber Agreement and local laws. This project is not affiliated with Valve.

## 🐛 Feedback

File bugs and feature requests at [Issues](https://github.com/Xamsidin/WorkshopHaul/issues). Templates are provided.

If this project helped you, consider giving it a Star ⭐

## 📄 License

[MIT License](LICENSE)

## 🙏 Credits

- Flutter team — cross-platform framework
- Valve — Steam Web API
