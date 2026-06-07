import scanBarcode from '@hms.core.scan.scanBarcode';
import scanCore from '@hms.core.scan.scanCore';
import { ConnectionState, ProxyProfile, ProxyProtocol } from '../model/ProxyProfile';
import { LatencyTester } from '../network/LatencyTester';
import { ShareLinkParser } from '../parser/ShareLinkParser';
import { ProfileStore } from '../storage/ProfileStore';
import { VpnController } from '../vpn/VpnController';

@CustomDialog
struct LinkInputDialog {
  controller?: CustomDialogController;
  onConfirm: (value: string) => void = () => {};
  @State private linkText: string = '';

  build() {
    Column() {
      Text('Import link')
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .fontColor('#111827')
        .width('100%')

      TextArea({ placeholder: 'Paste vmess://, vless://, trojan://, or ss://', text: this.linkText })
        .height(120)
        .fontSize(14)
        .margin({ top: 14 })
        .onChange((value: string) => {
          this.linkText = value;
        })

      Row() {
        Button('Cancel')
          .layoutWeight(1)
          .height(42)
          .backgroundColor('#6B7280')
          .onClick(() => {
            this.controller?.close();
          })

        Button('Import')
          .layoutWeight(1)
          .height(42)
          .margin({ left: 10 })
          .backgroundColor('#2563EB')
          .onClick(() => {
            this.onConfirm(this.linkText);
            this.controller?.close();
          })
      }
      .width('100%')
      .margin({ top: 14 })
    }
    .width('88%')
    .padding(20)
    .backgroundColor('#FFFFFF')
    .borderRadius(8)
  }
}

@CustomDialog
struct ShareQrDialog {
  controller?: CustomDialogController;
  profileName: string = '';
  shareLink: string = '';

  build() {
    Column() {
      Text('Share profile')
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .fontColor('#111827')
        .width('100%')

      Text(this.profileName)
        .fontSize(15)
        .fontColor('#374151')
        .margin({ top: 10 })
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      QRCode(this.shareLink)
        .width(220)
        .height(220)
        .margin({ top: 18 })
        .backgroundColor('#FFFFFF')

      Text(this.shareLink)
        .fontSize(11)
        .fontColor('#6B7280')
        .margin({ top: 14 })
        .maxLines(3)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Button('Close')
        .width('100%')
        .height(42)
        .margin({ top: 16 })
        .backgroundColor('#2563EB')
        .onClick(() => {
          this.controller?.close();
        })
    }
    .width('88%')
    .padding(20)
    .backgroundColor('#FFFFFF')
    .borderRadius(8)
  }
}

@Entry
@Component
struct Index {
  private vpnController: VpnController = new VpnController();
  private parser: ShareLinkParser = new ShareLinkParser();
  private latencyTester: LatencyTester = new LatencyTester();
  private linkDialogController: CustomDialogController = new CustomDialogController({
    builder: LinkInputDialog({
      onConfirm: (value: string) => {
        this.importLink(value);
      }
    }),
    autoCancel: true,
    alignment: DialogAlignment.Center
  });

  @State private connectionState: ConnectionState = ConnectionState.Disconnected;
  @State private statusMessage: string = 'Ready.';
  @State private selectedProfileId: string = '';
  @State private selectedProfileName: string = 'No profile selected';
  @State private pingMessage: string = 'Not tested';
  @State private isPinging: boolean = false;
  @State private profiles: ProxyProfile[] = [];
  private qrDialogController?: CustomDialogController;

  aboutToAppear(): void {
    this.loadProfiles();
  }

  private findSelectedProfile(): ProxyProfile | undefined {
    return this.profiles.find((profile: ProxyProfile) => profile.id === this.selectedProfileId);
  }

  private async loadProfiles(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (!context) {
      return;
    }

    const stored = await ProfileStore.load(context);
    this.profiles = stored.profiles;
    this.selectedProfileId = stored.selectedProfileId;
    const selected = this.findSelectedProfile();
    if (selected) {
      this.selectedProfileName = selected.name;
      this.statusMessage = `Loaded ${selected.name}.`;
    }
  }

  private async persistProfiles(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (!context) {
      return;
    }

    await ProfileStore.save(context, this.profiles, this.selectedProfileId);
  }

  private isConnected(): boolean {
    return this.connectionState === ConnectionState.Connected;
  }

