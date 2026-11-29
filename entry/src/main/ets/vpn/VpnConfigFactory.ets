import { common } from '@kit.AbilityKit';
import { connection } from '@kit.NetworkKit';

interface NetAddr {
  address: string;
  family: number;
  port?: number;
}

interface AddressWithPrefix {
  address: NetAddr;
  prefixLength: number;
}

interface RouteInfo {
  interface: string;
  destination: AddressWithPrefix;
  gateway: NetAddr;
  hasGateway: boolean;
  isDefaultRoute: boolean;
  isExcludedRoute?: boolean;
}

export interface VpnConfigShape {
  vpnId?: string;
  addresses: Array<AddressWithPrefix>;
  routes: Array<RouteInfo>;
  mtu: number;
  dnsAddresses: Array<string>;
  isIPv4Accepted: boolean;
  isIPv6Accepted?: boolean;
  trustedApplications?: Array<string>;
  blockedApplications?: Array<string>;
}

export const TUN_IPV4: string = '172.19.0.1';
export const TUN_IPV4_PREFIX: number = 30;
export const VPN_MTU: number = 1500;

const PRIVATE_ROUTES: Array<string> = [
  '10.0.0.0/8',
  '172.16.0.0/12',
  '192.168.0.0/16',
  '127.0.0.0/8',
  '169.254.0.0/16'
];

const DNS_IPV4: Array<string> = [
  '1.1.1.1',
  '1.0.0.1',
  '8.8.8.8',
  '8.8.4.4',
  '223.5.5.5',
  '223.6.6.6',
  '119.29.29.29',
  '114.114.114.114'
];

function isIPv4Literal(host: string): boolean {
  const parts = host.split('.');
  if (parts.length !== 4) {
    return false;
  }
  for (let index = 0; index < parts.length; index++) {
    const value = Number(parts[index]);
    if (!Number.isInteger(value) || value < 0 || value > 255) {
      return false;
    }
  }
  return true;
}

function endpointRoute(ip: string, prefixLength: number): RouteInfo {
  return {
    interface: '',
    destination: {
      address: { address: ip, family: 1, port: 0 },
      prefixLength: prefixLength
    },
    gateway: { address: '', family: 1, port: 0 },
    hasGateway: false,
    isDefaultRoute: false,
    isExcludedRoute: true
  };
}

function defaultRoute(): RouteInfo {
  return {
    interface: '',
    destination: {
      address: { address: '0.0.0.0', family: 1, port: 0 },
      prefixLength: 0
    },
    gateway: { address: '', family: 1, port: 0 },
    hasGateway: true,
    isDefaultRoute: true
  };
}

export async function resolveNodeIpv4s(host: string): Promise<Array<string>> {
  const name = host.trim();
  if (name.length === 0) {
    return [];
  }
  if (isIPv4Literal(name)) {
    return [name];
  }
  try {
    const addresses = await connection.getAddressesByName(name);
    const result: Array<string> = [];
    for (let index = 0; index < addresses.length; index++) {
      const ip = addresses[index].address;
      if (isIPv4Literal(ip) && result.indexOf(ip) < 0) {
        result.push(ip);
      }
    }
    return result;
  } catch (error) {
    return [];
  }
}

export async function createVpnConfig(
  context: common.Context,
  serverHost: string,
  bypassLan: boolean,
  vpnId: string = ''
): Promise<VpnConfigShape> {
  const routes: Array<RouteInfo> = [defaultRoute()];
  const added = new Set<string>();
  added.add('0.0.0.0/0');

  const addRoute = (ip: string, prefixLength: number): void => {
    const key = `${ip}/${prefixLength}`;
    if (added.has(key)) {
      return;
    }
    added.add(key);
    routes.push(endpointRoute(ip, prefixLength));
  };

  const nodeIps = await resolveNodeIpv4s(serverHost);
  for (let index = 0; index < nodeIps.length; index++) {
    addRoute(nodeIps[index], 32);
  }
  for (let index = 0; index < DNS_IPV4.length; index++) {
    addRoute(DNS_IPV4[index], 32);
  }
  if (bypassLan) {
    for (let index = 0; index < PRIVATE_ROUTES.length; index++) {
      const parts = PRIVATE_ROUTES[index].split('/');
      addRoute(parts[0], Number(parts[1]));
    }
  }

  const config: VpnConfigShape = {
    addresses: [
      {
        address: { address: TUN_IPV4, family: 1, port: 0 },
        prefixLength: TUN_IPV4_PREFIX
      }
    ],
    routes: routes,
    mtu: VPN_MTU,
    dnsAddresses: ['1.1.1.1', '8.8.8.8'],
    isIPv4Accepted: true,
    isIPv6Accepted: false
  };
  if (vpnId.length > 0) {
    config.vpnId = vpnId;
  }
  return config;
}
