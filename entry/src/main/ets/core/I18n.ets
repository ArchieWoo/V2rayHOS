import i18n from '@ohos.i18n';

export type AppLanguage = 'zh' | 'en';

const ZH: Map<string, string> = new Map<string, string>();
const EN: Map<string, string> = new Map<string, string>();

function put(key: string, zh: string, en: string): void {
  ZH.set(key, zh);
  EN.set(key, en);
}

// UI
put('ui.subtitle', 'HarmonyOS 7 · Xray', 'HarmonyOS 7 · Xray');
put('ui.status.connected', '已连接', 'Connected');
put('ui.status.connecting', '连接中', 'Connecting');
put('ui.status.error', '异常', 'Error');
put('ui.status.disconnected', '未连接', 'Not connected');
put('ui.chip.systemVpnOn', '系统 VPN 已连接', 'System VPN connected');
put('ui.chip.systemVpnOff', '系统无 VPN', 'No system VPN');
put('ui.chip.lanDirect', '局域网直连', 'LAN direct');
put('ui.chip.globalProxy', '全局代理', 'Global proxy');
put('ui.action.start', '开始连接', 'Connect');
put('ui.action.stop', '断开连接', 'Disconnect');
put('ui.action.connecting', '连接中...', 'Connecting...');
put('ui.label.lanDirect', '局域网直连', 'LAN direct');
put('ui.section.import', '导入节点', 'Import node');
put('ui.action.scan', '扫码', 'Scan');
put('ui.action.scanSub', '相机 / 相册', 'Camera / Album');
put('ui.action.manual', '手动', 'Manual');
put('ui.action.manualSub', '粘贴链接', 'Paste link');
put('ui.action.subscription', '订阅', 'Subscription');
put('ui.action.importing', '导入中', 'Importing');
put('ui.action.subscriptionSub', 'x-ui / 3X-UI', 'x-ui / 3X-UI');
put('ui.section.test', '测试', 'Test');
put('ui.action.nodeTcp', '节点 TCP', 'Node TCP');
put('ui.action.networkTest', '网络测试', 'Network test');
put('ui.action.testing', '测试中...', 'Testing...');
put('ui.action.showQr', '显示二维码', 'Show QR');
put('ui.action.share', '分享', 'Share');
put('ui.action.delete', '删除', 'Delete');
put('ui.action.refresh', '刷新', 'Refresh');
put('ui.action.clear', '清空', 'Clear');
put('ui.action.errorCodes', '错误码', 'Error codes');
put('ui.action.close', '关闭', 'Close');
put('ui.action.cancel', '取消', 'Cancel');
put('ui.action.import', '导入', 'Import');
put('ui.action.startImport', '开始导入', 'Start import');
put('ui.label.detailed', '详细', 'Verbose');
put('ui.label.logs', '运行日志', 'Logs');
put('ui.label.nodes', '节点', 'Nodes');
put('ui.label.selected', '已选择', 'Selected');
put('ui.label.noLogs', '暂无运行日志。', 'No logs yet.');
put('ui.label.untested', '未测试', 'Not tested');
put('ui.label.loaded', '已载入 {0}。', 'Loaded {0}.');
put('ui.label.imported', '已导入 {0}。', 'Imported {0}.');
put('ui.label.selectedNode', '已选择 {0}。', 'Selected {0}.');
put('ui.label.deleted', '已删除 {0}。', 'Deleted {0}.');
put('ui.label.ready', '就绪。', 'Ready.');
put('ui.label.stopping', '正在停止 VPN...', 'Stopping VPN...');
put('ui.label.starting', '正在启动 VPN...', 'Starting VPN...');
put('ui.label.importingSub', '正在获取订阅...', 'Fetching subscription...');
put('ui.label.subEmpty', '订阅地址为空。', 'Subscription URL is empty.');
put('ui.label.noContext', '没有 Ability 上下文，无法打开扫码。', 'No ability context; cannot open scanner.');
put('ui.label.scanInvalid', '扫码结果不是节点链接或订阅地址。', 'QR result is not a node link or subscription URL.');
put('ui.label.scanFail', '扫码取消或失败，可改用“手动”粘贴链接。', 'Scan canceled or failed. Use Manual to paste a link.');
put('ui.label.selectFirst', '请先选择节点。', 'Select a node first.');
put('ui.label.stopBeforeSwitch', '请先停止 VPN 再切换节点。', 'Stop VPN before switching nodes.');
put('ui.label.stopBeforeDelete', '请先停止 VPN 再删除当前节点。', 'Stop VPN before deleting the active node.');
put('ui.label.logsCleared', '日志已清空。', 'Logs cleared.');
put('ui.label.noProfile', '未选择节点', 'No node selected');
put('ui.toast.imported', '已导入 {0}', 'Imported {0}');
put('ui.toast.subImported', '订阅导入完成，新增 {0}', 'Subscription imported, {0} new');
put('ui.toast.connected', '已连接', 'Connected');
put('ui.toast.disconnected', '已断开', 'Disconnected');
put('net.title', '网络测试', 'Network test');
put('net.hint', '测试走当前网络；连接 VPN 后反映代理链路。', 'Tests use the current network; with VPN it reflects the proxy path.');
put('net.start', '开始测试', 'Start test');
put('net.testing', '测试中...', 'Testing...');
put('net.summary', '{0}/{1} 可达', '{0}/{1} reachable');
put('net.unavailable', '不可用', 'Unavailable');
put('site.baidu', '百度', 'Baidu');
put('site.aliyun', '阿里云', 'Aliyun');
put('site.tencent', '腾讯', 'Tencent');
put('site.google', 'Google', 'Google');
put('site.cloudflare', 'Cloudflare', 'Cloudflare');
put('site.github', 'GitHub', 'GitHub');
put('site.youtube', 'YouTube', 'YouTube');

