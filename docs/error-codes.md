# V2rayHOS 错误码与常见错误说明

> 适用：HarmonyOS 7 / API 26，V2rayHOS `com.v2ray.hos`
> App 内：运行日志卡片 → “错误码”按钮可直接查看常用错误码；支持中文/English。
> 日志位置（真机，需有读取权限或用 App 内日志面板）：
> - 运行事件：`/data/app/el2/100/base/com.v2ray.hos/haps/entry/files/v2rayhos-diagnostics.jsonl`
> - Xray 错误：`/data/app/el2/100/base/com.v2ray.hos/haps/entry/files/xray-error.log`
> - 状态：`v2rayhos-status.json`、心跳：`v2rayhos-heartbeat.txt`

---

## 1. VPN 扩展错误码（`create` / `destroy` / `protect` / `generateVpnId`）

| 错误码 | 官方含义 | 通俗解释 | 处理建议 |
| --- | --- | --- | --- |
| 401 | Parameter error | 参数格式错误 | 检查 `VpnConfig` 字段，尤其是地址、路由、MTU |
| 2200001 | Invalid parameter value | 参数值不合法 | 检查 TUN IP、前缀、路由、DNS、MTU 范围（576–1500） |
| 2200002 | Operation failed. Cannot connect to service | 连不上系统 VPN 服务 | 系统 VPN 服务异常；重启手机或稍后重试 |
| 2200003 | System internal error | 系统内部错误 | 重启手机；仍失败看 hilog 中 `netmanager` 日志 |
| 2203001 | VPN creation denied, please check the user type | 当前用户类型不允许创建 VPN | 切换到机主/管理员用户；子用户、访客、受限用户通常不行 |
| 2203002 | VPN exist already, please execute destroy first | 已有 VPN，先销毁 | 先断开系统里其他 VPN（含 v2rayNG 等），或在 App 里先 Stop 再 Start。本 App 启动前会自动尝试 stop 一次 |
| 2203004 | Invalid socket file descriptor | `protect()` 的 socket fd 无效 | 仅影响按 socket 保护的场景；本 App 用 `protectProcessNet()`，遇到可忽略 |
| 19900001 | Invalid parameter value | `vpnId` 参数无效 | 使用 `generateVpnId()` 生成，或改用不带 vpnId 的旧模式 |
| 19900002 | System internal error | 系统内部错误 | 重启手机后重试 |

> 说明：本 App 的 VPN 配置采用 **IPv4-only、TUN IP `172.19.0.1/30`、MTU 1500、路由接口名留空**。
> 这些值在 HarmonyOS 7 真机已验证；不要改回 `vpn-tun` 固定接口名。

---

## 2. Ability / 启动扩展错误码（`startVpnExtensionAbility` / `stopVpnExtensionAbility`）

| 错误码 | 官方含义 | 通俗解释 | 处理建议 |
| --- | --- | --- | --- |
| 401 | Invalid parameter | Want 参数不合法 | 检查 `bundleName`、`abilityName` |
| 16000001 | The specified ability does not exist | 找不到 VPN 扩展 Ability | 检查 `module.json5` 中 `VpnEntryAbility` 的 `srcEntry`/名称 |
| 16000002 | Incorrect ability type | Ability 类型不对 | 扩展必须声明 `"type": "vpn"` |
| 16000006 | Cross-user operations are not allowed | 跨用户操作 | 用同一个用户启动 App |
| 16000008 | The crowdtesting application expires | 众测应用过期 | 重新签名/安装正式包 |
| 16000011 | The context does not exist | 上下文不存在 | App 进程可能已退出；重新打开 App |
| 16000050 | Internal error | 系统内部错误 | 重启手机或重新安装 |
| 16200001 | The caller has been released | 调用方已释放 | 重新打开 App 后再点 Start |

> 首次启动会弹系统 VPN 授权框；**不点“允许”，扩展不会真正启动**。
> 本 App 会等待最多 25 秒，并在日志里提示“等待授权”。

---

## 3. 网络请求 / 订阅错误码（NetStack / libcurl）

HarmonyOS 的 `http` 模块错误码通常是 `2300000 + libcurl 错误码`，下表是常见值：

| 错误码 | 含义 | 处理建议 |
| --- | --- | --- |
| 2300028 | 请求超时（timeout） | 检查网络；订阅地址是否可达；必要时先不连 VPN 再导入 |
| 2300047 | 重定向次数过多（too many redirects） | 检查订阅地址是否被多次跳转；换直链 |
| 2300063 | 响应体超过大小限制（file size exceeded） | 订阅内容过大；检查地址是否返回了网页/错误页 |
| 2300006 | 无法解析主机（Couldn't resolve host） | DNS/网络问题；检查域名拼写 |
| 2300007 | 无法连接（Couldn't connect） | 端口/防火墙/服务器未启动 |
| 2300035 | SSL 连接错误 | 证书/时间/中间人问题 |
| 2300037 | 无法读取本地文件 | 一般不会在订阅出现 |
| 2300045 | 写入失败 | 一般不会在订阅出现 |

> 订阅导入失败时，App 会显示 `HTTP 状态码`（如 404、403、502）或上面这类错误码。
> x-ui/3X-UI 的订阅地址通常形如 `http(s)://面板地址:端口/sub/xxxx`，注意不要漏掉 token。

---

## 4. 本 App 自己的错误/日志文案

