import { common } from '@kit.AbilityKit'
import { KeyboardAvoidMode } from '@kit.ArkUI'
import window from '@ohos.window'

/** 系统避让区（vp）。 */
export class ZLSafeInsetVp {
  top: number = 0
  bottom: number = 0

  /** 初始化字段。 */
  constructor(top: number = 0, bottom: number = 0) {
    this.top = top
    this.bottom = bottom
  }
}

/** 状态栏/手势条高度（vp）。 */
export async function zlQuerySafeInsets(uiContext: UIContext): Promise<ZLSafeInsetVp> {
  try {
    const host = uiContext.getHostContext()
    if (host === null || host === undefined) {
      return new ZLSafeInsetVp(44, 28)
    }
    const ctx = host as common.UIAbilityContext
    const win = await window.getLastWindow(ctx)
    const sys = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM)
    const nav = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR)
    const top = uiContext.px2vp(sys.topRect.height)
    const bottomPx = nav.bottomRect.height > 0 ? nav.bottomRect.height : sys.bottomRect.height
    const bottom = uiContext.px2vp(bottomPx)
    return new ZLSafeInsetVp(
      top > 0 ? top : 44,
      bottom > 0 ? bottom : 28
    )
  } catch (_e) {
    return new ZLSafeInsetVp(44, 28)
  }
}

/** 解析键盘高度。 */
function parseKeyboardHeightPx(data: number | Record<string, number> | Object): number {
  if (typeof data === 'number') {
    return data > 0 ? data : 0
  }
  if (data != null && typeof data === 'object') {
    const rec = data as Record<string, number>
    if (typeof rec['height'] === 'number') {
      return rec['height'] > 0 ? rec['height'] : 0
    }
    if (typeof rec['value'] === 'number') {
      return rec['value'] > 0 ? rec['value'] : 0
    }
  }
  return 0
}

/** 监听键盘高度。 */
export async function zlListenKeyboardHeight(
  uiContext: UIContext,
  onHeight: (vp: number) => void
): Promise<() => void> {
  try {
    const host = uiContext.getHostContext()
    if (host === null || host === undefined) {
      return () => {
      }
    }
    const ctx = host as common.UIAbilityContext
    const win = await window.getLastWindow(ctx)
    const cb = (data: number | Record<string, number>) => {
      try {
        const px = parseKeyboardHeightPx(data)
        onHeight(px > 0 ? uiContext.px2vp(px) : 0)
      } catch (_e) {
        onHeight(0)
      }
    }
    win.on('keyboardHeightChange', cb)
    return () => {
      try {
        win.off('keyboardHeightChange', cb)
      } catch (_e) {
      }
    }
  } catch (_e) {
    return () => {
    }
  }
}

/** 文字全屏层。 */
export function zlSetKeyboardAvoidNone(uiContext: UIContext): void {
  try {
    uiContext.setKeyboardAvoidMode(KeyboardAvoidMode.NONE)
  } catch (_e) {
  }
}

/** 离开文字层：恢复默认 OFFSET。 */
export function zlRestoreKeyboardAvoidOffset(uiContext: UIContext): void {
  try {
    uiContext.setKeyboardAvoidMode(KeyboardAvoidMode.OFFSET)
  } catch (_e) {
  }
}
