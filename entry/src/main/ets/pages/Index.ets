import scanBarcode from '@hms.core.scan.scanBarcode';
import scanCore from '@hms.core.scan.scanCore';
import { common } from '@kit.AbilityKit';
import { AppLanguage, I18n } from '../core/I18n';
import { ConnectionState, ProxyProfile } from '../model/ProxyProfile';
import { LatencyTester } from '../network/LatencyTester';
import { SubscriptionService } from '../network/SubscriptionService';
import { isNodeLink, profileFromShareLink, ShareLinkParser } from '../parser/ShareLinkParser';
import { DiagnosticEvent, DiagnosticLog } from '../services/DiagnosticLog';
import { ProfileStore } from '../storage/ProfileStore';
import { VpnController } from '../vpn/VpnController';

interface ErrorCodeItem {
  code: string;
  meaningZh: string;
  meaningEn: string;
  hintZh: string;
  hintEn: string;
}

interface NetworkTarget {
  key: string;
  nameKey: string;
  host: string;
  url: string;
}

interface NetworkResult {
  key: string;
  nameKey: string;
  host: string;
  url: string;
  ok: boolean;
  tested: boolean;
  latencyMs: number;
  message: string;
}

const ERROR_CODES: Array<ErrorCodeItem> = [
  { code: '2200001', meaningZh: 'VPN 参数无效', meaningEn: 'Invalid VPN parameter', hintZh: '检查 TUN IP / 路由 / MTU（576–1500）', hintEn: 'Check TUN IP / routes / MTU (576–1500)' },
  { code: '2200002', meaningZh: '连不上系统 VPN 服务', meaningEn: 'Cannot reach VPN service', hintZh: '重启手机或稍后重试', hintEn: 'Reboot or retry later' },
  { code: '2200003', meaningZh: '系统内部错误', meaningEn: 'System internal error', hintZh: '重启手机；仍失败看 hilog', hintEn: 'Reboot; check hilog if it persists' },
  { code: '2203001', meaningZh: '当前用户不允许创建 VPN', meaningEn: 'VPN not allowed for this user', hintZh: '切换到机主 / 管理员用户', hintEn: 'Switch to owner/admin user' },
  { code: '2203002', meaningZh: '已有 VPN，先销毁', meaningEn: 'A VPN already exists', hintZh: '先断开其他 VPN，再点 Start', hintEn: 'Disconnect other VPNs, then retry' },
  { code: '2203004', meaningZh: 'socket fd 无效', meaningEn: 'Invalid socket fd', hintZh: '本 App 用 protectProcessNet，可忽略', hintEn: 'Ignored; app uses protectProcessNet' },
  { code: '19900001', meaningZh: 'vpnId 参数无效', meaningEn: 'Invalid vpnId', hintZh: '重试；或使用旧模式', hintEn: 'Retry or use legacy mode' },
  { code: '19900002', meaningZh: '系统内部错误', meaningEn: 'System internal error', hintZh: '重启手机', hintEn: 'Reboot' },
  { code: '16000001', meaningZh: '找不到 VPN 扩展', meaningEn: 'VPN extension not found', hintZh: '检查安装包 / 扩展名', hintEn: 'Check package / extension name' },
  { code: '16000002', meaningZh: 'Ability 类型不对', meaningEn: 'Wrong ability type', hintZh: '扩展必须是 type: vpn', hintEn: 'Extension must be type: vpn' },
  { code: '16000006', meaningZh: '跨用户操作不允许', meaningEn: 'Cross-user operation denied', hintZh: '用同一个用户启动', hintEn: 'Use the same user' },
  { code: '16000008', meaningZh: '众测应用过期', meaningEn: 'Crowdtesting app expired', hintZh: '重新安装正式包', hintEn: 'Install a release build' },
  { code: '16000011', meaningZh: '上下文不存在', meaningEn: 'Context does not exist', hintZh: '重新打开 App', hintEn: 'Reopen the app' },
  { code: '16000050', meaningZh: '系统内部错误', meaningEn: 'System internal error', hintZh: '重启或重装', hintEn: 'Reboot or reinstall' },
  { code: '16200001', meaningZh: '调用方已释放', meaningEn: 'Caller released', hintZh: '重新打开 App', hintEn: 'Reopen the app' },
  { code: '2300028', meaningZh: '订阅请求超时', meaningEn: 'Subscription timeout', hintZh: '检查网络 / 订阅地址', hintEn: 'Check network / subscription URL' },
  { code: '2300047', meaningZh: '重定向过多', meaningEn: 'Too many redirects', hintZh: '换直链订阅', hintEn: 'Use a direct subscription URL' },
  { code: '2300063', meaningZh: '响应体过大', meaningEn: 'Response too large', hintZh: '检查订阅地址是否返回网页', hintEn: 'URL may return an HTML page' },
  { code: '2300006', meaningZh: '无法解析域名', meaningEn: 'Cannot resolve host', hintZh: '检查 DNS / 域名', hintEn: 'Check DNS / hostname' },
  { code: '2300007', meaningZh: '无法连接服务器', meaningEn: 'Cannot connect', hintZh: '检查端口 / 防火墙', hintEn: 'Check port / firewall' },
  { code: '2300035', meaningZh: 'SSL 连接错误', meaningEn: 'SSL error', hintZh: '检查证书 / 系统时间', hintEn: 'Check certificate / system time' },
  { code: '未找到待启动的节点配置', meaningZh: 'UI 没写进启动配置', meaningEn: 'Pending config missing', hintZh: '重新选节点再 Start', hintEn: 'Select a node and retry' },
  { code: 'VPN TUN fd 无效', meaningZh: '系统没返回有效 TUN fd', meaningEn: 'Invalid TUN fd', hintZh: '先断开其他 VPN / 重启', hintEn: 'Disconnect other VPNs / reboot' },
  { code: 'libXray unavailable', meaningZh: 'Xray 动态库加载失败', meaningEn: 'libXray load failed', hintZh: '检查 HAP 是否包含 libxray.so', hintEn: 'Check HAP contains libxray.so' },
  { code: '系统当前有其他 VPN', meaningZh: '别的 VPN 正在运行', meaningEn: 'Another VPN is active', hintZh: '先断开其他 VPN', hintEn: 'Disconnect the other VPN' }
];

