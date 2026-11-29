# 开源与发布方案（HarmonyOS VPN 客户端）

> 结论先说：
> 1. **不要依赖华为应用市场上架**。VPN / 代理类 App 审核非常严，大概率不允许。
> 2. **最可靠的分发方式是开源源码 + 每位用户用自己的 DevEco 自动签名构建**。
> 3. Debug 签名 profile 绑定设备 UDID，你签好的 HAP 别人通常装不上。
> 4. 公开仓库前必须清理签名配置、构建产物、崩溃 dump 和 git 历史。

---

## 1. 为什么别人装不上你给的 HAP

当前 `build-profile.json5` 使用的是 DevEco 自动生成的 **debug 签名**。
`.p7b` profile 里包含：

```json
"type": "debug",
"debug-info": {
  "device-ids": ["...", "...", "...", "..."],
  "device-id-type": "udid"
}
```

这 4 个 UDID 通常是开发者自己的设备。把 HAP 发给别人，系统会因
profile/UDID 不匹配或签名校验失败而拒绝安装。

**可行的选择：**

| 方式 | 是否适合公开分发 | 说明 |
| --- | --- | --- |
| 源码 + 用户自己自动签名 | ✅ 推荐 | 每人用自己的华为账号/设备生成 debug profile |
| 你签好的 debug HAP | ❌ | 只适合你自己的设备 |
| Release 证书 + release profile | ⚠️ | 需要 AppGallery Connect/企业资质；VPN 类可能被拒 |
| 企业 MDM / 内部应用 | ⚠️ | 需要企业开发者账号和资质，不适合公开 |
| AppGallery 内测/正式上架 | ⚠️ | VPN/代理类审核风险极高，不要作为唯一渠道 |
| 第三方社区分发 | ⚠️ | 注意当地法律、华为条款和签名安全 |

---

## 2. 公开仓库前必须做的事

### 2.1 删除敏感文件

当前仓库曾跟踪过以下内容，公开前请清理：

- `build-profile.json5`（含签名路径、加密后的密码）
- `.hvigor/`、`.idea/`、`oh_modules/`、`entry/build/`、`entry/.cxx/`
- `Crash_*.dmp`（可能包含内存数据，**高风险**）
- `local.properties`（本机 SDK 路径）

工作区清理（示例）：

```powershell
Remove-Item -Recurse -Force .hvigor,.idea,oh_modules,entry\build,entry\.cxx,.appanalyzer -ErrorAction SilentlyContinue
Remove-Item -Force Crash_*.dmp,local.properties -ErrorAction SilentlyContinue
```

从 git 索引移除（保留本地文件）：

```powershell
git rm -r --cached .hvigor .idea oh_modules entry/build entry/.cxx .appanalyzer
git rm --cached build-profile.json5 local.properties
git rm --cached Crash_*.dmp
```

确认 `.gitignore` 已经包含这些路径（本仓库已提供）。

### 2.2 清理 git 历史

**只从最新提交删除是不够的**：历史提交里仍然能找到旧文件。
如果这些提交曾经推送过，必须重写历史或重新建仓库。

方案 A：重新建一个干净仓库（最简单）

```powershell
# 在清理后的工作区
Remove-Item -Recurse -Force .git
git init
git add .
git commit -m "Initial open-source release"
```

方案 B：用 `git filter-repo` 删除历史中的敏感文件

```powershell
pip install git-filter-repo
git filter-repo --path build-profile.json5 --path local.properties --path-glob 'Crash_*.dmp' --invert-paths
git filter-repo --path .hvigor --path .idea --path oh_modules --path entry/build --path entry/.cxx --invert-paths
```

> 重写历史后需要 force push；所有协作者要重新 clone。

### 2.3 轮换签名材料

如果旧的 `build-profile.json5` 或 `.p7b` 曾经公开：

1. 在 DevEco 里重新生成调试签名；
2. 如使用 release/企业证书，联系华为更新/轮换；
3. 检查华为开发者账号是否有异常。

### 2.4 添加开源文件

本仓库已提供：

