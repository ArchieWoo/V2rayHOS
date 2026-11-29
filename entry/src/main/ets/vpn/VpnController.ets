import { common } from '@kit.AbilityKit';
import { connection, vpnExtension } from '@kit.NetworkKit';
import Want from '@ohos.app.ability.Want';
import { ConnectionState, ProxyProfile } from '../model/ProxyProfile';
import { errorText, validateOutboundJson } from '../core/XrayConfig';
import { I18n } from '../core/I18n';
import { DiagnosticLog } from '../services/DiagnosticLog';
import {
  VpnPendingPayload,
  VpnRuntimeState,
  VpnRuntimeStatus,
  VpnStatusStore
} from '../storage/VpnStatusStore';

export interface VpnActionResult {
  ok: boolean;
  state: ConnectionState;
  message: string;
}

const BUNDLE_NAME: string = 'com.v2ray.hos';
const VPN_ABILITY_NAME: string = 'VpnEntryAbility';
const START_TIMEOUT_MS: number = 25000;
const STOP_TIMEOUT_MS: number = 10000;
const POLL_INTERVAL_MS: number = 300;
const HEARTBEAT_FRESH_MS: number = 8000;

export class VpnController {
  private state: ConnectionState = ConnectionState.Disconnected;
  private systemVpnActive: boolean = false;

  getState(): ConnectionState {
    return this.state;
  }

  getSystemVpnActive(): boolean {
    return this.systemVpnActive;
  }

  async syncRuntimeState(context?: common.Context): Promise<VpnActionResult> {
    if (!context) {
      return {
        ok: false,
        state: this.state,
        message: I18n.t('status.syncNoContext')
      };
    }

    const status = VpnStatusStore.read(context);
    const now = Date.now();
    const heartbeat = VpnStatusStore.readHeartbeat(context);
    const heartbeatFresh = heartbeat > 0 && now - heartbeat <= HEARTBEAT_FRESH_MS;
    const systemVpn = await this.isSystemVpnActive();
    this.systemVpnActive = systemVpn;

    if (status.state === VpnRuntimeState.Starting) {
      if (status.updatedAt > 0 && now - status.updatedAt < START_TIMEOUT_MS) {
        this.state = ConnectionState.Connecting;
        return {
          ok: true,
          state: this.state,
          message: I18n.t('status.starting')
        };
      }
      if (!systemVpn) {
        VpnStatusStore.write(context, VpnRuntimeState.Stopped, I18n.t('status.startTimeoutShort'));
        this.state = ConnectionState.Disconnected;
        return {
          ok: true,
          state: this.state,
          message: I18n.t('status.startTimeout')
        };
      }
    }

    if (systemVpn) {
      if (status.state === VpnRuntimeState.Started) {
        this.state = ConnectionState.Connected;
        return {
          ok: true,
          state: this.state,
          message: heartbeatFresh
            ? I18n.t('status.connectedHeartbeat')
            : I18n.t('status.connectedConfirmed')
        };
      }
      if (status.state === VpnRuntimeState.Starting || status.state === VpnRuntimeState.Stopping) {
        this.state = ConnectionState.Connecting;
        return {
          ok: true,
          state: this.state,
          message: status.state === VpnRuntimeState.Stopping
            ? I18n.t('status.stopping')
            : I18n.t('status.starting')
        };
      }
      if (status.state === VpnRuntimeState.Failed) {
        this.state = ConnectionState.Error;
        return {
          ok: false,
          state: this.state,
          message: status.message.length > 0
            ? `${I18n.f('status.failedWith', [status.message])} (${I18n.t('ui.chip.systemVpnOn')})`
            : I18n.t('status.failedSystemVpn')
        };
      }
      this.state = ConnectionState.Disconnected;
      return {
        ok: false,
        state: this.state,
        message: I18n.t('status.otherVpn')
      };
    }

    if (status.state === VpnRuntimeState.Started || status.state === VpnRuntimeState.Stopping) {
      VpnStatusStore.write(context, VpnRuntimeState.Stopped, I18n.t('log.systemNoVpn'));
      this.state = ConnectionState.Disconnected;
      return {
        ok: true,
        state: this.state,
        message: I18n.t('status.disconnected')
      };
    }

    if (status.state === VpnRuntimeState.Failed) {
      this.state = ConnectionState.Error;
      return {
        ok: false,
        state: this.state,
        message: status.message.length > 0 ? I18n.f('status.failedWith', [status.message]) : I18n.t('status.failed')
      };
    }

    this.state = ConnectionState.Disconnected;
    return {
      ok: true,
      state: this.state,
      message: I18n.t('status.notConnected')
    };
  }

  private async isSystemVpnActive(): Promise<boolean> {
    try {
      const nets = await connection.getAllNets();
      for (let index = 0; index < nets.length; index++) {
        try {
          const caps = await connection.getNetCapabilities(nets[index]);
          const bearers = caps.bearerTypes;
          if (bearers === undefined) {
            continue;
          }
          for (let bearerIndex = 0; bearerIndex < bearers.length; bearerIndex++) {
            if (bearers[bearerIndex] === connection.NetBearType.BEARER_VPN) {
              return true;
            }
          }
        } catch (capError) {
        }
      }
    } catch (error) {
    }
    return false;
  }

