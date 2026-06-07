import http from "@ohos:net.http";
import socket from "@ohos:net.socket";
import type { BusinessError } from "@ohos:base";
import type { ProxyProfile } from '../model/ProxyProfile';
export interface LatencyResult {
    ok: boolean;
    latencyMs?: number;
    message: string;
}
export class LatencyTester {
    async test(profile?: ProxyProfile, isVpnConnected: boolean = false): Promise<LatencyResult> {
        if (!profile) {
            return { ok: false, message: 'Select a profile before ping.' };
        }
        if (!isVpnConnected) {
            return {
                ok: false,
                message: 'Start VPN first, then ping Google.'
            };
        }
        return this.testGoogleByHttp();
    }
    async testProfileServer(profile?: ProxyProfile): Promise<LatencyResult> {
        if (!profile) {
            return { ok: false, message: 'Select a profile before ping.' };
        }
        if (!profile.server || !profile.port || profile.port <= 0) {
            return { ok: false, message: 'This profile has no server or port.' };
        }
        const tcpSocket = socket.constructTCPSocketInstance();
        const startedAt = Date.now();
        return this.connectWithEvents(tcpSocket, profile, startedAt);
    }
    private async testGoogleByHttp(): Promise<LatencyResult> {
        const request = http.createHttp();
        const startedAt = Date.now();
        try {
            const response = await request.request('https://www.gstatic.com/generate_204', {
                method: http.RequestMethod.GET,
                expectDataType: http.HttpDataType.STRING,
                readTimeout: 8000,
                connectTimeout: 8000,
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
                    latencyMs,
                    message: `Google reachable ${latencyMs} ms`
                };
            }
            return {
                ok: false,
                message: `Google ping failed. HTTP ${responseCode}`
            };
        }
        catch (error) {
            return {
                ok: false,
                message: `Google ping failed. ${this.stringifyError(error)}`
            };
        }
        finally {
            request.destroy();
        }
    }
    private connectWithEvents(tcpSocket: socket.TCPSocket, profile: ProxyProfile, startedAt: number): Promise<LatencyResult> {
        return new Promise<LatencyResult>((resolve) => {
            let completed = false;
            const timeoutId = setTimeout(() => {
                finish({
                    ok: false,
                    message: `Ping timeout ${profile.server}:${profile.port}.`
                });
            }, 5000);
            const onConnect = (): void => {
                const latencyMs = Date.now() - startedAt;
                finish({
                    ok: true,
                    latencyMs,
                    message: `TCP latency ${latencyMs} ms`
                });
            };
            const onClose = (): void => {
                finish({
                    ok: false,
                    message: `Ping failed ${profile.server}:${profile.port}. Socket closed before connect.`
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
            }
            catch (error) {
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
        }
        catch (error) {
        }
    }
    private isConnectInProgress(error: Object): boolean {
        const detail = this.stringifyError(error);
        return detail.includes('2301115') || detail.includes('Operation in progress');
    }
    private formatFailure(profile: ProxyProfile, error: Object): string {
        const detail = this.stringifyError(error);
        return `Ping failed ${profile.server}:${profile.port}. ${detail}`;
    }
    private stringifyError(error: Object): string {
        try {
            const json = JSON.stringify(error);
            if (json && json !== '{}') {
                return json;
            }
        }
        catch (stringifyError) {
        }
        return `${error}`;
    }
}
