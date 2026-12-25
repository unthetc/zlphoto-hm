import { ZLColorDotBar } from './ZLColorDotBar'
import { ZLEditChrome } from './ZLEditChrome'

/** 涂鸦二级条：橡皮|分隔|色点。 */
@Component
export struct ZLDrawColorBar {
  @Prop colors: number[] = []
  @Prop selectedColor: number = 0xFFF95051
  @Prop eraserSelected: boolean = false
  onEraser: () => void = () => {
  }
  onColor: (color: number) => void = (_c: number) => {
  }

  /** 渲染橡皮与色点条。 */
  build() {
    Scroll() {
      Row() {
        Image($r('app.media.zl_eraser'))
          .width(ZLEditChrome.TOOL_CELL)
          .height(ZLEditChrome.TOOL_CELL)
          .objectFit(ImageFit.Contain)
          .padding(10)
          .fillColor(this.eraserSelected ? ZLEditChrome.ACCENT : Color.White)
          .onClick(() => {
            this.onEraser()
          })
        Column()
          .width(1)
          .height(28)
          .backgroundColor('#66FFFFFF')
          .margin({ left: 4, right: 10 })
        ZLColorDotBar({
          colors: this.colors,
          selectedColor: this.selectedColor,
          clearSelection: this.eraserSelected,
          onColor: (c: number) => {
            this.onColor(c)
          }
        })
      }
      .alignItems(VerticalAlign.Center)
      .padding({ left: 6, right: 10 })
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
    .height(52)
    .backgroundColor(ZLEditChrome.SECONDARY_BG)
  }
}
