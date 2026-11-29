<div align="center">

<img src="docs/assets/icon.png" width="120" height="120" alt="V2rayHOS" />

# V2rayHOS

**HarmonyOS NEXT で実際に動作する Xray / V2Ray クライアント**<br/>
`VpnExtensionAbility` · `TUN` · `Xray-core` · `x-ui / 3X-UI`

[![License: MIT](https://img.shields.io/badge/License-MIT-22c55e.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-HarmonyOS%20NEXT-0ea5e9.svg)](#)
[![API](https://img.shields.io/badge/API-12%20~%2026-8b5cf6.svg)](#)
[![i18n](https://img.shields.io/badge/i18n-zh%20%7C%20en%20%7C%20ja%20%7C%20de%20%7C%20ko-f59e0b.svg)](#)
[![PRs](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](#)

[中文](README.md) · [English](README.en.md) · **日本語** · [Deutsch](README.de.md) · [한국어](README.ko.md)

</div>

> [!IMPORTANT]
> 本プロジェクトは**クライアントのソースコードのみ**を提供します。サーバー・ノード・購読は含みません。
> ご自身で適法なサーバーを用意し、お住まいの地域の法令と通信事業者のポリシーを守ってください。
>
> **配布モデルは「オープンソース + 各ユーザーが自分で署名してビルド」です。**
> 他人が署名した debug HAP は**あなたの端末にはインストールできません**。理由は[署名の詳細](#-署名なぜ他人の-hap-はインストールできないのか)を参照。

---

## 実機で検証済み

| 項目 | 結果 |
| --- | --- |
| 端末 | HUAWEI Pura 80 Pro Max（HarmonyOS 7.0.0.111 / API 26） |
| プロトコル | VMess / VLESS（Reality · Vision）/ Trojan / Shadowsocks |
| 結果 | ステータスバーに VPN 鍵アイコン、アプリ内ネットワークテスト合格、ブラウザで Google に接続 |

---

## なぜ V2rayHOS なのか

HarmonyOS NEXT には Android のような `VpnService` がありません。`VpnExtensionAbility` と TUN の
ファイルディスクリプタを使い、その fd をネイティブコアへ渡す必要があります。この経路には罠が多く、
インターフェース名を間違えると「接続済みなのに通信が流れない」、`preferences` でプロセス間通信すると
UI にハートビートが届かない、`want.parameters` で設定を渡すと古いビルドで消失する、といった問題が起きます。

V2rayHOS はこれらの落とし穴を埋め、**再現可能**な構成とトラブルシューティング文書を提供します：

- ✅ 実機検証済みの TUN データプレーン（IPv4 のみ、インターフェース名は空、`protectProcessNet`）
- ✅ プロセス間 `preferences` を避け、ファイルで設定・状態をやり取り
- ✅ x-ui / 3X-UI 購読（Base64 + 平文）、単一ノードリンクのスキャン取り込み
- ✅ ノード / DNS IP の除外ルートでループを防止
- ✅ ファイルハートビート + システム `BEARER_VPN` の二重状態確認
- ✅ アプリ内で中国語 / 英語切替、README は 5 言語対応

---

## 機能

| 分類 | 機能 |
| --- | --- |
| グローバルプロキシ | TUN モード、全アプリの通信が Xray 経由 |
| プロトコル | VMess、VLESS（Reality / XTLS Vision / ws / grpc / httpupgrade / xhttp）、Trojan、Shadowsocks、SOCKS、HTTP、WireGuard、Hysteria2 |
| 購読 | x-ui / 3X-UI 購読 URL、Base64 と平文を自動判定、重複排除と Reality `pbk` 検証 |
| 取り込み | QR スキャン / `vmess://` `vless://` `trojan://` `ss://` の貼り付け |
| ルーティング | 「LAN 直接接続」スイッチ：プライベート網をバイパス、または全てプロキシ（外部から自宅 LAN へアクセス） |
| 診断 | 複数サイトのレイテンシテスト（Baidu/Aliyun/Tencent/Google/Cloudflare/GitHub/YouTube）、ログ、エラーコードダイアログ |
| 状態 | ファイルハートビート + システム VPN の二重確認、古い「接続済み」を自動修正 |
| 多言語 | アプリ内は中国語 / 英語、ドキュメントは中 / 英 / 日 / 独 / 韓 |

---

## アーキテクチャ

```mermaid
flowchart LR
  UI[ArkUI ページ<br/>Index.ets] -->|pending を書き込み| FS[(アプリ sandbox filesDir)]
  UI -->|startVpnExtensionAbility| EXT[VpnExtensionAbility]
  EXT -->|pending を読み込み| FS
  EXT -->|protectProcessNet| NET[システムネットワーク]
  EXT -->|create TUN| TUN[(TUN fd)]
  TUN -->|CGoSetTunFd| XRAY[Xray-core<br/>libxray.so]
  XRAY -->|アウトバウンド| SRV[(あなたのサーバー)]
  EXT -->|status / heartbeat を書き込み| FS
  UI -->|ファイル状態をポーリング| FS
```

| 層 | パス | 役割 |
| --- | --- | --- |
| UI | `entry/src/main/ets/pages/` | 取り込み、開始/停止、ログ、ネットワークテスト、多言語 |
| 設定 | `entry/src/main/ets/core/`, `vpn/` | 共有リンク解析、Xray 設定、VpnConfig ファクトリ |
| 拡張 | `entry/src/main/ets/vpnextension/` | 設定読込、TUN 作成、Xray 起動、ハートビート、後始末 |
| Native | `entry/src/main/cpp/` | NAPI ブリッジ + prebuilt `libxray.so` |
| ドキュメント | `docs/` | インストール、エラーコード、公開手順、FAQ、コア再ビルド |

---

## 必要環境

| 項目 | バージョン / 備考 |
| --- | --- |
| 端末 | HarmonyOS NEXT（API 12+）、API 26 実機で検証済み |
| PC | Windows 10/11（macOS でも可、パスを変更） |
| IDE | [DevEco Studio](https://developer.huawei.com/consumer/cn/deveco-studio/) 6.1.1+ |
| SDK | HarmonyOS SDK（DevEco 初回起動時に導入） |
| アカウント | HUAWEI 開発者アカウント（自動署名に必要） |
| ケーブル | データ転送対応の USB ケーブル |

> [!WARNING]
> エミュレータは通常 **VPN 拡張を実行できません**。実機を使用してください。

---

## 🚀 3 ステップのクイックスタート

```text
1. 端末で「開発者モード」+「USB デバッグ」を有効化し、接続して許可
2. DevEco でプロジェクトを開く → Signing Configs → 自動署名を有効化 → サインイン
3. 下のスクリプトを実行し、VPN の確認ダイアログで「許可」をタップ
```

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1
```

スクリプトはビルド → HAP 内の `libxray.so` / `libv2rayhoscore.so` 確認 → 端末確認 → インストール → 起動を自動で行います。

---

<details>
<summary><b>📦 詳細なデプロイ手順（クリックで展開）</b></summary>

### ステップ 1 — 端末の準備

1. 設定 → 端末情報 → 「バージョン」を 7 回タップして開発者モードを有効化。
2. 設定 → システムと更新 → 開発者オプション → **USB デバッグ** を有効化。
3. USB で接続し、デバッグ許可のダイアログで **許可**。
4. 端末は**ロック解除**しておく（ロック中は Ability 起動に失敗）。

接続確認：

```powershell
$hdc = "C:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe"
& $hdc list targets
```

### ステップ 2 — DevEco Studio と SDK の導入

1. DevEco Studio（6.1.1+）をインストール。
2. ウィザードに従って HarmonyOS SDK を導入。
3. `File → Open` でプロジェクトルートを開く。

### ステップ 3 — 自分の署名を生成（重要）

1. `File → Project Structure → Signing Configs`。
2. **Automatically generate signature** を有効化。
3. HUAWEI 開発者アカウントでサインイン。
4. 端末を接続したままにすると `.p12` / `.p7b` / `.cer` が生成され `build-profile.json5` に書き込まれる。

> [!CAUTION]
> 生成された `build-profile.json5` には署名パスと暗号化パスワードが含まれます。
> **絶対にコミットしないでください。** 既に `.gitignore` に含まれ、脱敏テンプレート
> `build-profile.json5.example` も用意しています。

### ステップ 4 — ビルドとインストール

ワンクリック：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1 -ShowLogs
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1 -SkipInstall
```

手動：

```powershell
$env:DEVECO_SDK_HOME = "C:\Program Files\Huawei\DevEco Studio\sdk"
node "C:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.js" `
  --mode module -p product=default -p buildMode=debug assembleHap --no-daemon

& "C:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe" `
  install -r .\entry\build\default\outputs\default\entry-default-signed.hap
```

### ステップ 5 — 初回起動

1. V2rayHOS を開く。
2. QR / 手動貼り付け / 購読でノードをインポート。
3. **Start** をタップ。
4. システムの VPN 確認ダイアログで **許可**。
5. VPN 鍵アイコンが表示され「VPN 接続済み」になる。
6. ブラウザでプロキシ対象サイトを開いて確認。

### ステップ 6 — 更新 / アンインストール

```powershell
& $hdc install -r .\entry\build\default\outputs\default\entry-default-signed.hap
& $hdc uninstall com.v2ray.hos
```

</details>

---

<details>
<summary><b>🔑 署名：なぜ他人の HAP はインストールできないのか</b></summary>

### 3 種類の署名

| 種類 | 用途 | 他人がインストール可能か | 備考 |
| --- | --- | --- | --- |
| Debug | 個人開発 | ❌ | `profile` が端末 **UDID** に紐づく |
| Release | ストア / 正式配布 | ✅（証明書が信頼される場合） | AppGallery Connect とアプリ資格が必要 |
| Enterprise | 企業内 MDM | ⚠️ | 企業資格が必要、公開配布には不向き |

DevEco の「Automatically generate signature」は **debug 署名**を作成します。`.p7b` をデコードすると：

```json
"type": "debug",
"debug-info": {
  "device-ids": ["<あなたの端末 UDID>", "..."],
  "device-id-type": "udid"
}
```

したがって：

- debug HAP は **UDID 登録済みの端末にしかインストールできません**。
- 友人に送っても **UDID 不一致 / 署名検証失敗**で拒否されます。
- 本当に「誰でもインストール」するには **release 証明書 + release profile**、または各ユーザーが
  自分のアカウントでビルドする必要があります。

### 推奨モデル（本プロジェクト）

```text
GitHub / Gitee のソース
      │
      ├── ユーザー A：DevEco 自動署名 → A の端末へ
      ├── ユーザー B：DevEco 自動署名 → B の端末へ
      └── ユーザー C：DevEco 自動署名 → C の端末へ
```

### よくある署名 / インストールエラー

| 症状 | 原因 | 対処 |
| --- | --- | --- |
| `install failed` / 署名エラー | 他人の debug HAP | 自分の DevEco 自動署名で再ビルド |
| `Failed to start ability ... screen is locked` | 端末ロック | ロック解除して再試行 |
| `2203002 VPN exist already` | 他の VPN が動作中 | 他の VPN を切断してから Start |
| `2203001 VPN creation denied` | サブユーザー / ゲスト / 制限ユーザー | オーナーユーザーに切替 |
| `hdc list targets` が空 | デバッグ未許可 / 充電専用ケーブル | ケーブル交換、再許可、デバッグ有効化 |

### release 証明書がある場合

1. `build-profile.json5` に release 署名を設定。
2. `hvigor assembleHap -p buildMode=release`。
3. `SHA256` を計算し、HAP と共に Releases へ公開。
4. リリースノートにインストール手順・リスク・法的注意を記載。

> [!WARNING]
> `.p12` / `.p7b` / `.cer` / `local.properties` / `build-profile.json5` をコミットしないでください。
> コミット済みの場合は **git 履歴を書き換え**、**署名素材をローテーション**してください。

</details>

---

<details>
<summary><b>🏪 なぜアプリストアに直接公開できないのか</b></summary>

VPN / プロキシアプリは HUAWEI AppGallery では**高リスク分類**です。主な理由：

1. **カテゴリ管理** — VPN/プロキシツールは特別な資格が必要、または公開不可の場合がある。
2. **コンプライアンス** — 企業資格、プライバシーポリシー、最小権限の説明、地域によっては特別承認が必要。
3. **機能の位置づけ** — 合法なコードでも用途で拒否されることがある。
4. **配布ルール** — ストア配布は公式経路が必須で、サイドロード/自己署名は正式渠道と見なされない。

現実的な結論：

> **オープンソース + 自己署名インストールが、こうしたツールにとって最も現実的で透明な方法です。**

ワンタップインストールはできず、開発者モード・USB デバッグ・自己署名が前提になります。
本プロジェクトはこの経路をできるだけ簡単にしています（ワンクリックスクリプト + 図解 + エラーコード表）。

</details>

---

## ⚖️ GitHub でのオープンソースに法的リスクはあるか？

> [!NOTE]
> 以下は一般的な情報であり、**法的助言ではありません**。具体的な国・地域については弁護士に相談してください。

**汎用プロキシクライアント**のオープンソース化では、リスクは「コード公開」自体よりも
**用途・内容・コンプライアンス**にあります：

| リスク | 説明 | 低減策 |
| --- | --- | --- |
| 用途 | プロキシは中立技術だが、規制回避や不正アクセスに使われ得る | 「合法・学習目的のみ」と明記し、サーバー/ノードを提供しない |
| サーバーとノード | 実際の高リスクは**サーバー運用・ノード販売・購読提供**から生じる | リポジトリにサーバー/ノード/購読/鍵を**含めない** |
| ライセンス | コアは Xray-core（MPL-2.0）、gVisor（Apache-2.0）等 | `LICENSE` と `THIRD-PARTY-NOTICES.md` を保持し、ファイル単位の copyleft を遵守 |
| 商標 | Xray / V2Ray / HUAWEI のロゴ使用は侵害や公式誤認の恐れ | 独自の名称・アイコンを使い「非公式」と明記 |
| 輸出管理 | 暗号・ネットワークツールを規制する国がある | 現地法を確認し、制裁地域を対象にしない |
| プラットフォーム規約 | GitHub / HUAWEI 開発者規約は滥用を制限 | 規約を守り、通報に対応 |
| プライバシー | 実ノード・ログ・端末情報のコミットは漏洩 | コミット前に脱敏、ビルド/署名を ignore |

**結論：**

- ✅ サーバー/ノード/鍵を含まない**汎用クライアント**のオープンソース化は、通常は低リスクで広く受け入れられている（v2rayNG、Clash 等と同様）。
- ⚠️ 実際の法的リスクは、**サーバー・購読・アカウント・鍵を一緒に公開する**ことや、**違法用途を宣伝する**ことから生じることが多い。
- ❌ 「署名不要 / 審査回避 / クラック」を謳わない。公式プロジェクトを騙らない。

目立つ場所に免責事項（下記）を置き、GitHub の **Security Advisories / Issue 脱敏テンプレート / ブランチ保護** を有効化してください。

---

## 🛡️ プライバシーとセキュリティ

- テレメトリなし。ノード設定はアプリ sandbox に保存。
- ログにはサーバーアドレスが含まれ得るため、**共有前に脱敏**。
- 実ノード、UUID、パスワード、購読トークン、端末シリアルをコミットしない。
- 公開前にビルド成果物・署名設定・git 履歴を削除（次節）。

---

## 🧹 公開前チェックリスト

`.gitignore`、`build-profile.json5.example`、`scripts/prepare-open-source.ps1` を用意しています。

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\prepare-open-source.ps1 -Clean
```

> [!CAUTION]
> `git rm --cached` だけでは**過去のコミットからファイルは消えません**。
> 署名ファイル、HAP、クラッシュダンプ、ローカルパスを過去にコミットした場合は、次のいずれかが必要です：
>
> - **方法 A（最も簡単）**：`.git` を削除し、クリーンなリポジトリを再 `git init`；
> - **方法 B**：`git filter-repo` / BFG で履歴を書き換え、force push し、**署名素材をローテーション**。

詳細は [`docs/open-source-release.md`](docs/open-source-release.md)。

---

## 📚 ドキュメント

| ドキュメント | 内容 |
| --- | --- |
| [`docs/install.md`](docs/install.md) | 実機インストール手順 |
| [`docs/error-codes.md`](docs/error-codes.md) | VPN / Ability / NetStack / Xray エラーコード |
| [`docs/faq.md`](docs/faq.md) | FAQ |
| [`docs/open-source-release.md`](docs/open-source-release.md) | オープンソース、クリーンアップ、配布、コンプライアンス |
| [`docs/rebuild-libxray.md`](docs/rebuild-libxray.md) | ネイティブコアの再ビルド |

---

## 📁 構成

```text
entry/                        HarmonyOS entry モジュール（ArkTS + NAPI）
  src/main/ets/               UI / 解析 / Xray 設定 / VPN 拡張
  src/main/cpp/               NAPI ブリッジ + prebuilt libxray.so
docs/                         インストール、エラーコード、公開、FAQ、再ビルド
scripts/                      ビルド / インストール / 検証 / クリーンアップ
icon-design/                  アイコンデザイン素材
```

---

## 🙏 サードパーティとライセンス

アプリ層のコードは **MIT**。サードパーティ：

- **Xray-core** — MPL-2.0
- **libXray** — MIT
- **gVisor** — Apache-2.0（ビルド時に `fdbased.isSocketFD` へパッチ）
- **Go runtime** — BSD-3-Clause

詳細は [`THIRD-PARTY-NOTICES.md`](THIRD-PARTY-NOTICES.md)。本プロジェクトは Xray / V2Ray / HUAWEI と**公式な関係はありません**。

---

## ⚠️ 免責事項

本プロジェクトは汎用プロキシクライアントであり、**サーバーやノードを提供しません**。適法なサーバーと
ネットワークをご自身で用意し、現地の法令・通信事業者ポリシー・HUAWEI 開発者規約を遵守してください。
本プロジェクトの使用によるいかなる結果についても作者は責任を負いません。現状有姿で提供され、
明示・黙示を問わずいかなる保証も伴いません。

---

<div align="center">

**デバッグの手間が減ったら、Star ⭐ / PR / Issue を歓迎します。**

[中文](README.md) · [English](README.en.md) · [Deutsch](README.de.md) · [한국어](README.ko.md)

</div>
