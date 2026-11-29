import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { vpnExtension, VpnExtensionAbility } from '@kit.NetworkKit';
import Want from '@ohos.app.ability.Want';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { NativeCoreBridge } from '../core/NativeCoreBridge';
import { buildTunConfig, errorText, validateOutboundJson } from '../core/XrayConfig';
import { DiagnosticLog } from '../services/DiagnosticLog';
import {
  VpnPendingPayload,
  VpnRuntimeState,
  VpnStatusStore
} from '../storage/VpnStatusStore';
import { VpnConfigShape, createVpnConfig, resolveNodeIpv4s } from '../vpn/VpnConfigFactory';

const DOMAIN: number = 0x0002;
const TAG: string = 'VpnEntryAbility';
const VPN_COMMAND_KEY: string = 'command';
const VPN_COMMAND_STOP: string = 'stop';
const HEARTBEAT_INTERVAL_MS: number = 2000;

export default class VpnEntryAbility extends VpnExtensionAbility {
  private vpnConnection: vpnExtension.VpnConnection | null = null;
  private nativeCore: NativeCoreBridge = new NativeCoreBridge();
  private tunFd: number = -1;
  private vpnSessionId: string = '';
  private cleaningUp: boolean = false;
  private starting: boolean = false;
  private heartbeatTimer: number = -1;

  onCreate(want: Want): void {
    this.emitInfo('VpnEntryAbility onCreate.');
    if (this.isStopCommand(want)) {
      this.cleanup().catch((error: Object) => {
        this.emitError('Stop cleanup failed.', errorText(error));
      });
      return;
    }
    this.startVpn(want).catch((error: Object) => {
      this.handleStartFailure(error).catch(() => {
      });
    });
  }

  onRequest(want: Want, startId: number): void {
    this.emitInfo('VpnEntryAbility onRequest.', `startId=${startId}`);
    if (this.isStopCommand(want)) {
      this.cleanup().catch((error: Object) => {
        this.emitError('Stop cleanup failed.', errorText(error));
      });
      return;
    }
    // HarmonyOS may call onCreate and onRequest for the same first start.
    // Do not clean up a session that onCreate is still bringing up.
    if (this.starting || this.tunFd > 0 || this.vpnConnection !== null) {
      this.emitInfo('VPN request ignored: session is already starting/running.', `startId=${startId}`);
      return;
    }
    this.restartVpn(want).catch((error: Object) => {
      this.handleStartFailure(error).catch(() => {
      });
    });
  }

  onDestroy(): void {
    this.emitInfo('VpnEntryAbility onDestroy.');
    this.cleanup().catch((error: Object) => {
      this.emitError('Destroy cleanup failed.', errorText(error));
    });
  }

  private async restartVpn(want: Want): Promise<void> {
    await this.cleanup(false);
    await this.startVpn(want);
  }

  private async startVpn(want: Want): Promise<void> {
    if (this.starting) {
      this.emitInfo('VPN start ignored: already starting.');
      return;
    }
    this.starting = true;

    try {
      this.writeStatus(VpnRuntimeState.Starting, 'VPN extension is starting.');
      const payload = this.readPayload(want);
      if (payload === null) {
        throw new Error('未找到待启动的节点配置（filesDir/v2rayhos-pending.json）。');
      }
      this.emitInfo(
        'VPN start requested.',
        `profile=${payload.profileName}, server=${payload.server}, bypassLan=${payload.bypassLan}`
      );

      const validation = validateOutboundJson(payload.outboundJson);
      if (!validation.valid) {
        throw new Error(validation.message);
      }
      this.emitInfo('Node outbound validated.', validation.message);

      const preStop = this.nativeCore.stopXray();
      this.emitInfo('Xray pre-start stop requested.', preStop.message);

      this.vpnConnection = vpnExtension.createVpnConnection(this.context);
      const connection = this.vpnConnection;
      this.emitInfo('VPN connection object created.');

      try {
        await connection.protectProcessNet();
        this.emitInfo('Process network protected (before create).');
      } catch (error) {
        this.emitInfo('Process network protect skipped (before create).', errorText(error));
      }

      this.tunFd = await this.createTun(payload);
      if (this.tunFd <= 0) {
        throw new Error(`VPN TUN fd 无效: ${this.tunFd}`);
      }
      this.emitInfo('VPN TUN created.', `tunFd=${this.tunFd}`);

      try {
        await connection.protectProcessNet();
        this.emitInfo('Process network protected (after create).');
      } catch (error) {
        this.emitInfo('Process network protect skipped (after create).', errorText(error));
      }

      const tunResult = this.nativeCore.setTunFd(this.tunFd);
      if (!tunResult.ok) {
        throw new Error(tunResult.message);
      }
      this.emitInfo('Xray TUN fd configured.', tunResult.message);

      const nodeIps = await resolveNodeIpv4s(payload.server);
      const dialAddress = nodeIps.length > 0 ? nodeIps[0] : '';
      this.emitInfo('Node dial address resolved.', `server=${payload.server}, dial=${dialAddress.length > 0 ? dialAddress : '(domain)'}`);
      const configJson = buildTunConfig(
        payload.outboundJson,
        this.context.filesDir,
        this.tunFd,
        payload.bypassLan,
        dialAddress
      );
      this.emitInfo('Xray config generated.', `bytes=${configJson.length}`);

      const startResult = this.nativeCore.startXray(configJson, this.context.filesDir);
      if (!startResult.ok) {
        throw new Error(startResult.message);
      }
      this.emitInfo('Xray core started.', startResult.message);

      this.startHeartbeat();
      this.writeStatus(VpnRuntimeState.Started, 'VPN started. Xray core confirmed.');
      this.emitInfo('Native VPN bridge started.');
    } finally {
      this.starting = false;
    }
  }

