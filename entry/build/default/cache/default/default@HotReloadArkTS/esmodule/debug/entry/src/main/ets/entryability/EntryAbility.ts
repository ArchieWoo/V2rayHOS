import type AbilityConstant from "@ohos:app.ability.AbilityConstant";
import hilog from "@ohos:hilog";
import UIAbility from "@ohos:app.ability.UIAbility";
import type Want from "@ohos:app.ability.Want";
import type window from "@ohos:window";
const DOMAIN = 0x0001;
export default class EntryAbility extends UIAbility {
    onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
        hilog.info(DOMAIN, 'V2rayHOS', 'EntryAbility created.');
    }
    onDestroy(): void {
        hilog.info(DOMAIN, 'V2rayHOS', 'EntryAbility destroyed.');
    }
    onWindowStageCreate(windowStage: window.WindowStage): void {
        windowStage.loadContent('pages/Index', (err) => {
            if (err.code) {
                hilog.error(DOMAIN, 'V2rayHOS', 'Failed to load Index: %{public}s', JSON.stringify(err));
                return;
            }
            hilog.info(DOMAIN, 'V2rayHOS', 'Index loaded.');
        });
    }
}
