import { promptAction } from '@kit.ArkUI'
import {
  ZLEditImage,
  ZLEditImageConfiguration,
  ZLMediaItem,
  ZLPhotoConfiguration,
  ZLPhotoPicker
} from 'zlphotobrowser_harmony'

/** Sample 主页。 */
@Entry
@Component
struct Index {
  @State private statusText: ResourceStr = $r('app.string.sample_status_idle')
  @State private previewUri: string = ''
  private lastImageUri: string = ''

  build() {
    Column({ space: 10 }) {
      if (this.previewUri.length > 0) {
        Image(this.previewUri)
          .width('100%')
          .height(200)
          .objectFit(ImageFit.Contain)
      } else {
        Blank().height(200)
      }
      Text(this.statusText)
        .fontSize(14)
        .fontColor('#FF333333')
        .margin({ bottom: 8 })

      this.DemoBtn($r('app.string.sample_pick_images'), () => {
        void this.pick(ZLPhotoConfiguration.images(9, true))
      })
      this.DemoBtn($r('app.string.sample_pick_videos'), () => {
        void this.pick(ZLPhotoConfiguration.videos(1))
      })
      this.DemoBtn($r('app.string.sample_pick_mix'), () => {
        void this.pick(ZLPhotoConfiguration.imagesOrVideo(9, true))
      })
      this.DemoBtn($r('app.string.sample_pick_avatar'), () => {
        void this.pickAvatar()
      })
      this.DemoBtn($r('app.string.sample_pick_theme'), () => {
        const cfg = ZLPhotoConfiguration.images(9, true)
        cfg.ui.themeColor = '#FFFF9500'
        void this.pick(cfg)
      })
      this.DemoBtn($r('app.string.sample_edit'), () => {
        void this.editLast()
      })
    }
    .width('100%')
    .height('100%')
    .padding(20)
    .backgroundColor(Color.White)
  }

  /** 演示按钮。 */
  @Builder
  private DemoBtn(label: Resource, onTap: () => void) {
    Button(label)
      .width('100%')
      .onClick(onTap)
  }

  /** 通用选图。 */
  private async pick(config: ZLPhotoConfiguration): Promise<void> {
    try {
      const items: ZLMediaItem[] = await ZLPhotoPicker.pick(config, this.getUIContext())
      if (items.length === 0) {
        this.toast($r('app.string.sample_cancelled'))
        return
      }
      const first = items[0]
      if (!first.isVideo) {
        this.lastImageUri = first.uri
        this.previewUri = first.uri
      }
      this.statusText = $r('app.string.sample_result', items.length)
    } catch (_e) {
      this.toast($r('app.string.sample_cancelled'))
    }
  }

  /** 头像方裁示例。 */
  private async pickAvatar(): Promise<void> {
    const config = ZLPhotoConfiguration.images(1, true)
    config.allowSelectGif = false
    config.ui.showIndexOnSelectBtn = false
    config.editImageConfiguration = ZLEditImageConfiguration.avatar()
    config.editAfterSelectThumbnailImage = true
    try {
      const items: ZLMediaItem[] = await ZLPhotoPicker.pick(config, this.getUIContext())
      if (items.length === 0) {
        this.toast($r('app.string.sample_cancelled'))
        return
      }
      const uri = items[0].uri
      this.lastImageUri = uri
      this.previewUri = uri
      this.statusText = $r('app.string.sample_result', items.length)
    } catch (_e) {
      this.toast($r('app.string.sample_cancelled'))
    }
  }

  /** 编辑上一张图。 */
  private async editLast(): Promise<void> {
    let uri = this.lastImageUri
    if (uri.length === 0) {
      const items = await ZLPhotoPicker.pick(
        ZLPhotoConfiguration.images(1, false),
        this.getUIContext()
      )
      if (items.length === 0) {
        this.toast($r('app.string.sample_pick_hint'))
        return
      }
      uri = items[0].uri
    }
    const edited = await ZLEditImage.open(
      this.getUIContext(),
      uri,
      ZLEditImageConfiguration.default(),
      false
    )
    if (edited != null && edited.length > 0) {
      this.lastImageUri = edited
      this.previewUri = edited
      this.statusText = $r('app.string.sample_edited')
    } else {
      this.toast($r('app.string.sample_cancelled'))
    }
  }

  /** Toast。 */
  private toast(msg: Resource): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: msg, duration: 2000 })
    } catch (_e) {
      promptAction.showToast({ message: msg, duration: 2000 })
    }
  }
}
