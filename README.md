<div align="center">

<img src="docs/assets/icon.png" width="120" height="120" alt="V2rayHOS" />

# V2rayHOS

**在 HarmonyOS NEXT 上真实跑通的 Xray / V2Ray 客户端**<br/>
`VpnExtensionAbility` · `TUN` · `Xray-core` · `x-ui / 3X-UI`

[![License: MIT](https://img.shields.io/badge/License-MIT-22c55e.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-HarmonyOS%20NEXT-0ea5e9.svg)](#)
[![API](https://img.shields.io/badge/API-12%20~%2026-8b5cf6.svg)](#)
[![i18n](https://img.shields.io/badge/i18n-zh%20%7C%20en%20%7C%20ja%20%7C%20de%20%7C%20ko-f59e0b.svg)](#)
[![PRs](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](#)

**中文** · [English](README.en.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md)

</div>

> [!IMPORTANT]
> 本项目只提供**客户端源码**，不提供任何服务器、节点或订阅。
> 你需要自己准备合法合规的服务器，并遵守所在地法律法规与运营商政策。
>
> **本项目采用「源码开源 + 每位用户自行签名构建」的分发方式。**
> 别人签好的 debug HAP **装不到你的手机上**，原因见[签名详解](#-签名详解为什么别人的-hap-装不上)。

---

## 真机验证

| 项目 | 结果 |
| --- | --- |
| 设备 | HUAWEI Pura 80 Pro Max（HarmonyOS 7.0.0.111 / API 26） |
| 协议 | VMess / VLESS(Reality·Vision) / Trojan / Shadowsocks |
| 结果 | 状态栏出现 VPN 钥匙图标，App 内网络测试通过，手机浏览器可访问 Google |

---

## 为什么是 V2rayHOS？

HarmonyOS NEXT 没有 Android 的 `VpnService`，必须使用 `VpnExtensionAbility` + TUN 文件描述符，
再把 fd 交给 native 内核。这套链路坑非常多：接口名写错 → “已连接但不走流量”；用 `preferences`
跨进程回传 → UI 永远等不到心跳；`want.parameters` 传配置 → 低版本直接丢。

V2rayHOS 把这些坑都填平了，并给出**可复刻**的工程结构与排错文档：

- ✅ 真机验证的 TUN 数据面（IPv4-only、接口名留空、`protectProcessNet`）
- ✅ 文件通道传配置 / 回传状态，避开跨进程 `preferences`
- ✅ x-ui / 3X-UI 订阅（Base64 + 明文），单节点链接扫码导入
- ✅ 节点 IP / DNS IP 排除路由，降低回环风险
- ✅ 文件心跳 + 系统 `BEARER_VPN` 双重状态检测
- ✅ 中文 / English 应用内切换；README 支持 5 种语言

---

## 功能一览

| 分类 | 能力 |
| --- | --- |
| 全局代理 | TUN 模式，所有 App 流量经 Xray 出站 |
| 协议 | VMess、VLESS（Reality / XTLS Vision / ws / grpc / httpupgrade / xhttp）、Trojan、Shadowsocks、SOCKS、HTTP、WireGuard、Hysteria2 |
| 订阅 | x-ui / 3X-UI 订阅地址，Base64 或明文自动识别，去重与校验 Reality `pbk` |
| 导入 | 扫码 / 手动粘贴 `vmess://` `vless://` `trojan://` `ss://` 等 |
| 分流 | “局域网直连”开关：私网直连或全部走代理（用于从外网访问家庭内网） |
| 诊断 | 多站点网络测试（百度/阿里云/腾讯/Google/Cloudflare/GitHub/YouTube）、运行日志、错误码弹窗 |
| 状态 | 文件心跳 + 系统 VPN 双重确认，自动纠正“假已连接” |
| 多语言 | 应用内中文 / English；本项目文档支持 中 / 英 / 日 / 德 / 韩 |

---

## 架构

```mermaid
flowchart LR
  UI[ArkUI 页面<br/>Index.ets] -->|写 pending 配置| FS[(应用沙箱 filesDir)]
  UI -->|startVpnExtensionAbility| EXT[VpnExtensionAbility]
  EXT -->|读 pending 配置| FS
  EXT -->|protectProcessNet| NET[系统网络]
  EXT -->|create TUN| TUN[(TUN fd)]
  TUN -->|CGoSetTunFd| XRAY[Xray-core<br/>libxray.so]
  XRAY -->|出站| SRV[(你的服务器)]
  EXT -->|写 status / heartbeat| FS
  UI -->|轮询文件状态| FS
```

| 层 | 目录 | 职责 |
| --- | --- | --- |
| UI | `entry/src/main/ets/pages/` | 导入、启停、日志、网络测试、多语言 |
| 配置 | `entry/src/main/ets/core/`、`vpn/` | 分享链接解析、Xray 配置生成、VpnConfig 工厂 |
| 扩展 | `entry/src/main/ets/vpnextension/` | 读配置、建 TUN、启动 Xray、心跳与清理 |
| Native | `entry/src/main/cpp/` | NAPI 桥 + prebuilt `libxray.so` |
| 文档 | `docs/` | 安装、错误码、开源发布、FAQ、重建内核 |

---

## 环境要求

| 组件 | 版本 / 说明 |
| --- | --- |
| 手机 | HarmonyOS NEXT（API 12+），已在 API 26 真机验证 |
| 电脑 | Windows 10/11（macOS 同理，命令换路径） |
| IDE | [DevEco Studio](https://developer.huawei.com/consumer/cn/deveco-studio/) 6.1.1+ |
| SDK | HarmonyOS SDK（DevEco 首次启动会引导安装） |
| 账号 | 华为开发者账号（自动签名需要） |
| 线材 | 支持数据传输的 USB 线 |

> [!WARNING]
> 模拟器通常**没有 VPN 扩展能力**，必须用真机。

---

## 🚀 三步快速开始

```text
1. 手机开启「开发者模式」+「USB 调试」，连接电脑并授权
2. DevEco 打开项目 → Signing Configs → 勾选自动签名 → 登录华为账号
3. 运行下面的脚本，等待安装完成并在手机上点「允许」VPN
```

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1
```

脚本会自动：编译 → 检查 HAP 内 `libxray.so` / `libv2rayhoscore.so` → 检查设备 → 安装 → 启动。

---

<details>
<summary><b>📦 详细部署步骤（点击展开）</b></summary>

### 第 1 步：手机准备

1. 设置 → 关于手机 → 连续点击「版本号」7 次，进入开发者模式。
2. 设置 → 系统和更新 → 开发人员选项 → 打开 **USB 调试**。
3. 数据线连接电脑，手机弹「是否允许 USB 调试」→ **允许**。
4. 保持手机**解锁**（锁屏时启动 Ability 会失败）。

检查连接：

```powershell
$hdc = "C:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe"
& $hdc list targets
```

能列出设备即可。

### 第 2 步：安装 DevEco Studio 与 SDK

1. 下载并安装 DevEco Studio（6.1.1+）。
2. 首次启动按向导安装 HarmonyOS SDK。
3. `File → Open` 选择本项目根目录。

### 第 3 步：生成你自己的签名（关键）

1. `File → Project Structure → Signing Configs`。
2. 勾选 **Automatically generate signature**。
3. 登录你的华为开发者账号。
4. 保持手机连接，DevEco 会生成 `.p12` / `.p7b` / `.cer` 并写入 `build-profile.json5`。

> [!CAUTION]
> 生成的 `build-profile.json5` 含签名路径与加密口令，**不要公开分享**。

### 第 4 步：构建并安装

一键脚本：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1
# 安装后顺便看日志
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1 -ShowLogs
# 只构建，不安装
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1 -SkipInstall
```

手动命令：

```powershell
$env:DEVECO_SDK_HOME = "C:\Program Files\Huawei\DevEco Studio\sdk"
node "C:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.js" `
  --mode module -p product=default -p buildMode=debug assembleHap --no-daemon

& "C:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe" `
  install -r .\entry\build\default\outputs\default\entry-default-signed.hap
```

### 第 5 步：首次运行

1. 桌面打开 V2rayHOS。
2. 扫码 / 手动 / 订阅导入一个节点。
3. 点 **Start**。
4. 系统弹「V2rayHOS 想要创建 VPN 连接」→ **允许**。
5. 状态栏出现 VPN 钥匙图标，App 显示「VPN 已连接」。
6. 浏览器访问需要代理的站点验证。

### 第 6 步：更新 / 卸载

```powershell
# 更新（数据保留）
& $hdc install -r .\entry\build\default\outputs\default\entry-default-signed.hap
# 卸载
& $hdc uninstall com.v2ray.hos
```

</details>

---

<details>
<summary><b>🔑 签名详解：为什么别人的 HAP 装不上</b></summary>

### 三种签名类型

| 类型 | 用途 | 能否给别人装 | 说明 |
| --- | --- | --- | --- |
| Debug（调试） | 个人开发调试 | ❌ | `profile` 绑定设备 **UDID**，只认开发者自己的设备 |
| Release（发布） | 应用市场 / 正式分发 | ✅（需证书信任） | 需要 AppGallery Connect 与应用资质 |
| Enterprise（企业） | 企业内部 MDM | ⚠️ | 需要企业开发者资质，不适合公开 |

DevEco 勾选「Automatically generate signature」生成的是 **debug 签名**。解码 `.p7b` 可以看到：

```json
"type": "debug",
"debug-info": {
  "device-ids": ["<你的设备UDID>", "..."],
  "device-id-type": "udid"
}
```

所以：

- 你签好的 debug HAP **只能装在登记过 UDID 的设备上**。
- 把它发给朋友，系统会因 **UDID 不匹配 / 签名校验失败** 拒绝安装。
- 想真正“人人可装”，必须使用 **release 证书 + release profile**，或让每个人用自己的账号构建。

### 推荐做法（本项目的分发模型）

```text
GitHub / Gitee 源码
      │
      ├── 用户 A：DevEco 自动签名 → 装到 A 的手机
      ├── 用户 B：DevEco 自动签名 → 装到 B 的手机
      └── 用户 C：DevEco 自动签名 → 装到 C 的手机
```

每个人用自己的账号与设备生成 debug profile，天然不受 UDID 限制。

### 常见签名 / 安装报错

| 现象 | 原因 | 解决 |
| --- | --- | --- |
| `install failed` / 签名错误 | 用了别人的 debug HAP | 用你自己的 DevEco 自动签名重新构建 |
| `Failed to start ability ... screen is locked` | 手机锁屏 | 解锁后重试 |
| `2203002 VPN exist already` | 系统已有其他 VPN | 先断开其他 VPN，再 Start |
| `2203001 VPN creation denied` | 子用户 / 访客 / 受限用户 | 切换到机主用户 |
| `hdc list targets` 为空 | 没开调试 / 没授权 / 线只充电 | 换线、重新授权、打开调试 |

### 如果你有 release 证书

1. 在 `build-profile.json5` 配置 release 签名。
2. `hvigor assembleHap -p buildMode=release`。
3. 计算 `SHA256`，随 HAP 一起发布到 Releases。
4. 在 Release Notes 说明安装方式与注意事项。

</details>

---

<details>
<summary><b>🏪 为什么不能直接上架应用商店</b></summary>

VPN / 代理类应用在华为应用市场属于**高风险品类**，审核非常严格，常见原因：

1. **品类管控**：VPN、代理、翻墙类工具通常需要专项资质或直接不允许上架。
2. **合规要求**：需要企业开发者资质、隐私政策、权限最小化说明，部分地区需要专项审批。
3. **功能定性**：即使代码合法，应用商店也可能按用途拒绝，而不是按实现拒绝。
4. **分发限制**：应用市场会要求使用官方分发链路，侧载/自签名包不被视为正式渠道。

现实结论：

> **开源 + 自行签名安装，是这类工具最可行、最透明的分发方式。**

这也意味着你无法“一键安装”，必须接受：开发者模式、USB 调试、自己签名这些前置步骤。
本项目已把这条路径做到尽量简单（一键脚本 + 图文文档 + 错误码表）。

</details>

---

## 📚 文档索引

| 文档 | 内容 |
| --- | --- |
| [`docs/install.md`](docs/install.md) | 真机安装全流程 |
| [`docs/error-codes.md`](docs/error-codes.md) | VPN / Ability / NetStack / Xray 错误码 |
| [`docs/faq.md`](docs/faq.md) | 常见问题 |
| [`docs/rebuild-libxray.md`](docs/rebuild-libxray.md) | 重新构建 native 内核 |

---

## 📁 目录结构

```text
entry/                        HarmonyOS entry 模块（ArkTS + NAPI）
  src/main/ets/               UI / 解析 / Xray 配置 / VPN 扩展
  src/main/cpp/               NAPI 桥 + prebuilt libxray.so
docs/                         安装、错误码、FAQ、重建内核
scripts/                      构建 / 安装 / 校验脚本
icon-design/                  图标设计源文件
```

---

## 🙏 第三方与许可

App 层代码采用 **MIT**。第三方组件：

- **Xray-core** — MPL-2.0
- **libXray** — MIT
- **gVisor** — Apache-2.0（构建时对 `fdbased.isSocketFD` 打了补丁）
- **Go runtime** — BSD-3-Clause

完整说明见 [`THIRD-PARTY-NOTICES.md`](THIRD-PARTY-NOTICES.md)。本项目与 Xray / V2Ray / 华为**无官方关联**。

---

## ⚠️ 免责声明

本项目是通用代理客户端，**不提供任何服务器或节点**。请自行准备合法合规的服务器与网络，
遵守所在地法律法规、运营商政策和华为开发者协议。作者不对因使用本项目产生的任何后果负责。
本项目按“现状”提供，不附带任何明示或暗示担保。

---

<div align="center">

**如果这个项目帮你少踩了几个坑，欢迎 Star ⭐ / PR / 提 Issue。**

[English](README.en.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md)

</div>
