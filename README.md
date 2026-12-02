<p align="center">
  <img src="workshop_haul/assets/icons/icon_256.png" width="128" alt="WorkshopHaul">
</p>

# WorkshopHaul

免 Steam 客户端的创意工坊下载器，Windows / Linux / Android 三平台通用。

[English README](README_EN.md)

[![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20Linux%20%7C%20Android-blue)]()
[![Flutter](https://img.shields.io/badge/built%20with-Flutter-02569B?logo=flutter)]()
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Release](https://img.shields.io/github/v/release/Xamsidin/WorkshopHaul?include_prereleases)](https://github.com/Xamsidin/WorkshopHaul/releases)

## 📦 下载安装

到 [Releases 页面](https://github.com/Xamsidin/WorkshopHaul/releases/latest) 下载对应平台的文件：

| 平台 | 文件 | 使用方法 |
|------|------|----------|
| Windows | `WorkshopHaul-x86_64-Windows-Setup.exe` | 双击安装（Win10/11 64 位），自动创建快捷方式 |
| Linux | `WorkshopHaul-x86_64-Linux.AppImage` | `chmod +x` 后双击运行 |
| Android | `WorkshopHaul-arm64-v8a-Android.apk` | 传到手机安装，需允许"未知来源"（Android 5.0+） |

Android 架构选择：现代手机用 `arm64-v8a`，老设备用 `armeabi-v7a`，模拟器用 `x86_64`。

> 桌面端只有 64 位（x86_64）：Flutter 官方不提供 32 位 Windows / Linux 桌面构建，因此无法出 x86 版本。

## 🚀 使用说明

### 1. 搜游戏 AppID
输入游戏名（支持中英文），显示游戏图标、名称、AppID，点击自动填入下载页。

### 2. 解析创意工坊 URL
支持多种格式：
- `https://steamcommunity.com/sharedfiles/filedetails/?id=XXX`
- `https://steamcommunity.com/workshop/filedetails/?id=XXX`
- `https://steamcommunity.com/app/APPID/workshop/`
- 纯 WorkshopID 数字
- `AppID,WorkshopID` 格式

### 3. 下载物品
直接调用 Steam Web API 下载，无需安装 Steam / SteamCMD，带实时进度和日志。

### 4. 下载历史
按游戏分组，显示预览图、时间、大小，支持重新下载和删除记录，本地存储最多 100 条。

## 🛠 从源码构建

环境要求：Flutter 3.24.5+，Dart 3.5.4+

```bash
git clone https://github.com/Xamsidin/WorkshopHaul.git
cd WorkshopHaul/workshop_haul
flutter pub get

# Linux（需要 clang cmake ninja-build libgtk-3-dev）
flutter build linux --release

# Windows（需要 Visual Studio 2022 C++ 桌面开发）
flutter build windows --release

# Android（需要 Android SDK + Java 17）
flutter build apk --release --split-per-abi
```

Push 到 main 分支会自动触发 GitHub Actions 构建三平台并发布 Release。

<details>
<summary>📁 项目结构</summary>

```
workshop_haul/
├── lib/
│   ├── main.dart                 # 应用入口
│   ├── screens/                  # 界面（搜游戏 / 下载 / 历史）
│   ├── services/                 # Steam API + 历史记录存储
│   └── utils/theme.dart          # 主题配置
├── assets/icons/                 # 应用图标
├── android/                      # Android 平台
├── linux/                        # Linux 平台
└── windows/                      # Windows 平台
```
</details>

## ⚠️ 注意事项

- 需要能访问 Steam API，国内用户可能需要代理
- 部分物品需要 Steam 账号登录才能下载（桌面端支持登录，手机端仅支持公开物品），私人物品无法下载
- 下载的文件是 Steam 原始格式（.vpk/.zip 等），手机上下载后一般需传到电脑使用
- 大文件（>500MB）移动端可能下载失败

## ⚖️ 免责声明

本应用完全由 AI 自动生成。

本工具仅供个人学习与备份已购内容使用。通过本工具下载的内容版权归原作者及 Valve 所有，请勿用于二次分发或商业用途。使用者应自行遵守 Steam 订阅者协议及当地法律法规，因使用本工具产生的任何后果由使用者自行承担。本项目与 Valve 无任何关联。

## 🐛 问题反馈

到 [Issues](https://github.com/Xamsidin/WorkshopHaul/issues) 提交 bug 或功能建议，有模板可填。

如果这个项目对你有帮助，欢迎点个 Star ⭐

## 📄 许可证

[MIT License](LICENSE)

## 🙏 致谢

- Flutter 团队 - 跨平台框架
- Valve - Steam Web API