| 文案 | 含义 | 处理建议 |
| --- | --- | --- |
| `未找到待启动的节点配置（filesDir/v2rayhos-pending.json）` | UI 没有成功写入启动配置，或扩展读不到同一个沙箱文件 | 重新选节点再 Start；确认 App 未被强制停止 |
| `VPN TUN fd 无效: -1` | 系统 `create()` 没返回有效 fd | 看前面的 2203xxx/2200xxx；重启手机；先断开其他 VPN |
| `libXray unavailable: dlopen ...` | `libxray.so` 没打进 HAP 或加载失败 | 检查 HAP `libs/arm64-v8a/libxray.so`；不要用 GOOS=linux 重建 |
| `libXray unavailable: required CGo symbols missing` | `.so` 导出符号不对 | 用本仓库 prebuilt；检查 `CGoSetTunFd`/`CGoRunXrayFromJSON`/`CGoStopXray`/`CGoPing` |
| `libXray run returned null` | Xray 启动函数返回空 | 看 `xray-error.log`；多半是配置/节点问题 |
| `libXray response: {"success":true}` | 正常返回 | 成功 |
| `Xray already stopped.` | 停止时本来就没运行 | 正常，可忽略 |
| `VPN start ignored: already starting.` | 鸿蒙同时回调 onCreate/onRequest | 本版本已修复为“忽略重复请求”，不会再 destroy 正在启动的会话 |
| `Process network protect skipped ...` | `protectProcessNet()` 调用失败 | 节点 IP 排除路由会兜底；若反复出现，重启手机 |
| `Cannot read property protectProcessNet of null` | 旧版本 onRequest 竞态把连接置空 | 本版本已修复；如仍出现请贴日志 |
| `系统当前有其他 VPN 连接（不是本 App）` | 系统里有别的 VPN 在跑 | 先在系统设置/其他 App 里断开 |
| `系统已无 VPN，状态已纠正` | 打开 App 时发现系统实际没有 VPN，修正了过期状态 | 正常；点 Start 重新连接 |
| `VPN 已连接（系统 VPN + 扩展心跳正常）` | 系统 VPN + 扩展心跳都正常 | 正常 |
| `VPN 已连接（系统 VPN 已确认）` | 系统有 VPN，但扩展心跳暂未更新 | 一般正常；若浏览器不能上网，Stop 后重新 Start |
| `订阅里没有可用节点（检查 Reality 是否缺少 pbk 公钥）` | 订阅解析到节点但不可用 | 让 x-ui 节点带上 `pbk`；或改用 VLESS/Vmess 正常节点 |
| `订阅内容里没有识别到 vmess/vless/trojan/ss 节点` | 订阅返回的是网页/错误页/不支持的格式 | 浏览器打开订阅地址确认返回 Base64 或节点列表 |
| `节点不可达（超时）` | TCP 连不上节点 | 节点没开、端口错、被墙、手机网络问题 |
| `网络不可用（HTTP xxx）` | 通过网络测试地址失败 | 未连 VPN 时正常；连了 VPN 还失败看 Xray 日志 |

---

## 5. Xray / libXray 常见错误

这些通常出现在 `xray-error.log` 或 `libXray response` 的 `error` 字段里：

| 关键字 | 含义 | 处理建议 |
| --- | --- | --- |
| `load config: ...` | Xray 配置 JSON 不合法 | 检查节点字段；Reality 必须有 `pbk`；不要手改 outbound JSON |
| `start: ...` | Xray 启动失败 | 看后面的具体原因 |
| `failed to dial ...` | 连不上代理服务器 | 节点地址/端口/网络；看是否被墙 |
| `tls: handshake failure` | TLS 握手失败 | SNI/Host/证书；检查 `sni`、`host` |
| `REALITY: ...` | Reality 校验失败 | `pbk`、`sid`、`sni`、`fp` 是否和服务器一致 |
| `address already in use` | 端口被占用（本地模式常见） | VPN TUN 模式一般不会出现；本地 SOCKS 端口换一个 |
| `context deadline exceeded` / `timeout` | 超时 | 节点/网络问题 |
| `EOF` / `connection reset` | 连接被重置 | 节点被墙/服务器异常 |
| `no route to host` | 没有路由 | 网络切换后重连；必要时 Stop/Start |

---

## 6. 真机排查顺序（建议）

1. 看 App 内“运行日志”，先确认最后一条是成功还是失败。
2. 看系统状态栏是否有 **VPN 钥匙图标**。
3. 看 App 状态是否显示“系统 VPN 已连接”。
4. 若显示已连接但浏览器没网：
   - 点“网络测试”，看是否 `网络正常，延迟 xxx ms`；
   - 看 `xray-error.log`；
   - Stop → Start；
   - 确认节点在别的客户端（如电脑 v2rayNG）能通。
5. 若启动就失败：
   - 记录错误码（2203xxx / 1600xxxx / 2300xxx）；
   - 按上表处理；
   - 仍失败把 `v2rayhos-diagnostics.jsonl` 最后 30 行发出来。

---

## 7. 已验证结论（2026-11-28）

- 设备：HUAWEI Pura 80 Pro Max / SCA-AL00，HarmonyOS 7.0.0.111，API 26。
- 节点：VMess TCP，`<服务器地址>:<端口>`（已脱敏）。
- 结果：系统 VPN 图标出现，App 内网络测试返回 HTTP 204，**手机浏览器可访问 Google**。
- 启动日志无 `onRequest` 误清理；`protectProcessNet` 创建前后均成功；`tunFd=32`；Xray 启动成功。
