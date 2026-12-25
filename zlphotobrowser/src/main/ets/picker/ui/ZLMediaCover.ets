import { image } from '@kit.ImageKit'
import { ZLThumbLoader } from '../loader/ZLThumbLoader'

/** 媒体封面。 */
@Component
export struct ZLMediaCover {
  @Prop @Watch('onUriChange') uri: string = ''
  @Prop isVideo: boolean = false
  /** true=缩略（网格/胶卷）。 */
  @Prop useThumbnail: boolean = true
  fit: ImageFit = ImageFit.Cover
  placeholderColor: ResourceColor = '#FF2C2C2E'
  @State private thumb: image.PixelMap | undefined = undefined
  private boundUri: string = ''
  private retainedUri: string = ''
  private loadGen: number = 0

  aboutToAppear(): void {
    void this.ensureThumb()
  }

  aboutToDisappear(): void {
    this.dropRetain()
  }

  /** 重载封面。 */
  onUriChange(): void {
    void this.ensureThumb()
  }

  /** 选择封面来源。 */
  private needsThumb(): boolean {
    return this.useThumbnail || this.isVideo
  }

  /** 解开上一张的缓存引用。 */
  private dropRetain(): void {
    if (this.retainedUri.length > 0) {
      ZLThumbLoader.release(this.retainedUri)
      this.retainedUri = ''
    }
  }

  /** 绑定当前缩略并 retain。 */
  private bindThumb(uri: string, pm: image.PixelMap): void {
    if (this.retainedUri !== uri) {
      this.dropRetain()
      ZLThumbLoader.retain(uri)
      this.retainedUri = uri
    }
    this.boundUri = uri
    this.thumb = pm
  }

  /** 加载封面。 */
  private async ensureThumb(): Promise<void> {
    const u = (this.uri ?? '').trim()
    const gen = ++this.loadGen
    if (u.length === 0) {
      this.dropRetain()
      this.boundUri = ''
      this.thumb = undefined
      return
    }
    if (!this.needsThumb()) {
      this.dropRetain()
      this.boundUri = u
      this.thumb = undefined
      return
    }
    const peeked = ZLThumbLoader.peek(u)
    if (peeked != null) {
      this.bindThumb(u, peeked)
      return
    }
    if (u === this.boundUri && this.thumb != undefined) {
      return
    }
    this.dropRetain()
    this.boundUri = u
    this.thumb = undefined
    const pm = await ZLThumbLoader.loadThumb(u)
    if (gen !== this.loadGen || this.boundUri !== u) {
      return
    }
    if (pm != null) {
      this.bindThumb(u, pm)
    }
  }

  build() {
    if (this.needsThumb()) {
      if (this.thumb != undefined) {
        Image(this.thumb)
          .width('100%')
          .height('100%')
          .objectFit(this.fit)
      } else {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(this.placeholderColor)
      }
    } else {
      Image(this.uri)
        .width('100%')
        .height('100%')
        .objectFit(this.fit)
        .backgroundColor(this.placeholderColor)
    }
  }
}
