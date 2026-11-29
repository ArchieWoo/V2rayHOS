import { ProxyProfile } from '../model/ProxyProfile';
import {
  GeneratedConfig,
  buildDelayTestConfig as buildDelayConfig,
  buildTunConfig,
  validateOutboundJson
} from './XrayConfig';

export class CoreRuntime {
  private activeProfile?: ProxyProfile;
  private outboundJson: string = '';

  start(profile: ProxyProfile): void {
    const validation = validateOutboundJson(profile.outboundJson ?? '');
    if (!validation.valid) {
      throw new Error(validation.message);
    }
    this.outboundJson = profile.outboundJson ?? '';
    this.activeProfile = profile;
  }

  stop(): void {
    this.activeProfile = undefined;
    this.outboundJson = '';
  }

  getActiveProfile(): ProxyProfile | undefined {
    return this.activeProfile;
  }

  getOutboundJson(): string {
    return this.outboundJson;
  }

  buildRuntimeConfig(tunFd: number, filesDir: string, bypassLan: boolean, dialAddress: string = ''): string {
    return buildTunConfig(this.outboundJson, filesDir, tunFd, bypassLan, dialAddress);
  }

  buildDelayTestConfig(socksPort: number = 10825): GeneratedConfig {
    return buildDelayConfig(this.outboundJson, socksPort);
  }
}
