import { ZLMediaItem } from '../../model/ZLMediaItem'
import { ZLPhotoUIConfiguration } from '../../config/ZLPhotoUIConfiguration'
import { ZLMediaCover } from './ZLMediaCover'

/** 选中角标边长 24vp。 */
const BADGE_SIZE: number = 24

/** 网格单格。 */
@Component
export struct ZLMediaGridCell {
  item: ZLMediaItem = new ZLMediaItem('')
  /** 选中序号（1 起）。 */
  @Prop selectionIndex: number = 0
  /** 主题色（选中角标底）。 */
  @Prop themeColor: string = ZLPhotoUIConfiguration.DEFAULT_THEME_COLOR
  /** 选中是否显示序号。 */
  @Prop showIndexOnSelectBtn: boolean = true
  onItemClick: () => void = () => {
  }
  onCheckClick: () => void = () => {
  }

  build() {
    Stack() {
      ZLMediaCover({
        uri: this.item.uri,
        isVideo: this.item.isVideo,
        fit: ImageFit.Cover
      })
        .width('100%')
        .height('100%')

      if (this.selectionIndex > 0) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor('#33000000')
          .hitTestBehavior(HitTestMode.None)
      }

      Column() {
        Row() {
          Blank()
            .layoutWeight(1)
            .hitTestBehavior(HitTestMode.None)
          this.SelectionBadge()
        }
        .width('100%')
        .padding(6)

        if (this.item.isVideo && this.item.durationMs > 0) {
          Blank()
            .layoutWeight(1)
            .width('100%')
            .hitTestBehavior(HitTestMode.None)
          Row() {
            Text(ZLMediaGridCell.formatDuration(this.item.durationMs))
              .fontColor(Color.White)
              .fontSize(11)
              .padding({ left: 4, right: 4, top: 2, bottom: 2 })
              .backgroundColor('#99000000')
              .borderRadius(2)
            Blank().layoutWeight(1).hitTestBehavior(HitTestMode.None)
          }
          .width('100%')
          .padding({ left: 4, bottom: 4 })
        } else {
          Blank()
            .layoutWeight(1)
            .hitTestBehavior(HitTestMode.None)
        }
      }
      .width('100%')
      .height('100%')
      .hitTestBehavior(HitTestMode.Transparent)
    }
    .width('100%')
    .aspectRatio(1)
    .onClick(() => {
      this.onItemClick()
    })
  }

  /** 右上角标。 */
  @Builder
  private SelectionBadge() {
    if (this.selectionIndex > 0) {
      Text(this.showIndexOnSelectBtn ? `${this.selectionIndex}` : '')
        .fontColor(Color.White)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .textAlign(TextAlign.Center)
        .width(BADGE_SIZE)
        .height(BADGE_SIZE)
        .borderRadius(BADGE_SIZE / 2)
        .backgroundColor(this.themeColor)
        .onClick(() => {
          this.onCheckClick()
        })
    } else {
      Image($r('app.media.zl_btn_unselected'))
        .width(BADGE_SIZE)
        .height(BADGE_SIZE)
        .objectFit(ImageFit.Contain)
        .onClick(() => {
          this.onCheckClick()
        })
    }
  }

  /** 时长 mm:ss（毫秒入参）。 */
  static formatDuration(durationMs: number): string {
    const totalSec = Math.max(0, Math.floor(durationMs / 1000))
    const m = Math.floor(totalSec / 60)
    const s = totalSec % 60
    const ss = s < 10 ? `0${s}` : `${s}`
    return `${m}:${ss}`
  }
}

/** 首位拍摄入口格。 */
@Component
export struct ZLCameraGridCell {
  onCameraClick: () => void = () => {
  }

  build() {
    Column() {
      Text($r('app.string.zl_camera'))
        .fontColor('#FF8E8E93')
        .fontSize(13)
    }
    .width('100%')
    .aspectRatio(1)
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#FF2C2C2E')
    .onClick(() => {
      this.onCameraClick()
    })
  }
}
