import buffer from "@ohos:buffer";
import { ProxyProtocol } from "@normalized:N&&&entry/src/main/ets/model/ProxyProfile&";
import type { ProxyProfile } from "@normalized:N&&&entry/src/main/ets/model/ProxyProfile&";
export interface ParseResult {
    ok: boolean;
    profile?: ProxyProfile;
    error?: string;
}
export class ShareLinkParser {
    parse(rawValue: string): ParseResult {
        const shareLink = rawValue.trim();
        if (shareLink.length === 0) {
            return { ok: false, error: 'Import text is empty.' };
        }
        const protocol = this.detectProtocol(shareLink);
        if (protocol === ProxyProtocol.Unknown) {
            return { ok: false, error: 'Unsupported share link.' };
        }
        if (protocol === ProxyProtocol.VMess) {
            return this.parseVmess(shareLink);
        }
        return {
            ok: true,
            profile: {
                id: `${protocol}-${Date.now()}`,
                name: this.makeDisplayName(protocol, shareLink),
                protocol,
                shareLink
            }
        };
    }
    private parseVmess(shareLink: string): ParseResult {
        const payload = shareLink.substring('vmess://'.length).trim();
        if (payload.length === 0) {
            return { ok: false, error: 'VMess link is empty.' };
        }
        try {
            const jsonText = buffer.from(this.normalizeBase64(payload), 'base64').toString('utf-8');
            const vmessConfig = JSON.parse(jsonText) as Record<string, Object>;
            const name = this.firstNotBlank(vmessConfig['ps'], vmessConfig['add'], 'VMess profile');
            const server = this.firstNotBlank(vmessConfig['add'], undefined, undefined);
            const portText = this.firstNotBlank(vmessConfig['port'], undefined, undefined);
            const alterIdText = this.firstNotBlank(vmessConfig['aid'], vmessConfig['alterId'], '0');
            return {
                ok: true,
                profile: {
                    id: `${ProxyProtocol.VMess}-${Date.now()}`,
                    name,
                    protocol: ProxyProtocol.VMess,
                    shareLink,
                    server,
                    port: portText ? Number(portText) : undefined,
                    userId: this.firstNotBlank(vmessConfig['id'], undefined, undefined),
                    alterId: Number(alterIdText),
                    encryption: this.firstNotBlank(vmessConfig['scy'], vmessConfig['security'], 'auto'),
                    network: this.firstNotBlank(vmessConfig['net'], undefined, undefined),
                    security: this.firstNotBlank(vmessConfig['tls'], vmessConfig['security'], undefined),
                    sni: this.firstNotBlank(vmessConfig['sni'], vmessConfig['host'], undefined),
                    path: this.firstNotBlank(vmessConfig['path'], undefined, undefined)
                }
            };
        }
        catch (error) {
            return {
                ok: true,
                profile: {
                    id: `${ProxyProtocol.VMess}-${Date.now()}`,
                    name: this.makeDisplayName(ProxyProtocol.VMess, shareLink),
                    protocol: ProxyProtocol.VMess,
                    shareLink
                }
            };
        }
    }
    private detectProtocol(shareLink: string): ProxyProtocol {
        if (shareLink.startsWith('vmess://')) {
            return ProxyProtocol.VMess;
        }
        if (shareLink.startsWith('vless://')) {
            return ProxyProtocol.VLess;
        }
        if (shareLink.startsWith('trojan://')) {
            return ProxyProtocol.Trojan;
        }
        if (shareLink.startsWith('ss://')) {
            return ProxyProtocol.Shadowsocks;
        }
        return ProxyProtocol.Unknown;
    }
    private makeDisplayName(protocol: ProxyProtocol, shareLink: string): string {
        const hashIndex = shareLink.indexOf('#');
        if (hashIndex >= 0 && hashIndex < shareLink.length - 1) {
            return decodeURIComponent(shareLink.substring(hashIndex + 1));
        }
        return `${protocol.toUpperCase()} profile`;
    }
    private normalizeBase64(value: string): string {
        let normalized = value.replace(/-/g, '+').replace(/_/g, '/');
        const padding = normalized.length % 4;
        if (padding > 0) {
            normalized += '='.repeat(4 - padding);
        }
        return normalized;
    }
    private firstNotBlank(first?: Object, second?: Object, fallback?: string): string {
        const firstText = this.toText(first);
        if (firstText.length > 0) {
            return firstText;
        }
        const secondText = this.toText(second);
        if (secondText.length > 0) {
            return secondText;
        }
        return fallback ?? '';
    }
    private toText(value?: Object): string {
        if (value === undefined || value === null) {
            return '';
        }
        return `${value}`.trim();
    }
}
