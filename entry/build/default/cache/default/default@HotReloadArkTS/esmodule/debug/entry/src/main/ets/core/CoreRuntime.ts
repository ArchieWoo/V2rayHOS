import { ProxyProtocol } from "@normalized:N&&&entry/src/main/ets/model/ProxyProfile&";
import type { ProxyProfile } from "@normalized:N&&&entry/src/main/ets/model/ProxyProfile&";
export interface GeneratedConfig {
    configJson: string;
    socksPort?: number;
}
export class CoreRuntime {
    private activeProfile?: ProxyProfile;
    private runtimeConfig: string = '';
    start(profile: ProxyProfile): void {
        this.runtimeConfig = this.buildRuntimeConfig(profile);
        this.activeProfile = profile;
    }
    stop(): void {
        this.activeProfile = undefined;
        this.runtimeConfig = '';
    }
    getActiveProfile(): ProxyProfile | undefined {
        return this.activeProfile;
    }
    getRuntimeConfig(): string {
        return this.runtimeConfig;
    }
    buildRuntimeConfig(profile: ProxyProfile): string {
        return `{
  "log": {
    "loglevel": "warning"
  },
  "dns": {
    "servers": ["1.1.1.1", "8.8.8.8"]
  },
  "inbounds": [
    {
      "tag": "tun-in",
      "protocol": "tun",
      "settings": {
        "name": "vpn-tun",
        "mtu": 1400,
        "userLevel": 0
      },
      "sniffing": {
        "enabled": true,
        "destOverride": ["http", "tls", "quic"]
      }
    }
  ],
  "outbounds": [
    ${this.buildOutbound(profile)},
    {
      "tag": "direct",
      "protocol": "freedom",
      "settings": {}
    },
    {
      "tag": "block",
      "protocol": "blackhole",
      "settings": {}
    }
  ],
  "routing": {
    "domainStrategy": "AsIs",
    "rules": []
  }
}`;
    }
    buildDelayTestConfig(profile: ProxyProfile, socksPort: number = 10825): GeneratedConfig {
        return {
            configJson: `{
  "log": {
    "loglevel": "none"
  },
  "inbounds": [
    {
      "tag": "socks-in",
      "listen": "127.0.0.1",
      "port": ${socksPort},
      "protocol": "socks",
      "settings": {
        "auth": "noauth",
        "udp": true,
        "userLevel": 0
      }
    }
  ],
  "outbounds": [
    ${this.buildOutbound(profile)},
    {
      "tag": "direct",
      "protocol": "freedom",
      "settings": {}
    },
    {
      "tag": "block",
      "protocol": "blackhole",
      "settings": {}
    }
  ],
  "routing": {
    "domainStrategy": "AsIs",
    "rules": []
  }
}`,
            socksPort
        };
    }
    private buildOutbound(profile: ProxyProfile): string {
        if (profile.protocol !== ProxyProtocol.VMess) {
            throw new Error(`${profile.protocol} Xray config is not implemented yet.`);
        }
        if (!profile.server || !profile.port || !profile.userId) {
            throw new Error('VMess profile requires server, port, and id.');
        }
        return `{
      "tag": "proxy",
      "protocol": "vmess",
      "settings": {
        "vnext": [
          {
            "address": ${this.toJsonString(profile.server)},
            "port": ${profile.port},
            "users": [
              {
                "id": ${this.toJsonString(profile.userId)},
                "alterId": ${profile.alterId ?? 0},
                "security": ${this.toJsonString(profile.encryption || 'auto')},
                "level": 0
              }
            ]
          }
        ]
      },
      "streamSettings": ${this.buildStreamSettings(profile)},
      "mux": {
        "enabled": false
      }
    }`;
    }
    private buildStreamSettings(profile: ProxyProfile): string {
        const network = profile.network || 'tcp';
        const fragments: string[] = [`"network": ${this.toJsonString(network)}`];
        if (profile.security === 'tls') {
            const tlsFragments: string[] = ['"allowInsecure": false'];
            if (profile.sni) {
                tlsFragments.push(`"serverName": ${this.toJsonString(profile.sni)}`);
            }
            fragments.push('"security": "tls"');
            fragments.push(`"tlsSettings": { ${tlsFragments.join(', ')} }`);
        }
        if (network === 'ws') {
            const wsFragments: string[] = [];
            if (profile.path) {
                wsFragments.push(`"path": ${this.toJsonString(profile.path)}`);
            }
            if (profile.sni) {
                wsFragments.push(`"headers": { "Host": ${this.toJsonString(profile.sni)} }`);
            }
            fragments.push(`"wsSettings": { ${wsFragments.join(', ')} }`);
        }
        return `{ ${fragments.join(', ')} }`;
    }
    private toJsonString(value: string): string {
        return `"${value.replace(/\\/g, '\\\\').replace(/"/g, '\\"')}"`;
    }
}