const NETWORK_TARGETS: Array<NetworkTarget> = [
  { key: 'baidu', nameKey: 'site.baidu', host: 'www.baidu.com', url: 'https://www.baidu.com/favicon.ico' },
  { key: 'aliyun', nameKey: 'site.aliyun', host: 'www.aliyun.com', url: 'https://www.aliyun.com/favicon.ico' },
  { key: 'tencent', nameKey: 'site.tencent', host: 'www.qq.com', url: 'https://www.qq.com/favicon.ico' },
  { key: 'google', nameKey: 'site.google', host: 'www.google.com', url: 'https://www.google.com/generate_204' },
  { key: 'cloudflare', nameKey: 'site.cloudflare', host: 'cp.cloudflare.com', url: 'https://cp.cloudflare.com/generate_204' },
  { key: 'github', nameKey: 'site.github', host: 'github.com', url: 'https://github.com/favicon.ico' },
  { key: 'youtube', nameKey: 'site.youtube', host: 'www.youtube.com', url: 'https://www.youtube.com/favicon.ico' }
];

function makeNetworkResult(
  key: string,
  nameKey: string,
  host: string,
  url: string,
  ok: boolean,
  tested: boolean,
  latencyMs: number,
  message: string
): NetworkResult {
  return {
    key: key,
    nameKey: nameKey,
    host: host,
    url: url,
    ok: ok,
    tested: tested,
    latencyMs: latencyMs,
    message: message
  };
}

function createInitialNetworkResults(): Array<NetworkResult> {
  const results: Array<NetworkResult> = [];
  for (let index = 0; index < NETWORK_TARGETS.length; index++) {
    const target = NETWORK_TARGETS[index];
    results.push(makeNetworkResult(target.key, target.nameKey, target.host, target.url, false, false, -1, ''));
  }
  return results;
}

@CustomDialog
struct LinkInputDialog {
  controller?: CustomDialogController;
  onConfirm: (value: string) => void = () => {};
  @State private linkText: string = '';

  build() {
    Column() {
      Text(I18n.t('dialog.link.title'))
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#0F172A')
        .width('100%')

      Text(I18n.t('dialog.link.hint'))
        .fontSize(12)
        .fontColor('#64748B')
        .width('100%')
        .margin({ top: 6 })

      TextArea({ placeholder: I18n.t('dialog.link.placeholder'), text: this.linkText })
        .height(120)
        .fontSize(13)
        .margin({ top: 14 })
        .onChange((value: string) => {
          this.linkText = value;
        })

      Row() {
        Button(I18n.t('ui.action.cancel'))
          .layoutWeight(1)
          .height(44)
          .fontSize(14)
          .backgroundColor('#F1F5F9')
          .fontColor('#475569')
          .borderRadius(12)
          .onClick(() => {
            this.controller?.close();
          })

        Button(I18n.t('ui.action.import'))
          .layoutWeight(1)
          .height(44)
          .fontSize(14)
          .margin({ left: 10 })
          .backgroundColor('#2563EB')
          .borderRadius(12)
          .onClick(() => {
            this.onConfirm(this.linkText);
            this.controller?.close();
          })
      }
      .width('100%')
      .margin({ top: 14 })
    }
    .width('90%')
    .padding(20)
    .backgroundColor('#FFFFFF')
    .borderRadius(18)
  }
}

@CustomDialog
struct SubscriptionDialog {
  controller?: CustomDialogController;
  initialUrl: string = '';
  onConfirm: (value: string) => void = () => {};
  @State private urlText: string = '';

  aboutToAppear(): void {
    this.urlText = this.initialUrl;
  }

  build() {
    Column() {
      Text(I18n.t('dialog.sub.title'))
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#0F172A')
        .width('100%')

      Text(I18n.t('dialog.sub.hint'))
        .fontSize(12)
        .fontColor('#64748B')
        .width('100%')
        .margin({ top: 6 })

      TextArea({ placeholder: I18n.t('dialog.sub.placeholder'), text: this.urlText })
        .height(110)
        .fontSize(13)
        .margin({ top: 14 })
        .onChange((value: string) => {
          this.urlText = value;
        })

      Row() {
        Button(I18n.t('ui.action.cancel'))
          .layoutWeight(1)
          .height(44)
          .fontSize(14)
          .backgroundColor('#F1F5F9')
          .fontColor('#475569')
          .borderRadius(12)
          .onClick(() => {
            this.controller?.close();
          })

        Button(I18n.t('ui.action.startImport'))
          .layoutWeight(1)
          .height(44)
          .fontSize(14)
          .margin({ left: 10 })
          .backgroundColor('#047857')
          .borderRadius(12)
          .onClick(() => {
            this.onConfirm(this.urlText);
            this.controller?.close();
          })
      }
      .width('100%')
      .margin({ top: 14 })
    }
    .width('90%')
    .padding(20)
    .backgroundColor('#FFFFFF')
    .borderRadius(18)
  }
}

@CustomDialog
struct ShareQrDialog {
  controller?: CustomDialogController;
  profileName: string = '';
  shareLink: string = '';

  build() {
    Column() {
      Text(I18n.t('dialog.qr.title'))
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#0F172A')
        .width('100%')

      Text(this.profileName)
        .fontSize(14)
        .fontColor('#475569')
        .margin({ top: 8 })
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      QRCode(this.shareLink)
        .width(220)
        .height(220)
        .margin({ top: 16 })
        .backgroundColor('#FFFFFF')

      Text(this.shareLink)
        .fontSize(11)
        .fontColor('#64748B')
        .margin({ top: 12 })
        .maxLines(3)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Button(I18n.t('ui.action.close'))
        .width('100%')
        .height(44)
        .margin({ top: 16 })
        .fontSize(14)
        .backgroundColor('#2563EB')
        .borderRadius(12)
        .onClick(() => {
          this.controller?.close();
        })
    }
    .width('90%')
    .padding(20)
    .backgroundColor('#FFFFFF')
    .borderRadius(18)
  }
}

@CustomDialog
struct ErrorCodeDialog {
  controller?: CustomDialogController;

