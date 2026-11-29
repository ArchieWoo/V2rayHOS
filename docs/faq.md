# FAQ

## 长按桌面图标没有“分享”按钮，是程序问题吗？

不是。你的 App 是 `hdc` 安装的 debug 包，系统信息里
`appProvisionType=debug`、`installSource=unknown`。HarmonyOS 桌面通常不会给这种
侧载包显示“分享”。App 内的“分享”按钮是分享节点二维码，和桌面长按菜单不是一回事。
即使桌面出现“分享”，分享出去的 debug HAP 别人也大概率装不上（UDID 绑定）。

## 为什么别人装不上我发的 HAP？

Debug 签名 profile 绑定设备 UDID。别人需要用自己的 DevEco 自动签名重新构建。
见 `docs/install.md` 和 `docs/open-source-release.md`。

## 为什么不能上华为应用市场？

VPN / 代理类 App 审核非常严，可能不允许上架。不要把应用市场作为唯一渠道。
推荐开源 + 自行签名安装。

## 支持哪些协议？

VMess、VLESS（含 Reality / XTLS Vision / ws / grpc / httpupgrade / xhttp）、
Trojan、Shadowsocks、SOCKS、HTTP、WireGuard、Hysteria2。
x-ui 常见的是 VLESS + Reality 或 VMess。

## x-ui / 3X-UI 订阅怎么用？

复制订阅地址（`http(s)://面板:端口/sub/xxxx`）→ App 点“订阅” → 粘贴 → 导入。
订阅可以是 Base64，也可以是明文节点列表。

## 为什么导入订阅后没有节点？

- 订阅地址返回的是网页/错误页（HTTP 404/403/502）；
- 节点缺少 Reality 公钥 `pbk`；
- 订阅格式不是 vmess/vless/trojan/ss。
用浏览器打开订阅地址确认返回内容，或看 App 的错误提示。

## 怎么从外面访问家里的路由器/内网？

在家里运行 x-ui（或 Xray 服务端），开放端口并做端口转发/DDNS。
手机导入该节点后，**关闭“局域网直连”**，让 `192.168.x.x` 也走家里的 x-ui。
如果只需要上外网，保持“局域网直连”开启即可。

## 状态显示“系统当前有其他 VPN 连接（不是本 App）”

系统里已经有别的 VPN 在运行（例如 v2rayNG）。先在系统设置或那个 App 里断开，
再点 Start。

## 状态显示“系统已无 VPN，状态已纠正”

打开 App 时，文件里的状态是旧的 `started`，但系统实际没有 VPN（比如重装/被系统回收）。
App 会自动纠正为未连接；点 Start 重新连接即可。

## 为什么系统 VPN 图标有，但浏览器没网？

1. 点 App 里的“网络测试”，看是否“网络正常”；
2. 看 `docs/error-codes.md` 和 App 日志；
3. Stop → Start；
4. 确认节点在电脑/其他客户端能通；
5. 检查“局域网直连”是否符合你的场景（访问家庭内网时要关闭）。

## 日志在哪里看？

App 内“运行日志”卡片；或真机文件：

```
/data/app/el2/100/base/com.v2ray.hos/haps/entry/files/v2rayhos-diagnostics.jsonl
/data/app/el2/100/base/com.v2ray.hos/haps/entry/files/xray-error.log
```

分享日志前请删除服务器地址、UUID、密码、订阅 token。

## 能不能不用电脑安装？

如果你拿到的是别人用 **release / 企业签名** 的 HAP，并且你的设备信任该证书，
可能可以。普通 debug HAP 绑定 UDID，基本不行。最稳妥仍是用 DevEco 自己签名。

## 这个项目和 Xray / V2Ray 官方有关系吗？

没有。本项目是第三方开源客户端，使用 Xray-core/libXray 作为内核，不代表官方。
