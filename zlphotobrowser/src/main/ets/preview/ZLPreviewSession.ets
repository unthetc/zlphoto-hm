import { ComponentContent } from '@kit.ArkUI'
import { ZLEditImageConfiguration } from '../config/ZLEditImageConfiguration'
import { ZLPhotoConfiguration } from '../config/ZLPhotoConfiguration'
import { ZLPhotoUIConfiguration } from '../config/ZLPhotoUIConfiguration'

/** 预览会话请求。 */
export class ZLPreviewSessionRequest {
  uris: string[] = []
  isVideoFlags: boolean[] = []
  durationMsList: number[] = []
  allowEdit: boolean = true
  editConfig: ZLEditImageConfiguration = ZLEditImageConfiguration.default()
  themeColor: string = ZLPhotoUIConfiguration.DEFAULT_THEME_COLOR
  showIndexOnSelectBtn: boolean = true
  maxSelectCount: number = 9
  maxVideoSelectCount: number = 1
  maxSelectVideoDurationSec: number = ZLPhotoConfiguration.DEFAULT_MAX_VIDEO_DURATION_SEC
  allowSelectGif: boolean = true
  mutualExclusionImageVideo: boolean = true
  selectedIndices: number[] | undefined = undefined
  startIndex: number = 0
  onBack: ((selectedIndices: number[]) => void) | null = null
  resolve: (result: string[] | null) => void = (_r: string[] | null) => {
  }

  /** 挂起请求入参。 */
  constructor(
    uris: string[],
    allowEdit: boolean,
    editConfig: ZLEditImageConfiguration,
    resolve: (result: string[] | null) => void,
    selectedIndices?: number[],
    onBack?: (selectedIndices: number[]) => void,
    startIndex: number = 0,
    isVideoFlags?: boolean[],
    themeColor: string = ZLPhotoUIConfiguration.DEFAULT_THEME_COLOR,
    showIndexOnSelectBtn: boolean = true,
    maxSelectCount: number = 9,
    maxVideoSelectCount: number = 1,
    maxSelectVideoDurationSec: number = ZLPhotoConfiguration.DEFAULT_MAX_VIDEO_DURATION_SEC,
    allowSelectGif: boolean = true,
    durationMsList?: number[],
    mutualExclusionImageVideo: boolean = true
  ) {
    this.uris = uris
    this.allowEdit = allowEdit
    this.editConfig = editConfig
    this.resolve = resolve
    this.selectedIndices = selectedIndices
    this.onBack = onBack ?? null
    this.startIndex = Math.max(0, startIndex)
    this.isVideoFlags = isVideoFlags != null ? isVideoFlags.slice() : []
    this.themeColor = themeColor
    this.showIndexOnSelectBtn = showIndexOnSelectBtn
    this.maxSelectCount = Math.max(1, maxSelectCount)
    this.maxVideoSelectCount = Math.max(1, maxVideoSelectCount)
    this.maxSelectVideoDurationSec = maxSelectVideoDurationSec
    this.allowSelectGif = allowSelectGif
    this.durationMsList = durationMsList != null ? durationMsList.slice() : []
    this.mutualExclusionImageVideo = mutualExclusionImageVideo
  }
}

/** 预览会话槽。 */
export class ZLPreviewSession {
  private static current: ZLPreviewSessionRequest | null = null
  private static dialogNode: ComponentContent<Object> | null = null

  /** 挂起预览请求。 */
  static setPending(req: ZLPreviewSessionRequest): void {
    ZLPreviewSession.current = req
  }

  /** 当前预览请求。 */
  static getPending(): ZLPreviewSessionRequest | null {
    return ZLPreviewSession.current
  }

  /** 记下 Dialog 节点。 */
  static setDialogNode(node: ComponentContent<Object> | null): void {
    ZLPreviewSession.dialogNode = node
  }

  /** Dialog 节点。 */
  static getDialogNode(): ComponentContent<Object> | null {
    return ZLPreviewSession.dialogNode
  }

  /** 完成并清空挂起态。 */
  static complete(result: string[] | null): void {
    const req = ZLPreviewSession.current
    ZLPreviewSession.current = null
    ZLPreviewSession.dialogNode = null
    if (req != null) {
      req.resolve(result)
    }
  }
}
