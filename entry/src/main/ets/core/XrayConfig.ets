export interface XrayOutbound {
  protocol?: string;
  tag?: string;
  settings?: Object;
  streamSettings?: Object;
  mux?: Object;
  sendThrough?: string;
}

interface XraySniffing {
  enabled: boolean;
  destOverride: Array<string>;
}

interface XrayInbound {
  tag: string;
  protocol: string;
  settings: Object;
  sniffing?: XraySniffing;
}

interface XrayLogConfig {
  loglevel: string;
  error?: string;
}

interface XrayDnsConfig {
  servers: Array<string>;
  queryStrategy?: string;
}

interface XrayRoutingRule {
  type: string;
  outboundTag: string;
  port?: number;
  network?: string;
  ip?: Array<string>;
}

interface XrayRoutingConfig {
  domainStrategy: string;
  rules: Array<XrayRoutingRule>;
}

interface XrayFullConfig {
  log: XrayLogConfig;
  dns?: XrayDnsConfig;
  inbounds: Array<XrayInbound>;
  outbounds: Array<XrayOutbound>;
  routing: XrayRoutingConfig;
}

interface TunInboundSettings {
  name: string;
  mtu: number;
  stack: string;
  userLevel: number;
  tunFd?: number;
}

interface SocksInboundSettings {
  auth: string;
  udp: boolean;
  userLevel: number;
}

interface MutableVnextServer {
  address: string;
  port: number;
}

interface MutableProxyServer {
  address: string;
  port: number;
}

interface MutableSettings {
  vnext?: Array<MutableVnextServer>;
  servers?: Array<MutableProxyServer>;
}

function applyDialAddress(outbound: XrayOutbound, dialAddress: string): void {
  if (dialAddress.length === 0 || outbound.settings === undefined) {
    return;
  }
  const settings = outbound.settings as MutableSettings;
  if (settings.vnext !== undefined && settings.vnext.length > 0) {
    settings.vnext[0].address = dialAddress;
    return;
  }
  if (settings.servers !== undefined && settings.servers.length > 0) {
    settings.servers[0].address = dialAddress;
  }
}

export interface GeneratedConfig {
  configJson: string;
  socksPort?: number;
}

export interface OutboundValidation {
  valid: boolean;
  message: string;
  protocol: string;
}

const SUPPORTED_PROTOCOLS: Array<string> = [
  'vless', 'vmess', 'trojan', 'shadowsocks', 'socks', 'http', 'wireguard', 'hysteria2'
];

class EmptySettings {
}

class MuxSettings {
  enabled: boolean = false;
}

const PRIVATE_IP_CIDRS: Array<string> = [
  '10.0.0.0/8',
  '172.16.0.0/12',
  '192.168.0.0/16',
  '127.0.0.0/8',
  '169.254.0.0/16'
];

export const DEFAULT_TUN_MTU: number = 1500;

function parseOutbound(outboundJson: string): XrayOutbound {
  return JSON.parse(outboundJson) as XrayOutbound;
}

export function validateOutboundJson(outboundJson: string): OutboundValidation {
  const trimmed = outboundJson.trim();
  if (trimmed.length === 0) {
    return { valid: false, message: '节点出站配置为空。', protocol: '' };
  }
  try {
    const outbound = parseOutbound(trimmed);
    if (outbound.protocol === undefined || outbound.protocol.length === 0) {
      return { valid: false, message: '节点配置缺少 protocol。', protocol: '' };
    }
    if (SUPPORTED_PROTOCOLS.indexOf(outbound.protocol.toLowerCase()) < 0) {
      return {
        valid: false,
        message: `暂不支持 ${outbound.protocol} 协议。`,
        protocol: outbound.protocol
      };
    }
    if (outbound.settings === undefined) {
      return { valid: false, message: '节点配置缺少 settings。', protocol: outbound.protocol };
    }
    return {
      valid: true,
      message: `${outbound.protocol.toUpperCase()} 节点配置有效。`,
      protocol: outbound.protocol
    };
  } catch (error) {
    return { valid: false, message: `节点配置 JSON 解析失败: ${errorText(error)}`, protocol: '' };
  }
}