  private async toggleConnection(): Promise<void> {
    const wasConnected = this.isConnected();
    this.connectionState = wasConnected ? ConnectionState.Disconnected : ConnectionState.Connecting;
    this.statusMessage = wasConnected ? 'Stopping VPN...' : 'Starting VPN...';
    const result = wasConnected
      ? await this.vpnController.stop()
      : await this.vpnController.start(this.findSelectedProfile());
    this.connectionState = result.state;
    this.statusMessage = result.message;
  }

  private async importLink(rawValue: string): Promise<void> {
    const result = this.parser.parse(rawValue);
    if (!result.ok || !result.profile) {
      this.statusMessage = result.error ?? 'Import failed.';
      this.connectionState = ConnectionState.Error;
      return;
    }

    const existingProfiles = this.profiles.filter((profile: ProxyProfile) => profile.shareLink !== result.profile?.shareLink);
    this.profiles = [result.profile, ...existingProfiles];
    this.selectedProfileId = result.profile.id;
    this.selectedProfileName = result.profile.name;
    this.connectionState = this.vpnController.getState();
    this.statusMessage = `Imported ${result.profile.name}.`;
    await this.persistProfiles();
  }

  private async scanQrCode(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext();
      if (!context) {
        this.statusMessage = 'Cannot open scanner without an ability context.';
        return;
      }
      const result = await scanBarcode.startScanForResult(context, {
        scanTypes: [scanCore.ScanType.QR_CODE],
        enableAlbum: true
      });
      await this.importLink(result.originalValue);
    } catch (error) {
      this.statusMessage = 'Scan canceled or failed. Use Manual to paste the link.';
    }
  }

  private showSelectedQr(): void {
    const selected = this.findSelectedProfile();
    if (!selected) {
      this.statusMessage = 'Select a profile before sharing QR.';
      return;
    }

    this.showProfileQr(selected);
  }

  private showProfileQr(profile: ProxyProfile): void {
    this.qrDialogController = new CustomDialogController({
      builder: ShareQrDialog({
        profileName: profile.name,
        shareLink: profile.shareLink
      }),
      autoCancel: true,
      alignment: DialogAlignment.Center
    });
    this.qrDialogController.open();
  }

  private selectProfile(profile: ProxyProfile): void {
    if (this.isConnected() && profile.id !== this.selectedProfileId) {
      this.statusMessage = 'Stop VPN before switching profiles.';
      return;
    }

    this.selectedProfileId = profile.id;
    this.selectedProfileName = profile.name;
    this.statusMessage = `Selected ${profile.name}.`;
    this.connectionState = this.vpnController.getState();
    this.persistProfiles();
  }

  private async deleteProfile(profile: ProxyProfile): Promise<void> {
    if (profile.id === this.selectedProfileId && this.isConnected()) {
      this.statusMessage = 'Stop VPN before deleting the active profile.';
      return;
    }

    const nextProfiles = this.profiles.filter((item: ProxyProfile) => item.id !== profile.id);
    this.profiles = nextProfiles;
    if (profile.id === this.selectedProfileId) {
      const nextSelected = nextProfiles.length > 0 ? nextProfiles[0] : undefined;
      this.selectedProfileId = nextSelected ? nextSelected.id : '';
      this.selectedProfileName = nextSelected ? nextSelected.name : 'No profile selected';
    }
    this.statusMessage = `Deleted ${profile.name}.`;
    await this.persistProfiles();
  }

  private async testLatency(): Promise<void> {
    if (this.isPinging) {
      return;
    }

    this.isPinging = true;
    this.pingMessage = 'Testing...';
    const result = await this.latencyTester.test(this.findSelectedProfile(), this.isConnected());
    this.pingMessage = result.message;
    this.statusMessage = result.message;
    this.isPinging = false;
  }

  private fieldValue(value?: string): string {
    if (value && value.length > 0) {
      return value;
    }
    return '-';
  }

  private portValue(value?: number): string {
    if (value && value > 0) {
      return `${value}`;
    }
    return '-';
  }

  build() {
    Column() {
      Row() {
        Text('V2rayHOS')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#111827')
        Blank()
        Text(this.connectionState)
          .fontSize(13)
          .fontColor(this.isConnected() ? '#047857' : '#6B7280')
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .backgroundColor(this.isConnected() ? '#D1FAE5' : '#E5E7EB')
          .borderRadius(12)
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 20, bottom: 12 })

      Column() {
        Text(this.selectedProfileName)
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor('#111827')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Text(this.statusMessage)
          .fontSize(13)
          .fontColor('#6B7280')
          .margin({ top: 6 })
          .maxLines(2)

        Button(this.isConnected() ? 'Stop' : 'Start')
          .width('100%')
          .height(48)
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .margin({ top: 18 })
          .backgroundColor(this.isConnected() ? '#DC2626' : '#2563EB')
          .onClick(() => {
            this.toggleConnection();
          })

        Row() {
          Button('Scan QR')
            .layoutWeight(1)
            .height(42)
            .backgroundColor('#111827')
            .onClick(() => {
              this.scanQrCode();
            })

          Button('Manual')
            .layoutWeight(1)
            .height(42)
            .margin({ left: 10 })
            .backgroundColor('#374151')
            .onClick(() => {
              this.linkDialogController.open();
            })
        }
        .width('100%')
        .margin({ top: 12 })

        Button(this.isPinging ? 'Testing...' : `Ping: ${this.pingMessage}`)
          .width('100%')
          .height(42)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .margin({ top: 12 })
          .backgroundColor('#047857')
          .enabled(!this.isPinging)
          .onClick(() => {
            this.testLatency();
          })

        Button('Show QR')
          .width('100%')
          .height(42)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .margin({ top: 10 })
          .backgroundColor('#374151')
          .onClick(() => {
            this.showSelectedQr();
          })
      }
      .width('100%')
      .padding(18)
      .backgroundColor('#FFFFFF')
      .borderRadius(8)
      .shadow({ radius: 12, color: '#18000000', offsetX: 0, offsetY: 4 })

      Text('Profiles')
        .width('100%')
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor('#374151')
        .margin({ top: 24, bottom: 8 })

      List({ space: 8 }) {
        ForEach(this.profiles, (profile: ProxyProfile) => {
          ListItem() {
            Row() {
              Column() {
                Text(profile.name)
                  .fontSize(16)
                  .fontColor('#111827')
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(profile.protocol)
                  .fontSize(12)
                  .fontColor('#6B7280')
                  .margin({ top: 4 })

                Text(`${this.fieldValue(profile.server)}:${this.portValue(profile.port)}`)
                  .fontSize(12)
                  .fontColor('#4B5563')
                  .margin({ top: 4 })

                Row() {
                  Text(`Mode ${profile.protocol}`)
                    .fontSize(11)
                    .fontColor('#374151')
                    .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                    .backgroundColor('#E5E7EB')
                    .borderRadius(10)
                  Text(`Net ${this.fieldValue(profile.network)}`)
                    .fontSize(11)
                    .fontColor('#374151')
                    .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                    .margin({ left: 6 })
                    .backgroundColor('#E5E7EB')
                    .borderRadius(10)
                  Text(`TLS ${this.fieldValue(profile.security)}`)
                    .fontSize(11)
                    .fontColor('#374151')
                    .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                    .margin({ left: 6 })
                    .backgroundColor('#E5E7EB')
                    .borderRadius(10)
                }
                .margin({ top: 8 })

                if (profile.sni || profile.path) {
                  Text(`SNI ${this.fieldValue(profile.sni)}  Path ${this.fieldValue(profile.path)}`)
                    .fontSize(11)
                    .fontColor('#6B7280')
                    .margin({ top: 6 })
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
              }
              .layoutWeight(1)
              .onClick(() => {
                this.selectProfile(profile);
              })

              Column() {
                if (profile.id === this.selectedProfileId) {
                  Text('Selected')
                    .fontSize(12)
                    .fontColor('#1D4ED8')
                    .fontWeight(FontWeight.Medium)
                    .margin({ bottom: 8 })
                }

                Button('Share')
                  .width(68)
                  .height(30)
                  .fontSize(12)
                  .backgroundColor('#2563EB')
                  .onClick(() => {
                    this.showProfileQr(profile);
                  })

                Button('Delete')
                  .width(68)
                  .height(30)
                  .fontSize(12)
                  .margin({ top: 8 })
                  .backgroundColor('#DC2626')
                  .onClick(() => {
                    this.deleteProfile(profile);
                  })
              }
              .alignItems(HorizontalAlign.End)
              .margin({ left: 10 })
            }
            .width('100%')
            .padding(14)
            .backgroundColor(profile.id === this.selectedProfileId ? '#DBEAFE' : '#FFFFFF')
            .border({
              width: profile.id === this.selectedProfileId ? 1 : 0,
              color: profile.id === this.selectedProfileId ? '#2563EB' : '#FFFFFF'
            })
            .borderRadius(8)
          }
        }, (profile: ProxyProfile) => profile.id)
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 16, right: 16, bottom: 16 })
    .backgroundColor('#F8FAFC')
  }
}
