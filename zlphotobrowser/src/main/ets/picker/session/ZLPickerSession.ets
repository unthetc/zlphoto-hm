import { ZLPhotoConfiguration } from '../../config/ZLPhotoConfiguration'
import { ZLMediaItem } from '../../model/ZLMediaItem'
import { ZLSelectionDenyReason } from './ZLSelectionDenyReason'
import { ZLSelectionRules } from './ZLSelectionRules'

/** 单次选图会话。 */
export class ZLPickerSession {
  readonly config: ZLPhotoConfiguration
  private selectedOrder: Map<string, ZLMediaItem> = new Map()
  private selectedKeys: string[] = []
  lastDenyReason: ZLSelectionDenyReason = ZLSelectionDenyReason.NONE

  /** 空会话。 */
  constructor(config: ZLPhotoConfiguration) {
    this.config = config
  }

  /** 整表替换已选（系统选图路径）。 */
  replaceItems(items: ZLMediaItem[]): void {
    this.selectedOrder.clear()
    this.selectedKeys = []
    for (let i = 0; i < items.length; i++) {
      const it = items[i]
      const key = it.selectionKey()
      this.selectedOrder.set(key, it)
      this.selectedKeys.push(key)
    }
  }

  /** 已选列表（选中先后）。 */
  selectedItems(): ZLMediaItem[] {
    const out: ZLMediaItem[] = []
    for (let i = 0; i < this.selectedKeys.length; i++) {
      const it = this.selectedOrder.get(this.selectedKeys[i])
      if (it != null) {
        out.push(it)
      }
    }
    return out
  }

  /** 已选条数。 */
  selectedCount(): number {
    return this.selectedKeys.length
  }

  /** 已选视频条数。 */
  selectedVideoCount(): number {
    return ZLSelectionRules.videoCount(this.selectedItems())
  }

  /** 选中序号。 */
  selectionIndex(item: ZLMediaItem): number {
    const key = item.selectionKey()
    const idx = this.selectedKeys.indexOf(key)
    return idx >= 0 ? idx + 1 : 0
  }

  /** 是否已在选中表。 */
  isSelected(item: ZLMediaItem): boolean {
    return this.selectedOrder.has(item.selectionKey())
  }

  /** 清空已选。 */
  clearSelection(): void {
    this.selectedOrder.clear()
    this.selectedKeys = []
    this.lastDenyReason = ZLSelectionDenyReason.NONE
  }

  /** 仅选中一项（先清空）。 */
  selectOnly(item: ZLMediaItem): boolean {
    this.clearSelection()
    return this.toggle(item)
  }

  /** 切换选中。 */
  toggle(item: ZLMediaItem): boolean {
    const key = item.selectionKey()
    if (this.selectedOrder.has(key)) {
      this.selectedOrder.delete(key)
      const next: string[] = []
      for (let i = 0; i < this.selectedKeys.length; i++) {
        if (this.selectedKeys[i] !== key) {
          next.push(this.selectedKeys[i])
        }
      }
      this.selectedKeys = next
      this.lastDenyReason = ZLSelectionDenyReason.NONE
      return true
    }
    const reason = ZLSelectionRules.denyReason(this.config, this.selectedItems(), item)
    if (reason !== ZLSelectionDenyReason.NONE) {
      this.lastDenyReason = reason
      return false
    }
    this.selectedOrder.set(key, item)
    this.selectedKeys.push(key)
    this.lastDenyReason = ZLSelectionDenyReason.NONE
    return true
  }

  /** 仅视频可选。 */
  isVideoOnly(): boolean {
    return this.config.allowVideo && !this.config.allowImage
  }
}
