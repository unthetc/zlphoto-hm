import { ZLMediaCover } from '../picker/ui/ZLMediaCover'

/** 预览单页。 */
@Component
export struct ZLPreviewMediaPage {
  uri: string = ''
  isVideo: boolean = false
  /** 焦点页。 */
  @Prop @Watch('onFocusChange') isFocused: boolean = false
  /** 是否允许播放。 */
  @Prop @Watch('onPlaybackGate') playbackActive: boolean = true
  /** 是否挂载播放器。 */
  @State private showPlayer: boolean = false
  private videoController: VideoController = new VideoController()

  /** 失焦卸播放器，回到海报。 */
  onFocusChange(): void {
    if (!this.isFocused) {
      this.teardownPlayer()
    }
  }

  /** 关预览闸。 */
  onPlaybackGate(): void {
    if (!this.playbackActive) {
      this.teardownPlayer()
    }
  }

  aboutToDisappear(): void {
    this.teardownPlayer()
  }

  build() {
    Stack() {
      // 预览封面层。
      if (!this.showPlayer) {
        ZLMediaCover({
          uri: this.uri,
          isVideo: this.isVideo,
          useThumbnail: this.isVideo,
          fit: ImageFit.Contain
        })
          .width('100%')
          .height('100%')
      }

      if (this.isVideo && this.showPlayer) {
        Video({
          src: this.uri,
          controller: this.videoController
        })
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Contain)
          .controls(false)
          .autoPlay(false)
          .backgroundColor(Color.Black)
          .onPrepared(() => {
            this.startIfNeeded()
          })
          .onFinish(() => {
            this.teardownPlayer()
          })
          .onClick(() => {
            this.teardownPlayer()
          })
      }

      if (this.isVideo && !this.showPlayer) {
        Image($r('app.media.zl_play_video'))
          .width(56)
          .height(56)
          .objectFit(ImageFit.Contain)
          .hitTestBehavior(HitTestMode.None)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Black)
    .onClick(() => {
      if (this.canStartPlay()) {
        this.mountPlayer()
      }
    })
  }

  /** 是否可点播。 */
  private canStartPlay(): boolean {
    return this.isVideo && !this.showPlayer && this.playbackActive && this.isFocused
  }

  /** 挂载 Video。 */
  private mountPlayer(): void {
    if (!this.canStartPlay()) {
      return
    }
    this.showPlayer = true
  }

  /** prepare 完成后开播。 */
  private startIfNeeded(): void {
    if (!this.showPlayer || !this.playbackActive || !this.isFocused) {
      this.teardownPlayer()
      return
    }
    try {
      this.videoController.start()
    } catch (_e) {
      this.teardownPlayer()
    }
  }

  /** 停播并卸 Video。 */
  private teardownPlayer(): void {
    try {
      this.videoController.stop()
    } catch (_e) {
      try {
        this.videoController.pause()
      } catch (_e2) {
      }
    }
    if (this.showPlayer) {
      this.showPlayer = false
    }
  }
}
