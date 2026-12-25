import { common } from '@kit.AbilityKit'
import { ComponentContent } from '@kit.ArkUI'
import { ZLPhotoConfiguration } from './config/ZLPhotoConfiguration'
import { ZLMediaItem } from './model/ZLMediaItem'
import { ZLPhotoViewPickerBridge } from './picker/bridge/ZLPhotoViewPickerBridge'
import { ZLPickerNormalizer } from './picker/session/ZLPickerNormalizer'
import { ZLPickerSession } from './picker/session/ZLPickerSession'
import { ZLAlbumSession, ZLAlbumSessionRequest } from './picker/session/ZLAlbumSession'
import { ZLAlbumPage } from './picker/ui/ZLAlbumPage'
import { ZLMediaPermission } from './picker/util/ZLMediaPermission'
import { setSandboxContext } from './util/ZLSandboxCopy'
import { zlOpenFullScreenDialog } from './util/ZLDialogHost'

/** 选完编辑钩子。 */
export type ZLEditAfterPickHook = (sandboxUri: string) => Promise<string | null>

/** 相册页 Builder。 */
@Builder
function zlAlbumPageBuilder() {
  Column() {
    ZLAlbumPage()
  }
  .width('100%')
  .height('100%')
}

/** 选图入口。 */
export class ZLPhotoPicker {
  /** 单图编辑钩子。 */
  static editAfterPickHook: ZLEditAfterPickHook | null = null

  /** 上次是否走自绘相册。 */
  static lastUsedSelfAlbum: boolean = false

  /** 注入 Context。 */
  static bindContext(ctx: common.Context): void {
    setSandboxContext(ctx)
  }

  /** 打开选图。 */
  static async pick(
    config?: ZLPhotoConfiguration,
    uiContext?: UIContext
  ): Promise<ZLMediaItem[]> {
    const cfg = config ?? new ZLPhotoConfiguration()
    const session = new ZLPickerSession(cfg)
    ZLPhotoPicker.lastUsedSelfAlbum = false

    if (uiContext != null) {
      const host = ZLPhotoPicker.hostFromUi(uiContext)
      if (host != null) {
        const granted = await ZLMediaPermission.ensure(host as common.UIAbilityContext)
        if (granted) {
          ZLPhotoPicker.lastUsedSelfAlbum = true
          const items = await ZLPhotoPicker.openAlbum(uiContext, session)
          return await ZLPhotoPicker.applyOptionalEdit(session, items)
        }
      }
    }

    return await ZLPhotoPicker.fallbackSystemPicker(session)
  }

  /** 自绘相册。 */
  private static async openAlbum(
    uiContext: UIContext,
    session: ZLPickerSession
  ): Promise<ZLMediaItem[]> {
    return await new Promise<ZLMediaItem[]>((resolve: (r: ZLMediaItem[]) => void) => {
      ZLAlbumSession.setPending(new ZLAlbumSessionRequest(session, resolve))
      try {
        const content: ComponentContent<Object> =
          new ComponentContent(uiContext, wrapBuilder(zlAlbumPageBuilder))
        ZLAlbumSession.setDialogNode(content)
        void zlOpenFullScreenDialog(uiContext, content, false).then((ok: boolean) => {
          if (!ok) {
            ZLAlbumSession.complete([])
          }
        })
      } catch (_e) {
        ZLAlbumSession.complete([])
      }
    })
  }

  /** 降级系统选图。 */
  private static async fallbackSystemPicker(session: ZLPickerSession): Promise<ZLMediaItem[]> {
    const uris = await ZLPhotoViewPickerBridge.selectUris(session.config)
    if (uris.length === 0) {
      return []
    }
    const preferVideo = session.isVideoOnly()
    const items = await ZLPickerNormalizer.normalize(uris, preferVideo)
    session.replaceItems(items)
    return await ZLPhotoPicker.applyOptionalEdit(session, items)
  }

  /** 单图编辑钩子。 */
  private static async applyOptionalEdit(
    session: ZLPickerSession,
    itemsIn: ZLMediaItem[]
  ): Promise<ZLMediaItem[]> {
    if (!session.config.allowEdit || itemsIn.length !== 1) {
      return itemsIn
    }
    const first = itemsIn[0]
    if (first.isVideo) {
      return itemsIn
    }
    const hook = ZLPhotoPicker.editAfterPickHook
    if (hook == null) {
      return itemsIn
    }
    try {
      const edited = await hook(first.uri)
      if (edited != null && edited.length > 0) {
        first.uri = edited
      }
    } catch (_e) {
      // 编辑取消或失败：保留原选中
    }
    return itemsIn
  }

  /** 取 UIContext。 */
  private static hostFromUi(uiContext: UIContext): common.Context | null {
    try {
      const c = uiContext.getHostContext()
      return c != null ? c as common.Context : null
    } catch (_e) {
      return null
    }
  }
}
