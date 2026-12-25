import { ComponentContent, promptAction } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'

const ZL_LOG = 0x5A4C // 'ZL'

/** Dialog 打开等待时间。 */
const POST_PICKER_DELAY_MS = 320

/** 等待指定毫秒。 */
function zlDelay(ms: number): Promise<void> {
  return new Promise<void>((resolve: () => void) => {
    setTimeout(() => {
      resolve()
    }, ms)
  })
}

/** 全屏模态 Dialog 打开选项。 */
function zlFullScreenDialogOptions(): promptAction.BaseDialogOptions {
  return {
    alignment: DialogAlignment.TopStart,
    offset: { dx: 0, dy: 0 },
    autoCancel: false,
    isModal: true,
    maskColor: 0xFF000000
  }
}

/** 全屏 CustomDialog。 */
export async function zlOpenFullScreenDialog(
  uiContext: UIContext,
  content: ComponentContent<Object>,
  afterPicker: boolean
): Promise<boolean> {
  if (afterPicker) {
    await zlDelay(POST_PICKER_DELAY_MS)
  }
  try {
    await uiContext.getPromptAction().openCustomDialog(content, zlFullScreenDialogOptions())
    return true
  } catch (e) {
    hilog.error(ZL_LOG, 'ZLDialogHost', 'openCustomDialog failed: %{public}s', String(e))
    return false
  }
}

/** 关闭 Dialog。 */
export function zlCloseDialog(uiContext: UIContext, content: ComponentContent<Object> | null): void {
  if (content === null) {
    return
  }
  try {
    uiContext.getPromptAction().closeCustomDialog(content)
  } catch (_e) {
  }
}