export function buildTunConfig(
  outboundJson: string,
  filesDir: string,
  tunFd: number,
  bypassLan: boolean,
  dialAddress: string = ''
): string {
  const validation = validateOutboundJson(outboundJson);
  if (!validation.valid) {
    throw new Error(validation.message);
  }

  const outbound = parseOutbound(outboundJson);
  if (outbound.tag === undefined || outbound.tag.length === 0) {
    outbound.tag = 'proxy';
  }
  applyDialAddress(outbound, dialAddress);
  outbound.mux = new MuxSettings();

  const tunSettings: TunInboundSettings = {
    name: 'vpn-tun',
    mtu: DEFAULT_TUN_MTU,
    stack: 'gvisor',
    userLevel: 0,
    tunFd: tunFd
  };
  const sniffing: XraySniffing = {
    enabled: true,
    destOverride: ['http', 'tls', 'quic']
  };
  const tunInbound: XrayInbound = {
    tag: 'tun-in',
    protocol: 'tun',
    settings: tunSettings as Object,
    sniffing: sniffing
  };

  const directOutbound: XrayOutbound = {
    tag: 'direct',
    protocol: 'freedom',
    settings: new EmptySettings()
  };
  const blockOutbound: XrayOutbound = {
    tag: 'block',
    protocol: 'blackhole',
    settings: new EmptySettings()
  };
  const dnsOutbound: XrayOutbound = {
    tag: 'dns-out',
    protocol: 'dns',
    settings: new EmptySettings()
  };

  const rules: Array<XrayRoutingRule> = [];
  rules.push({ type: 'field', port: 53, network: 'udp', outboundTag: 'dns-out' });
  rules.push({ type: 'field', port: 53, network: 'tcp', outboundTag: 'dns-out' });
  rules.push({ type: 'field', port: 443, network: 'udp', outboundTag: 'block' });
  rules.push({
    type: 'field',
    ip: ['1.1.1.1', '1.0.0.1', '8.8.8.8', '8.8.4.4'],
    outboundTag: 'proxy'
  });
  if (bypassLan) {
    rules.push({ type: 'field', ip: PRIVATE_IP_CIDRS, outboundTag: 'direct' });
  }

  const logConfig: XrayLogConfig = {
    loglevel: 'warning'
  };
  if (filesDir.length > 0) {
    logConfig.error = `${filesDir}/xray-error.log`;
  }

  const dnsConfig: XrayDnsConfig = {
    servers: ['https://1.1.1.1/dns-query', 'https://8.8.8.8/dns-query'],
    queryStrategy: 'UseIPv4'
  };

  const config: XrayFullConfig = {
    log: logConfig,
    dns: dnsConfig,
    inbounds: [tunInbound],
    outbounds: [outbound, dnsOutbound, directOutbound, blockOutbound],
    routing: {
      domainStrategy: 'IPIfNonMatch',
      rules: rules
    }
  };

  return JSON.stringify(config, null, 2);
}

export function buildDelayTestConfig(outboundJson: string, socksPort: number = 10825): GeneratedConfig {
  const validation = validateOutboundJson(outboundJson);
  if (!validation.valid) {
    throw new Error(validation.message);
  }

  const outbound = parseOutbound(outboundJson);
  if (outbound.tag === undefined || outbound.tag.length === 0) {
    outbound.tag = 'proxy';
  }

  const socksSettings: SocksInboundSettings = {
    auth: 'noauth',
    udp: true,
    userLevel: 0
  };
  const socksInbound: XrayInbound = {
    tag: 'socks-in',
    protocol: 'socks',
    settings: socksSettings as Object
  };
  const delayDirect: XrayOutbound = {
    tag: 'direct',
    protocol: 'freedom',
    settings: new EmptySettings()
  };
  const delayBlock: XrayOutbound = {
    tag: 'block',
    protocol: 'blackhole',
    settings: new EmptySettings()
  };
  const delayLog: XrayLogConfig = {
    loglevel: 'none'
  };
  const config: XrayFullConfig = {
    log: delayLog,
    inbounds: [socksInbound],
    outbounds: [outbound, delayDirect, delayBlock],
    routing: {
      domainStrategy: 'AsIs',
      rules: []
    }
  };

  return {
    configJson: JSON.stringify(config),
    socksPort: socksPort
  };
}

export function describeOutbound(outboundJson: string): string {
  try {
    const outbound = parseOutbound(outboundJson);
    const settings = outbound.settings;
    if (settings === undefined) {
      return '';
    }
    const text = JSON.stringify(settings);
    const addressMatch = /"address":"([^"]+)"/.exec(text);
    const portMatch = /"port":([0-9]+)/.exec(text);
    if (addressMatch !== null && portMatch !== null) {
      return `${addressMatch[1]}:${portMatch[1]}`;
    }
    return '';
  } catch (error) {
    return '';
  }
}

export function errorText(error: Object): string {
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
