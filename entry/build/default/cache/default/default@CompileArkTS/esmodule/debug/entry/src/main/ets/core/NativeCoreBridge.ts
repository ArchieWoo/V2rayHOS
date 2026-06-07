import nativeCore from "@normalized:Y&&&libv2rayhoscore.so&";
export interface NativeResult {
    ok: boolean;
    message: string;
}
export interface NativePingResult {
    ok: boolean;
    delayMs: number;
    message: string;
}
export interface RuntimeStats {
    uploadBytes: number;
    downloadBytes: number;
    xrayRunning: boolean;
    tunRunning: boolean;
    lastMessage: string;
}
interface NativeCoreModule {
    validateConfig(configJson: string): NativeResult;
    setTunFd(tunFd: number): NativeResult;
    startXray(configJson: string, workDir: string): NativeResult;
    stopXray(): NativeResult;
    getStats(): RuntimeStats;
    pingOutbound(configJson: string, datDir: string, url: string, timeoutSeconds: number, proxy: string): NativePingResult;
}
export class NativeCoreBridge {
    private readonly core: NativeCoreModule = nativeCore as NativeCoreModule;
    validateConfig(configJson: string): NativeResult {
        return this.core.validateConfig(configJson);
    }
    setTunFd(tunFd: number): NativeResult {
        return this.core.setTunFd(tunFd);
    }
    startXray(configJson: string, workDir: string): NativeResult {
        return this.core.startXray(configJson, workDir);
    }
    stopXray(): NativeResult {
        return this.core.stopXray();
    }
    getStats(): RuntimeStats {
        return this.core.getStats();
    }
    pingOutbound(configJson: string, datDir: string, url: string = 'https://www.gstatic.com/generate_204', timeoutSeconds: number = 10): NativePingResult {
        return this.core.pingOutbound(configJson, datDir, url, timeoutSeconds, 'socks5://127.0.0.1:10825');
    }
}
