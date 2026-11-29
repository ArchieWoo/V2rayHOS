<div align="center">

<img src="docs/assets/icon.png" width="120" height="120" alt="V2rayHOS" />

# V2rayHOS

**HarmonyOS NEXT에서 실제로 동작하는 Xray / V2Ray 클라이언트**<br/>
`VpnExtensionAbility` · `TUN` · `Xray-core` · `x-ui / 3X-UI`

[![License: MIT](https://img.shields.io/badge/License-MIT-22c55e.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-HarmonyOS%20NEXT-0ea5e9.svg)](#)
[![API](https://img.shields.io/badge/API-12%20~%2026-8b5cf6.svg)](#)
[![i18n](https://img.shields.io/badge/i18n-zh%20%7C%20en%20%7C%20ja%20%7C%20de%20%7C%20ko-f59e0b.svg)](#)
[![PRs](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](#)

[中文](README.md) · [English](README.en.md) · [日本語](README.ja.md) · [Deutsch](README.de.md) · **한국어**

</div>

> [!IMPORTANT]
> 이 프로젝트는 **클라이언트 소스 코드만** 제공합니다. 서버, 노드, 구독은 포함하지 않습니다.
> 직접 합법적인 서버를 준비하고 거주 지역의 법률과 통신사 정책을 준수하세요.
>
> **배포 모델은 "오픈 소스 + 각 사용자가 직접 서명하여 빌드"입니다.**
> 다른 사람이 서명한 debug HAP은 **당신의 기기에 설치되지 않습니다**. 이유는 [서명 상세](#-서명-왜-다른-사람의-hap은-설치되지-않는가)를 참고하세요.

---

## 실기기 검증

| 항목 | 결과 |
| --- | --- |
| 기기 | HUAWEI Pura 80 Pro Max (HarmonyOS 7.0.0.111 / API 26) |
| 프로토콜 | VMess / VLESS (Reality · Vision) / Trojan / Shadowsocks |
| 결과 | 상태 표시줄에 VPN 키 아이콘, 앱 내 네트워크 테스트 통과, 브라우저에서 Google 접속 |

---

## 왜 V2rayHOS인가?

HarmonyOS NEXT에는 Android의 `VpnService`가 없습니다. `VpnExtensionAbility` + TUN 파일 디스크립터를
사용하고 그 fd를 네이티브 코어에 넘겨야 합니다. 이 경로에는 함정이 많습니다. 인터페이스 이름이
틀리면 "연결됨이지만 트래픽 없음", `preferences`로 프로세스 간 통신하면 UI가 하트비트를 못 받고,
`want.parameters`로 설정을 넘기면 구버전에서 사라집니다.

V2rayHOS는 이런 함정을 메우고 **재현 가능한** 구조와 문제 해결 문서를 제공합니다:

- ✅ 실기기 검증된 TUN 데이터 플레인 (IPv4 전용, 빈 인터페이스 이름, `protectProcessNet`)
- ✅ 프로세스 간 `preferences` 대신 파일 기반 설정/상태 채널
- ✅ x-ui / 3X-UI 구독 (Base64 + 평문), 단일 노드 링크 스캔 가져오기
- ✅ 노드 / DNS IP 제외 라우트로 루프 방지
- ✅ 파일 하트비트 + 시스템 `BEARER_VPN` 이중 상태 확인
- ✅ 앱 내 중국어 / 영어 전환, README 5개 언어 지원

---

## 기능

| 분류 | 기능 |
| --- | --- |
| 전역 프록시 | TUN 모드, 모든 앱 트래픽이 Xray를 거침 |
| 프로토콜 | VMess, VLESS (Reality / XTLS Vision / ws / grpc / httpupgrade / xhttp), Trojan, Shadowsocks, SOCKS, HTTP, WireGuard, Hysteria2 |
| 구독 | x-ui / 3X-UI 구독 URL, Base64/평문 자동 판별, 중복 제거 및 Reality `pbk` 검증 |
| 가져오기 | QR 스캔 / `vmess://` `vless://` `trojan://` `ss://` 붙여넣기 |
| 라우팅 | "LAN 직접 연결" 스위치: 사설망 우회 또는 모두 프록시 (외부에서 집 LAN 접속) |
| 진단 | 다중 사이트 지연 테스트 (Baidu/Aliyun/Tencent/Google/Cloudflare/GitHub/YouTube), 로그, 오류 코드 대화상자 |
| 상태 | 파일 하트비트 + 시스템 VPN 이중 확인, 잘못된 "연결됨" 상태 자동 교정 |
| 다국어 | 앱 내 중국어 / 영어, 문서는 중/영/일/독/한 |

---

## 아키텍처

```mermaid
flowchart LR
  UI[ArkUI 페이지<br/>Index.ets] -->|pending 기록| FS[(앱 sandbox filesDir)]
  UI -->|startVpnExtensionAbility| EXT[VpnExtensionAbility]
  EXT -->|pending 읽기| FS
  EXT -->|protectProcessNet| NET[시스템 네트워크]
  EXT -->|create TUN| TUN[(TUN fd)]
  TUN -->|CGoSetTunFd| XRAY[Xray-core<br/>libxray.so]
  XRAY -->|아웃바운드| SRV[(당신의 서버)]
  EXT -->|status / heartbeat 기록| FS
  UI -->|파일 상태 폴링| FS
```

| 계층 | 경로 | 역할 |
| --- | --- | --- |
| UI | `entry/src/main/ets/pages/` | 가져오기, 시작/중지, 로그, 네트워크 테스트, 다국어 |
| 설정 | `entry/src/main/ets/core/`, `vpn/` | 공유 링크 파싱, Xray 설정, VpnConfig 팩토리 |
| 확장 | `entry/src/main/ets/vpnextension/` | 설정 읽기, TUN 생성, Xray 시작, 하트비트, 정리 |
| Native | `entry/src/main/cpp/` | NAPI 브리지 + prebuilt `libxray.so` |
| 문서 | `docs/` | 설치, 오류 코드, 배포, FAQ, 코어 재빌드 |

---

## 요구 사항

| 구성 요소 | 버전 / 비고 |
| --- | --- |
| 휴대폰 | HarmonyOS NEXT (API 12+), API 26 실기기 검증 |
| PC | Windows 10/11 (macOS 가능, 경로 변경) |
| IDE | [DevEco Studio](https://developer.huawei.com/consumer/cn/deveco-studio/) 6.1.1+ |
| SDK | HarmonyOS SDK (DevEco 첫 실행 시 설치) |
| 계정 | Huawei 개발자 계정 (자동 서명에 필요) |
| 케이블 | 데이터 전송 지원 USB 케이블 |

> [!WARNING]
> 에뮬레이터는 보통 **VPN 확장을 실행할 수 없습니다**. 실기기를 사용하세요.

---

## 🚀 3단계 빠른 시작

```text
1. 휴대폰에서 "개발자 모드" + "USB 디버깅" 활성화 후 연결 및 허용
2. DevEco에서 프로젝트 열기 → Signing Configs → 자동 서명 활성화 → 로그인
3. 아래 스크립트 실행 후 VPN 확인 창에서 "허용" 탭
```

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1
```

스크립트는 빌드 → HAP 내 `libxray.so` / `libv2rayhoscore.so` 확인 → 기기 확인 → 설치 → 실행을 자동으로 수행합니다.

---

<details>
<summary><b>📦 상세 배포 단계 (클릭하여 펼치기)</b></summary>

### 1단계 — 휴대폰 준비

1. 설정 → 휴대폰 정보 → "버전"을 7번 탭하여 개발자 모드 진입.
2. 설정 → 시스템 및 업데이트 → 개발자 옵션 → **USB 디버깅** 활성화.
3. USB로 연결하고 디버깅 허용 창에서 **허용**.
4. 휴대폰 **잠금 해제** 유지 (잠금 상태에서는 Ability 시작 실패).

연결 확인:

```powershell
$hdc = "C:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe"
& $hdc list targets
```

### 2단계 — DevEco Studio와 SDK 설치

1. DevEco Studio(6.1.1+) 설치.
2. 마법사에 따라 HarmonyOS SDK 설치.
3. `File → Open`으로 프로젝트 루트 열기.

### 3단계 — 본인 서명 생성 (중요)

1. `File → Project Structure → Signing Configs`.
2. **Automatically generate signature** 활성화.
3. Huawei 개발자 계정으로 로그인.
4. 휴대폰을 연결한 상태로 두면 `.p12` / `.p7b` / `.cer`가 생성되고 `build-profile.json5`에 기록됩니다.

> [!CAUTION]
> 생성된 `build-profile.json5`에는 서명 경로와 암호화된 비밀번호가 포함됩니다.
> **절대 커밋하지 마세요.** 이미 `.gitignore`에 포함되어 있으며, 정제된 템플릿
> `build-profile.json5.example`도 제공합니다.

### 4단계 — 빌드 및 설치

원클릭:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1 -ShowLogs
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1 -SkipInstall
```

수동:

```powershell
$env:DEVECO_SDK_HOME = "C:\Program Files\Huawei\DevEco Studio\sdk"
node "C:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.js" `
  --mode module -p product=default -p buildMode=debug assembleHap --no-daemon

& "C:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe" `
  install -r .\entry\build\default\outputs\default\entry-default-signed.hap
```

### 5단계 — 첫 실행

1. V2rayHOS 실행.
2. QR / 수동 붙여넣기 / 구독으로 노드 가져오기.
3. **Start** 탭.
4. 시스템 VPN 확인 창에서 **허용**.
5. VPN 키 아이콘이 나타나고 "VPN 연결됨" 표시.
6. 브라우저에서 프록시 대상 사이트 확인.

### 6단계 — 업데이트 / 삭제

```powershell
& $hdc install -r .\entry\build\default\outputs\default\entry-default-signed.hap
& $hdc uninstall com.v2ray.hos
```

</details>

---

<details>
<summary><b>🔑 서명: 왜 다른 사람의 HAP은 설치되지 않는가</b></summary>

### 세 가지 서명 유형

| 유형 | 용도 | 타인이 설치 가능 | 비고 |
| --- | --- | --- | --- |
| Debug | 개인 개발 | ❌ | `profile`이 기기 **UDID**에 바인딩 |
| Release | 스토어 / 정식 배포 | ✅ (인증서 신뢰 시) | AppGallery Connect와 앱 자격 필요 |
| Enterprise | 기업 내부 MDM | ⚠️ | 기업 자격 필요, 공개 배포 부적합 |

DevEco의 "Automatically generate signature"는 **debug 서명**을 생성합니다. `.p7b`를 디코딩하면:

```json
"type": "debug",
"debug-info": {
  "device-ids": ["<당신의 기기 UDID>", "..."],
  "device-id-type": "udid"
}
```

따라서:

- debug HAP은 **UDID가 등록된 기기에만 설치**됩니다.
- 친구에게 보내면 **UDID 불일치 / 서명 검증 실패**로 거부됩니다.
- 진정한 "누구나 설치"는 **release 인증서 + release profile** 또는 각 사용자가 자기 계정으로
  빌드해야 합니다.

### 권장 모델 (이 프로젝트)

```text
GitHub / Gitee 소스
      │
      ├── 사용자 A: DevEco 자동 서명 → A의 휴대폰
      ├── 사용자 B: DevEco 자동 서명 → B의 휴대폰
      └── 사용자 C: DevEco 자동 서명 → C의 휴대폰
```

### 흔한 서명 / 설치 오류

| 증상 | 원인 | 해결 |
| --- | --- | --- |
| `install failed` / 서명 오류 | 다른 사람의 debug HAP | 본인 DevEco 자동 서명으로 재빌드 |
| `Failed to start ability ... screen is locked` | 휴대폰 잠금 | 잠금 해제 후 재시도 |
| `2203002 VPN exist already` | 다른 VPN 실행 중 | 다른 VPN 연결 해제 후 Start |
| `2203001 VPN creation denied` | 하위 사용자 / 게스트 / 제한 사용자 | 소유자 계정으로 전환 |
| `hdc list targets` 비어 있음 | 디버깅 미허용 / 충전 전용 케이블 | 케이블 교체, 재허용, 디버깅 활성화 |

### release 인증서가 있는 경우

1. `build-profile.json5`에 release 서명 구성.
2. `hvigor assembleHap -p buildMode=release`.
3. `SHA256` 계산 후 HAP과 함께 Releases에 게시.
4. 릴리스 노트에 설치 방법, 위험, 법적 고지를 기재.

> [!WARNING]
> `.p12` / `.p7b` / `.cer` / `local.properties` / `build-profile.json5`를 커밋하지 마세요.
> 이미 커밋했다면 **git 히스토리를 재작성**하고 **서명 자료를 교체**하세요.

</details>

---

<details>
<summary><b>🏪 왜 앱 스토어에 직접 출시할 수 없는가</b></summary>

VPN / 프록시 앱은 Huawei AppGallery에서 **고위험 카테고리**입니다. 흔한 이유:

1. **카테고리 관리** — VPN/프록시 도구는 특별 자격이 필요하거나 출시가 불가능할 수 있음.
2. **컴플라이언스** — 기업 자격, 개인정보 처리방침, 최소 권한 설명, 일부 지역은 특별 승인 필요.
3. **기능 분류** — 합법적 코드라도 용도에 따라 거부될 수 있음.
4. **배포 규칙** — 스토어 배포는 공식 경로가 필요하며, 사이드로드/자체 서명은 공식 채널로 인정되지 않음.

현실적 결론:

> **오픈 소스 + 자체 서명 설치가 이런 도구에 가장 현실적이고 투명한 방법입니다.**

원클릭 설치가 불가능하며, 개발자 모드·USB 디버깅·자체 서명이 필요합니다.
이 프로젝트는 그 경로를 최대한 쉽게 만들었습니다(원클릭 스크립트 + 그림 문서 + 오류 코드표).

</details>

---

## ⚖️ GitHub 오픈 소스에 법적 위험이 있나?

> [!NOTE]
> 일반 정보이며 **법률 자문이 아닙니다**. 구체적인 국가/지역은 현지 변호사와 상담하세요.

**범용 프록시 클라이언트**의 오픈 소스화에서 위험은 "코드 공개" 자체보다
**용도, 내용, 컴플라이언스**에 있습니다:

| 위험 | 설명 | 위험 감소 |
| --- | --- | --- |
| 사용 목적 | 프록시는 중립 기술이나 규제 회피, 무단 접근에 악용될 수 있음 | "합법/학습 목적만" 명시, 서버/노드 미제공 |
| 서버와 노드 | 실제 고위험은 **서버 운영, 노드 판매, 구독 제공**에서 발생 | 저장소에 서버/노드/구독/키를 **포함하지 않음** |
| 라이선스 | 코어는 Xray-core(MPL-2.0), gVisor(Apache-2.0) 등 사용 | `LICENSE`와 `THIRD-PARTY-NOTICES.md` 유지, 파일 단위 copyleft 준수 |
| 상표 | Xray / V2Ray / Huawei 로고 사용은 침해 또는 공식 오인 우려 | 자체 이름/아이콘 사용, "비공식" 명시 |
| 수출 통제 | 일부 국가는 암호/네트워크 도구를 규제 | 현지 법 확인, 제재 지역 대상 아님 |
| 플랫폼 약관 | GitHub / Huawei 개발자 약관은 남용 제한 | 약관 준수, 신고 대응 |
| 개인정보 | 실제 노드, 로그, 기기 정보 커밋은 유출 | 커밋 전 정제, 빌드/서명 ignore |

**결론:**

- ✅ 서버/노드/키가 없는 **범용 클라이언트** 오픈 소스화는 대개 저위험이며 널리 받아들여집니다(v2rayNG, Clash 등과 유사).
- ⚠️ 실제 법적 위험은 **서버·구독·계정·키를 함께 공개**하거나 **불법 용도를 홍보**할 때 발생합니다.
- ❌ "서명 불필요 / 심사 우회 / 크랙"을 약속하지 말고, 공식 프로젝트를 사칭하지 마세요.

눈에 띄는 곳에 면책 조항(아래)을 두고 GitHub **Security Advisories / Issue 정제 템플릿 / 브랜치 보호**를 활성화하세요.

---

## 🛡️ 개인정보 및 보안

- 텔레메트리 없음; 노드 설정은 앱 sandbox에 저장.
- 로그에 서버 주소가 포함될 수 있으니 **공유 전 정제**.
- 실제 노드, UUID, 비밀번호, 구독 토큰, 기기 시리얼을 커밋하지 마세요.
- 공개 전 빌드 산출물, 서명 설정, git 히스토리 정리(다음 절).

---

## 🧹 공개 전 체크리스트

`.gitignore`, `build-profile.json5.example`, `scripts/prepare-open-source.ps1`을 제공합니다.

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\prepare-open-source.ps1 -Clean
```

> [!CAUTION]
> `git rm --cached`만으로는 **과거 커밋에서 파일이 삭제되지 않습니다**.
> 서명 파일, HAP, 크래시 덤프, 로컬 경로를 커밋한 적이 있다면 다음 중 하나가 필요합니다:
>
> - **방법 A(가장 간단)**: `.git` 삭제 후 깨끗한 저장소를 다시 `git init`;
> - **방법 B**: `git filter-repo` / BFG로 히스토리 재작성, force push, **서명 자료 교체**.

자세한 내용은 [`docs/open-source-release.md`](docs/open-source-release.md).

---

## 📚 문서

| 문서 | 내용 |
| --- | --- |
| [`docs/install.md`](docs/install.md) | 실기기 설치 전체 흐름 |
| [`docs/error-codes.md`](docs/error-codes.md) | VPN / Ability / NetStack / Xray 오류 코드 |
| [`docs/faq.md`](docs/faq.md) | FAQ |
| [`docs/open-source-release.md`](docs/open-source-release.md) | 오픈 소스, 정리, 배포, 컴플라이언스 |
| [`docs/rebuild-libxray.md`](docs/rebuild-libxray.md) | 네이티브 코어 재빌드 |

---

## 📁 구조

```text
entry/                        HarmonyOS entry 모듈 (ArkTS + NAPI)
  src/main/ets/               UI / 파싱 / Xray 설정 / VPN 확장
  src/main/cpp/               NAPI 브리지 + prebuilt libxray.so
docs/                         설치, 오류 코드, 배포, FAQ, 재빌드
scripts/                      빌드 / 설치 / 검증 / 정리 스크립트
icon-design/                  아이콘 디자인 소스
```

---

## 🙏 서드파티 및 라이선스

앱 계층 코드는 **MIT**. 서드파티:

- **Xray-core** — MPL-2.0
- **libXRay** — MIT
- **gVisor** — Apache-2.0 (빌드 시 `fdbased.isSocketFD` 패치)
- **Go runtime** — BSD-3-Clause

자세한 내용은 [`THIRD-PARTY-NOTICES.md`](THIRD-PARTY-NOTICES.md). 이 프로젝트는 Xray / V2Ray / Huawei와 **공식 관계가 없습니다**.

---

## ⚠️ 면책 조항

이 프로젝트는 범용 프록시 클라이언트이며 **서버나 노드를 제공하지 않습니다**. 직접 합법적인 서버와
네트워크를 준비하고 현지 법률, 통신사 정책, Huawei 개발자 계약을 준수하세요. 사용으로 인한 어떠한
결과에도 작성자는 책임지지 않습니다. 명시적·묵시적 보증 없이 "있는 그대로" 제공됩니다.

---

<div align="center">

**디버깅 시간을 줄였다면 Star ⭐ / PR / Issue를 환영합니다.**

[中文](README.md) · [English](README.en.md) · [日本語](README.ja.md) · [Deutsch](README.de.md)

</div>