// Dialogs
put('dialog.link.title', '导入节点链接', 'Import node link');
put('dialog.link.hint', '支持 vmess:// / vless:// / trojan:// / ss://', 'Supports vmess://, vless://, trojan://, ss://');
put('dialog.link.placeholder', '粘贴节点链接', 'Paste node link');
put('dialog.sub.title', '导入 x-ui / 3X-UI 订阅', 'Import x-ui / 3X-UI subscription');
put('dialog.sub.hint', '支持 Base64 订阅和明文节点列表。', 'Supports Base64 and plain node lists.');
put('dialog.sub.placeholder', 'https://面板地址:端口/sub/xxxx', 'https://panel:port/sub/xxxx');
put('dialog.qr.title', '分享节点', 'Share node');
put('dialog.error.title', '常见错误码', 'Common error codes');

// Status (VpnController)
put('status.syncNoContext', '缺少 Ability 上下文，无法同步 VPN 状态。', 'No ability context; cannot sync VPN status.');
put('status.starting', 'VPN 正在启动，请在系统弹窗中允许。', 'VPN is starting. Allow the system prompt.');
put('status.startingShort', 'VPN 正在启动...', 'VPN is starting...');
put('status.stopping', '正在停止 VPN...', 'Stopping VPN...');
put('status.connectedHeartbeat', 'VPN 已连接（系统 VPN + 扩展心跳正常）。', 'VPN connected (system VPN + heartbeat).');
put('status.connectedConfirmed', 'VPN 已连接（系统 VPN 已确认）。', 'VPN connected (system VPN confirmed).');
put('status.otherVpn', '系统当前有其他 VPN 连接（不是本 App），请先在系统设置里断开。', 'Another VPN is active. Disconnect it first.');
put('status.startTimeout', 'VPN 启动超时，请重新连接。', 'VPN start timed out. Reconnect.');
put('status.startTimeoutShort', 'VPN 启动超时。', 'VPN start timed out.');
put('status.failed', 'VPN 启动失败。', 'VPN start failed.');
put('status.failedWith', 'VPN 启动失败：{0}', 'VPN start failed: {0}');
put('status.failedSystemVpn', 'VPN 启动失败，但系统仍有 VPN 连接。', 'VPN start failed but a system VPN is still active.');
put('status.connected', 'VPN 已连接。', 'VPN connected.');
put('status.disconnected', '已断开。', 'Disconnected.');
put('status.notConnected', '未连接。', 'Not connected.');
put('status.selectProfile', '请先选择节点。', 'Select a node first.');
put('status.noStartContext', '缺少 Ability 上下文，无法启动 VPN。', 'No ability context; cannot start VPN.');
put('status.startError', '启动 VPN 失败：{0}', 'Failed to start VPN: {0}');

// Latency
put('net.ok', '网络正常，延迟 {0} ms', 'Network OK, {0} ms');
put('net.failHttp', '网络不可用（HTTP {0}）', 'Network unavailable (HTTP {0})');
put('net.fail', '网络不可用：{0}', 'Network unavailable: {0}');
put('node.timeout', '节点不可达（超时）：{0}:{1}', 'Node unreachable (timeout): {0}:{1}');
put('node.ok', '节点可达，TCP 延迟 {0} ms', 'Node reachable, TCP {0} ms');
put('node.closed', '节点不可达：{0}:{1}（连接被关闭）', 'Node unreachable: {0}:{1} (closed)');
put('node.fail', '节点不可达：{0}:{1}。{2}', 'Node unreachable: {0}:{1}. {2}');
put('node.noServer', '节点缺少服务器或端口。', 'Node has no server or port.');

