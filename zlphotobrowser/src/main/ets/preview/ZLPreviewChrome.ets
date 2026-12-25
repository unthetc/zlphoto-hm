import { ZLEditChrome } from '../edit/ui/ZLEditChrome'
import { ZLPhotoUIConfiguration } from '../config/ZLPhotoUIConfiguration'

/** 预览顶底栏尺寸与安全区。 */
export class ZLPreviewChrome {
  /** 默认强调色。 */
  static readonly ACCENT: string = ZLPhotoUIConfiguration.DEFAULT_THEME_COLOR
  static readonly TOP_BAR_BG: string = '#66000000'
  static readonly BOTTOM_BAR_BG: string = ZLEditChrome.BOTTOM_BAR_BG
  /** 选中勾尺寸。 */
  static readonly CHECK_SIZE: number = 28
  static readonly THUMB_SIZE: number = 64
  /** 预览完成钮圆角。 */
  static readonly DONE_BTN_HEIGHT: number = 36
  static readonly DONE_BTN_RADIUS: number = 8
  static readonly ACTION_ROW_H: number = 52

  /** 已选序号。 */
  static selectionIndex(selectedOrder: number[], pageIndex: number): number {
    const pos = selectedOrder.indexOf(pageIndex)
    return pos >= 0 ? pos + 1 : 0
  }

  /** 完成钮透明度。 */
  static doneOpacity(count: number): number {
    return count > 0 ? 1 : 0.4
  }
}

/** 预览顶栏选中勾。 */
@Component
export struct ZLPreviewSelectCheck {
  @Prop selectIndex: number = 0
  @Prop themeColor: string = ZLPhotoUIConfiguration.DEFAULT_THEME_COLOR
  @Prop showIndexOnSelectBtn: boolean = true
  onToggle: () => void = () => {
  }

  build() {
    Stack() {
      Circle()
        .width(ZLPreviewChrome.CHECK_SIZE)
        .height(ZLPreviewChrome.CHECK_SIZE)
        .fill(this.selectIndex > 0 ? this.themeColor : Color.Transparent)
        .stroke(Color.White)
        .strokeWidth(2)
      if (this.selectIndex > 0 && this.showIndexOnSelectBtn) {
        Text(`${this.selectIndex}`)
          .fontSize(13)
          .fontColor(Color.White)
          .fontWeight(FontWeight.Medium)
      }
    }
    .width(40)
    .height(40)
    .onClick(() => {
      this.onToggle()
    })
  }
}
