/** 选图结果媒体项。 */
export class ZLMediaItem {
  uri: string = ''
  mimeType: string = ''
  width: number = 0
  height: number = 0
  durationMs: number = 0
  isVideo: boolean = false
  /** 文件字节数。 */
  sizeBytes: number = 0
  /** 添加时间。 */
  dateAddedMs: number = 0

  /** 单条媒体结果。 */
  constructor(
    uri: string,
    mimeType: string = '',
    width: number = 0,
    height: number = 0,
    durationMs: number = 0,
    isVideo: boolean = false,
    sizeBytes: number = 0,
    dateAddedMs: number = 0
  ) {
    this.uri = uri
    this.mimeType = mimeType
    this.width = width
    this.height = height
    this.durationMs = durationMs
    this.isVideo = isVideo
    this.sizeBytes = sizeBytes
    this.dateAddedMs = dateAddedMs
  }

  /** 选中态稳定键（uri）。 */
  selectionKey(): string {
    return this.uri
  }
}
