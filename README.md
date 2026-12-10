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

## 3. json-server 读写
```bash
cd mock_server && npm install && npm start
adb reverse tcp:3000 tcp:3000   # Android 真机 / 模拟器
```
iOS 真机：`flutter run --dart-define=API=http://电脑IP:3000`

`flutter create .` 之后，在 `android/app/src/main/AndroidManifest.xml` 加入：
- `<uses-permission android:name="android.permission.INTERNET"/>`（release 版需要）
- `<application>` 标签内属性 `android:usesCleartextTraffic="true"`

iOS 在 `Info.plist` 的 `NSAppTransportSecurity` 里设置 `NSAllowsArbitraryLoads` 为 true。

## 4. 다크패턴 예시 (미리 체크된 선택)
统计页 → `다크패턴 비교` 标签（并排对比），或右上角铃铛（可切换）。仅为演示，不保存、不发送、不扣费。

## 5. 已知限制
离线时删除的计划，下次联网同步后会从服务器恢复。离线时的修改以服务器为准。
