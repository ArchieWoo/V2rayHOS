export enum ProxyProtocol {
  VMess = 'vmess',
  VLess = 'vless',
  Trojan = 'trojan',
  Shadowsocks = 'shadowsocks',
  Socks = 'socks',
  Http = 'http',
  WireGuard = 'wireguard',
  Hysteria2 = 'hysteria2',
  Unknown = 'unknown'
}

export enum ConnectionState {
  Disconnected = 'Disconnected',
  Connecting = 'Connecting',
  Connected = 'Connected',
  Error = 'Error'
}

export interface ProxyProfile {
  id: string;
  name: string;
  protocol: ProxyProtocol;
  shareLink: string;
  outboundJson?: string;
  server?: string;
  port?: number;
  userId?: string;
  alterId?: number;
  encryption?: string;
  network?: string;
  security?: string;
  sni?: string;
  path?: string;
  updatedAt?: number;
}

export function protocolFromText(value: string): ProxyProtocol {
  const text = value.toLowerCase();
  if (text === 'vmess') {
    return ProxyProtocol.VMess;
  }
  if (text === 'vless') {
    return ProxyProtocol.VLess;
  }
  if (text === 'trojan') {
    return ProxyProtocol.Trojan;
  }
  if (text === 'shadowsocks' || text === 'ss') {
    return ProxyProtocol.Shadowsocks;
  }
  if (text === 'socks' || text === 'socks5') {
    return ProxyProtocol.Socks;
  }
  if (text === 'http' || text === 'https') {
    return ProxyProtocol.Http;
  }
  if (text === 'wireguard') {
    return ProxyProtocol.WireGuard;
  }
  if (text === 'hysteria2' || text === 'hy2') {
    return ProxyProtocol.Hysteria2;
  }
  return ProxyProtocol.Unknown;
}
