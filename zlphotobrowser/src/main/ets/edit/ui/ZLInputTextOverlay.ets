import {
  ZLTextStyle,
  zlTextStyleIcon,
  zlTextStyleNext
} from '../widget/ZLTextStickerState'
import { zlColorCss, zlContrastCss, zlStrokeFillCss } from '../util/ZLColorUtil'
import { ZLColorDotBar } from './ZLColorDotBar'
import { ZLEditChrome } from './ZLEditChrome'
import {
  zlListenKeyboardHeight,
  zlQuerySafeInsets,
  zlRestoreKeyboardAvoidOffset,
  zlSetKeyboardAvoidNone
} from '../../util/ZLSafeInsets'

/** 全屏文字输入。 */
@Component
export struct ZLInputTextOverlay {
  @Prop colors: number[] = []
  @Prop initialText: string = ''
  @Prop initialColor: number = 0xFFFFFFFF
  @Prop initialStyle: number = ZLTextStyle.NORMAL
  onCancel: () => void = () => {
  }
  onConfirm: (text: string, color: number, style: number) => void = (_t: string, _c: number, _s: number) => {
  }
  @State private draft: string = ''
  @State private color: number = 0xFFFFFFFF
  @State private textStyle: number = ZLTextStyle.NORMAL
  @State private topSafe: number = ZLEditChrome.TOP_SAFE_FALLBACK
  @State private bottomSafe: number = ZLEditChrome.BOTTOM_SAFE
  @State private keyboardVp: number = 0
  @State private colorEpoch: number = 0
  private textAreaController: TextAreaController = new TextAreaController()
  private stopKeyboard: (() => void) | null = null
  private seeded: boolean = false

  /** 初始化文字输入。 */
  aboutToAppear(): void {
    if (!this.seeded) {
      this.draft = this.initialText
      this.color = this.initialColor
      this.textStyle = this.initialStyle
      this.seeded = true
    }
    try {
      zlSetKeyboardAvoidNone(this.getUIContext())
    } catch (_e) {
    }
    void this.bootstrapInsets()
    setTimeout(() => {
      try {
        focusControl.requestFocus('zl_input_text_field')
        this.textAreaController.caretPosition(this.draft.length)
      } catch (_e) {
      }
    }, 280)
  }

  /** 卸键盘监听并恢复系统键盘避让。 */
  aboutToDisappear(): void {
    if (this.stopKeyboard != null) {
      this.stopKeyboard()
      this.stopKeyboard = null
    }
    try {
      zlRestoreKeyboardAvoidOffset(this.getUIContext())
    } catch (_e) {
    }
  }

  /** 查询避让区并订阅键盘高度。 */
  private async bootstrapInsets(): Promise<void> {
    try {
      const ui = this.getUIContext()
      const inset = await zlQuerySafeInsets(ui)
      this.topSafe = inset.top
      this.bottomSafe = inset.bottom
      this.stopKeyboard = await zlListenKeyboardHeight(ui, (vp: number) => {
        this.keyboardVp = vp > 0 ? vp : 0
      })
    } catch (_e) {
    }
  }

  /** 色板底边距。 */
  private colorBarBottom(): number {
    if (this.keyboardVp > 0) {
      return this.keyboardVp
    }
    return this.bottomSafe
  }

  /** 输入框前景色。 */
  private inputFg(): string {
    if (this.textStyle === ZLTextStyle.BG) {
      return zlContrastCss(this.color)
    }
    if (this.textStyle === ZLTextStyle.STROKE) {
      return zlStrokeFillCss(this.color)
    }
    return zlColorCss(this.color)
  }

