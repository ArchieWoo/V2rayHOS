import { common } from '@kit.AbilityKit';
import { fileIo as fs } from '@kit.CoreFileKit';

const LOG_FILE_NAME: string = 'v2rayhos-diagnostics.jsonl';
const MAX_FILE_BYTES: number = 256 * 1024;
const TRIMMED_FILE_BYTES: number = 160 * 1024;

export interface DiagnosticEvent {
  at: number;
  level: string;
  source: string;
  message: string;
  details?: string;
}

export class DiagnosticLog {
  static append(context: common.Context, event: DiagnosticEvent): void {
    const path = DiagnosticLog.path(context);
    try {
      DiagnosticLog.rotateIfNeeded(path);
      const file = fs.openSync(path, fs.OpenMode.WRITE_ONLY | fs.OpenMode.CREATE | fs.OpenMode.APPEND);
      fs.writeSync(file.fd, `${JSON.stringify(event)}\n`);
      fs.closeSync(file);
    } catch (error) {
    }
  }

  static async read(context: common.Context, limit: number = 80): Promise<DiagnosticEvent[]> {
    const path = DiagnosticLog.path(context);
    try {
      if (!fs.accessSync(path)) {
        return [];
      }
      const raw = await fs.readText(path);
      return DiagnosticLog.parse(raw, limit);
    } catch (error) {
      return [];
    }
  }

  static clear(context: common.Context): void {
    const path = DiagnosticLog.path(context);
    try {
      const file = fs.openSync(path, fs.OpenMode.WRITE_ONLY | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
      fs.closeSync(file);
    } catch (error) {
    }
  }

  private static path(context: common.Context): string {
    return `${context.filesDir}/${LOG_FILE_NAME}`;
  }

  private static rotateIfNeeded(path: string): void {
    try {
      if (!fs.accessSync(path)) {
        return;
      }
      const stat = fs.statSync(path);
      if (stat.size <= MAX_FILE_BYTES) {
        return;
      }

      const raw = fs.readTextSync(path);
      const trimmed = raw.length > TRIMMED_FILE_BYTES ? raw.slice(raw.length - TRIMMED_FILE_BYTES) : raw;
      const file = fs.openSync(path, fs.OpenMode.WRITE_ONLY | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
      fs.writeSync(file.fd, trimmed);
      fs.closeSync(file);
    } catch (error) {
    }
  }

  private static parse(raw: string, limit: number): DiagnosticEvent[] {
    const lines = raw.split('\n').filter((line: string) => line.trim().length > 0);
    const events: DiagnosticEvent[] = [];
    for (let index = lines.length - 1; index >= 0 && events.length < limit; index--) {
      try {
        events.push(JSON.parse(lines[index]) as DiagnosticEvent);
      } catch (error) {
      }
    }
    return events;
  }
}
