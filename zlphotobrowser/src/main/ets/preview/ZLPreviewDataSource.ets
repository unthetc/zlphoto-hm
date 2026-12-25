/** 预览单页数据。 */
export class ZLPreviewPageItem {
  uri: string = ''
  isVideo: boolean = false
  index: number = 0

  /** 初始化字段。 */
  constructor(uri: string, isVideo: boolean, index: number) {
    this.uri = uri
    this.isVideo = isVideo
    this.index = index
  }
}

/** 预览 LazyForEach 数据源。 */
export class ZLPreviewDataSource implements IDataSource {
  private items: ZLPreviewPageItem[] = []
  private listeners: DataChangeListener[] = []

  /** 整表替换 uris/视频标记。 */
  submit(uris: string[], isVideoFlags: boolean[]): void {
    const next: ZLPreviewPageItem[] = []
    for (let i = 0; i < uris.length; i++) {
      const video = i < isVideoFlags.length ? isVideoFlags[i] : false
      next.push(new ZLPreviewPageItem(uris[i], video, i))
    }
    this.items = next
    this.notifyReload()
  }

  totalCount(): number {
    return this.items.length
  }

  getData(index: number): ZLPreviewPageItem {
    return this.items[index]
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

  /** 全量重载数据源。 */
  private notifyReload(): void {
    for (let i = 0; i < this.listeners.length; i++) {
      this.listeners[i].onDataReloaded()
    }
  }
}
