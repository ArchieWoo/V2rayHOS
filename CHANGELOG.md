# Changelog

## 1.0.1 — 2026-11-28

### 新增

- 多语言：默认跟随系统语言，支持中文 / English；状态卡内可手动切换（`中/EN`）。
- 多站点网络测试：百度、阿里云、腾讯、Google、Cloudflare、GitHub、YouTube，
  逐个显示延迟；连接 VPN 后反映代理链路。
- App 内“错误码”弹窗，覆盖 VPN / Ability / NetStack / 自定义错误。
- 新 App 图标：深灰圆角底 + 白/青“隧道/Portal”，512×512。
- 友好日志：成功事件不再显示 HTTP 204 等技术细节；支持“详细”开关。
- 开源脚手架：LICENSE、THIRD-PARTY-NOTICES、SECURITY、安装/开源发布/FAQ/重建
  libxray 文档、安装与开源准备脚本。

### 修复

- 日志把“7/7 可达”误判为“网络测试失败”、把“VPN connected”误判为“启动失败”。
- 网络测试失败行把站点名挤没的问题。
- 语言切换后静态文本不刷新（改为路由重载整页）。

## 1.0.0 — 2026-11-28

### 修复

- 修复 HarmonyOS 7 上 VPN 路由接口名写死 `vpn-tun` 导致“已连接但不走流量”的问题：
  路由接口名改为空字符串，由系统填当前 VPN 网卡。
- 移除 `blockedApplications`，改用 `protectProcessNet()` 保护扩展进程，避免整机不走代理。
- 修复 `onCreate` 与 `onRequest` 同时回调时误清理正在启动会话的竞态。
- 修复 VPN 配置依赖 `want.parameters` 的问题：改为 `filesDir/v2rayhos-pending.json` 传递。
- 修复跨进程状态使用 `preferences` 不可见的问题：状态/心跳全部改为文件。
- 增加系统级 VPN 网络检测（`BEARER_VPN`），打开 App 时纠正过期状态，能识别“其他 VPN 正在运行”。

### 新增

- VLESS（含 Reality / XTLS Vision / ws / grpc / httpupgrade / xhttp）、VMess、Trojan、
  Shadowsocks、SOCKS、HTTP、WireGuard、Hysteria2 分享链接解析。
- x-ui / 3X-UI 订阅导入：明文或 Base64，自动去重、校验 Reality `pbk`。
- “局域网直连”开关：默认绕过私网；关闭后私网也走代理（用于从外面访问家庭内网）。
- 节点 IP / DNS IP 排除路由，降低回环风险；代理域名启动时解析为 IPv4 并直连。
- 文件心跳 + 系统 VPN 双重状态检测。
- `docs/error-codes.md` 错误码说明。
- `scripts/build-install-verify.ps1` 一键构建/检查/安装/启动。
- 开源脚手架：`LICENSE`、`THIRD-PARTY-NOTICES.md`、`SECURITY.md`、`docs/install.md`、
  `docs/open-source-release.md`、`docs/faq.md`。

### 已验证

- HUAWEI Pura 80 Pro Max / SCA-AL00，HarmonyOS 7.0.0.111，API 26。
- VMess TCP 节点：系统 VPN 图标出现，App 内网络测试通过，手机浏览器可访问 Google。