  build() {
    Column() {
      Row() {
        Text(I18n.t('dialog.error.title'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#0F172A')
        Blank()
        Button(I18n.t('ui.action.close'))
          .height(32)
          .fontSize(12)
          .backgroundColor('#F1F5F9')
          .fontColor('#475569')
          .borderRadius(10)
          .onClick(() => {
            this.controller?.close();
          })
      }
      .width('100%')

      Scroll() {
        Column({ space: 12 }) {
          ForEach(ERROR_CODES, (item: ErrorCodeItem) => {
            Column() {
              Text(item.code)
                .fontSize(13)
                .fontWeight(FontWeight.Bold)
                .fontColor('#B91C1C')
              Text(I18n.language() === 'zh' ? item.meaningZh : item.meaningEn)
                .fontSize(13)
                .fontColor('#0F172A')
                .margin({ top: 3 })
              Text(I18n.language() === 'zh' ? item.hintZh : item.hintEn)
                .fontSize(11)
                .fontColor('#64748B')
                .margin({ top: 3 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
          }, (item: ErrorCodeItem) => item.code)
        }
        .width('100%')
      }
      .width('100%')
      .height(460)
      .margin({ top: 12 })
      .scrollBar(BarState.Off)
    }
    .width('90%')
    .padding(20)
    .backgroundColor('#FFFFFF')
    .borderRadius(18)
  }
}

@Entry
@Component
struct Index {
  private logTimerId: number = -1;
  private vpnController: VpnController = new VpnController();
  private parser: ShareLinkParser = new ShareLinkParser();
  private latencyTester: LatencyTester = new LatencyTester();
  private lastSyncedState: ConnectionState = ConnectionState.Disconnected;
  private linkDialogController: CustomDialogController = new CustomDialogController({
    builder: LinkInputDialog({
      onConfirm: (value: string) => {
        this.importLink(value);
      }
    }),
    autoCancel: true,
    alignment: DialogAlignment.Center
  });
  private subscriptionDialogController?: CustomDialogController;
  private errorDialogController?: CustomDialogController;
  private qrDialogController?: CustomDialogController;

  @State private connectionState: ConnectionState = ConnectionState.Disconnected;
  @State private statusMessage: string = I18n.t('ui.label.ready');
  @State private selectedProfileId: string = '';
  @State private selectedProfileName: string = I18n.t('ui.label.noProfile');
  @State private serverTestMessage: string = I18n.t('ui.label.untested');
  @State private isTestingServer: boolean = false;
  @State private isTestingNetwork: boolean = false;
  @State private runtimeLogs: string[] = [I18n.t('ui.label.noLogs')];
  @State private profiles: ProxyProfile[] = [];
  @State private bypassLan: boolean = true;
  @State private systemVpnActive: boolean = false;
  @State private detailedLogs: boolean = false;
  @State private subscriptionMessage: string = '';
  @State private isImportingSubscription: boolean = false;
  @State private subscriptionUrl: string = '';
  @State private language: AppLanguage = I18n.language();
  @State private networkResults: Array<NetworkResult> = createInitialNetworkResults();

  aboutToAppear(): void {
    this.initializeApp();
    if (this.logTimerId < 0) {
      this.logTimerId = setInterval(() => {
        this.refreshRuntimeLogs();
        this.syncRuntimeState(false);
      }, 2000);
    }
  }

  aboutToDisappear(): void {
    if (this.logTimerId >= 0) {
      clearInterval(this.logTimerId);
      this.logTimerId = -1;
    }
  }

  private async initializeApp(): Promise<void> {
    await this.loadProfiles();
    await this.syncRuntimeState(true);
    await this.refreshRuntimeLogs();
  }

  private isConnected(): boolean {
    return this.connectionState === ConnectionState.Connected;
  }

  private isBusy(): boolean {
    return this.connectionState === ConnectionState.Connecting;
  }

  private stateLabel(): string {
    if (this.isConnected()) {
      return I18n.t('ui.status.connected');
    }
    if (this.isBusy()) {
      return I18n.t('ui.status.connecting');
    }
    if (this.connectionState === ConnectionState.Error) {
      return I18n.t('ui.status.error');
    }
    return I18n.t('ui.status.disconnected');
  }

  private statusColor(): string {
    if (this.isConnected()) {
      return '#047857';
    }
    if (this.isBusy()) {
      return '#B45309';
    }
    if (this.connectionState === ConnectionState.Error) {
      return '#B91C1C';
    }
    return '#64748B';
  }

  private statusBg(): string {
    if (this.isConnected()) {
      return '#D1FAE5';
    }
    if (this.isBusy()) {
      return '#FEF3C7';
    }
    if (this.connectionState === ConnectionState.Error) {
      return '#FEE2E2';
    }
    return '#E2E8F0';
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
    const migrated: ProxyProfile[] = [];
    for (let index = 0; index < stored.profiles.length; index++) {
      const item = stored.profiles[index];
      if ((item.outboundJson ?? '').length > 0) {
        migrated.push(item);
        continue;
      }
      const reparsed = profileFromShareLink(item.shareLink);
      if (reparsed !== null) {
        reparsed.id = item.id;
        reparsed.name = item.name;
        migrated.push(reparsed);
      } else {
        migrated.push(item);
      }
    }
    this.profiles = migrated;
    this.selectedProfileId = stored.selectedProfileId;
    this.subscriptionUrl = await ProfileStore.loadSubscriptionUrl(context);
    const selected = this.findSelectedProfile();
    if (selected) {
      this.selectedProfileName = selected.name;
      this.statusMessage = I18n.f('ui.label.loaded', [selected.name]);
    }
  }

  private async persistProfiles(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (!context) {
      return;
    }
    await ProfileStore.save(context, this.profiles, this.selectedProfileId);
    if (this.subscriptionUrl.length > 0) {
      await ProfileStore.saveSubscriptionUrl(context, this.subscriptionUrl);
    }
  }

  private async syncRuntimeState(appendLog: boolean): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (!context) {
      return;
    }
    const result = await this.vpnController.syncRuntimeState(context);
    this.connectionState = result.state;
    this.systemVpnActive = this.vpnController.getSystemVpnActive();
    if (result.message.length > 0) {
      this.statusMessage = result.message;
    }
    if (appendLog && result.state !== this.lastSyncedState) {
      this.appendUiLog('运行状态同步。', result.message, result.ok ? 'info' : 'error');
    }
    this.lastSyncedState = result.state;
  }

  private showToast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message, duration: 2200 });
    } catch (error) {
    }
  }

  private async toggleConnection(): Promise<void> {
    if (this.isBusy()) {
      return;
    }
    const wasConnected = this.isConnected();
    this.connectionState = wasConnected ? ConnectionState.Disconnected : ConnectionState.Connecting;
    this.statusMessage = wasConnected ? I18n.t('ui.label.stopping') : I18n.t('ui.label.starting');
    const context = this.getUIContext().getHostContext();
    this.appendUiLog(wasConnected ? '点击停止。' : '点击启动。', this.selectedProfileName);
    const result = wasConnected
      ? await this.vpnController.stop(context)
      : await this.vpnController.start(this.findSelectedProfile(), context, this.bypassLan);
    this.connectionState = result.state;
    this.statusMessage = result.message;
    this.systemVpnActive = this.vpnController.getSystemVpnActive();
    this.lastSyncedState = result.state;
    this.appendUiLog(wasConnected ? '停止结果。' : '启动结果。', result.message, result.ok ? 'info' : 'error');
    if (result.ok && result.state === ConnectionState.Connected) {
      this.showToast(I18n.t('ui.toast.connected'));
    } else if (!result.ok) {
      this.showToast(result.message);
    } else if (wasConnected) {
      this.showToast(I18n.t('ui.toast.disconnected'));
    }
    await this.refreshRuntimeLogs();
  }

