import { http } from '@kit.NetworkKit';
import { util } from '@kit.ArkTS';
import { decodeBase64ToUtf8 } from '../core/Encoding';
import { ProxyProfile } from '../model/ProxyProfile';
import { I18n } from '../core/I18n';
import { isNodeLink, profileFromShareLink } from '../parser/ShareLinkParser';

export interface SubscriptionResult {
  ok: boolean;
  nodes: Array<ProxyProfile>;
  total: number;
  invalid: number;
  duplicate: number;
  message: string;
}

interface SubscriptionRequestHeader {
  'User-Agent': string;
  'Accept': string;
  'Accept-Encoding': string;
}

interface RealitySettingsShape {
  publicKey?: string;
}

interface StreamSettingsShape {
  security?: string;
  realitySettings?: RealitySettingsShape;
}

interface OutboundShape {
  streamSettings?: StreamSettingsShape;
}

const MAX_NODES: number = 2000;

function textOf(error: Object): string {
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

function splitLines(content: string): Array<string> {
  return content.replace(/\r\n/g, '\n').replace(/\r/g, '\n').split('\n')
    .map((line: string) => line.trim())
    .filter((line: string) => line.length > 0);
}

function normalizePayload(content: string): string {
  let value = content.trim();
  if (value.startsWith('\uFEFF')) {
    value = value.substring(1).trim();
  }
  const lower = value.toLowerCase();
  const marker = ';base64,';
  const markerIndex = lower.indexOf(marker);
  if (lower.startsWith('data:') && markerIndex > 0) {
    return value.substring(markerIndex + marker.length).trim();
  }
  return value;
}

function decodeIfBase64(content: string): string {
  const compact = content.replace(/\s+/g, '');
  if (compact.length < 16) {
    return '';
  }
  if (!/^[A-Za-z0-9+/_-]+={0,2}$/.test(compact)) {
    return '';
  }
  try {
    return decodeBase64ToUtf8(compact);
  } catch (error) {
    return '';
  }
}

function isUsableProfile(profile: ProxyProfile): boolean {
  if ((profile.server ?? '').length === 0 || (profile.port ?? 0) <= 0) {
    return false;
  }
  if ((profile.outboundJson ?? '').length === 0) {
    return false;
  }
  try {
    const outbound = JSON.parse(profile.outboundJson as string) as OutboundShape;
    const stream = outbound.streamSettings;
    if (stream?.security === 'reality') {
      const publicKey = stream.realitySettings?.publicKey ?? '';
      if (publicKey.length === 0) {
        return false;
      }
    }
  } catch (error) {
    return false;
  }
  return true;
}

function endpointKey(profile: ProxyProfile): string {
  return `${profile.protocol}|${(profile.server ?? '').toLowerCase()}|${profile.port ?? 0}|${profile.userId ?? ''}`;
}

function parseNodes(content: string): SubscriptionResult {
  const payload = normalizePayload(content);
  let lines = splitLines(payload);
  let hasNode = lines.some((line: string) => isNodeLink(line));
  if (!hasNode) {
    const decoded = decodeIfBase64(payload);
    if (decoded.length > 0) {
      lines = splitLines(decoded);
      hasNode = lines.some((line: string) => isNodeLink(line));
    }
  }

  const nodes: Array<ProxyProfile> = [];
  const seenLinks = new Set<string>();
  const seenKeys = new Set<string>();
  let invalid = 0;
  let duplicate = 0;

  for (let index = 0; index < lines.length && nodes.length < MAX_NODES; index++) {
    const line = lines[index];
    if (!isNodeLink(line)) {
      continue;
    }
    if (seenLinks.has(line)) {
      duplicate++;
      continue;
    }
    seenLinks.add(line);

    const profile = profileFromShareLink(line);
    if (profile === null || !isUsableProfile(profile)) {
      invalid++;
      continue;
    }
    const key = endpointKey(profile);
    if (seenKeys.has(key)) {
      duplicate++;
      continue;
    }
    seenKeys.add(key);
    nodes.push(profile);
  }

  if (nodes.length === 0) {
    return {
      ok: false,
      nodes: [],
      total: 0,
      invalid: invalid,
      duplicate: duplicate,
      message: hasNode
        ? I18n.t('sub.noUsable')
        : I18n.t('sub.noNodes')
    };
  }

  return {
    ok: true,
    nodes: nodes,
    total: nodes.length + invalid + duplicate,
    invalid: invalid,
    duplicate: duplicate,
    message: I18n.f('sub.ok', [`${nodes.length}`, `${invalid}`, `${duplicate}`])
  };
}

export class SubscriptionService {
  static async fetch(urlValue: string): Promise<SubscriptionResult> {
    const url = urlValue.trim();
    const lower = url.toLowerCase();
    if (!lower.startsWith('http://') && !lower.startsWith('https://')) {
      return {
        ok: false,
        nodes: [],
        total: 0,
        invalid: 0,
        duplicate: 0,
        message: I18n.t('sub.invalidUrl')
      };
    }

    const request = http.createHttp();
    try {
      const header: SubscriptionRequestHeader = {
        'User-Agent': 'v2rayNG/1.9.16',
        'Accept': 'text/plain, application/octet-stream, */*',
        'Accept-Encoding': 'identity'
      };
      const response = await request.request(url, {
        method: http.RequestMethod.GET,
        expectDataType: http.HttpDataType.ARRAY_BUFFER,
        usingCache: false,
        connectTimeout: 15000,
        readTimeout: 30000,
        header: header
      });
      const status = Number(response.responseCode);
      if (status < 200 || status >= 300) {
        return {
          ok: false,
          nodes: [],
          total: 0,
          invalid: 0,
          duplicate: 0,
          message: I18n.f('sub.httpFail', [`${status}`])
        };
      }

      let content = '';
      if (typeof response.result === 'string') {
        content = response.result;
      } else {
        const decoder = util.TextDecoder.create('utf-8');
        content = decoder.decodeToString(new Uint8Array(response.result as ArrayBuffer));
      }
      if (content.trim().length === 0) {
        return {
          ok: false,
          nodes: [],
          total: 0,
          invalid: 0,
          duplicate: 0,
          message: I18n.t('sub.empty')
        };
      }
      return parseNodes(content);
    } catch (error) {
      return {
        ok: false,
        nodes: [],
        total: 0,
        invalid: 0,
        duplicate: 0,
        message: I18n.f('sub.fetchFail', [textOf(error)])
      };
    } finally {
      request.destroy();
    }
  }
}
