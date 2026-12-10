# 🐥 鸡 book 失 (MeetBooks v4.0 Release)

**支持 한국어 · 简体中文 · English · 日本語 四语无缝切换的极简英文原书阅读与学习 App**

## 1. 本地调试运行
```bash
flutter create .
flutter pub get
flutter run -d chrome
```

## 2. 打包为 Android 手机安装包 (APK)
```bash
flutter build apk --release
```
生成的手机安装包位于：`build/app/outputs/flutter-apk/app-release.apk`，可直接发送至 Android 手机安装运行（完全独立离线运行，无需连接电脑端服务器）。