  /** 占位符高对比半透明。 */
  private placeholderFg(): string {
    if (this.textStyle === ZLTextStyle.BG) {
      const fg = zlContrastCss(this.color)
      // 半透明占位色。
      if (fg.startsWith('rgba(')) {
        return fg.replace(/,[0-9.]+\)$/, ',0.6)')
      }
      return '#99FFFFFF'
    }
    return '#B3FFFFFF'
  }

  /** 输入框背景。 */
  private inputBg(): string | Color {
    if (this.textStyle === ZLTextStyle.BG) {
      return zlColorCss(this.color)
    }
    return Color.Transparent
  }

  /** 切换样式后强制重建输入框外观。 */
  private cycleStyle(): void {
    this.textStyle = zlTextStyleNext(this.textStyle)
    this.colorEpoch++
    setTimeout(() => {
      try {
        focusControl.requestFocus('zl_input_text_field')
      } catch (_e) {
      }
    }, 80)
  }

  /** 全屏输入层布局。 */
  build() {
    Column() {
      Row() {
        Text($r('app.string.zl_edit_cancel'))
          .fontColor(Color.White)
          .fontSize(17)
          .padding(14)
          .onClick(() => {
            this.onCancel()
          })
        Blank()
        Text($r('app.string.zl_edit_text_confirm'))
          .fontColor(ZLEditChrome.ACCENT)
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .padding(14)
          .onClick(() => {
            this.onConfirm(this.draft, this.color, this.textStyle)
          })
      }
      .width('100%')
      .height(ZLEditChrome.TOP_BAR_H + this.topSafe)
      .padding({ top: this.topSafe })
      .alignItems(VerticalAlign.Center)

      Stack({ alignContent: Alignment.Center }) {
        // 色底最小宽、随字伸缩、过长换行
        TextArea({
          text: this.draft,
          placeholder: $r('app.string.zl_edit_text_placeholder'),
          controller: this.textAreaController
        })
          .id('zl_input_text_field')
          .defaultFocus(true)
          .fontSize(ZLEditChrome.TEXT_FONT_VP)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.inputFg())
          .placeholderColor(this.placeholderFg())
          .placeholderFont({ size: ZLEditChrome.TEXT_FONT_VP, weight: FontWeight.Bold })
          .caretColor(this.inputFg())
          .backgroundColor(this.inputBg())
          .borderRadius(this.textStyle === ZLTextStyle.BG ? 10 : 0)
          .padding(this.textStyle === ZLTextStyle.BG
            ? {
              left: ZLEditChrome.TEXT_BG_PAD_H,
              right: ZLEditChrome.TEXT_BG_PAD_H,
              top: ZLEditChrome.TEXT_BG_PAD_V,
              bottom: ZLEditChrome.TEXT_BG_PAD_V
            }
            : 4)
          .textAlign(TextAlign.Center)
          .constraintSize({
            minWidth: this.textStyle === ZLTextStyle.BG ? ZLEditChrome.TEXT_BG_MIN_W : 48,
            maxWidth: '100%',
            minHeight: ZLEditChrome.TEXT_FONT_VP + (this.textStyle === ZLTextStyle.BG
              ? ZLEditChrome.TEXT_BG_PAD_V * 2
              : 8)
          })
          .margin({ left: 10, right: 10 })
          .shadow(this.textStyle === ZLTextStyle.SHADOW
            ? { radius: 6, color: Color.Black, offsetX: 2, offsetY: 2 }
            : (this.textStyle === ZLTextStyle.NORMAL
              ? { radius: 4, color: '#CC000000', offsetX: 0, offsetY: 1 }
              : { radius: 0, color: Color.Transparent, offsetX: 0, offsetY: 0 }))
          .key(`zl_txt_${this.colorEpoch}_${this.textStyle}`)
          .onChange((v: string) => {
            this.draft = v
          })
      }
      .layoutWeight(1)
      .width('100%')
      .onClick(() => {
        try {
          focusControl.requestFocus('zl_input_text_field')
        } catch (_e) {
        }
      })

      Row({ space: 8 }) {
        // T icon 循环四态
        Image(zlTextStyleIcon(this.textStyle))
          .width(40)
          .height(40)
          .objectFit(ImageFit.Contain)
          .padding(6)
          .onClick(() => {
            this.cycleStyle()
          })

        Scroll() {
          ZLColorDotBar({
            colors: this.colors,
            selectedColor: this.color,
            clearSelection: false,
            onColor: (c: number) => {
              this.color = c
              this.colorEpoch++
              setTimeout(() => {
                try {
                  focusControl.requestFocus('zl_input_text_field')
                  this.textAreaController.caretPosition(this.draft.length)
                } catch (_e) {
                }
              }, 80)
            }
          })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .height(56)
      }
      .width('100%')
      .height(70)
      .padding({ left: 12, right: 16 })
      .margin({ bottom: this.colorBarBottom() })
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#CC000000')
  }
}
