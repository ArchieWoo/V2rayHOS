import {
  isSupportedShareLink,
  parseShareLinkToOutboundJson,
  ShareLinkParseResult
} from '../core/ShareLinkParser';
import { ProxyProfile, ProxyProtocol, protocolFromText } from '../model/ProxyProfile';

export interface ParseResult {
  ok: boolean;
  profile?: ProxyProfile;
  error?: string;
}

interface OutboundUser {
  id?: string;
  flow?: string;
  security?: string;
}

interface OutboundVnextServer {
  address?: string;
  port?: number;
  users?: Array<OutboundUser>;
}

interface OutboundServer {
  address?: string;
  port?: number;
  password?: string;
  method?: string;
}

interface OutboundPeer {
  endpoint?: string;
}

interface OutboundSettings {
  vnext?: Array<OutboundVnextServer>;
  servers?: Array<OutboundServer>;
  peers?: Array<OutboundPeer>;
}

interface OutboundTlsSettings {
  serverName?: string;
}

interface OutboundWsSettings {
  path?: string;
}

interface OutboundStreamSettings {
  network?: string;
  security?: string;
  tlsSettings?: OutboundTlsSettings;
  realitySettings?: OutboundTlsSettings;
  wsSettings?: OutboundWsSettings;
}

interface ParsedOutbound {
  protocol?: string;
  settings?: OutboundSettings;
  streamSettings?: OutboundStreamSettings;
}

let profileCounter: number = 0;

export function isNodeLink(value: string): boolean {
  const text = value.trim().toLowerCase();
  return text.startsWith('vmess://') ||
    text.startsWith('vless://') ||
    text.startsWith('trojan://') ||
    text.startsWith('ss://') ||
    text.startsWith('socks://') ||
    text.startsWith('hysteria2://') ||
    text.startsWith('hy2://') ||
    text.startsWith('wireguard://');
}

export function nextProfileId(prefix: string): string {
  profileCounter++;
  const random = Math.random().toString(36).substring(2, 8);
  return `${prefix}-${Date.now()}-${profileCounter}-${random}`;
}

function serverFromOutbound(outbound: ParsedOutbound): string {
  const settings = outbound.settings;
  if (settings?.vnext !== undefined && settings.vnext.length > 0) {
    return settings.vnext[0].address ?? '';
  }
  if (settings?.servers !== undefined && settings.servers.length > 0) {
    return settings.servers[0].address ?? '';
  }
  if (settings?.peers !== undefined && settings.peers.length > 0) {
    const endpoint = settings.peers[0].endpoint ?? '';
    const colon = endpoint.lastIndexOf(':');
    return colon > 0 ? endpoint.substring(0, colon) : endpoint;
  }
  return '';
}

function portFromOutbound(outbound: ParsedOutbound): number {
  const settings = outbound.settings;
  if (settings?.vnext !== undefined && settings.vnext.length > 0) {
    return settings.vnext[0].port ?? 0;
  }
  if (settings?.servers !== undefined && settings.servers.length > 0) {
    return settings.servers[0].port ?? 0;
  }
  const endpoint = settings?.peers !== undefined && settings.peers.length > 0 ? settings.peers[0].endpoint ?? '' : '';
  const colon = endpoint.lastIndexOf(':');
  if (colon > 0) {
    const port = Number(endpoint.substring(colon + 1));
    return Number.isFinite(port) ? port : 0;
  }
  return 0;
}

function userIdFromOutbound(outbound: ParsedOutbound): string {
  const settings = outbound.settings;
  if (settings?.vnext !== undefined && settings.vnext.length > 0) {
    const users = settings.vnext[0].users;
    if (users !== undefined && users.length > 0) {
      return users[0].id ?? '';
    }
  }
  if (settings?.servers !== undefined && settings.servers.length > 0) {
    return settings.servers[0].password ?? '';
  }
  return '';
}

function sniFromOutbound(outbound: ParsedOutbound): string {
  const stream = outbound.streamSettings;
  if (stream?.realitySettings?.serverName !== undefined) {
    return stream.realitySettings.serverName;
  }
  if (stream?.tlsSettings?.serverName !== undefined) {
    return stream.tlsSettings.serverName;
  }
  return '';
}

export function profileFromParsed(parsed: ShareLinkParseResult, shareLink: string): ProxyProfile {
  const outbound = JSON.parse(parsed.outboundJson) as ParsedOutbound;
  const protocol = protocolFromText(parsed.protocol);
  const fallbackName = `${parsed.protocol.toUpperCase()} ${serverFromOutbound(outbound)}:${portFromOutbound(outbound)}`;
  const name = parsed.name.length > 0 ? parsed.name : fallbackName;
  return {
    id: nextProfileId(parsed.protocol),
    name: name,
    protocol: protocol,
    shareLink: shareLink,
    outboundJson: parsed.outboundJson,
    server: serverFromOutbound(outbound),
    port: portFromOutbound(outbound),
    userId: userIdFromOutbound(outbound),
    network: outbound.streamSettings?.network ?? 'tcp',
    security: outbound.streamSettings?.security ?? 'none',
    sni: sniFromOutbound(outbound),
    path: outbound.streamSettings?.wsSettings?.path ?? '',
    updatedAt: Date.now()
  };
}

export function profileFromShareLink(raw: string): ProxyProfile | null {
  const text = raw.trim();
  if (!isNodeLink(text)) {
    return null;
  }
  const parsed = parseShareLinkToOutboundJson(text);
  if (!parsed.success || parsed.outboundJson.length === 0) {
    return null;
  }
  return profileFromParsed(parsed, text);
}

export class ShareLinkParser {
  parse(rawValue: string): ParseResult {
    const shareLink = rawValue.trim();
    if (shareLink.length === 0) {
      return { ok: false, error: '导入内容为空。' };
    }
    if (!isSupportedShareLink(shareLink)) {
      return { ok: false, error: '暂不支持这个分享链接格式。' };
    }
    if (!isNodeLink(shareLink)) {
      return { ok: false, error: '这是订阅地址，请用“订阅”按钮导入。' };
    }

    const parsed = parseShareLinkToOutboundJson(shareLink);
    if (!parsed.success || parsed.outboundJson.length === 0) {
      return { ok: false, error: parsed.message.length > 0 ? parsed.message : '节点链接解析失败。' };
    }

    return {
      ok: true,
      profile: profileFromParsed(parsed, shareLink)
    };
  }
}

export function protocolLabel(value?: ProxyProtocol): string {
  return value === undefined ? 'unknown' : value;
}