  private async importLink(rawValue: string): Promise<void> {
    const result = this.parser.parse(rawValue);
    if (!result.ok || !result.profile) {
      this.statusMessage = result.error ?? I18n.t('log.linkImportFail');
      this.connectionState = ConnectionState.Error;
      this.appendUiLog('链接导入失败。', this.statusMessage, 'error');
      this.showToast(this.statusMessage);
      return;
    }

    const profile = result.profile;
    const existingProfiles = this.profiles.filter((item: ProxyProfile) => item.shareLink !== profile.shareLink);
    this.profiles = [profile, ...existingProfiles];
    this.selectedProfileId = profile.id;
    this.selectedProfileName = profile.name;
    this.connectionState = this.vpnController.getState();
    this.statusMessage = I18n.f('ui.label.imported', [profile.name]);
    await this.persistProfiles();
    this.appendUiLog('节点已导入。', `${profile.name} ${profile.server}:${profile.port}`);
    this.showToast(I18n.f('ui.toast.imported', [profile.name]));
  }

  private openSubscriptionDialog(): void {
    this.subscriptionDialogController = new CustomDialogController({
      builder: SubscriptionDialog({
        initialUrl: this.subscriptionUrl,
        onConfirm: (value: string) => {
          this.importSubscription(value);
        }
      }),
      autoCancel: true,
      alignment: DialogAlignment.Center
    });
    this.subscriptionDialogController.open();
  }

  private async importSubscription(rawUrl: string): Promise<void> {
    if (this.isImportingSubscription) {
      return;
    }
    const url = rawUrl.trim();
    if (url.length === 0) {
      this.statusMessage = I18n.t('ui.label.subEmpty');
      return;
    }
    this.isImportingSubscription = true;
    this.subscriptionMessage = I18n.t('ui.label.importingSub');
    this.statusMessage = I18n.t('ui.label.importingSub');
    this.appendUiLog('开始导入订阅。', '');
    try {
      const result = await SubscriptionService.fetch(url);
      this.subscriptionMessage = result.message;
      this.statusMessage = result.message;
      if (!result.ok || result.nodes.length === 0) {
        this.appendUiLog('订阅导入失败。', result.message, 'error');
        this.showToast(result.message);
        return;
      }

      this.subscriptionUrl = url;
      const merged = this.profiles.slice();
      let added = 0;
      let selectedId = '';
      let selectedName = '';
      for (let index = 0; index < result.nodes.length; index++) {
        const node = result.nodes[index];
        const existing = merged.find((item: ProxyProfile) => {
          return item.shareLink === node.shareLink ||
            (item.server === node.server && item.port === node.port && item.userId === node.userId);
        });
        if (existing !== undefined) {
          if (selectedId.length === 0) {
            selectedId = existing.id;
            selectedName = existing.name;
          }
          continue;
        }
        merged.push(node);
        added++;
        if (selectedId.length === 0) {
          selectedId = node.id;
          selectedName = node.name;
        }
      }
      this.profiles = merged;
      this.selectedProfileId = selectedId;
      this.selectedProfileName = selectedName.length > 0 ? selectedName : I18n.t('ui.label.noProfile');
      await this.persistProfiles();
      this.appendUiLog('订阅导入完成。', I18n.f('ui.toast.subImported', [`${added}`]));
      this.showToast(I18n.f('ui.toast.subImported', [`${added}`]));
    } catch (error) {
      this.subscriptionMessage = I18n.f('sub.fetchFail', [this.errorMessage(error)]);
      this.statusMessage = this.subscriptionMessage;
      this.appendUiLog('订阅导入异常。', this.subscriptionMessage, 'error');
      this.showToast(this.subscriptionMessage);
    } finally {
      this.isImportingSubscription = false;
      await this.refreshRuntimeLogs();
    }
  }

  private async scanQrCode(): Promise<void> {
    this.appendUiLog('扫码启动。');
    try {
      const context = this.getUIContext().getHostContext();
      if (!context) {
        this.statusMessage = I18n.t('ui.label.noContext');
        return;
      }
      const result = await scanBarcode.startScanForResult(context, {
        scanTypes: [scanCore.ScanType.QR_CODE],
        enableAlbum: true
      });
      const value = result.originalValue.trim();
      if (isNodeLink(value)) {
        await this.importLink(value);
      } else if (value.toLowerCase().startsWith('http://') || value.toLowerCase().startsWith('https://')) {
        await this.importSubscription(value);
      } else {
        this.statusMessage = I18n.t('ui.label.scanInvalid');
        this.appendUiLog('扫码结果无法识别。', value, 'error');
        this.showToast(this.statusMessage);
      }
    } catch (error) {
      this.statusMessage = I18n.t('ui.label.scanFail');
      this.appendUiLog('扫码取消或失败。', this.errorMessage(error), 'error');
    }
  }

  private showSelectedQr(): void {
    const selected = this.findSelectedProfile();
    if (!selected) {
      this.statusMessage = I18n.t('ui.label.selectFirst');
      this.showToast(this.statusMessage);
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
      this.statusMessage = I18n.t('ui.label.stopBeforeSwitch');
      this.appendUiLog('切换节点被阻止。', this.statusMessage, 'error');
      this.showToast(this.statusMessage);
      return;
    }

    this.selectedProfileId = profile.id;
    this.selectedProfileName = profile.name;
    this.statusMessage = I18n.f('ui.label.selectedNode', [profile.name]);
    this.connectionState = this.vpnController.getState();
    this.persistProfiles();
    this.appendUiLog('已选择节点。', profile.name);
  }

  private async deleteProfile(profile: ProxyProfile): Promise<void> {
    if (profile.id === this.selectedProfileId && this.isConnected()) {
      this.statusMessage = I18n.t('ui.label.stopBeforeDelete');
      this.appendUiLog('删除被阻止。', this.statusMessage, 'error');
      this.showToast(this.statusMessage);
      return;
    }

    const nextProfiles = this.profiles.filter((item: ProxyProfile) => item.id !== profile.id);
    this.profiles = nextProfiles;
    if (profile.id === this.selectedProfileId) {
      const nextSelected = nextProfiles.length > 0 ? nextProfiles[0] : undefined;
      this.selectedProfileId = nextSelected ? nextSelected.id : '';
      this.selectedProfileName = nextSelected ? nextSelected.name : I18n.t('ui.label.noProfile');
    }
    this.statusMessage = I18n.f('ui.label.deleted', [profile.name]);
    await this.persistProfiles();
    this.appendUiLog('已删除节点。', profile.name);
  }

