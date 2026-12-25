# VRC快捷

基于 **Fusion App** 制作的 VRChat 快捷入口安卓应用，主模块以 Lua 编写，源码开放。

- 当前版本：**0.0.63**（versionCode 63）
- 包名：`myapp.vrckuaijie`
- 远程公告 / 更新配置仓库：[dajieyu/vrc-kuaijie-config](https://github.com/dajieyu/vrc-kuaijie-config)

## 功能特性

- **右上角直达浏览器**：二级详情页不再内嵌网页内容，点击右上角跳转图标直接唤起系统浏览器打开对应链接，旁边提供「复制链接」图标；系统浏览器不可用时回退内置浏览器。
- **自定义代理**：设置页可配置 HTTP 代理（地址、端口、账号密码、保存、测试连接），可配合手机端 Clash 等工具使用。
- **外观主题**：跟随系统 / 浅色 / 暗色，支持主题色切换；底栏使用纯矢量 Path 图标，不依赖外部图标字体。
- **公告与更新提醒**：启动后优先拉取 GitHub / jsDelivr 远程公告，关闭公告后静默检查更新；支持本地配置覆盖远程地址。
- **下载页**：提供安卓（Google Play）、iOS（App Store）、VR（hello.vrchat.com）三大平台最新版 VRChat 安装包入口，以及 APKCombo / APKPure 等其他渠道。
- **关于页**：代注册须知、检查更新、意见反馈、MIT 许可证、免责声明、技术支持（超级小爱 / Qoder CN / WorkBuddy）。

## 目录结构

```text
.
├── src/                        # Fusion App 工程源码（可直接导入 Fusion App）
│   ├── app.json
│   ├── icon.png
│   ├── pages/main/main.lua     # 主模块全部逻辑
│   ├── pages/main/view.json
│   ├── pages/main/control.json
│   └── theme/Default_Light.json
└── release/                    # 发行包
    ├── VRC快捷_0.0.63.APK
    ├── VRC快捷_0.0.63.zip
    └── VRC快捷_0.0.63.fap
```

## 安装与二次开发

1. **直接使用**：下载 `release/VRC快捷_0.0.63.APK` 安装到安卓设备。
2. **修改源码**：在 Fusion App 中导入 `release/VRC快捷_0.0.63.fap`，或按 `src/` 目录结构新建工程，替换 `pages/main/main.lua` 后重新打包。
3. **远程公告**：公告与更新清单存放在 [vrc-kuaijie-config](https://github.com/dajieyu/vrc-kuaijie-config)。修改公告内容时递增 `notice.json` 中的 `version` 字段，老用户即可再次收到弹窗提醒；无需重新打包 App。

## 开源技术说明

| 组件 | 用途 |
| --- | --- |
| [Fusion App](https://github.com/hooray/FusionApp) | 安卓应用快速构建框架 |
| AndroLua / Lua 5.1 | 应用逻辑脚本语言 |
| [Material Design Icons](https://pictogrammers.com/library/mdi/) | 界面矢量图标路径 |
| Android WebView | 内置浏览器兜底 |
| GitHub / jsDelivr | 远程公告与更新清单分发 |

## 免责声明

本项目为个人开源作品，与 VRChat Inc. 无官方关联，不提供任何官方账号注册、代注册或账号交易服务。使用本项目产生的任何后果由使用者自行承担。

## 许可证

[MIT](./LICENSE) © 2026 dajieyu
