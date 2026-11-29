<div align="center">

<img src="docs/assets/icon.png" width="120" height="120" alt="V2rayHOS" />

# V2rayHOS

**A real, working Xray / V2Ray client for HarmonyOS NEXT**<br/>
`VpnExtensionAbility` · `TUN` · `Xray-core` · `x-ui / 3X-UI`

[![License: MIT](https://img.shields.io/badge/License-MIT-22c55e.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-HarmonyOS%20NEXT-0ea5e9.svg)](#)
[![API](https://img.shields.io/badge/API-12%20~%2026-8b5cf6.svg)](#)
[![i18n](https://img.shields.io/badge/i18n-zh%20%7C%20en%20%7C%20ja%20%7C%20de%20%7C%20ko-f59e0b.svg)](#)
[![PRs](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](#)

[中文](README.md) · **English** · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md)

</div>

> [!IMPORTANT]
> This project ships the **client source only**. No servers, nodes or subscriptions are provided.
> Bring your own legally compliant server and follow the laws and carrier policies of your region.
>
> **Distribution model: open source + every user builds with their own signing.**
> A debug HAP signed by someone else **will not install** on your phone — see [Signing](#-signing-why-someone-elses-hap-will-not-install).

---

## Verified on real hardware

| Item | Result |
| --- | --- |
| Device | HUAWEI Pura 80 Pro Max (HarmonyOS 7.0.0.111 / API 26) |
| Protocols | VMess / VLESS (Reality · Vision) / Trojan / Shadowsocks |
| Result | VPN key icon in status bar, in-app network test passes, browser reaches Google |

---

## Why V2rayHOS?

HarmonyOS NEXT has no Android-style `VpnService`. You must use `VpnExtensionAbility` + a TUN
file descriptor and hand that fd to a native core. This path is full of traps: a wrong interface
name gives “connected but no traffic”; using `preferences` across processes means the UI never
sees the heartbeat; passing config through `want.parameters` silently drops on older builds.

V2rayHOS fills these gaps and ships a **reproducible** project layout plus troubleshooting docs:

- ✅ Real-device TUN data plane (IPv4-only, empty interface name, `protectProcessNet`)
- ✅ File-based config/status channel instead of cross-process `preferences`
- ✅ x-ui / 3X-UI subscriptions (Base64 + plain text) and scannable single-node links
- ✅ Node / DNS IP exclusion routes to avoid loops
- ✅ File heartbeat + system `BEARER_VPN` dual state check
- ✅ In-app Chinese / English toggle; README in 5 languages

---

## Features

| Area | Capability |
| --- | --- |
| Global proxy | TUN mode, all app traffic goes through Xray |
| Protocols | VMess, VLESS (Reality / XTLS Vision / ws / grpc / httpupgrade / xhttp), Trojan, Shadowsocks, SOCKS, HTTP, WireGuard, Hysteria2 |
| Subscription | x-ui / 3X-UI subscription URL, auto-detect Base64 or plain text, dedupe and validate Reality `pbk` |
| Import | QR scan / paste `vmess://` `vless://` `trojan://` `ss://` etc. |
| Routing | “LAN direct” switch: bypass private nets or proxy everything (for reaching your home LAN from outside) |
| Diagnostics | Multi-site latency test (Baidu/Aliyun/Tencent/Google/Cloudflare/GitHub/YouTube), logs, error-code dialog |
| State | File heartbeat + system VPN confirmation, auto-corrects stale “connected” state |
| i18n | In-app Chinese / English; docs in zh / en / ja / de / ko |

---

## Architecture

```mermaid
flowchart LR
  UI[ArkUI pages<br/>Index.ets] -->|write pending| FS[(app sandbox filesDir)]
  UI -->|startVpnExtensionAbility| EXT[VpnExtensionAbility]
  EXT -->|read pending| FS
  EXT -->|protectProcessNet| NET[System network]
  EXT -->|create TUN| TUN[(TUN fd)]
  TUN -->|CGoSetTunFd| XRAY[Xray-core<br/>libxray.so]
  XRAY -->|outbound| SRV[(Your server)]
  EXT -->|write status / heartbeat| FS
  UI -->|poll file state| FS
```

| Layer | Path | Responsibility |
| --- | --- | --- |
| UI | `entry/src/main/ets/pages/` | Import, start/stop, logs, network test, i18n |
| Config | `entry/src/main/ets/core/`, `vpn/` | Share-link parsing, Xray config, VpnConfig factory |
| Extension | `entry/src/main/ets/vpnextension/` | Read config, create TUN, start Xray, heartbeat, cleanup |
| Native | `entry/src/main/cpp/` | NAPI bridge + prebuilt `libxray.so` |
| Docs | `docs/` | Install, error codes, open-source release, FAQ, rebuild core |

---

## Requirements

| Component | Version / Notes |
| --- | --- |
| Phone | HarmonyOS NEXT (API 12+), verified on API 26 |
| PC | Windows 10/11 (macOS works, change paths) |
| IDE | [DevEco Studio](https://developer.huawei.com/consumer/cn/deveco-studio/) 6.1.1+ |
| SDK | HarmonyOS SDK (installed by DevEco on first launch) |
| Account | Huawei developer account (needed for automatic signing) |
| Cable | USB cable that supports data transfer |

> [!WARNING]
> The emulator usually **cannot run VPN extensions**. Use a real device.

---

## 🚀 Quick start in three steps

```text
1. Enable "Developer mode" + "USB debugging" on the phone, connect and authorize
2. Open the project in DevEco → Signing Configs → enable automatic signing → sign in
3. Run the script below, then tap "Allow" on the VPN prompt
```

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1
```

The script builds, checks `libxray.so` / `libv2rayhoscore.so` inside the HAP, verifies the device,
installs, and launches the app.

---

<details>
<summary><b>📦 Detailed deployment (click to expand)</b></summary>

### Step 1 — Prepare the phone

1. Settings → About phone → tap “Version” 7 times to enable developer mode.
2. Settings → System & updates → Developer options → enable **USB debugging**.
3. Connect via USB, tap **Allow** on the debugging prompt.
4. Keep the phone **unlocked** (starting an Ability fails while locked).

Check the connection:

```powershell
$hdc = "C:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe"
& $hdc list targets
```

### Step 2 — Install DevEco Studio and the SDK

1. Download and install DevEco Studio (6.1.1+).
2. Follow the wizard to install the HarmonyOS SDK.
3. `File → Open` the project root.

### Step 3 — Generate your own signing (critical)

1. `File → Project Structure → Signing Configs`.
2. Enable **Automatically generate signature**.
3. Sign in with your Huawei developer account.
4. Keep the phone connected; DevEco creates `.p12` / `.p7b` / `.cer` and writes `build-profile.json5`.

> [!CAUTION]
> The generated `build-profile.json5` contains signing paths and encrypted passwords.
> **Never commit it.** It is already in `.gitignore`, and a sanitized template
> `build-profile.json5.example` is provided.

### Step 4 — Build and install

One-click:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1 -ShowLogs
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1 -SkipInstall
```

Manual:

```powershell
$env:DEVECO_SDK_HOME = "C:\Program Files\Huawei\DevEco Studio\sdk"
node "C:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.js" `
  --mode module -p product=default -p buildMode=debug assembleHap --no-daemon

& "C:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe" `
  install -r .\entry\build\default\outputs\default\entry-default-signed.hap
```

### Step 5 — First run

1. Open V2rayHOS.
2. Import a node via QR, manual paste, or subscription.
3. Tap **Start**.
4. Tap **Allow** on the system VPN prompt.
5. The VPN key icon appears and the app shows “VPN connected”.
6. Open a browser and verify a proxied site.

### Step 6 — Update / uninstall

```powershell
& $hdc install -r .\entry\build\default\outputs\default\entry-default-signed.hap
& $hdc uninstall com.v2ray.hos
```

</details>

---

<details>
<summary><b>🔑 Signing: why someone else's HAP will not install</b></summary>

### Three signing types

| Type | Purpose | Installable by others | Notes |
| --- | --- | --- | --- |
| Debug | Personal development | ❌ | `profile` binds device **UDIDs** |
| Release | Store / official distribution | ✅ (if the cert is trusted) | Needs AppGallery Connect and app qualification |
| Enterprise | Internal MDM | ⚠️ | Needs enterprise qualification, not for public use |

DevEco's “Automatically generate signature” creates a **debug signature**. Decoding the `.p7b` shows:

```json
"type": "debug",
"debug-info": {
  "device-ids": ["<your device UDID>", "..."],
  "device-id-type": "udid"
}
```

So:

- Your debug HAP installs **only on devices with registered UDIDs**.
- Sending it to a friend fails with **UDID mismatch / signature verification failure**.
- True “install for everyone” requires a **release cert + release profile**, or each user building
  with their own account.

### Recommended model (this project)

```text
GitHub / Gitee source
      │
      ├── User A: DevEco auto-sign → installs on A's phone
      ├── User B: DevEco auto-sign → installs on B's phone
      └── User C: DevEco auto-sign → installs on C's phone
```

### Common signing / install errors

| Symptom | Cause | Fix |
| --- | --- | --- |
| `install failed` / signature error | Someone else's debug HAP | Rebuild with your own DevEco auto-sign |
| `Failed to start ability ... screen is locked` | Phone locked | Unlock and retry |
| `2203002 VPN exist already` | Another VPN is active | Disconnect other VPNs, then Start |
| `2203001 VPN creation denied` | Sub-user / guest / restricted user | Switch to owner user |
| `hdc list targets` empty | No debugging / no authorization / charge-only cable | Change cable, re-authorize, enable debugging |

### If you have a release certificate

1. Configure release signing in `build-profile.json5`.
2. `hvigor assembleHap -p buildMode=release`.
3. Compute `SHA256` and publish it with the HAP in Releases.
4. Document install steps, risks and legal notes in the release notes.

> [!WARNING]
> Never commit `.p12` / `.p7b` / `.cer` / `local.properties` / `build-profile.json5`.
> If they were committed, **rewrite git history** and **rotate signing material**.

</details>

---

<details>
<summary><b>🏪 Why it cannot be published to the app store directly</b></summary>

VPN / proxy apps are a **high-risk category** in Huawei AppGallery. Common reasons:

1. **Category control** — VPN/proxy tools often need special qualification or are disallowed.
2. **Compliance** — enterprise qualification, privacy policy, least-privilege permissions, and in some
   regions special approval are required.
3. **Functional classification** — even legal code can be rejected based on intended use.
4. **Distribution rules** — store distribution requires the official pipeline; sideloaded/self-signed
   packages are not a formal channel.

Practical conclusion:

> **Open source + self-signed installation is the most viable and transparent path for such tools.**

It means there is no one-tap install: developer mode, USB debugging and self-signing are required.
This project makes that path as easy as possible (one-click script + illustrated docs + error codes).

</details>

---

## ⚖️ Is open-sourcing on GitHub a legal risk?

> [!NOTE]
> General information only, **not legal advice**. For your jurisdiction, consult a local lawyer.

Open-sourcing a **generic proxy client**: the risk is rarely “publishing code” itself, but
**usage, content and compliance**:

| Risk | Description | How to reduce it |
| --- | --- | --- |
| Intended use | Proxies are neutral tech but can be abused for evasion or unauthorized access | State “legal/learning use only”, provide no servers/nodes |
| Servers & nodes | The real risk comes from **operating servers, selling nodes, providing subscriptions** | Repo contains **no** servers, nodes, subscriptions or keys |
| License compliance | Core uses Xray-core (MPL-2.0), gVisor (Apache-2.0), etc. | Keep `LICENSE` and `THIRD-PARTY-NOTICES.md`, honor file-level copyleft |
| Trademarks | Using Xray / V2Ray / Huawei logos may infringe or imply affiliation | Use your own name/icon, state “unofficial” |
| Export control | Some countries regulate crypto/network tools | Know local law, do not target sanctioned regions |
| Platform terms | GitHub / Huawei developer terms restrict abuse | Follow terms, respond to reports |
| Private data | Real nodes, logs, device info commit = privacy leak | Sanitize before committing, ignore builds/signing |

**Conclusion:**

- ✅ Open-sourcing a **generic client** without servers/nodes/keys is usually low-risk and widely
  accepted (similar to v2rayNG, Clash, etc.).
- ⚠️ The real legal risk usually comes from **publishing servers, subscriptions, accounts or keys
  together**, or **promoting illegal use**.
- ❌ Do not promise “no signature / bypass review / cracks”; do not impersonate official projects.

Keep a disclaimer in a prominent place (provided below) and enable GitHub
**Security Advisories / issue sanitization template / branch protection**.

---

## 🛡️ Privacy & security

- No telemetry; node config stays in the app sandbox.
- Logs may contain server addresses — **sanitize before sharing**.
- Never commit real nodes, UUIDs, passwords, subscription tokens or device serials.
- Before publishing, purge build outputs, signing config and git history (next section).

---

## 🧹 Pre-publish cleanup checklist

`.gitignore`, `build-profile.json5.example` and `scripts/prepare-open-source.ps1` are provided.

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\prepare-open-source.ps1 -Clean
```

> [!CAUTION]
> `git rm --cached` alone **does not remove files from past commits**.
> If you previously committed signing files, HAPs, crash dumps or local paths, you must either:
>
> - **Option A (easiest):** delete `.git`, re-`git init` a clean repo;
> - **Option B:** rewrite history with `git filter-repo` / BFG, force push, and **rotate signing material**.

See [`docs/open-source-release.md`](docs/open-source-release.md).

---

## 📚 Documentation

| Doc | Content |
| --- | --- |
| [`docs/install.md`](docs/install.md) | Full device installation flow |
| [`docs/error-codes.md`](docs/error-codes.md) | VPN / Ability / NetStack / Xray error codes |
| [`docs/faq.md`](docs/faq.md) | FAQ |
| [`docs/open-source-release.md`](docs/open-source-release.md) | Open source, cleanup, distribution, compliance |
| [`docs/rebuild-libxray.md`](docs/rebuild-libxray.md) | Rebuild the native core |

---

## 📁 Layout

```text
entry/                        HarmonyOS entry module (ArkTS + NAPI)
  src/main/ets/               UI / parsing / Xray config / VPN extension
  src/main/cpp/               NAPI bridge + prebuilt libxray.so
docs/                         Install, error codes, release, FAQ, rebuild
scripts/                      Build / install / verify / cleanup scripts
icon-design/                  Icon design sources
```

---

## 🙏 Third party & license

App-layer code is **MIT**. Third-party components:

- **Xray-core** — MPL-2.0
- **libXray** — MIT
- **gVisor** — Apache-2.0 (patched `fdbased.isSocketFD` at build time)
- **Go runtime** — BSD-3-Clause

See [`THIRD-PARTY-NOTICES.md`](THIRD-PARTY-NOTICES.md). This project is **not affiliated** with
Xray, V2Ray or Huawei.

---

## ⚠️ Disclaimer

This is a generic proxy client and **provides no servers or nodes**. Prepare your own lawful server
and network, and comply with local laws, carrier policies and the Huawei developer agreement. The
author is not responsible for any consequence of using this project. Provided “as is”, without any
express or implied warranty.

---

<div align="center">

**If this saved you some debugging, a Star ⭐ / PR / Issue is welcome.**

[中文](README.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · [한국어](README.ko.md)

</div>
