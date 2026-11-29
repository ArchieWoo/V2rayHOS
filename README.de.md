<div align="center">

<img src="docs/assets/icon.png" width="120" height="120" alt="V2rayHOS" />

# V2rayHOS

**Ein echter, funktionierender Xray / V2Ray-Client für HarmonyOS NEXT**<br/>
`VpnExtensionAbility` · `TUN` · `Xray-core` · `x-ui / 3X-UI`

[![License: MIT](https://img.shields.io/badge/License-MIT-22c55e.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-HarmonyOS%20NEXT-0ea5e9.svg)](#)
[![API](https://img.shields.io/badge/API-12%20~%2026-8b5cf6.svg)](#)
[![i18n](https://img.shields.io/badge/i18n-zh%20%7C%20en%20%7C%20ja%20%7C%20de%20%7C%20ko-f59e0b.svg)](#)
[![PRs](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](#)

[中文](README.md) · [English](README.en.md) · [日本語](README.ja.md) · **Deutsch** · [한국어](README.ko.md)

</div>

> [!IMPORTANT]
> Dieses Projekt liefert **nur den Client-Quellcode**. Es enthält keine Server, Nodes oder Abos.
> Stelle einen eigenen, rechtlich zulässigen Server bereit und beachte die Gesetze sowie die
> Richtlinien deines Providers.
>
> **Vertriebsmodell: Open Source + jeder Nutzer baut mit eigener Signatur.**
> Ein von jemand anderem signiertes Debug-HAP lässt sich **nicht** auf deinem Gerät installieren –
> siehe [Signatur](#-signatur-warum-ein-fremdes-hap-sich-nicht-installieren-lässt).

---

## Auf echter Hardware verifiziert

| Punkt | Ergebnis |
| --- | --- |
| Gerät | HUAWEI Pura 80 Pro Max (HarmonyOS 7.0.0.111 / API 26) |
| Protokolle | VMess / VLESS (Reality · Vision) / Trojan / Shadowsocks |
| Ergebnis | VPN-Schlüsselsymbol in der Statusleiste, App-Netzwerktest bestanden, Browser erreicht Google |

---

## Warum V2rayHOS?

HarmonyOS NEXT hat keinen `VpnService` wie Android. Man muss `VpnExtensionAbility` + einen
TUN-Dateideskriptor verwenden und diesen fd an einen nativen Core übergeben. Dieser Weg ist voller
Fallen: ein falscher Interface-Name führt zu „verbunden, aber kein Traffic“; `preferences` über
Prozessgrenzen hinweg bedeutet, dass die UI den Heartbeat nie sieht; Konfiguration über
`want.parameters` geht in älteren Builds verloren.

V2rayHOS schließt diese Lücken und liefert eine **reproduzierbare** Struktur sowie
Troubleshooting-Dokumente:

- ✅ Auf echter Hardware verifizierte TUN-Datenebene (nur IPv4, leerer Interface-Name, `protectProcessNet`)
- ✅ Dateibasierter Konfig-/Status-Kanal statt prozessübergreifender `preferences`
- ✅ x-ui / 3X-UI-Abos (Base64 + Klartext) und scanbare Einzel-Node-Links
- ✅ Ausschlussrouten für Node-/DNS-IPs gegen Schleifen
- ✅ Datei-Heartbeat + System-`BEARER_VPN` zur doppelten Statusprüfung
- ✅ In-App Chinesisch / Englisch; README in 5 Sprachen

---

## Funktionen

| Bereich | Fähigkeit |
| --- | --- |
| Globaler Proxy | TUN-Modus, der gesamte App-Traffic läuft über Xray |
| Protokolle | VMess, VLESS (Reality / XTLS Vision / ws / grpc / httpupgrade / xhttp), Trojan, Shadowsocks, SOCKS, HTTP, WireGuard, Hysteria2 |
| Abo | x-ui / 3X-UI-Abo-URL, automatische Erkennung von Base64 oder Klartext, Dedupe und Validierung von Reality `pbk` |
| Import | QR-Scan / Einfügen von `vmess://` `vless://` `trojan://` `ss://` usw. |
| Routing | Schalter „LAN direkt“: private Netze umgehen oder alles proxyen (um aus dem Internet ins Heimnetz zu kommen) |
| Diagnose | Multi-Site-Latenztest (Baidu/Aliyun/Tencent/Google/Cloudflare/GitHub/YouTube), Logs, Fehlercode-Dialog |
| Status | Datei-Heartbeat + System-VPN-Bestätigung, korrigiert veralteten „verbunden“-Status |
| i18n | In-App Chinesisch / Englisch; Doku in zh / en / ja / de / ko |

---

## Architektur

```mermaid
flowchart LR
  UI[ArkUI-Seiten<br/>Index.ets] -->|pending schreiben| FS[(App-Sandbox filesDir)]
  UI -->|startVpnExtensionAbility| EXT[VpnExtensionAbility]
  EXT -->|pending lesen| FS
  EXT -->|protectProcessNet| NET[Systemnetzwerk]
  EXT -->|create TUN| TUN[(TUN fd)]
  TUN -->|CGoSetTunFd| XRAY[Xray-core<br/>libxray.so]
  XRAY -->|Outbound| SRV[(Dein Server)]
  EXT -->|status / heartbeat schreiben| FS
  UI -->|Dateistatus abfragen| FS
```

| Schicht | Pfad | Aufgabe |
| --- | --- | --- |
| UI | `entry/src/main/ets/pages/` | Import, Start/Stop, Logs, Netzwerktest, i18n |
| Konfiguration | `entry/src/main/ets/core/`, `vpn/` | Share-Link-Parsing, Xray-Konfig, VpnConfig-Factory |
| Extension | `entry/src/main/ets/vpnextension/` | Konfig lesen, TUN erstellen, Xray starten, Heartbeat, Cleanup |
| Native | `entry/src/main/cpp/` | NAPI-Bridge + vorbereitete `libxray.so` |
| Doku | `docs/` | Installation, Fehlercodes, Release, FAQ, Core-Rebuild |

---

## Voraussetzungen

| Komponente | Version / Hinweis |
| --- | --- |
| Telefon | HarmonyOS NEXT (API 12+), verifiziert auf API 26 |
| PC | Windows 10/11 (macOS möglich, Pfade anpassen) |
| IDE | [DevEco Studio](https://developer.huawei.com/consumer/cn/deveco-studio/) 6.1.1+ |
| SDK | HarmonyOS SDK (wird beim ersten Start von DevEco installiert) |
| Konto | Huawei-Entwicklerkonto (für automatische Signatur nötig) |
| Kabel | USB-Kabel mit Datenübertragung |

> [!WARNING]
> Der Emulator kann **VPN-Extensions meist nicht ausführen**. Nutze ein echtes Gerät.

---

## 🚀 Schnellstart in drei Schritten

```text
1. Am Telefon „Entwicklermodus“ + „USB-Debugging“ aktivieren, verbinden und erlauben
2. Projekt in DevEco öffnen → Signing Configs → automatische Signatur aktivieren → anmelden
3. Skript ausführen und im VPN-Dialog auf „Zulassen“ tippen
```

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1
```

Das Skript baut, prüft `libxray.so` / `libv2rayhoscore.so` im HAP, prüft das Gerät, installiert und startet.

---

<details>
<summary><b>📦 Detaillierte Installation (zum Ausklappen)</b></summary>

### Schritt 1 — Telefon vorbereiten

1. Einstellungen → Über das Telefon → 7-mal auf „Version“ tippen, um den Entwicklermodus zu aktivieren.
2. Einstellungen → System & Updates → Entwickleroptionen → **USB-Debugging** aktivieren.
3. Per USB verbinden, im Dialog **Zulassen** tippen.
4. Telefon **entsperrt** lassen (bei Sperre schlägt der Ability-Start fehl).

Verbindung prüfen:

```powershell
$hdc = "C:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe"
& $hdc list targets
```

### Schritt 2 — DevEco Studio und SDK installieren

1. DevEco Studio (6.1.1+) installieren.
2. Dem Assistenten zur Installation des HarmonyOS SDK folgen.
3. `File → Open` für das Projektverzeichnis.

### Schritt 3 — Eigene Signatur erzeugen (kritisch)

1. `File → Project Structure → Signing Configs`.
2. **Automatically generate signature** aktivieren.
3. Mit dem Huawei-Entwicklerkonto anmelden.
4. Telefon verbunden lassen; DevEco erzeugt `.p12` / `.p7b` / `.cer` und schreibt `build-profile.json5`.

> [!CAUTION]
> Die erzeugte `build-profile.json5` enthält Signaturpfade und verschlüsselte Passwörter.
> **Niemals committen.** Sie steht bereits in `.gitignore`, und eine bereinigte Vorlage
> `build-profile.json5.example` liegt bei.

### Schritt 4 — Bauen und installieren

Ein Klick:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1 -ShowLogs
powershell -ExecutionPolicy Bypass -File .\scripts\build-install-verify.ps1 -SkipInstall
```

Manuell:

```powershell
$env:DEVECO_SDK_HOME = "C:\Program Files\Huawei\DevEco Studio\sdk"
node "C:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.js" `
  --mode module -p product=default -p buildMode=debug assembleHap --no-daemon

& "C:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe" `
  install -r .\entry\build\default\outputs\default\entry-default-signed.hap
```

### Schritt 5 — Erster Start

1. V2rayHOS öffnen.
2. Node per QR, Einfügen oder Abo importieren.
3. Auf **Start** tippen.
4. Im System-VPN-Dialog auf **Zulassen** tippen.
5. Das VPN-Schlüsselsymbol erscheint, die App zeigt „VPN verbunden“.
6. Im Browser eine proxied Seite prüfen.

### Schritt 6 — Update / Deinstallation

```powershell
& $hdc install -r .\entry\build\default\outputs\default\entry-default-signed.hap
& $hdc uninstall com.v2ray.hos
```

</details>

---

<details>
<summary><b>🔑 Signatur: Warum ein fremdes HAP sich nicht installieren lässt</b></summary>

### Drei Signaturtypen

| Typ | Zweck | Von anderen installierbar | Hinweis |
| --- | --- | --- | --- |
| Debug | Persönliche Entwicklung | ❌ | `profile` bindet Geräte-**UDIDs** |
| Release | Store / offizieller Vertrieb | ✅ (bei vertrauenswürdigem Zertifikat) | Benötigt AppGallery Connect und App-Qualifikation |
| Enterprise | Internes MDM | ⚠️ | Benötigt Unternehmensqualifikation, nicht für öffentlich |

DevEcos „Automatically generate signature“ erzeugt eine **Debug-Signatur**. Dekodiert man die `.p7b`:

```json
"type": "debug",
"debug-info": {
  "device-ids": ["<deine Geräte-UDID>", "..."],
  "device-id-type": "udid"
}
```

Daher:

- Dein Debug-HAP lässt sich **nur auf Geräten mit eingetragenen UDIDs** installieren.
- An Freunde gesendet scheitert es an **UDID-Mismatch / Signaturprüfung**.
- „Für alle installierbar“ erfordert ein **Release-Zertifikat + Release-Profile** oder dass jeder
  mit seinem eigenen Konto baut.

### Empfohlenes Modell (dieses Projekt)

```text
GitHub / Gitee Quellcode
      │
      ├── Nutzer A: DevEco Auto-Sign → auf A's Telefon
      ├── Nutzer B: DevEco Auto-Sign → auf B's Telefon
      └── Nutzer C: DevEco Auto-Sign → auf C's Telefon
```

### Häufige Signatur-/Installationsfehler

| Symptom | Ursache | Lösung |
| --- | --- | --- |
| `install failed` / Signaturfehler | Fremdes Debug-HAP | Mit eigener DevEco-Auto-Signatur neu bauen |
| `Failed to start ability ... screen is locked` | Telefon gesperrt | Entsperren und erneut versuchen |
| `2203002 VPN exist already` | Anderes VPN aktiv | Andere VPNs trennen, dann Start |
| `2203001 VPN creation denied` | Unterbenutzer / Gast / eingeschränkt | Zum Besitzerkonto wechseln |
| `hdc list targets` leer | Kein Debugging / keine Freigabe / nur-Lade-Kabel | Kabel wechseln, neu autorisieren, Debugging aktivieren |

### Bei Release-Zertifikat

1. Release-Signatur in `build-profile.json5` konfigurieren.
2. `hvigor assembleHap -p buildMode=release`.
3. `SHA256` berechnen und mit dem HAP in Releases veröffentlichen.
4. Installationsschritte, Risiken und rechtliche Hinweise in den Release Notes dokumentieren.

> [!WARNING]
> `.p12` / `.p7b` / `.cer` / `local.properties` / `build-profile.json5` niemals committen.
> Falls bereits committet: **git-Historie umschreiben** und **Signaturmaterial rotieren**.

</details>

---

<details>
<summary><b>🏪 Warum keine direkte Veröffentlichung im App-Store</b></summary>

VPN-/Proxy-Apps sind in der Huawei AppGallery eine **Hochrisiko-Kategorie**. Häufige Gründe:

1. **Kategoriekontrolle** — VPN-/Proxy-Tools benötigen oft Sondergenehmigungen oder sind untersagt.
2. **Compliance** — Unternehmensqualifikation, Datenschutzerklärung, minimale Berechtigungen, teils Sondergenehmigung.
3. **Funktionseinordnung** — auch legaler Code kann je nach Verwendungszweck abgelehnt werden.
4. **Vertriebsregeln** — Store-Vertrieb erfordert den offiziellen Weg; Sideload/Selbstsignatur gilt nicht als offizieller Kanal.

Praktische Schlussfolgerung:

> **Open Source + selbstsignierte Installation ist der realistischste und transparenteste Weg für solche Tools.**

Das heißt: kein Ein-Klick-Install; Entwicklermodus, USB-Debugging und Selbstsignatur sind nötig.
Dieses Projekt macht diesen Weg so einfach wie möglich (Ein-Klick-Skript + bebilderte Doku + Fehlercodes).

</details>

---

## ⚖️ Ist Open Source auf GitHub ein rechtliches Risiko?

> [!NOTE]
> Nur allgemeine Informationen, **keine Rechtsberatung**. Für deine Jurisdiktion einen Anwalt fragen.

Bei einem **generischen Proxy-Client** liegt das Risiko selten im „Veröffentlichen von Code“, sondern
in **Nutzung, Inhalt und Compliance**:

| Risiko | Beschreibung | Risikominderung |
| --- | --- | --- |
| Verwendungszweck | Proxies sind neutrale Technik, können aber missbraucht werden | „Nur legal/Lernzwecke“ angeben, keine Server/Nodes bereitstellen |
| Server & Nodes | Das echte Risiko entsteht durch **Serverbetrieb, Node-Verkauf, Abos** | Repo enthält **keine** Server, Nodes, Abos oder Keys |
| Lizenz-Compliance | Core nutzt Xray-core (MPL-2.0), gVisor (Apache-2.0) usw. | `LICENSE` und `THIRD-PARTY-NOTICES.md` behalten, Datei-Copyleft beachten |
| Marken | Xray-/V2Ray-/Huawei-Logos können verletzen oder Zugehörigkeit suggerieren | Eigenen Namen/Icon nutzen, „inoffiziell“ angeben |
| Exportkontrolle | Manche Länder regulieren Krypto-/Netzwerktools | Lokales Recht kennen, keine sanktionierten Regionen adressieren |
| Plattformregeln | GitHub-/Huawei-Entwicklerbedingungen begrenzen Missbrauch | Bedingungen befolgen, auf Meldungen reagieren |
| Private Daten | Echte Nodes, Logs, Geräteinfos = Datenschutzleck | Vor dem Commit bereinigen, Builds/Signatur ignorieren |

**Fazit:**

- ✅ Open Source eines **generischen Clients** ohne Server/Nodes/Keys ist meist risikoarm und weithin akzeptiert (ähnlich v2rayNG, Clash).
- ⚠️ Das echte rechtliche Risiko entsteht meist durch **gleichzeitige Veröffentlichung von Servern, Abos, Konten oder Keys** oder **Werbung für illegale Nutzung**.
- ❌ Keine Versprechen wie „keine Signatur / Prüfung umgehen / Crack“; nicht als offiziell ausgeben.

Disclaimer an prominenter Stelle behalten (unten) und GitHub **Security Advisories / Issue-Bereinigungsvorlage / Branch-Schutz** aktivieren.

---

## 🛡️ Datenschutz & Sicherheit

- Keine Telemetrie; Node-Konfiguration bleibt in der App-Sandbox.
- Logs können Serveradressen enthalten — **vor dem Teilen bereinigen**.
- Niemals echte Nodes, UUIDs, Passwörter, Abo-Token oder Geräteseriennummern committen.
- Vor Veröffentlichung Build-Artefakte, Signaturkonfiguration und git-Historie bereinigen.

---

## 🧹 Checkliste vor Veröffentlichung

`.gitignore`, `build-profile.json5.example` und `scripts/prepare-open-source.ps1` liegen bei.

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\prepare-open-source.ps1 -Clean
```

> [!CAUTION]
> `git rm --cached` allein **entfernt Dateien nicht aus vergangenen Commits**.
> Wurden Signaturdateien, HAPs, Crash-Dumps oder lokale Pfade committet, dann entweder:
>
> - **Option A (einfachste):** `.git` löschen, sauberes Repo neu `git init`;
> - **Option B:** Historie mit `git filter-repo` / BFG umschreiben, force push, **Signaturmaterial rotieren**.

Siehe [`docs/open-source-release.md`](docs/open-source-release.md).

---

## 📚 Dokumentation

| Dokument | Inhalt |
| --- | --- |
| [`docs/install.md`](docs/install.md) | Vollständige Geräteinstallation |
| [`docs/error-codes.md`](docs/error-codes.md) | VPN-/Ability-/NetStack-/Xray-Fehlercodes |
| [`docs/faq.md`](docs/faq.md) | FAQ |
| [`docs/open-source-release.md`](docs/open-source-release.md) | Open Source, Bereinigung, Vertrieb, Compliance |
| [`docs/rebuild-libxray.md`](docs/rebuild-libxray.md) | Nativen Core neu bauen |

---

## 📁 Struktur

```text
entry/                        HarmonyOS-Entry-Modul (ArkTS + NAPI)
  src/main/ets/               UI / Parsing / Xray-Konfig / VPN-Extension
  src/main/cpp/               NAPI-Bridge + vorbereitete libxray.so
docs/                         Installation, Fehlercodes, Release, FAQ, Rebuild
scripts/                      Build / Install / Verify / Cleanup
icon-design/                  Icon-Designquellen
```

---

## 🙏 Drittanbieter & Lizenz

App-Code ist **MIT**. Drittanbieter:

- **Xray-core** — MPL-2.0
- **libXray** — MIT
- **gVisor** — Apache-2.0 (zur Build-Zeit `fdbased.isSocketFD` gepatcht)
- **Go runtime** — BSD-3-Clause

Details in [`THIRD-PARTY-NOTICES.md`](THIRD-PARTY-NOTICES.md). Dieses Projekt ist **nicht offiziell**
mit Xray, V2Ray oder Huawei verbunden.

---

## ⚠️ Haftungsausschluss

Dies ist ein generischer Proxy-Client und **bietet keine Server oder Nodes**. Stelle einen eigenen,
rechtmäßigen Server und ein Netzwerk bereit und beachte lokale Gesetze, Provider-Richtlinien und die
Huawei-Entwicklervereinbarung. Der Autor haftet nicht für Folgen der Nutzung. Bereitgestellt „wie
besehen“, ohne ausdrückliche oder implizite Gewährleistung.

---

<div align="center">

**Wenn dir das Debugging erspart hat, freuen wir uns über Star ⭐ / PR / Issue.**

[中文](README.md) · [English](README.en.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

</div>