  private async createTun(payload: VpnPendingPayload): Promise<number> {
    if (this.vpnConnection === null) {
      throw new Error('VPN connection is not created.');
    }
    const connection = this.vpnConnection;

    this.vpnSessionId = '';
    try {
      const legacyConfig = await createVpnConfig(
        this.context as common.Context,
        payload.server,
        payload.bypassLan,
        ''
      );
      const fd = await connection.create(legacyConfig);
      this.emitInfo('VPN create succeeded (legacy mode).');
      return fd;
    } catch (legacyError) {
      this.emitInfo('Legacy VPN create failed, retrying with vpnId.', errorText(legacyError));
    }

    try {
      this.vpnSessionId = await connection.generateVpnId();
    } catch (idError) {
      this.vpnSessionId = '';
      this.emitInfo('generateVpnId failed, retrying legacy config again.', errorText(idError));
    }
    const config: VpnConfigShape = await createVpnConfig(
      this.context as common.Context,
      payload.server,
      payload.bypassLan,
      this.vpnSessionId
    );
    const fd = await connection.create(config);
    this.emitInfo('VPN create succeeded (vpnId mode).', `vpnId=${this.vpnSessionId.length > 0}`);
    return fd;
  }

  private readPayload(want: Want): VpnPendingPayload | null {
    const fromFile = VpnStatusStore.readPending(this.context as common.Context);
    if (fromFile !== null) {
      return fromFile;
    }

    const outboundJson = this.stringParam(want, 'outboundJson');
    if (outboundJson.length === 0) {
      return null;
    }
    return {
      outboundJson: outboundJson,
      profileName: this.stringParam(want, 'profileName'),
      server: this.stringParam(want, 'server'),
      bypassLan: this.stringParam(want, 'bypassLan') !== 'false',
      createdAt: Date.now()
    };
  }

  private stringParam(want: Want, key: string): string {
    const value = want.parameters?.[key];
    if (value === undefined || value === null) {
      return '';
    }
    return value.toString();
  }

  private isStopCommand(want: Want): boolean {
    return this.stringParam(want, VPN_COMMAND_KEY) === VPN_COMMAND_STOP;
  }

  private startHeartbeat(): void {
    this.stopHeartbeat();
    VpnStatusStore.touchHeartbeat(this.context as common.Context);
    this.heartbeatTimer = setInterval(() => {
      VpnStatusStore.touchHeartbeat(this.context as common.Context);
    }, HEARTBEAT_INTERVAL_MS);
  }

  private stopHeartbeat(): void {
    if (this.heartbeatTimer >= 0) {
      clearInterval(this.heartbeatTimer);
      this.heartbeatTimer = -1;
    }
    VpnStatusStore.clearHeartbeat(this.context as common.Context);
  }

  private async handleStartFailure(error: Object): Promise<void> {
    const message = errorText(error);
    this.emitError('VPN start failed.', message);
    this.writeStatus(VpnRuntimeState.Failed, message);
    await this.cleanup(false);
  }

  private async cleanup(writeStoppedStatus: boolean = true): Promise<void> {
    if (this.cleaningUp) {
      return;
    }
    this.cleaningUp = true;
    this.stopHeartbeat();
    this.emitInfo('VPN cleanup started.', `tunFd=${this.tunFd}`);

    try {
      const coreResult = this.nativeCore.stopXray();
      this.emitInfo('Xray stop requested.', coreResult.message);
    } catch (error) {
      this.emitError('Xray stop failed.', errorText(error));
    }

    if (this.vpnConnection !== null) {
      try {
        if (this.vpnSessionId.length > 0) {
          await this.vpnConnection.destroy(this.vpnSessionId);
        } else {
          await this.vpnConnection.destroy();
        }
        this.emitInfo('VPN connection destroyed.');
      } catch (error) {
        const businessError = error as BusinessError;
        this.emitError('VPN destroy failed.', businessError.message ?? errorText(error));
      }
    }

    this.vpnConnection = null;
    this.vpnSessionId = '';
    this.tunFd = -1;
    this.cleaningUp = false;
    this.emitInfo('VPN cleanup finished.');
    if (writeStoppedStatus) {
      this.writeStatus(VpnRuntimeState.Stopped, 'VPN cleanup finished.');
    }
  }

  private emitInfo(message: string, details: string = ''): void {
    hilog.info(DOMAIN, TAG, '%{public}s %{public}s', message, details);
    DiagnosticLog.append(this.context as common.Context, {
      at: Date.now(),
      level: 'info',
      source: 'vpn',
      message: message,
      details: details
    });
  }

  private emitError(message: string, details: string = ''): void {
    hilog.error(DOMAIN, TAG, '%{public}s %{public}s', message, details);
    DiagnosticLog.append(this.context as common.Context, {
      at: Date.now(),
      level: 'error',
      source: 'vpn',
      message: message,
      details: details
    });
  }

  private writeStatus(state: VpnRuntimeState, message: string): void {
    VpnStatusStore.write(this.context as common.Context, state, message);
  }
}