// Subscription
put('sub.invalidUrl', '订阅地址必须以 http:// 或 https:// 开头。', 'Subscription URL must start with http:// or https://.');
put('sub.httpFail', '订阅请求失败：HTTP {0}', 'Subscription request failed: HTTP {0}');
put('sub.empty', '订阅内容为空。', 'Subscription content is empty.');
put('sub.fetchFail', '订阅获取失败：{0}', 'Failed to fetch subscription: {0}');
put('sub.noNodes', '订阅内容里没有识别到 vmess/vless/trojan/ss 节点。', 'No vmess/vless/trojan/ss nodes found.');
put('sub.noUsable', '订阅里没有可用节点（检查 Reality 是否缺少 pbk 公钥）。', 'No usable nodes (check Reality pbk).');
put('sub.ok', '订阅导入成功：{0} 个节点，跳过 {1} 个无效，{2} 个重复。', 'Subscription imported: {0} nodes, {1} invalid, {2} duplicates.');

// Friendly logs
put('log.vpnCreated', 'VPN 扩展已创建', 'VPN extension created');
put('log.vpnRequest', '收到 VPN 请求', 'VPN request received');
put('log.ignoredRequest', '忽略重复启动请求', 'Duplicate start ignored');
put('log.startRequested', '开始启动 VPN', 'Starting VPN');
put('log.nodeValidated', '节点配置校验通过', 'Node config valid');
put('log.prepareXray', '准备 Xray', 'Preparing Xray');
put('log.vpnConnection', '已创建 VPN 连接', 'VPN connection created');
put('log.protectBefore', '扩展进程网络已保护', 'Extension process protected');
put('log.protectSkipBefore', '进程保护跳过（创建前）', 'Process protect skipped (before)');
put('log.vpnCreate', '系统 VPN 网卡创建成功', 'System VPN interface created');
put('log.tunReady', 'TUN 网卡就绪', 'TUN interface ready');
put('log.protectAfter', '扩展进程网络已保护', 'Extension process protected');
put('log.protectSkipAfter', '进程保护跳过（创建后）', 'Process protect skipped (after)');
put('log.tunFd', 'TUN 已交给 Xray', 'TUN fd passed to Xray');
put('log.dialResolved', '节点地址解析完成', 'Node address resolved');
put('log.configGenerated', 'Xray 配置生成完成', 'Xray config generated');
put('log.xrayStarted', 'Xray 内核启动成功', 'Xray core started');
put('log.vpnStarted', 'VPN 启动成功', 'VPN started');
put('log.cleanupStarted', '开始清理 VPN', 'Cleaning up VPN');
put('log.xrayStopRequested', '正在停止 Xray', 'Stopping Xray');
put('log.xrayStopped', 'Xray 已停止', 'Xray stopped');
put('log.vpnDestroyed', '系统 VPN 已销毁', 'System VPN destroyed');
put('log.cleanupFinished', 'VPN 已清理', 'VPN cleaned up');
put('log.extensionDestroyed', 'VPN 扩展已销毁', 'VPN extension destroyed');
put('log.startFailed', 'VPN 启动失败', 'VPN start failed');
put('log.startIgnored', '忽略重复启动', 'Duplicate start ignored');
put('log.destroyFailed', '销毁 VPN 失败', 'Destroy VPN failed');
put('log.stopFailed', '停止 Xray 失败', 'Stop Xray failed');
put('log.stopCleanupFailed', '停止清理失败', 'Stop cleanup failed');
put('log.destroyCleanupFailed', '销毁清理失败', 'Destroy cleanup failed');
put('log.extensionStarting', 'VPN 扩展启动中', 'VPN extension starting');
put('log.vpnStartedConfirmed', 'VPN 启动成功', 'VPN started');
put('log.vpnStopped', 'VPN 已停止', 'VPN stopped');
put('log.startResult', '启动结果', 'Start result');
put('log.stopResult', '停止结果', 'Stop result');
put('log.statusSync', '状态已同步', 'Status synced');
put('log.clickStart', '点击启动', 'Start tapped');
put('log.clickStop', '点击停止', 'Stop tapped');
put('log.subStart', '开始导入订阅', 'Importing subscription');
put('log.subDone', '订阅导入完成', 'Subscription imported');
put('log.subFail', '订阅导入失败', 'Subscription import failed');
put('log.subError', '订阅导入异常', 'Subscription import error');
put('log.nodeImported', '节点已导入', 'Node imported');
put('log.linkImportFail', '链接导入失败', 'Link import failed');
put('log.nodeSelected', '已选择节点', 'Node selected');
put('log.nodeDeleted', '已删除节点', 'Node deleted');
put('log.logsCleared', '日志已清空', 'Logs cleared');
put('log.lanToggled', '局域网直连', 'LAN direct');
put('log.scanStart', '打开扫码', 'Scanner opened');
put('log.scanFailed', '扫码取消或失败', 'Scan canceled or failed');
put('log.scanInvalid', '扫码结果无法识别', 'QR result not recognized');
put('log.switchBlocked', '切换节点被阻止', 'Node switch blocked');
put('log.deleteBlocked', '删除被阻止', 'Delete blocked');
put('log.nodeTestStart', '开始节点测试', 'Node test started');
put('log.nodeTestResult', '节点可达，延迟 {0} ms', 'Node reachable, {0} ms');
put('log.nodeTestFail', '节点测试失败', 'Node test failed');
put('log.netTestStart', '开始网络测试', 'Network test started');
put('log.netTestResult', '网络正常，延迟 {0} ms', 'Network OK, {0} ms');
put('log.netTestFail', '网络测试失败', 'Network test failed');
put('log.systemNoVpn', '系统无 VPN，状态已纠正', 'No system VPN; status corrected');
put('log.notConnected', '未连接', 'Not connected');
put('log.disconnected', '已断开', 'Disconnected');

