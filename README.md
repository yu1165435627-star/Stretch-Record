# BodyFlex Meter

关节角度测量工具 —— 面向拉伸师、健身教练及康复治疗师的 Flutter 本地轻量版 APP。

## 功能

- 本地账号登录 / 注册（Hive 存储）
- 拍照、选照片、视频抽帧三种图像获取方式
- 手动标记 3 点测量关节角度，支持拖动微调
- 测量记录本地持久化（图片 + 结构化数据）
- 历史记录列表 / 网格视图
- 多选对比（2 条）与趋势折线图（≥2 条）
- 客户与关节标签管理

## 环境要求

- Flutter SDK 3.x（Dart 3.12+）
- Android SDK（minSdk 21）
- 真机或模拟器（相机功能需真机）

## 运行

```bash
flutter pub get
flutter run
```

## 权限说明（Android）

- `CAMERA`：拍照测量
- `READ_MEDIA_IMAGES` / `READ_MEDIA_VIDEO`：选择相册图片与视频
- `RECORD_AUDIO`：相机插件依赖（拍摄静态图可不录音）

## 技术栈

- Flutter + Material 3
- Hive（本地数据库）
- path_provider（沙盒图片存储）
- camera / image_picker / video_player（RepaintBoundary 截帧）
- fl_chart（趋势图）

## 项目结构

```
lib/
  core/       # 主题、常量、工具、服务
  models/     # 数据模型
  views/      # 页面
  widgets/    # 可复用组件
```

## 数据存储

所有数据保存在设备本地，无需网络。测量图片存储于 App Documents 目录，元数据存储于 Hive Box。
