import { ComponentContent } from '@kit.ArkUI'
import { ZLMediaItem } from '../../model/ZLMediaItem'
import { ZLPickerSession } from './ZLPickerSession'

/** 相册 Dialog 挂起请求。 */
export class ZLAlbumSessionRequest {
  session: ZLPickerSession
  resolve: (items: ZLMediaItem[]) => void = (_r: ZLMediaItem[]) => {
  }

  /** 挂起请求入参。 */
  constructor(session: ZLPickerSession, resolve: (items: ZLMediaItem[]) => void) {
    this.session = session
    this.resolve = resolve
  }
}

/** 相册会话槽。 */
export class ZLAlbumSession {
  private static current: ZLAlbumSessionRequest | null = null
  private static dialogNode: ComponentContent<Object> | null = null

  /** 挂起相册 Dialog 请求。 */
  static setPending(req: ZLAlbumSessionRequest): void {
    ZLAlbumSession.current = req
  }

  /** 当前挂起请求。 */
  static getPending(): ZLAlbumSessionRequest | null {
    return ZLAlbumSession.current
  }

  /** 记下 Dialog 节点。 */
  static setDialogNode(node: ComponentContent<Object> | null): void {
    ZLAlbumSession.dialogNode = node
  }

  /** Dialog 节点。 */
  static getDialogNode(): ComponentContent<Object> | null {
    return ZLAlbumSession.dialogNode
  }

  /** 完成相册选择。 */
  static complete(items: ZLMediaItem[]): void {
    const req = ZLAlbumSession.current
    ZLAlbumSession.current = null
    ZLAlbumSession.dialogNode = null
    if (req != null) {
      req.resolve(items)
    }
  }
}