export class I18n {
  private static current: AppLanguage = I18n.detect();

  static detect(): AppLanguage {
    try {
      const language = i18n.System.getSystemLanguage().toLowerCase();
      return language.startsWith('zh') ? 'zh' : 'en';
    } catch (error) {
      return 'en';
    }
  }

  static refresh(): void {
    I18n.current = I18n.detect();
  }

  static language(): AppLanguage {
    return I18n.current;
  }

  static setLanguage(language: AppLanguage): void {
    I18n.current = language;
  }

  static toggle(): AppLanguage {
    I18n.current = I18n.current === 'zh' ? 'en' : 'zh';
    return I18n.current;
  }

  static t(key: string): string {
    const map = I18n.current === 'zh' ? ZH : EN;
    const value = map.get(key);
    return value === undefined ? key : value;
  }

  static f(key: string, values: Array<string>): string {
    let text = I18n.t(key);
    for (let index = 0; index < values.length; index++) {
      text = text.split(`{${index}}`).join(values[index]);
    }
    return text;
  }

  static logMessage(message: string): string {
    if (I18n.current === 'zh') {
      return message;
    }
    switch (message) {
      case '运行状态同步。':
        return 'Status synced';
      case '启动结果。':
        return 'Start result';
      case '停止结果。':
        return 'Stop result';
      case '点击启动。':
        return 'Start tapped';
      case '点击停止。':
        return 'Stop tapped';
      case '开始导入订阅。':
        return 'Subscription import started';
      case '订阅导入完成。':
        return 'Subscription import done';
      case '订阅导入失败。':
        return 'Subscription import failed';
      case '订阅导入异常。':
        return 'Subscription import error';
      case '节点已导入。':
        return 'Node imported';
      case '链接导入失败。':
        return 'Link import failed';
      case '已选择节点。':
        return 'Node selected';
      case '已删除节点。':
        return 'Node deleted';
      case '日志已清空。':
        return 'Logs cleared';
      case '局域网直连已切换。':
        return 'LAN direct toggled';
      case '扫码启动。':
        return 'Scanner started';
      case '扫码取消或失败。':
        return 'Scan canceled or failed';
      case '扫码结果无法识别。':
        return 'QR result not recognized';
      case '切换节点被阻止。':
        return 'Node switch blocked';
      case '删除被阻止。':
        return 'Delete blocked';
      case '开始节点 TCP 测试。':
        return 'Node test started';
      case '节点 TCP 测试结果。':
        return 'Node test result';
      case '开始网络测试。':
        return 'Network test started';
      case '网络测试结果。':
        return 'Network test result';
      case '系统已无 VPN，状态已纠正。':
        return 'No system VPN; corrected';
      case 'VPN 未连接。':
        return 'Not connected';
      case 'VPN 已断开（系统无 VPN）。':
        return 'Disconnected';
      default:
        return message;
    }
  }
}
