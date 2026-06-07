import vpnExtension from "@ohos:net.vpnExtension";
import { ConnectionState } from "@normalized:N&&&entry/src/main/ets/model/ProxyProfile&";
import type { ProxyProfile } from "@normalized:N&&&entry/src/main/ets/model/ProxyProfile&";
import { CoreRuntime } from "@normalized:N&&&entry/src/main/ets/core/CoreRuntime&";
export interface VpnActionResult {
    ok: boolean;
    state: ConnectionState;
    message: string;
}
export class VpnController {
    private state: ConnectionState = ConnectionState.Disconnected;
    private coreRuntime: CoreRuntime = new CoreRuntime();
    getState(): ConnectionState {
        return this.state;
    }
    async start(profile?: ProxyProfile): Promise<VpnActionResult> {
        if (!profile) {
            this.state = ConnectionState.Error;
            return {
                ok: false,
                state: this.state,
                message: 'Select a profile before starting.'
            };
        }
        this.state = ConnectionState.Connecting;
        try {
            this.coreRuntime.start(profile);
            await vpnExtension.startVpnExtensionAbility({
                bundleName: 'com.v2ray.hos',
                abilityName: 'VpnEntryAbility',
                parameters: {
                    coreConfig: this.coreRuntime.getRuntimeConfig()
                }
            });
            this.state = ConnectionState.Connected;
            return {
                ok: true,
                state: this.state,
                message: 'VPN started. Xray core is handling the TUN inbound.'
            };
        }
        catch (error) {
            this.state = ConnectionState.Error;
            return {
                ok: false,
                state: this.state,
                message: `Failed to start VPN extension: ${JSON.stringify(error)}`
            };
        }
    }
    async stop(): Promise<VpnActionResult> {
        this.coreRuntime.stop();
        try {
            await vpnExtension.stopVpnExtensionAbility({
                bundleName: 'com.v2ray.hos',
                abilityName: 'VpnEntryAbility'
            });
        }
        catch (error) {
        }
        this.state = ConnectionState.Disconnected;
        return {
            ok: true,
            state: this.state,
            message: 'VPN stopped.'
        };
    }
}
