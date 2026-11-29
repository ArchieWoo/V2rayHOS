import { http, socket } from '@kit.NetworkKit';
import { BusinessError } from '@ohos.base';
import { common } from '@kit.AbilityKit';
import { ProxyProfile } from '../model/ProxyProfile';
import { I18n } from '../core/I18n';

const GOOGLE_TEST_URL: string = 'https://www.google.com/generate_204';

export interface LatencyResult {
  ok: boolean;
  latencyMs?: number;
  message: string;
}

export class LatencyTester {
  async test(profile?: ProxyProfile, isVpnConnected: boolean = false): Promise<LatencyResult> {
    if (!profile) {
      return { ok: false, message: I18n.t('status.selectProfile') };
    }
    const tcpResult = await this.testProfileServer(profile);
    if (!isVpnConnected) {
      return tcpResult;
    }
    if (tcpResult.ok) {
      return {
        ok: true,
        latencyMs: tcpResult.latencyMs,
        message: tcpResult.message
      };
    }
    return tcpResult;
  }

  async testUrl(url: string, timeoutMs: number = 8000): Promise<LatencyResult> {
    const request = http.createHttp();
    const startedAt = Date.now();
    try {
      const response = await request.request(url, {
        method: http.RequestMethod.GET,
        expectDataType: http.HttpDataType.STRING,
        readTimeout: timeoutMs,
        connectTimeout: timeoutMs,
        usingCache: false,
        header: {
          'User-Agent': 'V2rayHOS/1.0',
          'Accept': '*/*',
          'Cache-Control': 'no-cache'
        }
      });
      const latencyMs = Math.max(0, Date.now() - startedAt);
      const responseCode = Number(response.responseCode);
      if (responseCode >= 200 && responseCode < 400) {
        return {
          ok: true,
          latencyMs: latencyMs,
          message: I18n.f('net.ok', [`${latencyMs}`])
        };
      }
      return {
        ok: false,
        latencyMs: latencyMs,
        message: I18n.f('net.failHttp', [`${responseCode}`])
      };
    } catch (error) {
      return {
        ok: false,
        message: I18n.f('net.fail', [this.stringifyError(error)])
      };
    } finally {
      request.destroy();
    }
  }

  async testGoogle(profile?: ProxyProfile, context?: common.Context): Promise<LatencyResult> {
    void profile;
    void context;
    return this.testUrl(GOOGLE_TEST_URL, 8000);
  }

  async testProfileServer(profile?: ProxyProfile): Promise<LatencyResult> {
    if (!profile) {
      return { ok: false, message: I18n.t('status.selectProfile') };
    }
    if (!profile.server || !profile.port || profile.port <= 0) {
      return { ok: false, message: I18n.t('node.noServer') };
    }

    const tcpSocket = socket.constructTCPSocketInstance();
    const startedAt = Date.now();
    return this.connectWithEvents(tcpSocket, profile, startedAt);
  }

  private connectWithEvents(tcpSocket: socket.TCPSocket, profile: ProxyProfile, startedAt: number): Promise<LatencyResult> {
    return new Promise<LatencyResult>((resolve) => {
      let completed = false;
      const timeoutId = setTimeout(() => {
        finish({
          ok: false,
          message: I18n.f('node.timeout', [profile.server ?? '', `${profile.port ?? 0}`])
        });
      }, 5000);

      const onConnect = (): void => {
        const latencyMs = Date.now() - startedAt;
        finish({
          ok: true,
          latencyMs: latencyMs,
          message: I18n.f('node.ok', [`${latencyMs}`])
        });
      };

      const onClose = (): void => {
        finish({
          ok: false,
          message: I18n.f('node.closed', [profile.server ?? '', `${profile.port ?? 0}`])
        });
      };

      const onError = (error: BusinessError): void => {
        if (this.isConnectInProgress(error)) {
          return;
        }
        finish({
          ok: false,
          message: this.formatFailure(profile, error)
        });
      };

      const finish = (result: LatencyResult): void => {
        if (completed) {
          return;
        }
        completed = true;
        clearTimeout(timeoutId);
        tcpSocket.off('connect', onConnect);
        tcpSocket.off('close', onClose);
        tcpSocket.off('error', onError);
        this.closeQuietly(tcpSocket);
        resolve(result);
      };

      try {
        tcpSocket.on('connect', onConnect);
        tcpSocket.on('close', onClose);
        tcpSocket.on('error', onError);
        tcpSocket.connect({
          address: {
            address: profile.server ?? '',
            port: profile.port ?? 0
          },
          timeout: 5000
        }, (error: BusinessError) => {
          if (!error) {
            onConnect();
            return;
          }
          if (this.isConnectInProgress(error)) {
            return;
          }
          finish({
            ok: false,
            message: this.formatFailure(profile, error)
          });
        });
      } catch (error) {
        if (this.isConnectInProgress(error)) {
          return;
        }
        finish({
          ok: false,
          message: this.formatFailure(profile, error)
        });
      }
    });
  }

  private async closeQuietly(tcpSocket: socket.TCPSocket): Promise<void> {
    try {
      await tcpSocket.close();
    } catch (error) {
    }
  }

  private isConnectInProgress(error: Object): boolean {
    const detail = this.stringifyError(error);
    return detail.includes('2301115') || detail.includes('Operation in progress');
  }

  private formatFailure(profile: ProxyProfile, error: Object): string {
    return I18n.f('node.fail', [
      profile.server ?? '',
      `${profile.port ?? 0}`,
      this.stringifyError(error)
    ]);
  }

  private stringifyError(error: Object): string {
    try {
      const json = JSON.stringify(error);
      if (json && json !== '{}') {
        return json;
      }
    } catch (stringifyError) {
    }
    return `${error}`;
  }
}
