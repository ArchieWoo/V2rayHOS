if (!("finalizeConstruction" in ViewPU.prototype)) {
    Reflect.set(ViewPU.prototype, "finalizeConstruction", () => { });
}
interface Index_Params {
    vpnController?: VpnController;
    parser?: ShareLinkParser;
    latencyTester?: LatencyTester;
    linkDialogController?: CustomDialogController;
    connectionState?: ConnectionState;
    statusMessage?: string;
    selectedProfileId?: string;
    selectedProfileName?: string;
    pingMessage?: string;
    isPinging?: boolean;
    profiles?: ProxyProfile[];
    qrDialogController?: CustomDialogController;
}
interface ShareQrDialog_Params {
    controller?: CustomDialogController;
    profileName?: string;
    shareLink?: string;
}
interface LinkInputDialog_Params {
    controller?: CustomDialogController;
    onConfirm?: (value: string) => void;
    linkText?: string;
}
import scanBarcode from "@hms:core.scan.scanBarcode";
import scanCore from "@hms:core.scan.scanCore";
import { ConnectionState } from "@normalized:N&&&entry/src/main/ets/model/ProxyProfile&";
import type { ProxyProfile } from "@normalized:N&&&entry/src/main/ets/model/ProxyProfile&";
import { LatencyTester } from "@normalized:N&&&entry/src/main/ets/network/LatencyTester&";
import { ShareLinkParser } from "@normalized:N&&&entry/src/main/ets/parser/ShareLinkParser&";
import { ProfileStore } from "@normalized:N&&&entry/src/main/ets/storage/ProfileStore&";
import { VpnController } from "@normalized:N&&&entry/src/main/ets/vpn/VpnController&";
class LinkInputDialog extends ViewPU {
    constructor(parent, params, __localStorage, elmtId = -1, paramsLambda = undefined, extraInfo) {
        super(parent, __localStorage, elmtId, extraInfo);
        if (typeof paramsLambda === "function") {
            this.paramsGenerator_ = paramsLambda;
        }
        this.controller = undefined;
        this.onConfirm = () => { };
        this.__linkText = new ObservedPropertySimplePU('', this, "linkText");
        this.setInitiallyProvidedValue(params);
        this.finalizeConstruction();
    }
    setInitiallyProvidedValue(params: LinkInputDialog_Params) {
        if (params.controller !== undefined) {
            this.controller = params.controller;
        }
        if (params.onConfirm !== undefined) {
            this.onConfirm = params.onConfirm;
        }
        if (params.linkText !== undefined) {
            this.linkText = params.linkText;
        }
    }
    updateStateVars(params: LinkInputDialog_Params) {
    }
    purgeVariableDependenciesOnElmtId(rmElmtId) {
        this.__linkText.purgeDependencyOnElmtId(rmElmtId);
    }
    aboutToBeDeleted() {
        this.__linkText.aboutToBeDeleted();
        SubscriberManager.Get().delete(this.id__());
        this.aboutToBeDeletedInternal();
    }
    private controller?: CustomDialogController;
    setController(ctr: CustomDialogController) {
        this.controller = ctr;
    }
    private onConfirm: (value: string) => void;
    private __linkText: ObservedPropertySimplePU<string>;
    get linkText() {
        return this.__linkText.get();
    }
    set linkText(newValue: string) {
        this.__linkText.set(newValue);
    }
    initialRender() {
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Column.create();
            Column.width('88%');
            Column.padding(20);
            Column.backgroundColor('#FFFFFF');
            Column.borderRadius(8);
        }, Column);
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Text.create('Import link');
            Text.fontSize(20);
            Text.fontWeight(FontWeight.Medium);
            Text.fontColor('#111827');
            Text.width('100%');
        }, Text);
        Text.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            TextArea.create({ placeholder: 'Paste vmess://, vless://, trojan://, or ss://', text: this.linkText });
            TextArea.height(120);
            TextArea.fontSize(14);
            TextArea.margin({ top: 14 });
            TextArea.onChange((value: string) => {
                this.linkText = value;
            });
        }, TextArea);
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Row.create();
            Row.width('100%');
            Row.margin({ top: 14 });
        }, Row);
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Button.createWithLabel('Cancel');
            Button.layoutWeight(1);
            Button.height(42);
            Button.backgroundColor('#6B7280');
            Button.onClick(() => {
                this.controller?.close();
            });
        }, Button);
        Button.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Button.createWithLabel('Import');
            Button.layoutWeight(1);
            Button.height(42);
            Button.margin({ left: 10 });
            Button.backgroundColor('#2563EB');
            Button.onClick(() => {
                this.onConfirm(this.linkText);
                this.controller?.close();
            });
        }, Button);
        Button.pop();
        Row.pop();
        Column.pop();
    }
    rerender() {
        this.updateDirtyElements();
    }
}
class ShareQrDialog extends ViewPU {
    constructor(parent, params, __localStorage, elmtId = -1, paramsLambda = undefined, extraInfo) {
        super(parent, __localStorage, elmtId, extraInfo);
        if (typeof paramsLambda === "function") {
            this.paramsGenerator_ = paramsLambda;
        }
        this.controller = undefined;
        this.profileName = '';
        this.shareLink = '';
        this.setInitiallyProvidedValue(params);
        this.finalizeConstruction();
    }
    setInitiallyProvidedValue(params: ShareQrDialog_Params) {
        if (params.controller !== undefined) {
            this.controller = params.controller;
        }
        if (params.profileName !== undefined) {
            this.profileName = params.profileName;
        }
        if (params.shareLink !== undefined) {
            this.shareLink = params.shareLink;
        }
    }
    updateStateVars(params: ShareQrDialog_Params) {
    }
    purgeVariableDependenciesOnElmtId(rmElmtId) {
    }
    aboutToBeDeleted() {
        SubscriberManager.Get().delete(this.id__());
        this.aboutToBeDeletedInternal();
    }
    private controller?: CustomDialogController;
    setController(ctr: CustomDialogController) {
        this.controller = ctr;
    }
    private profileName: string;
    private shareLink: string;
    initialRender() {
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Column.create();
            Column.width('88%');
            Column.padding(20);
            Column.backgroundColor('#FFFFFF');
            Column.borderRadius(8);
        }, Column);
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Text.create('Share profile');
            Text.fontSize(20);
            Text.fontWeight(FontWeight.Medium);
            Text.fontColor('#111827');
            Text.width('100%');
        }, Text);
        Text.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Text.create(this.profileName);
            Text.fontSize(15);
            Text.fontColor('#374151');
            Text.margin({ top: 10 });
            Text.maxLines(1);
            Text.textOverflow({ overflow: TextOverflow.Ellipsis });
        }, Text);
        Text.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            QRCode.create(this.shareLink);
            QRCode.width(220);
            QRCode.height(220);
            QRCode.margin({ top: 18 });
            QRCode.backgroundColor('#FFFFFF');
        }, QRCode);
        QRCode.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Text.create(this.shareLink);
            Text.fontSize(11);
            Text.fontColor('#6B7280');
            Text.margin({ top: 14 });
            Text.maxLines(3);
            Text.textOverflow({ overflow: TextOverflow.Ellipsis });
        }, Text);
        Text.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Button.createWithLabel('Close');
            Button.width('100%');
            Button.height(42);
            Button.margin({ top: 16 });
            Button.backgroundColor('#2563EB');
            Button.onClick(() => {
                this.controller?.close();
            });
        }, Button);
        Button.pop();
        Column.pop();
    }
    rerender() {
        this.updateDirtyElements();
    }
}
class Index extends ViewPU {
    constructor(parent, params, __localStorage, elmtId = -1, paramsLambda = undefined, extraInfo) {
        super(parent, __localStorage, elmtId, extraInfo);
        if (typeof paramsLambda === "function") {
            this.paramsGenerator_ = paramsLambda;
        }
        this.vpnController = new VpnController();
        this.parser = new ShareLinkParser();
        this.latencyTester = new LatencyTester();
        this.linkDialogController = new CustomDialogController({
            builder: () => {
                let jsDialog = new LinkInputDialog(this, {
                    onConfirm: (value: string) => {
                        this.importLink(value);
                    }
                }, undefined, -1, () => { }, { page: "entry/src/main/ets/pages/Index.ets", line: 117, col: 14 });
                jsDialog.setController(this.linkDialogController);
                ViewPU.create(jsDialog);
                let paramsLambda = () => {
                    return {
                        onConfirm: (value: string) => {
                            this.importLink(value);
                        }
                    };
                };
                jsDialog.paramsGenerator_ = paramsLambda;
            },
            autoCancel: true,
            alignment: DialogAlignment.Center
        }, this);
        this.__connectionState = new ObservedPropertySimplePU(ConnectionState.Disconnected, this, "connectionState");
        this.__statusMessage = new ObservedPropertySimplePU('Ready.', this, "statusMessage");
        this.__selectedProfileId = new ObservedPropertySimplePU('', this, "selectedProfileId");
        this.__selectedProfileName = new ObservedPropertySimplePU('No profile selected', this, "selectedProfileName");
        this.__pingMessage = new ObservedPropertySimplePU('Not tested', this, "pingMessage");
        this.__isPinging = new ObservedPropertySimplePU(false, this, "isPinging");
        this.__profiles = new ObservedPropertyObjectPU([], this, "profiles");
        this.qrDialogController = undefined;
        this.setInitiallyProvidedValue(params);
        this.finalizeConstruction();
    }
    setInitiallyProvidedValue(params: Index_Params) {
        if (params.vpnController !== undefined) {
            this.vpnController = params.vpnController;
        }
        if (params.parser !== undefined) {
            this.parser = params.parser;
        }
        if (params.latencyTester !== undefined) {
            this.latencyTester = params.latencyTester;
        }
        if (params.linkDialogController !== undefined) {
            this.linkDialogController = params.linkDialogController;
        }
        if (params.connectionState !== undefined) {
            this.connectionState = params.connectionState;
        }
        if (params.statusMessage !== undefined) {
            this.statusMessage = params.statusMessage;
        }
        if (params.selectedProfileId !== undefined) {
            this.selectedProfileId = params.selectedProfileId;
        }
        if (params.selectedProfileName !== undefined) {
            this.selectedProfileName = params.selectedProfileName;
        }
        if (params.pingMessage !== undefined) {
            this.pingMessage = params.pingMessage;
        }
        if (params.isPinging !== undefined) {
            this.isPinging = params.isPinging;
        }
        if (params.profiles !== undefined) {
            this.profiles = params.profiles;
        }
        if (params.qrDialogController !== undefined) {
            this.qrDialogController = params.qrDialogController;
        }
    }
    updateStateVars(params: Index_Params) {
    }
    purgeVariableDependenciesOnElmtId(rmElmtId) {
        this.__connectionState.purgeDependencyOnElmtId(rmElmtId);
        this.__statusMessage.purgeDependencyOnElmtId(rmElmtId);
        this.__selectedProfileId.purgeDependencyOnElmtId(rmElmtId);
        this.__selectedProfileName.purgeDependencyOnElmtId(rmElmtId);
        this.__pingMessage.purgeDependencyOnElmtId(rmElmtId);
        this.__isPinging.purgeDependencyOnElmtId(rmElmtId);
        this.__profiles.purgeDependencyOnElmtId(rmElmtId);
    }
    aboutToBeDeleted() {
        this.__connectionState.aboutToBeDeleted();
        this.__statusMessage.aboutToBeDeleted();
        this.__selectedProfileId.aboutToBeDeleted();
        this.__selectedProfileName.aboutToBeDeleted();
        this.__pingMessage.aboutToBeDeleted();
        this.__isPinging.aboutToBeDeleted();
        this.__profiles.aboutToBeDeleted();
        SubscriberManager.Get().delete(this.id__());
        this.aboutToBeDeletedInternal();
    }
    private vpnController: VpnController;
    private parser: ShareLinkParser;
    private latencyTester: LatencyTester;
    private linkDialogController: CustomDialogController;
    private __connectionState: ObservedPropertySimplePU<ConnectionState>;
    get connectionState() {
        return this.__connectionState.get();
    }
    set connectionState(newValue: ConnectionState) {
        this.__connectionState.set(newValue);
    }
    private __statusMessage: ObservedPropertySimplePU<string>;
    get statusMessage() {
        return this.__statusMessage.get();
    }
    set statusMessage(newValue: string) {
        this.__statusMessage.set(newValue);
    }
    private __selectedProfileId: ObservedPropertySimplePU<string>;
    get selectedProfileId() {
        return this.__selectedProfileId.get();
    }
    set selectedProfileId(newValue: string) {
        this.__selectedProfileId.set(newValue);
    }
    private __selectedProfileName: ObservedPropertySimplePU<string>;
    get selectedProfileName() {
        return this.__selectedProfileName.get();
    }
    set selectedProfileName(newValue: string) {
        this.__selectedProfileName.set(newValue);
    }
    private __pingMessage: ObservedPropertySimplePU<string>;
    get pingMessage() {
        return this.__pingMessage.get();
    }
    set pingMessage(newValue: string) {
        this.__pingMessage.set(newValue);
    }
    private __isPinging: ObservedPropertySimplePU<boolean>;
    get isPinging() {
        return this.__isPinging.get();
    }
    set isPinging(newValue: boolean) {
        this.__isPinging.set(newValue);
    }
    private __profiles: ObservedPropertyObjectPU<ProxyProfile[]>;
    get profiles() {
        return this.__profiles.get();
    }
    set profiles(newValue: ProxyProfile[]) {
        this.__profiles.set(newValue);
    }
    private qrDialogController?: CustomDialogController;
    aboutToAppear(): void {
        this.loadProfiles();
    }
    private findSelectedProfile(): ProxyProfile | undefined {
        return this.profiles.find((profile: ProxyProfile) => profile.id === this.selectedProfileId);
    }
    private async loadProfiles(): Promise<void> {
        const context = this.getUIContext().getHostContext();
        if (!context) {
            return;
        }
        const stored = await ProfileStore.load(context);
        this.profiles = stored.profiles;
        this.selectedProfileId = stored.selectedProfileId;
        const selected = this.findSelectedProfile();
        if (selected) {
            this.selectedProfileName = selected.name;
            this.statusMessage = `Loaded ${selected.name}.`;
        }
    }
    private async persistProfiles(): Promise<void> {
        const context = this.getUIContext().getHostContext();
        if (!context) {
            return;
        }
        await ProfileStore.save(context, this.profiles, this.selectedProfileId);
    }
    private isConnected(): boolean {
        return this.connectionState === ConnectionState.Connected;
    }
    private async toggleConnection(): Promise<void> {
        const wasConnected = this.isConnected();
        this.connectionState = wasConnected ? ConnectionState.Disconnected : ConnectionState.Connecting;
        this.statusMessage = wasConnected ? 'Stopping VPN...' : 'Starting VPN...';
        const result = wasConnected
            ? await this.vpnController.stop()
            : await this.vpnController.start(this.findSelectedProfile());
        this.connectionState = result.state;
        this.statusMessage = result.message;
    }
    private async importLink(rawValue: string): Promise<void> {
        const result = this.parser.parse(rawValue);
        if (!result.ok || !result.profile) {
            this.statusMessage = result.error ?? 'Import failed.';
            this.connectionState = ConnectionState.Error;
            return;
        }
        const existingProfiles = this.profiles.filter((profile: ProxyProfile) => profile.shareLink !== result.profile?.shareLink);
        this.profiles = [result.profile, ...existingProfiles];
        this.selectedProfileId = result.profile.id;
        this.selectedProfileName = result.profile.name;
        this.connectionState = this.vpnController.getState();
        this.statusMessage = `Imported ${result.profile.name}.`;
        await this.persistProfiles();
    }
    private async scanQrCode(): Promise<void> {
        try {
            const context = this.getUIContext().getHostContext();
            if (!context) {
                this.statusMessage = 'Cannot open scanner without an ability context.';
                return;
            }
            const result = await scanBarcode.startScanForResult(context, {
                scanTypes: [scanCore.ScanType.QR_CODE],
                enableAlbum: true
            });
            await this.importLink(result.originalValue);
        }
        catch (error) {
            this.statusMessage = 'Scan canceled or failed. Use Manual to paste the link.';
        }
    }
    private showSelectedQr(): void {
        const selected = this.findSelectedProfile();
        if (!selected) {
            this.statusMessage = 'Select a profile before sharing QR.';
            return;
        }
        this.showProfileQr(selected);
    }
    private showProfileQr(profile: ProxyProfile): void {
        this.qrDialogController = new CustomDialogController({
            builder: () => {
                let jsDialog = new ShareQrDialog(this, {
                    profileName: profile.name,
                    shareLink: profile.shareLink
                }, undefined, -1, () => { }, { page: "entry/src/main/ets/pages/Index.ets", line: 229, col: 16 });
                jsDialog.setController(this.qrDialogController);
                ViewPU.create(jsDialog);
                let paramsLambda = () => {
                    return {
                        profileName: profile.name,
                        shareLink: profile.shareLink
                    };
                };
                jsDialog.paramsGenerator_ = paramsLambda;
            },
            autoCancel: true,
            alignment: DialogAlignment.Center
        }, this);
        this.qrDialogController.open();
    }
    private selectProfile(profile: ProxyProfile): void {
        if (this.isConnected() && profile.id !== this.selectedProfileId) {
            this.statusMessage = 'Stop VPN before switching profiles.';
            return;
        }
        this.selectedProfileId = profile.id;
        this.selectedProfileName = profile.name;
        this.statusMessage = `Selected ${profile.name}.`;
        this.connectionState = this.vpnController.getState();
        this.persistProfiles();
    }
    private async deleteProfile(profile: ProxyProfile): Promise<void> {
        if (profile.id === this.selectedProfileId && this.isConnected()) {
            this.statusMessage = 'Stop VPN before deleting the active profile.';
            return;
        }
        const nextProfiles = this.profiles.filter((item: ProxyProfile) => item.id !== profile.id);
        this.profiles = nextProfiles;
        if (profile.id === this.selectedProfileId) {
            const nextSelected = nextProfiles.length > 0 ? nextProfiles[0] : undefined;
            this.selectedProfileId = nextSelected ? nextSelected.id : '';
            this.selectedProfileName = nextSelected ? nextSelected.name : 'No profile selected';
        }
        this.statusMessage = `Deleted ${profile.name}.`;
        await this.persistProfiles();
    }
    private async testLatency(): Promise<void> {
        if (this.isPinging) {
            return;
        }
        this.isPinging = true;
        this.pingMessage = 'Testing...';
        const result = await this.latencyTester.test(this.findSelectedProfile(), this.isConnected());
        this.pingMessage = result.message;
        this.statusMessage = result.message;
        this.isPinging = false;
    }
    private fieldValue(value?: string): string {
        if (value && value.length > 0) {
            return value;
        }
        return '-';
    }
    private portValue(value?: number): string {
        if (value && value > 0) {
            return `${value}`;
        }
        return '-';
    }
    initialRender() {
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Column.create();
            Column.width('100%');
            Column.height('100%');
            Column.padding({ left: 16, right: 16, bottom: 16 });
            Column.backgroundColor('#F8FAFC');
        }, Column);
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Row.create();
            Row.width('100%');
            Row.padding({ left: 18, right: 18, top: 20, bottom: 12 });
        }, Row);
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Text.create('V2rayHOS');
            Text.fontSize(24);
            Text.fontWeight(FontWeight.Bold);
            Text.fontColor('#111827');
        }, Text);
        Text.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Blank.create();
        }, Blank);
        Blank.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Text.create(this.connectionState);
            Text.fontSize(13);
            Text.fontColor(this.isConnected() ? '#047857' : '#6B7280');
            Text.padding({ left: 10, right: 10, top: 5, bottom: 5 });
            Text.backgroundColor(this.isConnected() ? '#D1FAE5' : '#E5E7EB');
            Text.borderRadius(12);
        }, Text);
        Text.pop();
        Row.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Column.create();
            Column.width('100%');
            Column.padding(18);
            Column.backgroundColor('#FFFFFF');
            Column.borderRadius(8);
            Column.shadow({ radius: 12, color: '#18000000', offsetX: 0, offsetY: 4 });
        }, Column);
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Text.create(this.selectedProfileName);
            Text.fontSize(18);
            Text.fontWeight(FontWeight.Medium);
            Text.fontColor('#111827');
            Text.maxLines(1);
            Text.textOverflow({ overflow: TextOverflow.Ellipsis });
        }, Text);
        Text.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Text.create(this.statusMessage);
            Text.fontSize(13);
            Text.fontColor('#6B7280');
            Text.margin({ top: 6 });
            Text.maxLines(2);
        }, Text);
        Text.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Button.createWithLabel(this.isConnected() ? 'Stop' : 'Start');
            Button.width('100%');
            Button.height(48);
            Button.fontSize(17);
            Button.fontWeight(FontWeight.Medium);
            Button.margin({ top: 18 });
            Button.backgroundColor(this.isConnected() ? '#DC2626' : '#2563EB');
            Button.onClick(() => {
                this.toggleConnection();
            });
        }, Button);
        Button.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Row.create();
            Row.width('100%');
            Row.margin({ top: 12 });
        }, Row);
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Button.createWithLabel('Scan QR');
            Button.layoutWeight(1);
            Button.height(42);
            Button.backgroundColor('#111827');
            Button.onClick(() => {
                this.scanQrCode();
            });
        }, Button);
        Button.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Button.createWithLabel('Manual');
            Button.layoutWeight(1);
            Button.height(42);
            Button.margin({ left: 10 });
            Button.backgroundColor('#374151');
            Button.onClick(() => {
                this.linkDialogController.open();
            });
        }, Button);
        Button.pop();
        Row.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Button.createWithLabel(this.isPinging ? 'Testing...' : `Ping: ${this.pingMessage}`);
            Button.width('100%');
            Button.height(42);
            Button.fontSize(15);
            Button.fontWeight(FontWeight.Medium);
            Button.margin({ top: 12 });
            Button.backgroundColor('#047857');
            Button.enabled(!this.isPinging);
            Button.onClick(() => {
                this.testLatency();
            });
        }, Button);
        Button.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Button.createWithLabel('Show QR');
            Button.width('100%');
            Button.height(42);
            Button.fontSize(15);
            Button.fontWeight(FontWeight.Medium);
            Button.margin({ top: 10 });
            Button.backgroundColor('#374151');
            Button.onClick(() => {
                this.showSelectedQr();
            });
        }, Button);
        Button.pop();
        Column.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            Text.create('Profiles');
            Text.width('100%');
            Text.fontSize(15);
            Text.fontWeight(FontWeight.Medium);
            Text.fontColor('#374151');
            Text.margin({ top: 24, bottom: 8 });
        }, Text);
        Text.pop();
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            List.create({ space: 8 });
            List.width('100%');
            List.layoutWeight(1);
        }, List);
        this.observeComponentCreation2((elmtId, isInitialRender) => {
            ForEach.create();
            const forEachItemGenFunction = _item => {
                const profile = _item;
                {
                    const itemCreation = (elmtId, isInitialRender) => {
                        ViewStackProcessor.StartGetAccessRecordingFor(elmtId);
                        ListItem.create(deepRenderFunction, true);
                        if (!isInitialRender) {
                            ListItem.pop();
                        }
                        ViewStackProcessor.StopGetAccessRecording();
                    };
                    const itemCreation2 = (elmtId, isInitialRender) => {
                        ListItem.create(deepRenderFunction, true);
                    };
                    const deepRenderFunction = (elmtId, isInitialRender) => {
                        itemCreation(elmtId, isInitialRender);
                        this.observeComponentCreation2((elmtId, isInitialRender) => {
                            Row.create();
                            Row.width('100%');
                            Row.padding(14);
                            Row.backgroundColor(profile.id === this.selectedProfileId ? '#DBEAFE' : '#FFFFFF');
                            Row.border({
                                width: profile.id === this.selectedProfileId ? 1 : 0,
                                color: profile.id === this.selectedProfileId ? '#2563EB' : '#FFFFFF'
                            });
                            Row.borderRadius(8);
                        }, Row);
                        this.observeComponentCreation2((elmtId, isInitialRender) => {
                            Column.create();
                            Column.layoutWeight(1);
                            Column.onClick(() => {
                                this.selectProfile(profile);
                            });
                        }, Column);
                        this.observeComponentCreation2((elmtId, isInitialRender) => {
                            Text.create(profile.name);
                            Text.fontSize(16);
                            Text.fontColor('#111827');
                            Text.maxLines(1);
                            Text.textOverflow({ overflow: TextOverflow.Ellipsis });
                        }, Text);
                        Text.pop();
                        this.observeComponentCreation2((elmtId, isInitialRender) => {
                            Text.create(profile.protocol);
                            Text.fontSize(12);
                            Text.fontColor('#6B7280');
                            Text.margin({ top: 4 });
                        }, Text);
                        Text.pop();
                        this.observeComponentCreation2((elmtId, isInitialRender) => {
                            Text.create(`${this.fieldValue(profile.server)}:${this.portValue(profile.port)}`);
                            Text.fontSize(12);
                            Text.fontColor('#4B5563');
                            Text.margin({ top: 4 });
                        }, Text);
                        Text.pop();
                        this.observeComponentCreation2((elmtId, isInitialRender) => {
                            Row.create();
                            Row.margin({ top: 8 });
                        }, Row);
                        this.observeComponentCreation2((elmtId, isInitialRender) => {
                            Text.create(`Mode ${profile.protocol}`);
                            Text.fontSize(11);
                            Text.fontColor('#374151');
                            Text.padding({ left: 8, right: 8, top: 3, bottom: 3 });
                            Text.backgroundColor('#E5E7EB');
                            Text.borderRadius(10);
                        }, Text);
                        Text.pop();
                        this.observeComponentCreation2((elmtId, isInitialRender) => {
                            Text.create(`Net ${this.fieldValue(profile.network)}`);
                            Text.fontSize(11);
                            Text.fontColor('#374151');
                            Text.padding({ left: 8, right: 8, top: 3, bottom: 3 });
                            Text.margin({ left: 6 });
                            Text.backgroundColor('#E5E7EB');
                            Text.borderRadius(10);
                        }, Text);
                        Text.pop();
                        this.observeComponentCreation2((elmtId, isInitialRender) => {
                            Text.create(`TLS ${this.fieldValue(profile.security)}`);
                            Text.fontSize(11);
                            Text.fontColor('#374151');
                            Text.padding({ left: 8, right: 8, top: 3, bottom: 3 });
                            Text.margin({ left: 6 });
                            Text.backgroundColor('#E5E7EB');
                            Text.borderRadius(10);
                        }, Text);
                        Text.pop();
                        Row.pop();
                        this.observeComponentCreation2((elmtId, isInitialRender) => {
                            If.create();
                            if (profile.sni || profile.path) {
                                this.ifElseBranchUpdateFunction(0, () => {
                                    this.observeComponentCreation2((elmtId, isInitialRender) => {
                                        Text.create(`SNI ${this.fieldValue(profile.sni)}  Path ${this.fieldValue(profile.path)}`);
                                        Text.fontSize(11);
                                        Text.fontColor('#6B7280');
                                        Text.margin({ top: 6 });
                                        Text.maxLines(1);
                                        Text.textOverflow({ overflow: TextOverflow.Ellipsis });
                                    }, Text);
                                    Text.pop();
                                });
                            }
                            else {
                                this.ifElseBranchUpdateFunction(1, () => {
                                });
                            }
                        }, If);
                        If.pop();
                        Column.pop();
                        this.observeComponentCreation2((elmtId, isInitialRender) => {
                            Column.create();
                            Column.alignItems(HorizontalAlign.End);
                            Column.margin({ left: 10 });
                        }, Column);
                        this.observeComponentCreation2((elmtId, isInitialRender) => {
                            If.create();
                            if (profile.id === this.selectedProfileId) {
                                this.ifElseBranchUpdateFunction(0, () => {
                                    this.observeComponentCreation2((elmtId, isInitialRender) => {
                                        Text.create('Selected');
                                        Text.fontSize(12);
                                        Text.fontColor('#1D4ED8');
                                        Text.fontWeight(FontWeight.Medium);
                                        Text.margin({ bottom: 8 });
                                    }, Text);
                                    Text.pop();
                                });
                            }
                            else {
                                this.ifElseBranchUpdateFunction(1, () => {
                                });
                            }
                        }, If);
                        If.pop();
                        this.observeComponentCreation2((elmtId, isInitialRender) => {
                            Button.createWithLabel('Share');
                            Button.width(68);
                            Button.height(30);
                            Button.fontSize(12);
                            Button.backgroundColor('#2563EB');
                            Button.onClick(() => {
                                this.showProfileQr(profile);
                            });
                        }, Button);
                        Button.pop();
                        this.observeComponentCreation2((elmtId, isInitialRender) => {
                            Button.createWithLabel('Delete');
                            Button.width(68);
                            Button.height(30);
                            Button.fontSize(12);
                            Button.margin({ top: 8 });
                            Button.backgroundColor('#DC2626');
                            Button.onClick(() => {
                                this.deleteProfile(profile);
                            });
                        }, Button);
                        Button.pop();
                        Column.pop();
                        Row.pop();
                        ListItem.pop();
                    };
                    this.observeComponentCreation2(itemCreation2, ListItem);
                    ListItem.pop();
                }
            };
            this.forEachUpdateFunction(elmtId, this.profiles, forEachItemGenFunction, (profile: ProxyProfile) => profile.id, false, false);
        }, ForEach);
        ForEach.pop();
        List.pop();
        Column.pop();
    }
    rerender() {
        this.updateDirtyElements();
    }
    static getEntryName(): string {
        return "Index";
    }
}
registerNamedRoute(() => new Index(undefined, {}), "", { bundleName: "com.v2ray.hos", moduleName: "entry", pagePath: "pages/Index", pageFullPath: "entry/src/main/ets/pages/Index", integratedHsp: "false", moduleType: "followWithHap" });
