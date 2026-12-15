# 咪咪 AI 宝贝成长档案（Mimi AI Kids Growth）

一款原生 iOS（Swift / SwiftUI，最低支持 iOS 16.6，适配 iPhone 13 Pro Max）的儿童成长档案、AI 成长分析与家庭数字记忆博物馆应用。

## 核心特性
- **固定五大一级导航**：首页、成长记录、AI 成长、成长相册、我的
- **本地优先与隐私保护**：Core Data 持久化、本地文件系统原件保存、CryptoKit 加密、Keychain 密钥管理
- **AI 成长中心**：DeepSeek API 优先，预留 OpenAI 兼容接口，所有回答可追溯至真实成长记录
- **GitHub Actions macOS Runner**：自动编译、单元测试与 IPA 打包

## 构建与打包说明
- 本项目使用 XcodeGen (`ios/MimiAIKidsGrowth/project.yml`) 生成 `.xcodeproj`。
- GitHub Actions 在 `macos-15` Runner 上执行：
  1. `xcodebuild test`（iOS Simulator 单元测试）
  2. `xcodebuild archive`（Release `iphoneos` 归档）
  3. Ad-hoc 签名并打包为 `MimiAIKidsGrowth-Unsigned.ipa`（或 Ad-hoc IPA）
- **签名与安装说明**：未配置 Apple Developer 签名证书时，CI 产物为未签名 / Ad-hoc 签名 IPA，需配合 TrollStore 或自签名工具（如 AltStore / Sideloadly / 个人开发者证书重签）方可安装至真机。