  private async testServerLatency(): Promise<void> {
    if (this.isTestingServer) {
      return;
    }
    this.isTestingServer = true;
    this.serverTestMessage = I18n.t('ui.action.testing');
    this.appendUiLog('开始节点 TCP 测试。', this.selectedProfileName);
    const result = await this.latencyTester.testProfileServer(this.findSelectedProfile());
    this.serverTestMessage = result.message;
    this.statusMessage = result.message;
    this.isTestingServer = false;
    this.appendUiLog('节点 TCP 测试结果。', result.message, result.ok ? 'info' : 'error');
    this.showToast(result.message);
    await this.refreshRuntimeLogs();
  }

  private async testNetwork(): Promise<void> {
    if (this.isTestingNetwork) {
      return;
    }
    this.isTestingNetwork = true;
    this.appendUiLog('开始网络测试。', '');
    const reset: Array<NetworkResult> = [];
    for (let index = 0; index < this.networkResults.length; index++) {
      const item = this.networkResults[index];
      reset.push(makeNetworkResult(item.key, item.nameKey, item.host, item.url, false, false, -1, I18n.t('net.testing')));
    }
    this.networkResults = reset;

    const tasks: Array<Promise<void>> = [];
    for (let index = 0; index < this.networkResults.length; index++) {
      tasks.push(this.testOneNetwork(index));
    }
    await Promise.all(tasks);

    this.isTestingNetwork = false;
    const summary = this.networkSummary();
    this.statusMessage = summary;
    this.appendUiLog('网络测试结果。', summary, this.reachableCount() > 0 ? 'info' : 'error');
    this.showToast(summary);
    await this.refreshRuntimeLogs();
  }

  private async testOneNetwork(index: number): Promise<void> {
    const target = this.networkResults[index];
    try {
      const result = await this.latencyTester.testUrl(target.url);
      const next = this.networkResults.slice();
      next[index] = makeNetworkResult(
        target.key,
        target.nameKey,
        target.host,
        target.url,
        result.ok,
        true,
        result.latencyMs === undefined ? -1 : result.latencyMs,
        result.message
      );
      this.networkResults = next;
    } catch (error) {
      const next = this.networkResults.slice();
      next[index] = makeNetworkResult(target.key, target.nameKey, target.host, target.url, false, true, -1, this.errorMessage(error));
      this.networkResults = next;
    }
  }

  private reachableCount(): number {
    let count = 0;
    for (let index = 0; index < this.networkResults.length; index++) {
      if (this.networkResults[index].tested && this.networkResults[index].ok) {
        count++;
      }
    }
    return count;
  }

  private testedCount(): number {
    let count = 0;
    for (let index = 0; index < this.networkResults.length; index++) {
      if (this.networkResults[index].tested) {
        count++;
      }
    }
    return count;
  }

  private networkSummary(): string {
    const tested = this.testedCount();
    if (tested === 0) {
      return I18n.t('ui.label.untested');
    }
    return I18n.f('net.summary', [`${this.reachableCount()}`, `${tested}`]);
  }

  private appendUiLog(message: string, details: string = '', level: string = 'info'): void {
    const context = this.getUIContext().getHostContext();
    if (!context) {
      return;
    }
    DiagnosticLog.append(context, {
      at: Date.now(),
      level: level,
      source: 'ui',
      message: message,
      details: details
    });
  }

  private async refreshRuntimeLogs(): Promise<void> {
    const context = this.getUIContext().getHostContext();
    if (!context) {
      return;
    }
    const events = await DiagnosticLog.read(context, 16);
    if (events.length === 0) {
      this.runtimeLogs = [I18n.t('ui.label.noLogs')];
      return;
    }
    this.runtimeLogs = events.slice(0, 8).map((event: DiagnosticEvent) => this.formatDiagnosticEvent(event));
  }

  private clearRuntimeLogs(): void {
    const context = this.getUIContext().getHostContext();
    if (!context) {
      return;
    }
    DiagnosticLog.clear(context);
    this.runtimeLogs = [I18n.t('ui.label.logsCleared')];
    this.appendUiLog('日志已清空。');
  }

  private openErrorCodes(): void {
    this.errorDialogController = new CustomDialogController({
      builder: ErrorCodeDialog(),
      autoCancel: true,
      alignment: DialogAlignment.Center
    });
    this.errorDialogController.open();
  }

  private errorMessage(error: Object): string {
    if (error instanceof Error) {
      return error.message;
    }
    try {
      const json = JSON.stringify(error);
      if (json && json !== '{}') {
        return json;
      }
    } catch (stringifyError) {
    }
    return `${error}`;
  }

  private formatDiagnosticEvent(event: DiagnosticEvent): string {
    const date = new Date(event.at);
    const time = `${this.twoDigits(date.getHours())}:${this.twoDigits(date.getMinutes())}:${this.twoDigits(date.getSeconds())}`;
    const detail = event.details && event.details.length > 0 ? ` ${event.details}` : '';
    if (this.detailedLogs) {
      return `${time} [${event.level}] ${event.message}${detail}`;
    }
    if (I18n.language() !== 'zh') {
      return `${time} [${event.level}] ${I18n.logMessage(event.message)}${detail}`;
    }
    const text = this.presentEvent(event);
    return event.level === 'error' ? `${time} [错误] ${text}` : `${time} ${text}`;
  }