- `LICENSE`（MIT，App 层代码）
- `THIRD-PARTY-NOTICES.md`（Xray-core MPL-2.0、libXray MIT、gVisor Apache-2.0 等）
- `SECURITY.md`
- `README.md`
- `docs/install.md`
- `docs/error-codes.md`
- `docs/faq.md`
- `build-profile.json5.example`
- `scripts/build-install-verify.ps1`
- `scripts/install-from-release.ps1`

---

## 3. 推荐的分发流程

### 3.1 普通用户（推荐）

1. 从 GitHub/Gitee 下载源码（或 `git clone`）。
2. 安装 DevEco Studio。
3. 打开项目 → `Project Structure > Signing Configs` → 自动签名。
4. 运行 `scripts/build-install-verify.ps1`。
5. 首次启动允许 VPN 授权。

优点：不依赖应用市场；每个人用自己的签名，不受 UDID 限制。

### 3.2 有 release / 企业签名的维护者

如果你有合法的 release 证书和 profile：

1. 在 `build-profile.json5` 配置 release 签名；
2. `hvigor assembleHap -p buildMode=release`；
3. 对 HAP 做 SHA256；
4. 发布到 GitHub/Gitee Releases，附：
   - HAP
   - `SHA256SUMS.txt`
   - 版本号 / 变更日志
   - 安装说明
5. 明确说明：VPN/代理软件可能受当地法律和华为政策限制。

### 3.3 不建议的方式

- 把带你自己 debug 签名的 HAP 当作“通用安装包”发出去；
- 把 `.p12` / `.p7b` / `.cer` / 密码提交到仓库；
- 在公开 Issue 里贴真实节点、订阅 token、日志中的服务器地址；
- 用“破解/免签名/绕过审核”等描述宣传。

---

## 4. 版本与 Release 清单

每次发布：

- [ ] 更新 `AppScope/app.json5` 的 `versionCode` / `versionName`
- [ ] 更新 `CHANGELOG.md`
- [ ] 更新 `README` 截图（如有 UI 变化）
- [ ] `hvigor clean` 后重新构建，避免旧 `.so`/缓存
- [ ] 检查 HAP 含 `libs/arm64-v8a/libxray.so`
- [ ] 计算 SHA256
- [ ] 在干净设备/干净安装上做一次 Start → 浏览器验证
- [ ] 打 tag：`v1.0.0`
- [ ] 创建 GitHub/Gitee Release，上传源码 zip（可选 HAP）
- [ ] 不提交签名材料

---

## 5. 许可证合规

- Xray-core：MPL-2.0（文件级 copyleft）。分发 `libxray.so` 时保留许可证和源码链接；
  如果你修改了 Xray-core 文件，需要公开修改后的文件。
- libXray：MIT。
- gVisor：Apache-2.0。构建时对 `fdbased.isSocketFD` 做了 patch，
  `scripts/build_libxray_ohos.sh` 中保留 patch 内容和来源。
- Go runtime：BSD-3-Clause。
- 不要使用 Xray/V2Ray/华为的官方 Logo 作为自己的品牌；不要暗示官方关联。

---

## 6. 安全与隐私

- App 不包含遥测；节点配置保存在应用沙箱。
- 日志会记录服务器地址，分享前请脱敏。
- 不要提交真实节点、UUID、密码、订阅 token。
- 公开仓库建议开启：
  - Security Advisories
  - Dependabot（如适用）
  - Issue 模板（要求脱敏日志）
  - Branch protection

---

## 7. 关于华为应用市场

- VPN / 代理类应用在华为应用市场属于高风险品类，审核严格，可能直接不允许上架。
- 即使尝试上架，也需要：
  - 企业/开发者资质；
  - 隐私政策、权限说明；
  - 可能的专项审批；
  - 符合当地法律法规。
- 因此，**开源 + 自行签名安装** 是更现实的路径。
- 如果你的目标是“让朋友能用”，最实际的做法是提供：
  - 图文安装教程；
  - 一键构建脚本；
  - 常见错误码说明；
  - 不要提供“免开发者模式”的承诺。

---

## 8. 法律与合规提醒

本项目是通用代理客户端，不提供服务器或节点。请确保：

- 遵守所在地法律法规；
- 遵守网络服务提供商政策；
- 不用于未经授权的访问、攻击或规避监管；
- 不侵犯第三方商标、版权和许可证。

以上不构成法律意见；公开分发前建议咨询专业人士。
