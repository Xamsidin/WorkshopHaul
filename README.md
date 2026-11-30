# WorkshopHaul

Steam 创意工坊下载器 - 真正的跨平台应用

![WorkshopHaul](workshop_haul/assets/icons/app_icon.png)

## ✨ 特点

- 🎨 **三平台 UI 完全一致** - Flutter 自绘引擎，Windows/Linux/Android 像素级一致
- 📦 **一套代码** - Dart 编写，无平台特定代码
- 🎯 **功能完整** - 搜游戏、解析 URL、下载、历史记录
- 🌙 **暗色主题** - 护眼的深色配色方案
- 🖼 **游戏图标** - 自动加载 Steam 商店图标
- 📱 **响应式布局** - 适配手机/平板/桌面

## 📦 下载

### Windows
- 文件: `WorkshopHaul-Windows.zip`
- 解压后运行 `workshop_haul.exe`
- 支持 Windows 10/11 (64位)

### Linux
- 文件: `WorkshopHaul-x86_64.AppImage`
- `chmod +x WorkshopHaul-x86_64.AppImage`
- 双击运行或 `./WorkshopHaul-x86_64.AppImage`
- 支持 Ubuntu 20.04+ / Fedora 35+ / Arch 等

### Android
- 文件: `app-arm64-v8a-release.apk` (推荐)
- 允许"未知来源"安装
- 支持 Android 5.0+ (API 21+)
- 另有 armeabi-v7a (老设备) 和 x86_64 (模拟器)

## 🚀 功能

### 1. 搜游戏 AppID
- 输入游戏名（支持中英文）
- 显示游戏图标、名称、AppID
- 免费游戏标记
- 点击自动填入下载页

### 2. 解析创意工坊 URL
支持多种格式：
- `https://steamcommunity.com/sharedfiles/filedetails/?id=XXX`
- `https://steamcommunity.com/workshop/filedetails/?id=XXX`
- `https://steamcommunity.com/app/APPID/workshop/`
- 纯 WorkshopID 数字
- `AppID,WorkshopID` 格式

### 3. 下载物品
- 直接调用 Steam Web API
- 无需 SteamCMD（桌面版可选）
- 实时进度显示
- 下载日志查看

### 4. 下载历史
- 按游戏分组显示
- 物品预览图
- 下载时间、文件大小
- 重新下载 / 删除记录
- 本地存储（最多 100 条）

## 🛠 从源码构建

### 环境要求
- Flutter 3.24.5+
- Dart 3.5.4+
- Linux: clang, cmake, ninja-build, libgtk-3-dev
- Windows: Visual Studio 2022 (C++ 桌面开发)
- Android: Android SDK, Java 17

### 构建步骤

```bash
# 克隆仓库
git clone <repo-url>
cd workshop_haul

# 安装依赖
flutter pub get

# Linux
flutter build linux --release

# Windows
flutter build windows --release

# Android
flutter build apk --release --split-per-abi
```

### GitHub Actions 自动构建

Push 代码后自动构建三平台，在 Actions 页面下载构建产物。

## 📁 项目结构

```
workshop_haul/
├── lib/
│   ├── main.dart                 # 应用入口
│   ├── screens/                  # 界面
│   │   ├── home_screen.dart      # 主界面 (Tab 导航)
│   │   ├── search_tab.dart       # 搜游戏
│   │   ├── download_tab.dart     # 下载
│   │   └── history_tab.dart      # 历史
│   ├── services/                 # 业务逻辑
│   │   ├── steam_service.dart    # Steam API
│   │   └── history_service.dart  # 历史记录
│   └── utils/
│       └── theme.dart            # 主题配置 (三平台一致)
├── assets/
│   └── icons/                    # 应用图标
├── android/                      # Android 平台
├── linux/                        # Linux 平台
└── windows/                      # Windows 平台
```

## 🎨 UI 设计

三平台完全一致的暗色主题：

- **主背景**: `#1E1E2E` (深蓝灰)
- **卡片背景**: `#313244`
- **主色调**: `#31748F` (青蓝)
- **高亮色**: `#89B4FA` (亮蓝)
- **文字**: `#CDD6F4` (浅灰)
- **成功**: `#A6E3A1` (绿色)
- **错误**: `#F38BA8` (红色)

## ⚠️ 注意事项

### 网络要求
- 需要能访问 Steam API
- 国内用户可能需要代理/VPN

### 下载限制
- 部分物品需要 Steam 账号登录
- 私人物品无法下载
- 大文件 (>500MB) 移动端可能失败

### 文件格式
- 下载的是 Steam 原始格式 (.vpk/.zip 等)
- 手机上下载后需要传到电脑使用

## 📄 许可证

MIT License

## 🙏 致谢

- Flutter 团队 - 跨平台框架
- Valve - Steam Web API
- 图标设计 - 用户定制
