export enum ProxyProtocol {
    VMess = "vmess",
    VLess = "vless",
    Trojan = "trojan",
    Shadowsocks = "shadowsocks",
    Unknown = "unknown"
}
export enum ConnectionState {
    Disconnected = "Disconnected",
    Connecting = "Connecting",
    Connected = "Connected",
    Error = "Error"
}
export interface ProxyProfile {
    id: string;
    name: string;
    protocol: ProxyProtocol;
    shareLink: string;
    server?: string;
    port?: number;
    userId?: string;
    alterId?: number;
    encryption?: string;
    network?: string;
    security?: string;
    sni?: string;
    path?: string;
}
