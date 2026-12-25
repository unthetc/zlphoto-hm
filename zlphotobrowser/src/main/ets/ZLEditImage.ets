import { ComponentContent } from '@kit.ArkUI'
import { ZLEditImageConfiguration } from './config/ZLEditImageConfiguration'
import { ZLClipImagePage } from './edit/ui/ZLClipImagePage'
import { ZLEditImagePage } from './edit/ui/ZLEditImagePage'
import { ZLEditSession, ZLEditSessionRequest } from './edit/ui/ZLEditSession'
import { zlOpenFullScreenDialog } from './util/ZLDialogHost'

/** 编辑页 Builder。 */
@Builder
function zlEditImagePageBuilder() {
  Column() {
    ZLEditImagePage()
  }
  .width('100%')
  .height('100%')
}

/** 裁剪页 Builder。 */
@Builder
function zlClipImagePageBuilder() {
  Column() {
    ZLClipImagePage()
  }
  .width('100%')
  .height('100%')
}

/** 图片编辑公开入口。 */
export class ZLEditImage {
  /** 全屏编辑。 */
  static async open(
    uiContext: UIContext,
    uri: string,
    config?: ZLEditImageConfiguration,
    afterPicker: boolean = false
  ): Promise<string | null> {
    const raw = (uri ?? '').trim()
    if (raw.length === 0) {
      return null
    }
    const editConfig = config ?? ZLEditImageConfiguration.default()
    const openClip = editConfig.shouldOpenClipDirectly()
    return await new Promise<string | null>((resolve: (r: string | null) => void) => {
      ZLEditSession.setPending(new ZLEditSessionRequest(raw, editConfig, resolve, false))
      try {
        const content: ComponentContent<Object> = openClip
          ? new ComponentContent(uiContext, wrapBuilder(zlClipImagePageBuilder))
          : new ComponentContent(uiContext, wrapBuilder(zlEditImagePageBuilder))
        ZLEditSession.setDialogNode(content)
        void zlOpenFullScreenDialog(uiContext, content, afterPicker).then((ok: boolean) => {
          if (!ok) {
            ZLEditSession.complete(null)
          }
        })
      } catch (_e) {
        ZLEditSession.complete(null)
      }
    })
  }
}
