# Security Policy

## 报告漏洞

请不要在公开 Issue 中贴出：

- 真实节点地址、UUID、密码、订阅 token；
- 你的签名证书、`.p12`、`.p7b`、密码；
- 包含个人信息的完整日志。

请通过仓库的 Security Advisory（GitHub: Security → Advisories）或私下联系维护者。

## 数据与隐私

- App 不包含统计/遥测 SDK，不上传节点或日志。
- 节点配置、订阅地址、日志保存在应用沙箱 `filesDir`。
- `v2rayhos-diagnostics.jsonl` 会记录节点服务器地址和错误信息，但不会记录 UUID/密码。
- 分享日志前请先删除服务器地址等敏感信息。

## 签名与分发

- 不要把 `build-profile.json5`、`*.p12`、`*.p7b`、`*.cer` 提交到仓库。
- Debug 签名 profile 绑定设备 UDID，不适合作为“通用安装包”分发。
- 公开仓库前请清理 git 历史中的签名配置；如果已经提交过，建议轮换签名材料。