  private presentEvent(event: DiagnosticEvent): string {
    const details = event.details ?? '';
    switch (event.message) {
      case 'VpnEntryAbility onCreate.':
        return 'VPN 扩展已创建';
      case 'VpnEntryAbility onRequest.':
        return '收到 VPN 请求';
      case 'VPN request ignored: session is already starting/running.':
        return '忽略重复启动请求';
      case 'VPN start requested.':
        return '开始启动 VPN';
      case 'Node outbound validated.':
        return '节点配置校验通过';
      case 'Xray pre-start stop requested.':
        return '准备 Xray';
      case 'VPN connection object created.':
        return '已创建 VPN 连接';
      case 'Process network protected (before create).':
        return '扩展进程网络已保护';
      case 'Process network protect skipped (before create).':
        return '进程保护跳过（创建前）';
      case 'VPN create succeeded (legacy mode).':
        return '系统 VPN 网卡创建成功';
      case 'VPN create succeeded (vpnId mode).':
        return '系统 VPN 网卡创建成功';
      case 'VPN TUN created.':
        return 'TUN 网卡就绪';
      case 'Process network protected (after create).':
        return '扩展进程网络已保护';
      case 'Process network protect skipped (after create).':
        return '进程保护跳过（创建后）';
      case 'Xray TUN fd configured.':
        return 'TUN 已交给 Xray';
      case 'Node dial address resolved.':
        return '节点地址解析完成';
      case 'Xray config generated.':
        return 'Xray 配置生成完成';
      case 'Xray core started.':
        return 'Xray 内核启动成功';
      case 'Native VPN bridge started.':
        return 'VPN 启动成功';
      case 'VPN cleanup started.':
        return '开始清理 VPN';
      case 'Xray stop requested.':
        return '正在停止 Xray';
      case 'Xray already stopped.':
        return 'Xray 已停止';
      case 'VPN connection destroyed.':
        return '系统 VPN 已销毁';
      case 'VPN cleanup finished.':
        return 'VPN 已清理';
      case 'VpnEntryAbility onDestroy.':
        return 'VPN 扩展已销毁';
      case 'VPN start failed.':
        return details.length > 0 ? `VPN 启动失败：${details}` : 'VPN 启动失败';
      case 'VPN start ignored: already starting.':
        return '忽略重复启动';
      case 'VPN destroy failed.':
        return details.length > 0 ? `销毁 VPN 失败：${details}` : '销毁 VPN 失败';
      case 'Xray stop failed.':
        return details.length > 0 ? `停止 Xray 失败：${details}` : '停止 Xray 失败';
      case 'Stop cleanup failed.':
        return details.length > 0 ? `停止清理失败：${details}` : '停止清理失败';
      case 'Destroy cleanup failed.':
        return details.length > 0 ? `销毁清理失败：${details}` : '销毁清理失败';
      case 'VPN extension is starting.':
        return 'VPN 扩展启动中';
      case 'VPN started. Xray core confirmed.':
        return 'VPN 启动成功';
      case 'VPN stopped.':
        return 'VPN 已停止';
      case '启动结果。':
        return event.level === 'error'
          ? (details.length > 0 ? `启动失败：${details}` : '启动失败')
          : '启动成功';
      case '停止结果。':
        return event.level === 'error' ? '停止失败' : '已停止';
      case '运行状态同步。':
        return '状态已同步';
      case '点击启动。':
        return '点击启动';
      case '点击停止。':
        return '点击停止';
      case '开始导入订阅。':
        return '开始导入订阅';
      case '订阅导入完成。':
        return details.length > 0 ? `订阅导入完成：${details}` : '订阅导入完成';
      case '订阅导入失败。':
        return details.length > 0 ? `订阅导入失败：${details}` : '订阅导入失败';
      case '订阅导入异常。':
        return details.length > 0 ? `订阅导入异常：${details}` : '订阅导入异常';
      case '节点已导入。':
        return details.length > 0 ? `节点已导入：${details}` : '节点已导入';
      case '链接导入失败。':
        return details.length > 0 ? `链接导入失败：${details}` : '链接导入失败';
      case '已选择节点。':
        return details.length > 0 ? `已选择节点：${details}` : '已选择节点';
      case '已删除节点。':
        return details.length > 0 ? `已删除节点：${details}` : '已删除节点';
      case '日志已清空。':
        return '日志已清空';
      case '局域网直连已切换。':
        return `局域网直连：${details}`;
      case '扫码启动。':
        return '打开扫码';
      case '扫码取消或失败。':
        return details.length > 0 ? `扫码取消或失败：${details}` : '扫码取消或失败';
      case '扫码结果无法识别。':
        return '扫码结果无法识别';
      case '切换节点被阻止。':
        return details.length > 0 ? details : '切换节点被阻止';
      case '删除被阻止。':
        return details.length > 0 ? details : '删除被阻止';
      case '开始节点 TCP 测试。':
        return '开始节点测试';
      case '节点 TCP 测试结果。':
        return this.friendlyLatency(details, '节点可达', '节点测试失败');
      case '开始网络测试。':
        return '开始网络测试';
      case '网络测试结果。':
        return details.length > 0 ? `网络测试：${details}` : '网络测试完成';
      case '系统已无 VPN，状态已纠正。':
        return '系统无 VPN，状态已纠正';
      case 'VPN 未连接。':
        return '未连接';
      case 'VPN 已断开（系统无 VPN）。':
        return '已断开';
      default:
        return event.level === 'error' && details.length > 0 ? `${event.message} ${details}` : event.message;
    }
  }

  private friendlyLatency(details: string, successWord: string, failWord: string): string {
    const match = /延迟 ([0-9]+) ms/.exec(details);
    if (details.includes(successWord) && match !== null) {
      return `${successWord}，延迟 ${match[1]} ms`;
    }
    return details.length > 0 ? `${failWord}：${details}` : failWord;
  }

