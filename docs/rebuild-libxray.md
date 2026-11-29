# 重新构建 libxray.so

> 一般不需要做这一步。仓库已经包含可用的
> `entry/src/main/cpp/prebuilt/arm64-v8a/libxray.so`。
> 只有升级 Xray-core / libXray 或修改 gVisor patch 时才需要。

## 为什么不能随便重建

- 必须用 **GOOS=android**，不能用 `GOOS=linux`：
  HarmonyOS 的 musl loader 会对 Linux Go 的 `initial-exec TLS` 报错，dlopen 失败。
- 必须 patch gVisor 的 `pkg/tcpip/link/fdbased/endpoint.go`
  `isSocketFD`：HarmonyOS VPN fd 可能拒绝 `Fstat`，不 patch 会导致 TUN 读失败。
- 必须用 OHOS clang / sysroot 交叉编译。
- 需要 Android `liblog` stub（Go Android runtime 会链接 `-llog`）。
- 设置 TUN fd 必须走 Go 的 `os.Setenv`（`CGoSetTunFd` 内部完成），
  只用 C `setenv` 对 Go runtime 不可见。

## 依赖

- Go 1.26.x
- DevEco Studio / HarmonyOS SDK（含 OHOS native llvm）
- Git Bash / WSL（脚本是 bash）
- 网络（拉取 libXray / Xray-core / gVisor 依赖）

## 构建

```bash
cd scripts
GOPROXY=https://proxy.golang.org,direct \
DEVECO_SDK_HOME="/c/Program Files/Huawei/DevEco Studio/sdk" \
./build_libxray_ohos.sh
```

脚本会：

1. 克隆 `XTLS/libXray`；
2. 生成 Android log stub / `liblog.a`；
3. 用 OHOS clang 以 `GOOS=android GOARCH=arm64` 编译；
4. patch gVisor `fdbased.isSocketFD` 强制走非 socket `Readv`；
5. 只导出 `CGoRunXrayFromJSON`、`CGoStopXray`、`CGoPing`、`CGoSetTunFd`；
6. 输出到 `entry/src/main/cpp/prebuilt/arm64-v8a/libxray.so`。

## 验证导出符号

```powershell
& "C:\Program Files\Huawei\DevEco Studio\sdk\default\hms\native\BiSheng\bin\llvm-nm.exe" -D `
  entry\src\main\cpp\prebuilt\arm64-v8a\libxray.so | Select-String CGo
```

期望：

```
CGoPing
CGoRunXrayFromJSON
CGoSetTunFd
CGoStopXray
```

## 替换后必须

```powershell
# 清缓存，避免 HAP 复用旧 .so
node "C:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.js" clean --no-daemon
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1
```

确认签名 HAP 中包含 `libs/arm64-v8a/libxray.so`。

## 许可证

- libXray：MIT
- Xray-core：MPL-2.0
- gVisor：Apache-2.0

如果你修改了 Xray-core/gVisor 源文件，分发二进制时需要公开修改后的源码。
详见 `THIRD-PARTY-NOTICES.md`。
