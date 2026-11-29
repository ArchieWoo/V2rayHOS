# 第三方组件与许可证

本仓库包含的 App 代码采用 MIT（见 `LICENSE`）。以下组件以源码或预编译二进制形式
随项目分发，使用时必须遵守它们各自的许可证。

## 1. Xray-core

- 项目：https://github.com/XTLS/Xray-core
- 许可证：**Mozilla Public License 2.0 (MPL-2.0)**
- 用途：代理协议核心（VMess / VLESS / Reality / Trojan / Shadowsocks 等）。
- 说明：`libxray.so` 中包含 Xray-core 的编译产物。MPL-2.0 是文件级 copyleft：
  如果你修改了 Xray-core 的源文件并分发二进制，需要公开被修改文件的源码。
  本仓库未修改 Xray-core 业务代码；只通过 `libXray` 的 CGo 接口调用。
- 源码获取：https://github.com/XTLS/Xray-core

## 2. libXray

- 项目：https://github.com/XTLS/libXray
- 许可证：**MIT**
- 用途：把 Xray-core 封装成移动端可用的 CGo 共享库。
- 说明：本仓库的 `libxray.so` 导出了 `CGoSetTunFd`、`CGoRunXrayFromJSON`、
  `CGoStopXray`、`CGoPing` 等符号。

## 3. gVisor

- 项目：https://github.com/google/gvisor
- 许可证：**Apache License 2.0**
- 用途：Xray TUN 入站的用户态 TCP/IP 栈。
- 修改说明：为了让 HarmonyOS VPN fd 可用，构建时对
  `pkg/tcpip/link/fdbased/endpoint.go` 的 `isSocketFD` 做了 patch：
  HarmonyOS VPN fd 可能拒绝 `Fstat`，因此强制走非 socket 的 `Readv` 路径。
  该 patch 在 `scripts/build_libxray_ohos.sh` 中可见。
- 源码获取：https://github.com/google/gvisor

## 4. Go runtime

- 项目：https://go.dev/
- 许可证：**BSD 3-Clause**
- 用途：编译 `libxray.so` 的运行时。

## 5. HarmonyOS SDK / HMS

- HarmonyOS SDK、Network Kit、Scan Kit、DevEco Studio 等版权归华为所有。
- 使用本仓库构建 App 需要遵守华为开发者协议和 HarmonyOS 应用签名政策。
- 本仓库不包含华为的 SDK 文件或签名私钥。

## 6. 图标

- App 图标为原创 SVG/PNG，采用 MIT 许可（与 App 代码一致）。
- 不包含 Xray / V2Ray / 华为的官方 Logo，也不代表与这些项目有官方关联。

## 7. 免责声明

本项目是通用的代理客户端，不提供任何代理服务器或节点。用户需自行准备合法合规的
服务器与网络环境，并遵守所在地法律法规和网络服务提供商的政策。作者不对使用本软件
造成的任何后果负责。