  private twoDigits(value: number): string {
    return value < 10 ? `0${value}` : `${value}`;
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

  @Builder
  header() {
    Row() {
      Column() {
        Text('V2rayHOS')
          .fontSize(26)
          .fontWeight(FontWeight.Bold)
          .fontColor('#0F172A')
        Text(I18n.t('ui.subtitle'))
          .fontSize(12)
          .fontColor('#64748B')
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      Row({ space: 6 }) {
        Circle({ width: 8, height: 8 })
          .fill(this.statusColor())
        Text(this.stateLabel())
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.statusColor())
      }
      .padding({ left: 12, right: 12, top: 6, bottom: 6 })
      .backgroundColor(this.statusBg())
      .borderRadius(20)
    }
    .width('100%')
    .padding({ left: 20, right: 20, top: 16, bottom: 8 })
  }

  @Builder
  statusCard() {
    Column() {
      Column() {
        Text(this.selectedProfileName)
          .fontSize(22)
          .fontWeight(FontWeight.Medium)
          .fontColor('#0F172A')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.statusMessage)
          .fontSize(13)
          .fontColor('#64748B')
          .margin({ top: 6 })
          .maxLines(3)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Row({ space: 8 }) {
        Text(this.systemVpnActive ? I18n.t('ui.chip.systemVpnOn') : I18n.t('ui.chip.systemVpnOff'))
          .fontSize(11)
          .fontColor(this.systemVpnActive ? '#047857' : '#64748B')
          .padding({ left: 10, right: 10, top: 4, bottom: 4 })
          .backgroundColor(this.systemVpnActive ? '#D1FAE5' : '#F1F5F9')
          .borderRadius(10)
        Text(this.bypassLan ? I18n.t('ui.chip.lanDirect') : I18n.t('ui.chip.globalProxy'))
          .fontSize(11)
          .fontColor('#1D4ED8')
          .padding({ left: 10, right: 10, top: 4, bottom: 4 })
          .backgroundColor('#DBEAFE')
          .borderRadius(10)
        Blank()
        Button(this.language === 'zh' ? 'EN' : '中')
          .height(26)
          .fontSize(10)
          .fontColor('#475569')
          .backgroundColor('#F1F5F9')
          .borderRadius(8)
          .onClick(() => {
            this.language = I18n.toggle();
            this.getUIContext().getRouter().replaceUrl({ url: 'pages/Index' });
          })
      }
      .width('100%')
      .margin({ top: 12 })

      Button(this.isConnected() ? I18n.t('ui.action.stop') : (this.isBusy() ? I18n.t('ui.action.connecting') : I18n.t('ui.action.start')))
        .width('100%')
        .height(52)
        .fontSize(17)
        .fontWeight(FontWeight.Bold)
        .fontColor('#FFFFFF')
        .backgroundColor(this.isConnected() ? '#DC2626' : (this.isBusy() ? '#93C5FD' : '#2563EB'))
        .borderRadius(14)
        .enabled(!this.isBusy())
        .margin({ top: 16 })
        .onClick(() => {
          this.toggleConnection();
        })

      Row() {
        Text(I18n.t('ui.label.lanDirect'))
          .fontSize(14)
          .fontColor('#334155')
        Blank()
        Toggle({ type: ToggleType.Switch, isOn: this.bypassLan })
          .onChange((isOn: boolean) => {
            this.bypassLan = isOn;
            this.appendUiLog('局域网直连已切换。', isOn ? '开' : '关');
          })
      }
      .width('100%')
      .margin({ top: 10 })
    }
    .width('100%')
    .padding(18)
    .backgroundColor('#FFFFFF')
    .borderRadius(18)
    .shadow({ radius: 16, color: '#14000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  actionsCard() {
    Column() {
      Text(I18n.t('ui.section.import'))
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor('#64748B')
        .width('100%')

      Row({ space: 10 }) {
        Button({ type: ButtonType.Normal }) {
          Column({ space: 2 }) {
            Text(I18n.t('ui.action.scan')).fontSize(13).fontWeight(FontWeight.Medium).fontColor('#FFFFFF')
            Text(I18n.t('ui.action.scanSub')).fontSize(10).fontColor('#FFFFFF').opacity(0.75)
          }
        }
        .layoutWeight(1)
        .height(56)
        .backgroundColor('#111827')
        .borderRadius(12)
        .onClick(() => {
          this.scanQrCode();
        })

        Button({ type: ButtonType.Normal }) {
          Column({ space: 2 }) {
            Text(I18n.t('ui.action.manual')).fontSize(13).fontWeight(FontWeight.Medium).fontColor('#FFFFFF')
            Text(I18n.t('ui.action.manualSub')).fontSize(10).fontColor('#FFFFFF').opacity(0.75)
          }
        }
        .layoutWeight(1)
        .height(56)
        .backgroundColor('#334155')
        .borderRadius(12)
        .onClick(() => {
          this.linkDialogController.open();
        })

        Button({ type: ButtonType.Normal }) {
          Column({ space: 2 }) {
            Text(this.isImportingSubscription ? I18n.t('ui.action.importing') : I18n.t('ui.action.subscription')).fontSize(13).fontWeight(FontWeight.Medium).fontColor('#FFFFFF')
            Text(I18n.t('ui.action.subscriptionSub')).fontSize(10).fontColor('#FFFFFF').opacity(0.75)
          }
        }
        .layoutWeight(1)
        .height(56)
        .backgroundColor('#047857')
        .borderRadius(12)
        .enabled(!this.isImportingSubscription)
        .onClick(() => {
          this.openSubscriptionDialog();
        })
      }
      .width('100%')
      .margin({ top: 8 })

      Divider()
        .color('#E2E8F0')
        .margin({ top: 14, bottom: 12 })

      Text(I18n.t('ui.section.test'))
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor('#64748B')
        .width('100%')

      Row({ space: 10 }) {
        Button({ type: ButtonType.Normal }) {
          Column({ space: 2 }) {
            Text(this.isTestingServer ? I18n.t('ui.action.testing') : I18n.t('ui.action.nodeTcp')).fontSize(13).fontWeight(FontWeight.Medium).fontColor('#FFFFFF')
            Text(this.serverTestMessage).fontSize(10).fontColor('#FFFFFF').opacity(0.75).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .layoutWeight(1)
        .height(56)
        .backgroundColor('#0F766E')
        .borderRadius(12)
        .enabled(!this.isTestingServer)
        .onClick(() => {
          this.testServerLatency();
        })

        Button({ type: ButtonType.Normal }) {
          Column({ space: 2 }) {
            Text(this.isTestingNetwork ? I18n.t('ui.action.testing') : I18n.t('net.title')).fontSize(13).fontWeight(FontWeight.Medium).fontColor('#FFFFFF')
            Text(this.networkSummary()).fontSize(10).fontColor('#FFFFFF').opacity(0.75).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .layoutWeight(1)
        .height(56)
        .backgroundColor('#0E7490')
        .borderRadius(12)
        .enabled(!this.isTestingNetwork)
        .onClick(() => {
          this.testNetwork();
        })
      }
      .width('100%')
      .margin({ top: 8 })

      Button(I18n.t('ui.action.showQr'))
        .width('100%')
        .height(44)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor('#FFFFFF')
        .backgroundColor('#334155')
        .borderRadius(12)
        .margin({ top: 10 })
        .onClick(() => {
          this.showSelectedQr();
        })

      if (this.subscriptionMessage.length > 0) {
        Text(this.subscriptionMessage)
          .width('100%')
          .fontSize(11)
          .fontColor('#047857')
          .margin({ top: 10 })
          .maxLines(3)
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
    .borderRadius(18)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  networkCard() {
    Column() {
      Row() {
        Column() {
          Text(I18n.t('net.title'))
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor('#0F172A')
          Text(I18n.t('net.hint'))
            .fontSize(11)
            .fontColor('#64748B')
            .margin({ top: 4 })
            .maxLines(2)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Button(this.isTestingNetwork ? I18n.t('ui.action.testing') : I18n.t('net.start'))
          .height(34)
          .fontSize(12)
          .backgroundColor('#0E7490')
          .borderRadius(10)
          .enabled(!this.isTestingNetwork)
          .onClick(() => {
            this.testNetwork();
          })
      }
      .width('100%')

      ForEach(this.networkResults, (item: NetworkResult) => {
        Row() {
          Column() {
            Text(I18n.t(item.nameKey))
              .fontSize(13)
              .fontColor('#0F172A')
            Text(item.host)
              .fontSize(10)
              .fontColor('#94A3B8')
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          if (!item.tested) {
            Text(item.message.length > 0 ? item.message : I18n.t('ui.label.untested'))
              .fontSize(11)
              .fontColor('#94A3B8')
          } else if (item.ok) {
            Text(`${item.latencyMs} ms`)
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor('#047857')
          } else {
            Text(I18n.t('net.unavailable'))
              .fontSize(11)
              .fontColor('#B91C1C')
          }
        }
        .width('100%')
        .padding({ top: 9, bottom: 9 })

        Divider()
          .color('#F1F5F9')
      }, (item: NetworkResult) => `${item.key}-${item.tested}-${item.ok}-${item.latencyMs}`)

      if (this.testedCount() > 0) {
        Text(I18n.f('net.summary', [`${this.reachableCount()}`, `${this.testedCount()}`]))
          .fontSize(11)
          .fontColor('#64748B')
          .margin({ top: 8 })
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
    .borderRadius(18)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  logsCard() {
    Column() {
      Row() {
        Text(I18n.t('ui.label.logs'))
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor('#0F172A')
        Blank()
        Text(I18n.t('ui.label.detailed'))
          .fontSize(11)
          .fontColor('#64748B')
        Toggle({ type: ToggleType.Switch, isOn: this.detailedLogs })
          .width(38)
          .height(22)
          .margin({ left: 4, right: 8 })
          .onChange((isOn: boolean) => {
            this.detailedLogs = isOn;
            this.refreshRuntimeLogs();
          })
        Button(I18n.t('ui.action.errorCodes'))
          .height(28)
          .fontSize(11)
          .backgroundColor('#FEE2E2')
          .fontColor('#B91C1C')
          .borderRadius(8)
          .onClick(() => {
            this.openErrorCodes();
          })
      }
      .width('100%')

      if (this.runtimeLogs.length === 0) {
        Text(I18n.t('ui.label.noLogs'))
          .fontSize(11)
          .fontColor('#94A3B8')
          .margin({ top: 10 })
      } else {
        ForEach(this.runtimeLogs, (item: string) => {
          Text(item)
            .width('100%')
            .fontSize(11)
            .fontColor(item.includes('[错误]') || item.includes('[error]') || item.includes('失败') || item.includes('failed') ? '#B91C1C' : '#334155')
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .margin({ top: 6 })
        }, (item: string, index: number) => `${index}-${item}`)
      }

      Row({ space: 8 }) {
        Button(I18n.t('ui.action.refresh'))
          .layoutWeight(1)
          .height(32)
          .fontSize(12)
          .backgroundColor('#EFF6FF')
          .fontColor('#1D4ED8')
          .borderRadius(10)
          .onClick(() => {
            this.refreshRuntimeLogs();
          })
        Button(I18n.t('ui.action.clear'))
          .layoutWeight(1)
          .height(32)
          .fontSize(12)
          .backgroundColor('#F1F5F9')
          .fontColor('#475569')
          .borderRadius(10)
          .onClick(() => {
            this.clearRuntimeLogs();
          })
      }
      .width('100%')
      .margin({ top: 12 })
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
    .borderRadius(18)
    .shadow({ radius: 16, color: '#10000000', offsetX: 0, offsetY: 4 })
  }

  @Builder
  nodeCard(profile: ProxyProfile) {
    Column() {
      Row() {
        Column({ space: 3 }) {
          Text(profile.name)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#0F172A')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(`${profile.protocol} · ${profile.network ?? 'tcp'} · ${profile.security ?? 'none'}`)
            .fontSize(11)
            .fontColor('#64748B')
          Text(`${this.fieldValue(profile.server)}:${this.portValue(profile.port)}`)
            .fontSize(12)
            .fontColor('#475569')
          if (profile.sni) {
            Text(`SNI ${profile.sni}`)
              .fontSize(10)
              .fontColor('#94A3B8')
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .onClick(() => {
          this.selectProfile(profile);
        })

        Column({ space: 8 }) {
          if (profile.id === this.selectedProfileId) {
            Text(I18n.t('ui.label.selected'))
              .fontSize(11)
              .fontColor('#1D4ED8')
              .padding({ left: 8, right: 8, top: 3, bottom: 3 })
              .backgroundColor('#DBEAFE')
              .borderRadius(8)
          }
          Button(I18n.t('ui.action.share'))
            .width(64)
            .height(30)
            .fontSize(12)
            .backgroundColor('#2563EB')
            .borderRadius(8)
            .onClick(() => {
              this.showProfileQr(profile);
            })
          Button(I18n.t('ui.action.delete'))
            .width(64)
            .height(30)
            .fontSize(12)
            .backgroundColor('#FEE2E2')
            .fontColor('#B91C1C')
            .borderRadius(8)
            .onClick(() => {
              this.deleteProfile(profile);
            })
        }
        .alignItems(HorizontalAlign.End)
        .margin({ left: 10 })
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .backgroundColor(profile.id === this.selectedProfileId ? '#EFF6FF' : '#FFFFFF')
    .border({
      width: profile.id === this.selectedProfileId ? 1.5 : 1,
      color: profile.id === this.selectedProfileId ? '#2563EB' : '#E2E8F0'
    })
    .borderRadius(16)
  }

  build() {
    Column() {
      this.header()

      List({ space: 12 }) {
        ListItem() {
          this.statusCard()
        }
        ListItem() {
          this.actionsCard()
        }
        ListItem() {
          this.networkCard()
        }
        ListItem() {
          this.logsCard()
        }
        ListItem() {
          Row() {
            Text(`${I18n.t('ui.label.nodes')} (${this.profiles.length})`)
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor('#334155')
            Blank()
            Text(this.systemVpnActive ? I18n.t('ui.chip.systemVpnOn') : I18n.t('ui.chip.systemVpnOff'))
              .fontSize(11)
              .fontColor('#64748B')
          }
          .width('100%')
          .padding({ left: 4, right: 4, top: 4 })
        }
        ForEach(this.profiles, (profile: ProxyProfile) => {
          ListItem() {
            this.nodeCard(profile)
          }
        }, (profile: ProxyProfile) => profile.id)
      }
      .layoutWeight(1)
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 16 })
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F1F5F9')
  }
}
