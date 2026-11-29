# 安装指南（HarmonyOS 7 真机）

> 目标：在自己的手机上安装并跑通 V2rayHOS。
> 需要：一台 Windows 电脑、DevEco Studio、数据线、开启了开发者模式的手机。

## 1. 手机准备

1. 设置 → 关于手机 → 连续点击“版本号”7 次，进入开发者模式。
2. 设置 → 系统和更新 → 开发人员选项 → 打开 **USB 调试**。
3. 用数据线连接电脑，手机弹“是否允许 USB 调试” → 允许。
4. 保持手机解锁（锁屏状态下 `aa start` 会失败）。

检查连接：

```powershell
$hdc = "C:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe"
& $hdc list targets
```

看到设备序列号（`list targets` 输出的那一行）即可。

## 2. 电脑准备

1. 安装 DevEco Studio（建议 6.1.1 或更高）。
2. 安装 HarmonyOS SDK（DevEco 首次启动会引导）。
3. 打开本项目根目录（`V2rayHOS`）。

## 3. 生成你自己的签名

**这一步不能跳过。** 别人的 debug 签名绑定的是别人的设备 UDID，不能给你用。

1. DevEco Studio → `File` → `Project Structure` → `Signing Configs`。
2. 勾选 **Automatically generate signature**。
3. 登录你的华为开发者账号。
4. 保持手机连接，DevEco 会自动生成 `.p12` / `.p7b` / `.cer` 并写入
   `build-profile.json5`。
5. 不要把这个 `build-profile.json5` 提交到公开仓库。

## 4. 构建 + 安装

推荐一键脚本：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1
```

脚本会：

- 调 hvigor 编译；
- 检查 HAP 里是否有 `libxray.so` / `libv2rayhoscore.so`；
- 检查设备是否连接；
- `hdc install -r`；
- 启动 App。

手动命令：

```powershell
$env:DEVECO_SDK_HOME = "C:\Program Files\Huawei\DevEco Studio\sdk"
node "C:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.js" `
  --mode module -p product=default -p buildMode=debug assembleHap --no-daemon

& "C:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe" `
  install -r .\entry\build\default\outputs\default\entry-default-signed.hap
```

## 5. 首次运行

1. 桌面打开 V2rayHOS。
2. 扫码 / 手动 / 订阅导入一个节点。
3. 点 **Start**。
4. 系统弹 “V2rayHOS 想要创建 VPN 连接” → **允许**。
5. 状态栏应出现 VPN 图标；App 显示“VPN 已连接（系统 VPN + 扩展心跳正常）”。
6. 打开浏览器访问一个需要代理的站点。

## 6. 更新 / 卸载

- 更新：重新构建后 `hdc install -r <hap>`，数据会保留。
- 卸载：`hdc uninstall com.v2ray.hos`，或长按图标 → 卸载。

## 7. 常见安装问题

| 现象 | 原因 | 解决 |
| --- | --- | --- |
| `hdc list targets` 为空 | 没开 USB 调试 / 没授权 / 线只充电 | 换线、重新授权、打开调试 |
| `install failed` / 签名错误 | 用了别人的 debug HAP；profile 的 UDID 不匹配 | 用你自己的 DevEco 自动签名重新构建 |
| `Failed to start ability ... screen is locked` | 手机锁屏 | 解锁后重试 |
| 首次 Start 没反应 | 没点系统 VPN 授权框 | 看手机屏幕，点“允许”；App 会等待 25 秒 |
| `2203002 VPN exist already` | 系统里已有其他 VPN | 先断开其他 VPN；本 App 也会先尝试 stop |
| `2203001 VPN creation denied` | 当前是子用户/访客/受限用户 | 切换到机主用户 |
| 浏览器打不开 | 节点不可用 / 未授权 / 其他 VPN | 看 `docs/error-codes.md`，先点“网络测试” |

更多错误码：`docs/error-codes.md`。
