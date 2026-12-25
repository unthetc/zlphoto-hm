import { ZLMediaItem } from '../../model/ZLMediaItem'

/** 网格单元格类型：媒体或首位拍摄格。 */
export class ZLGridCell {
  /** true 表示拍摄入口格。 */
  isCamera: boolean = false
  item: ZLMediaItem | null = null
  /** 媒体下标。 */
  mediaIndex: number = -1

  /** 媒体格数据。 */
  static media(item: ZLMediaItem, index: number): ZLGridCell {
    const cell = new ZLGridCell()
    cell.isCamera = false
    cell.item = item
    cell.mediaIndex = index
    return cell
  }

  /** 拍摄格数据。 */
  static camera(): ZLGridCell {
    const cell = new ZLGridCell()
    cell.isCamera = true
    cell.item = null
    cell.mediaIndex = -1
    return cell
  }
}

/** 网格数据源。 */
export class ZLMediaGridDataSource implements IDataSource {
  private list: ZLMediaItem[] = []
  private showCamera: boolean = false
  private listeners: DataChangeListener[] = []

  /** 替换网格数据。 */
  submit(items: ZLMediaItem[], showCamera: boolean): void {
    this.list = items.slice()
    this.showCamera = showCamera
    this.notifyReload()
  }

  /** 追加分页（媒体区末尾）。 */
  append(items: ZLMediaItem[]): void {
    if (items.length === 0) {
      return
    }
    for (let i = 0; i < items.length; i++) {
      this.list.push(items[i])
    }
    this.notifyReload()
  }

  /** 媒体条数。 */
  mediaCount(): number {
    return this.list.length
  }

  /** 媒体快照。 */
  mediaSnapshot(): ZLMediaItem[] {
    return this.list.slice()
  }

  /** 插入拍摄结果。 */
  prepend(item: ZLMediaItem): void {
    this.list = [item].concat(this.list)
    this.notifyReload()
  }

  totalCount(): number {
    return this.list.length + (this.showCamera ? 1 : 0)
  }

  getData(index: number): ZLGridCell {
    if (this.showCamera) {
      if (index === 0) {
        return ZLGridCell.camera()
      }
      const mediaIndex = index - 1
      return ZLGridCell.media(this.list[mediaIndex], mediaIndex)
    }
    return ZLGridCell.media(this.list[index], index)
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener)
    }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const idx = this.listeners.indexOf(listener)
    if (idx >= 0) {
      this.listeners.splice(idx, 1)
    }
  }

  /** 全量重载通知。 */
  private notifyReload(): void {
    for (let i = 0; i < this.listeners.length; i++) {
      this.listeners[i].onDataReloaded()
    }
  }
}