  async start(profile?: ProxyProfile, context?: common.Context, bypassLan: boolean = true): Promise<VpnActionResult> {
    if (!profile) {
      this.state = ConnectionState.Error;
      return { ok: false, state: this.state, message: I18n.t('status.selectProfile') };
    }
    if (!context) {
      this.state = ConnectionState.Error;
      return { ok: false, state: this.state, message: I18n.t('status.noStartContext') };
    }
    const outboundJson = profile.outboundJson ?? '';
    const validation = validateOutboundJson(outboundJson);
    if (!validation.valid) {
      this.state = ConnectionState.Error;
      return { ok: false, state: this.state, message: validation.message };
    }

    this.state = ConnectionState.Connecting;
    try {
      const synced = await this.syncRuntimeState(context);
      if (synced.state === ConnectionState.Connected) {
        return synced;
      }
      if (this.systemVpnActive) {
        this.state = ConnectionState.Error;
        return { ok: false, state: this.state, message: synced.message };
      }

      try {
        await vpnExtension.stopVpnExtensionAbility(this.createStopWant());
      } catch (cleanupError) {
      }
      DiagnosticLog.clear(context);
      VpnStatusStore.clearHeartbeat(context);
      const payload: VpnPendingPayload = {
        outboundJson: outboundJson,
        profileName: profile.name,
        server: profile.server ?? '',
        bypassLan: bypassLan,
        createdAt: Date.now()
      };
      VpnStatusStore.writePending(context, payload);
      VpnStatusStore.write(context, VpnRuntimeState.Starting, I18n.t('status.startingShort'));
      DiagnosticLog.append(context, {
        at: Date.now(),
        level: 'info',
        source: 'controller',
        message: 'VPN start requested.',
        details: `profile=${profile.name}, server=${payload.server}`
      });

      await vpnExtension.startVpnExtensionAbility(this.createVpnWant(profile, bypassLan));

      const settled = await this.waitForState(context, START_TIMEOUT_MS, true);
      if (settled === null) {
        this.state = ConnectionState.Connecting;
        return {
          ok: true,
          state: this.state,
          message: I18n.t('status.starting')
        };
      }
      if (settled.state === VpnRuntimeState.Failed) {
        this.state = ConnectionState.Error;
        return { ok: false, state: this.state, message: settled.message };
      }
      if (settled.state === VpnRuntimeState.Started) {
        this.state = ConnectionState.Connected;
        return {
          ok: true,
          state: this.state,
          message: I18n.t('status.connected')
        };
      }
      this.state = ConnectionState.Error;
      return { ok: false, state: this.state, message: settled.message };
    } catch (error) {
      this.state = ConnectionState.Error;
      VpnStatusStore.write(context, VpnRuntimeState.Failed, errorText(error));
      return {
        ok: false,
        state: this.state,
        message: `Failed to start VPN extension: ${errorText(error)}`
      };
    }
  }

  async stop(context?: common.Context): Promise<VpnActionResult> {
    if (context) {
      VpnStatusStore.write(context, VpnRuntimeState.Stopping, 'VPN stop requested.');
      try {
        await vpnExtension.stopVpnExtensionAbility(this.createStopWant());
      } catch (error) {
        DiagnosticLog.append(context, {
          at: Date.now(),
          level: 'info',
          source: 'controller',
          message: 'stopVpnExtensionAbility failed.',
          details: errorText(error)
        });
      }
      await this.waitForState(context, STOP_TIMEOUT_MS, false);
      VpnStatusStore.write(context, VpnRuntimeState.Stopped, 'VPN stopped.');
    }
    this.state = ConnectionState.Disconnected;
    return {
      ok: true,
      state: this.state,
      message: 'VPN stopped.'
    };
  }

  private createVpnWant(profile: ProxyProfile, bypassLan: boolean): Want {
    return {
      deviceId: '',
      bundleName: BUNDLE_NAME,
      abilityName: VPN_ABILITY_NAME,
      parameters: {
        profileId: profile.id as Object,
        profileName: profile.name as Object,
        server: (profile.server ?? '') as Object,
        bypassLan: (bypassLan ? 'true' : 'false') as Object
      }
    };
  }

  private createStopWant(): Want {
    return {
      deviceId: '',
      bundleName: BUNDLE_NAME,
      abilityName: VPN_ABILITY_NAME
    };
  }

  private async waitForState(
    context: common.Context,
    timeoutMs: number,
    untilStarted: boolean
  ): Promise<VpnRuntimeStatus | null> {
    const deadline = Date.now() + timeoutMs;
    while (Date.now() <= deadline) {
      const status = VpnStatusStore.read(context);
      if (untilStarted) {
        if (status.state === VpnRuntimeState.Started || status.state === VpnRuntimeState.Failed) {
          return status;
        }
      } else if (status.state === VpnRuntimeState.Stopped || status.state === VpnRuntimeState.Failed) {
        return status;
      }
      await this.sleep(POLL_INTERVAL_MS);
    }
    return null;
  }

  private sleep(durationMs: number): Promise<void> {
    return new Promise<void>((resolve: () => void) => {
      setTimeout(resolve, durationMs);
    });
  }
}
