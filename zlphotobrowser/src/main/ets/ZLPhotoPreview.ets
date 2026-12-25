import { ComponentContent } from '@kit.ArkUI'
import { ZLEditImageConfiguration } from './config/ZLEditImageConfiguration'
import { ZLPhotoConfiguration } from './config/ZLPhotoConfiguration'
import { ZLPhotoUIConfiguration } from './config/ZLPhotoUIConfiguration'
import { ZLPreviewPage } from './preview/ZLPreviewPage'
import { ZLPreviewSession, ZLPreviewSessionRequest } from './preview/ZLPreviewSession'
import { zlOpenFullScreenDialog } from './util/ZLDialogHost'

/** 预览页 Builder。 */
@Builder
function zlPreviewPageBuilder() {
  Column() {
    ZLPreviewPage()
  }
  .width('100%')
  .height('100%')
}

/** 选完后大图预览公开入口。 */
export class ZLPhotoPreview {
  /** 打开预览。 */
  static async open(
    uiContext: UIContext,
    uris: string[],
    allowEdit: boolean = true,
    editConfig?: ZLEditImageConfiguration,
    afterPicker: boolean = true,
    selectedIndices?: number[],
    onBack?: (selectedIndices: number[]) => void,
    startIndex: number = 0,
    isVideoFlags?: boolean[],
    themeColor: string = ZLPhotoUIConfiguration.DEFAULT_THEME_COLOR,
    showIndexOnSelectBtn: boolean = true,
    photoConfig?: ZLPhotoConfiguration,
    durationMsList?: number[]
  ): Promise<string[] | null> {
    const list: string[] = []
    for (let i = 0; i < uris.length; i++) {
      const u = (uris[i] ?? '').trim()
      if (u.length > 0) {
        list.push(u)
      }
    }
    if (list.length === 0) {
      return null
    }
    const cfg = editConfig ?? ZLEditImageConfiguration.default()
    const pc = photoConfig
    return await new Promise<string[] | null>((resolve: (r: string[] | null) => void) => {
      ZLPreviewSession.setPending(
        new ZLPreviewSessionRequest(
          list,
          allowEdit,
          cfg,
          resolve,
          selectedIndices,
          onBack,
          startIndex,
          isVideoFlags,
          themeColor,
          showIndexOnSelectBtn,
          pc != null ? pc.maxSelectCount : 9,
          pc != null ? pc.maxVideoSelectCount : 1,
          pc != null ? pc.maxSelectVideoDurationSec : ZLPhotoConfiguration.DEFAULT_MAX_VIDEO_DURATION_SEC,
          pc != null ? pc.allowSelectGif : true,
          durationMsList,
          pc != null ? pc.mutualExclusionImageVideo : true
        )
      )
      const content: ComponentContent<Object> =
        new ComponentContent(uiContext, wrapBuilder(zlPreviewPageBuilder))
      ZLPreviewSession.setDialogNode(content)
      void zlOpenFullScreenDialog(uiContext, content, afterPicker).then((ok: boolean) => {
        if (!ok) {
          ZLPreviewSession.complete(null)
        }
      })
    })
  }
}
