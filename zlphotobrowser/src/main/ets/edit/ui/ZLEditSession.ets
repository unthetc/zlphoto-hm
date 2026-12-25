import { ComponentContent } from '@kit.ArkUI'
import { ZLEditImageConfiguration } from '../../config/ZLEditImageConfiguration'

/** 单次编辑会话。 */
export class ZLEditSessionRequest {
  uri: string = ''
  config: ZLEditImageConfiguration = ZLEditImageConfiguration.default()
  /** 内嵌编辑标记。 */
  embedded: boolean = false
  resolve: (result: string | null) => void = (_r: string | null) => {
  }

  /** 挂起请求入参。 */
  constructor(
    uri: string,
    config: ZLEditImageConfiguration,
    resolve: (result: string | null) => void,
    embedded: boolean = false
  ) {
    this.uri = uri
    this.config = config
    this.resolve = resolve
    this.embedded = embedded
  }
}

/** 全局编辑会话。 */
export class ZLEditSession {
  private static current: ZLEditSessionRequest | null = null
  private static dialogNode: ComponentContent<Object> | null = null

  /** 挂起一次编辑请求。 */
  static setPending(req: ZLEditSessionRequest): void {
    ZLEditSession.current = req
  }

  /** 当前挂起请求。 */
  static getPending(): ZLEditSessionRequest | null {
    return ZLEditSession.current
  }

  /** 记录编辑 Dialog。 */
  static setDialogNode(node: ComponentContent<Object> | null): void {
    ZLEditSession.dialogNode = node
  }

  /** 独立编辑 Dialog 节点。 */
  static getDialogNode(): ComponentContent<Object> | null {
    return ZLEditSession.dialogNode
  }

  /** 是否预览内嵌编辑。 */
  static isEmbedded(): boolean {
    const req = ZLEditSession.current
    return req != null && req.embedded
  }

  /** 完成编辑。 */
  static complete(result: string | null): void {
    const req = ZLEditSession.current
    ZLEditSession.current = null
    ZLEditSession.dialogNode = null
    if (req != null) {
      req.resolve(result)
    }
  }
}
