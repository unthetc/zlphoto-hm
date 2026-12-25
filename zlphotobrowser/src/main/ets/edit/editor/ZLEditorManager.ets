import { ZLFilter } from '../filter/ZLFilter'
import { ZLAdjustStatus } from '../model/ZLAdjustStatus'
import { ZLClipStatus } from '../model/ZLClipStatus'
import { DrawPath } from '../path/DrawPath'
import { MosaicPath } from '../path/MosaicPath'
import { ZLTextStickerState } from '../widget/ZLTextStickerState'

/** 编辑 action 类型。 */
export enum ZLEditorActionType {
  DRAW = 0,
  ERASER = 1,
  CLIP = 2,
  STICKER = 3,
  MOSAIC = 4,
  FILTER = 5,
  ADJUST = 6
}

/** 编辑动作。 */
export class ZLEditorAction {
  type: ZLEditorActionType = ZLEditorActionType.DRAW
  drawPath: DrawPath | null = null
  eraserRemoved: DrawPath[] = []
  oldClip: ZLClipStatus | null = null
  newClip: ZLClipStatus | null = null
  oldSticker: ZLTextStickerState | null = null
  newSticker: ZLTextStickerState | null = null
  mosaicPath: MosaicPath | null = null
  oldFilter: ZLFilter | null = null
  newFilter: ZLFilter | null = null
  oldAdjust: ZLAdjustStatus | null = null
  newAdjust: ZLAdjustStatus | null = null

  /** 涂鸦 action。 */
  static draw(path: DrawPath): ZLEditorAction {
    const a = new ZLEditorAction()
    a.type = ZLEditorActionType.DRAW
    a.drawPath = path
    return a
  }

  /** 橡皮 action（被删路径列表）。 */
  static eraser(removed: DrawPath[]): ZLEditorAction {
    const a = new ZLEditorAction()
    a.type = ZLEditorActionType.ERASER
    a.eraserRemoved = removed.slice()
    return a
  }

  /** 裁剪 action。 */
  static clip(oldStatus: ZLClipStatus, newStatus: ZLClipStatus): ZLEditorAction {
    const a = new ZLEditorAction()
    a.type = ZLEditorActionType.CLIP
    a.oldClip = oldStatus.copy()
    a.newClip = newStatus.copy()
    return a
  }

  /** 贴纸增删改 action。 */
  static sticker(oldState: ZLTextStickerState | null, newState: ZLTextStickerState | null): ZLEditorAction {
    const a = new ZLEditorAction()
    a.type = ZLEditorActionType.STICKER
    a.oldSticker = oldState !== null ? oldState.copy() : null
    a.newSticker = newState !== null ? newState.copy() : null
    return a
  }

  /** 马赛克笔画 action。 */
  static mosaic(path: MosaicPath): ZLEditorAction {
    const a = new ZLEditorAction()
    a.type = ZLEditorActionType.MOSAIC
    a.mosaicPath = path
    return a
  }

  /** 滤镜切换 action。 */
  static filter(oldFilter: ZLFilter, newFilter: ZLFilter): ZLEditorAction {
    const a = new ZLEditorAction()
    a.type = ZLEditorActionType.FILTER
    a.oldFilter = oldFilter
    a.newFilter = newFilter
    return a
  }

  /** 调色 action。 */
  static adjust(oldStatus: ZLAdjustStatus, newStatus: ZLAdjustStatus): ZLEditorAction {
    const a = new ZLEditorAction()
    a.type = ZLEditorActionType.ADJUST
    a.oldAdjust = oldStatus.copy()
    a.newAdjust = newStatus.copy()
    return a
  }
}

/** action 栈变更回调。 */
export interface ZLEditorManagerListener {
  /** undo/redo 可用性变化。 */
  onActionsUpdated: (canUndo: boolean, canRedo: boolean) => void
  /** 撤销回放一条。 */
  onUndo: (action: ZLEditorAction) => void
  /** 重做回放一条。 */
  onRedo: (action: ZLEditorAction) => void
}

/** 撤销重做栈。 */
export class ZLEditorManager {
  private actions: ZLEditorAction[] = []
  private redoActions: ZLEditorAction[] = []
  listener: ZLEditorManagerListener | null = null

  /** 可否 undo。 */
  canUndo(): boolean {
    return this.actions.length > 0
  }

  /** 可否 redo。 */
  canRedo(): boolean {
    return this.actions.length < this.redoActions.length
  }

  /** 压入编辑动作。 */
  storeAction(action: ZLEditorAction): void {
    this.actions.push(action)
    this.redoActions = []
    for (let i = 0; i < this.actions.length; i++) {
      this.redoActions.push(this.actions[i])
    }
    this.notifyUpdated()
  }

  /** 弹出并回放最近一条。 */
  undo(): void {
    if (this.actions.length === 0) {
      return
    }
    const action = this.actions.pop() as ZLEditorAction
    if (this.listener !== null) {
      this.listener.onUndo(action)
    }
    this.notifyUpdated()
  }

  /** 从 redo 恢复下一条。 */
  redo(): void {
    if (this.actions.length >= this.redoActions.length) {
      return
    }
    const action = this.redoActions[this.actions.length]
    this.actions.push(action)
    if (this.listener !== null) {
      this.listener.onRedo(action)
    }
    this.notifyUpdated()
  }

  /** 清空栈。 */
  clear(): void {
    this.actions = []
    this.redoActions = []
    this.notifyUpdated()
  }

  /** 通知监听器。 */
  private notifyUpdated(): void {
    if (this.listener !== null) {
      this.listener.onActionsUpdated(this.canUndo(), this.canRedo())
    }
  }
}
