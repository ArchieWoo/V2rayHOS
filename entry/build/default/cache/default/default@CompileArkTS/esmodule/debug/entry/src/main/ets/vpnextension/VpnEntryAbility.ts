import VpnExtensionAbility from "@ohos:app.ability.VpnExtensionAbility";
import type Want from "@ohos:app.ability.Want";
import hilog from "@ohos:hilog";
import vpnExtension from "@ohos:net.vpnExtension";
import { NativeCoreBridge } from "@normalized:N&&&entry/src/main/ets/core/NativeCoreBridge&";
const DOMAIN = 0x0002;
export default class VpnEntryAbility extends VpnExtensionAbility {
    private vpnConnection?: vpnExtension.VpnConnection;
    private nativeCore: NativeCoreBridge = new NativeCoreBridge();
    private tunFd?: number;
    async onCreate(want: Want): Promise<void> {
        hilog.info(DOMAIN, 'V2rayHOS', 'VpnEntryAbility onCreate');
        try {
            const coreConfig = this.readCoreConfig(want);
            const validation = this.nativeCore.validateConfig(coreConfig);
            if (!validation.ok) {
                throw new Error(validation.message);
            }
            hilog.info(DOMAIN, 'V2rayHOS', 'Native config validated: %{public}s', validation.message);
            this.vpnConnection = vpnExtension.createVpnConnection(this.context);
            await this.vpnConnection.protectProcessNet();
            this.tunFd = await this.vpnConnection.create({
                addresses: [
                    {
                        address: {
                            address: '10.10.0.2',
                            family: 1,
                            port: 0
                        },
                        prefixLength: 30
                    }
                ],
                routes: [
                    {
                        interface: 'vpn-tun',
                        destination: {
                            address: {
                                address: '0.0.0.0',
                                family: 1,
                                port: 0
                            },
                            prefixLength: 0
                        },
                        gateway: {
                            address: '0.0.0.0',
                            family: 1,
                            port: 0
                        },
                        hasGateway: false,
                        isDefaultRoute: true
                    }
                ],
                dnsAddresses: [
                    '1.1.1.1',
                    '8.8.8.8'
                ],
                mtu: 1400,
                isIPv4Accepted: true,
                isIPv6Accepted: false,
                isBlocking: false
            });
            hilog.info(DOMAIN, 'V2rayHOS', 'VPN TUN created fd=%{public}d', this.tunFd);
            const tunResult = this.nativeCore.setTunFd(this.tunFd);
            if (!tunResult.ok) {
                throw new Error(tunResult.message);
            }
            hilog.info(DOMAIN, 'V2rayHOS', 'Xray TUN fd configured: %{public}s', tunResult.message);
            const startResult = this.nativeCore.startXray(coreConfig, this.context.filesDir);
            if (!startResult.ok) {
                throw new Error(startResult.message);
            }
            hilog.info(DOMAIN, 'V2rayHOS', 'Xray core started: %{public}s', startResult.message);
        }
        catch (error) {
            hilog.error(DOMAIN, 'V2rayHOS', 'Failed to create VPN TUN: %{public}s', JSON.stringify(error));
            await this.cleanupVpn();
        }
    }
    async onDestroy(): Promise<void> {
        hilog.info(DOMAIN, 'V2rayHOS', 'VpnEntryAbility onDestroy');
        try {
            const coreResult = this.nativeCore.stopXray();
            hilog.info(DOMAIN, 'V2rayHOS', 'Xray core stop: %{public}s', coreResult.message);
        }
        catch (error) {
            hilog.error(DOMAIN, 'V2rayHOS', 'Failed to stop native core bridge: %{public}s', JSON.stringify(error));
        }
        await this.cleanupVpn();
    }
    private async cleanupVpn(): Promise<void> {
        if (this.vpnConnection) {
            try {
                await this.vpnConnection.destroy();
            }
            catch (error) {
                hilog.error(DOMAIN, 'V2rayHOS', 'Failed to destroy VPN TUN: %{public}s', JSON.stringify(error));
            }
            this.vpnConnection = undefined;
            this.tunFd = undefined;
        }
    }
    private readCoreConfig(want: Want): string {
        const value = want.parameters?.['coreConfig'];
        if (typeof value === 'string') {
            return value;
        }
        return '';
    }
}
