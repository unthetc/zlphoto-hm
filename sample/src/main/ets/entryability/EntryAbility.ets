import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit'
import { window } from '@kit.ArkUI'
import { setSandboxContext } from 'zlphotobrowser_harmony'

/** Sample 入口 Ability。 */
export default class EntryAbility extends UIAbility {
  /** Ability 创建。 */
  onCreate(_want: Want, _launchParam: AbilityConstant.LaunchParam): void {
    setSandboxContext(this.context)
  }

  /** 窗口就绪后加载 Index。 */
  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index')
  }
}
