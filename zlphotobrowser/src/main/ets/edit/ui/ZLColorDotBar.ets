import { zlColorCss } from '../util/ZLColorUtil'
import { ZLEditChrome } from './ZLEditChrome'

/** 横向色点条。 */
@Component
export struct ZLColorDotBar {
  @Prop colors: number[] = []
  @Prop selectedColor: number = 0xFFFFFFFF
  /** 橡皮模式隐藏选中环。 */
  @Prop clearSelection: boolean = false
  onColor: (color: number) => void = (_c: number) => {
  }

  /** 横向色点。 */
  build() {
    Row() {
      ForEach(this.colors, (c: number) => {
        Stack({ alignContent: Alignment.Center }) {
          Circle({ width: this.ringSize(c), height: this.ringSize(c) })
            .fill(Color.White)
          Circle({ width: ZLEditChrome.DOT_FILL, height: ZLEditChrome.DOT_FILL })
            .fill(zlColorCss(c))
        }
        .width(ZLEditChrome.DOT_CELL)
        .height(ZLEditChrome.DOT_CELL)
        .margin({ right: 4 })
        .clip(true)
        .onClick(() => {
          this.onColor(c)
        })
      }, (c: number) => `${c}`)
    }
    .alignItems(VerticalAlign.Center)
  }

  /** 选中白环放大。 */
  private ringSize(c: number): number {
    if (this.clearSelection) {
      return ZLEditChrome.DOT_RING
    }
    return this.selectedColor === c ? ZLEditChrome.DOT_RING_ON : ZLEditChrome.DOT_RING
  }
}
