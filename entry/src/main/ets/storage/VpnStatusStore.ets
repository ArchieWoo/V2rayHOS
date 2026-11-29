import { common } from '@kit.AbilityKit';
import { fileIo as fs } from '@kit.CoreFileKit';

const STATUS_FILE_NAME: string = 'v2rayhos-status.json';
const PENDING_FILE_NAME: string = 'v2rayhos-pending.json';
const HEARTBEAT_FILE_NAME: string = 'v2rayhos-heartbeat.txt';

export enum VpnRuntimeState {
  Idle = 'idle',
  Starting = 'starting',
  Started = 'started',
  Failed = 'failed',
  Stopping = 'stopping',
  Stopped = 'stopped'
}

export interface VpnRuntimeStatus {
  state: VpnRuntimeState;
  message: string;
  updatedAt: number;
}

export interface VpnPendingPayload {
  outboundJson: string;
  profileName: string;
  server: string;
  bypassLan: boolean;
  createdAt: number;
}

function writeText(path: string, text: string): void {
  try {
    const file = fs.openSync(path, fs.OpenMode.WRITE_ONLY | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
    fs.writeSync(file.fd, text);
    fs.closeSync(file);
  } catch (error) {
  }
}

function readText(path: string): string {
  try {
    if (!fs.accessSync(path)) {
      return '';
    }
    return fs.readTextSync(path);
  } catch (error) {
    return '';
  }
}

export class VpnStatusStore {
  static writePending(context: common.Context, payload: VpnPendingPayload): void {
    writeText(`${context.filesDir}/${PENDING_FILE_NAME}`, JSON.stringify(payload));
  }

  static readPending(context: common.Context): VpnPendingPayload | null {
    const raw = readText(`${context.filesDir}/${PENDING_FILE_NAME}`);
    if (raw.length === 0) {
      return null;
    }
    try {
      const parsed = JSON.parse(raw) as VpnPendingPayload;
      if ((parsed.outboundJson ?? '').length === 0) {
        return null;
      }
      return parsed;
    } catch (error) {
      return null;
    }
  }

  static clearPending(context: common.Context): void {
    try {
      const path = `${context.filesDir}/${PENDING_FILE_NAME}`;
      if (fs.accessSync(path)) {
        fs.unlinkSync(path);
      }
    } catch (error) {
    }
  }

  static write(context: common.Context, state: VpnRuntimeState, message: string): void {
    const status: VpnRuntimeStatus = {
      state: state,
      message: message,
      updatedAt: Date.now()
    };
    writeText(`${context.filesDir}/${STATUS_FILE_NAME}`, JSON.stringify(status));
  }

  static read(context: common.Context): VpnRuntimeStatus {
    const raw = readText(`${context.filesDir}/${STATUS_FILE_NAME}`);
    if (raw.length === 0) {
      return VpnStatusStore.empty();
    }
    try {
      const parsed = JSON.parse(raw) as VpnRuntimeStatus;
      if (parsed.state === undefined || parsed.updatedAt === undefined) {
        return VpnStatusStore.empty();
      }
      return parsed;
    } catch (error) {
      return VpnStatusStore.empty();
    }
  }

  static clear(context: common.Context): void {
    try {
      const path = `${context.filesDir}/${STATUS_FILE_NAME}`;
      if (fs.accessSync(path)) {
        fs.unlinkSync(path);
      }
    } catch (error) {
    }
    VpnStatusStore.clearHeartbeat(context);
  }

  static touchHeartbeat(context: common.Context): void {
    writeText(`${context.filesDir}/${HEARTBEAT_FILE_NAME}`, `${Date.now()}`);
  }

  static readHeartbeat(context: common.Context): number {
    const raw = readText(`${context.filesDir}/${HEARTBEAT_FILE_NAME}`).trim();
    if (raw.length === 0) {
      return 0;
    }
    const value = Number(raw);
    return Number.isFinite(value) ? value : 0;
  }

  static clearHeartbeat(context: common.Context): void {
    try {
      const path = `${context.filesDir}/${HEARTBEAT_FILE_NAME}`;
      if (fs.accessSync(path)) {
        fs.unlinkSync(path);
      }
    } catch (error) {
    }
  }

  private static empty(): VpnRuntimeStatus {
    return {
      state: VpnRuntimeState.Idle,
      message: '',
      updatedAt: 0
    };
  }
}
