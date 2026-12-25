import { ZLTextStickerState, ZLTextStyle } from './ZLTextStickerState'
import { zlColorCss, zlContrastCss } from '../util/ZLColorUtil'
import { ZLEditChrome } from '../ui/ZLEditChrome'

/** 单枚文字贴纸。 */
@Component
export struct ZLTextStickerItem {
  /** 贴纸快照。 */
  @ObjectLink sticker: ZLTextStickerState
  @Prop imgW: number = 1
  @Prop imgH: number = 1
  @Prop canvasW: number = 1
  @Prop canvasH: number = 1
  /** 拖向删除区时半透明。 */
  @Prop dimmed: boolean = false
  /** 贴纸是否接收触摸。 */
  @Prop interactive: boolean = true
  /** 平移开始。 */
  onPanBegin: () => void = () => {
  }
  /** 平移中，参数为屏坐标。 */
  onPanMove: (vx: number, vy: number) => void = (_x: number, _y: number) => {
  }
  /** 平移结束。 */
  onPanFinish: (vx: number, vy: number) => void = (_x: number, _y: number) => {
  }
  onEdit: () => void = () => {
  }
  @State private halfW: number = 0
  @State private halfH: number = 0
  private dragging: boolean = false
  private lastVx: number = 0
  private lastVy: number = 0

  /** 底图 Contain 缩放。 */
  private contentScale(): number {
    return Math.min(
      this.canvasW / Math.max(1, this.imgW),
      this.canvasH / Math.max(1, this.imgH)
    )
  }

  /** 底图左上角。 */
  private originX(): number {
    return (this.canvasW - this.imgW * this.contentScale()) / 2
  }

  /** 底图顶部。 */
  private originY(): number {
    return (this.canvasH - this.imgH * this.contentScale()) / 2
  }

  /** 贴纸几何中心 X（屏坐标）。 */
  private centerX(): number {
    return this.originX() + this.sticker.centerXNorm * this.imgW * this.contentScale()
  }

  /** 贴纸几何中心 Y。 */
  private centerY(): number {
    return this.originY() + this.sticker.centerYNorm * this.imgH * this.contentScale()
  }

  /** 贴纸半宽。 */
  private useHalfW(): number {
    if (this.halfW > 0) {
      return this.halfW
    }
    const n = Math.max(1, this.sticker.text.length)
    return Math.min(this.maxTextW() / 2, (this.fontVp() * n * 0.55 + this.padH() * 2) / 2)
  }

  /** 半高：优先实测。 */
  private useHalfH(): number {
    if (this.halfH > 0) {
      return this.halfH
    }
    return (this.fontVp() + this.padV() * 2) / 2
  }

  /** 左上角 X（中心 − 半宽）。 */
  private leftX(): number {
    return this.centerX() - this.useHalfW()
  }

  /** 左上角 Y。 */
  private topY(): number {
    return this.centerY() - this.useHalfH()
  }

  /** 字号（vp）。 */
  private fontVp(): number {
    return Math.max(14, Math.round(ZLEditChrome.TEXT_FONT_VP * this.sticker.scale))
  }

  /** 色底水平 padding。 */
  private padH(): number {
    return this.sticker.style === ZLTextStyle.BG ? ZLEditChrome.TEXT_BG_PAD_H : 4
  }

  /** 色底垂直 padding。 */
  private padV(): number {
    return this.sticker.style === ZLTextStyle.BG ? ZLEditChrome.TEXT_BG_PAD_V : 4
  }

  /** 贴纸限宽。 */
  private maxTextW(): number {
    return Math.max(48, this.canvasW - 20)
  }

  build() {
    Text(this.sticker.text)
      .fontSize(this.fontVp())
      .fontWeight(FontWeight.Bold)
      .fontColor(this.fgColor())
      .textAlign(TextAlign.Center)
      .maxLines(20)
      .constraintSize({ maxWidth: this.maxTextW() })
      .padding({
        left: this.padH(),
        right: this.padH(),
        top: this.padV(),
        bottom: this.padV()
      })
      .borderRadius(this.sticker.style === ZLTextStyle.BG ? 10 : 0)
      .backgroundColor(this.bgColor())
      .shadow(this.shadowOpts())
      .opacity(this.dimmed ? 0.5 : 1)
      .position({ x: this.leftX(), y: this.topY() })
      .hitTestBehavior(this.interactive ? HitTestMode.Default : HitTestMode.None)
      .onAreaChange((_o: Area, n: Area) => {
        this.halfW = Number(n.width) / 2
        this.halfH = Number(n.height) / 2
      })
      .gesture(
        GestureGroup(GestureMode.Exclusive,
          TapGesture({ count: 2 })
            .onAction(() => {
              if (this.interactive) {
                this.onEdit()
              }
            }),
          PanGesture({ fingers: 1, direction: PanDirection.All, distance: 1 })
            .onActionStart((e: GestureEvent) => {
              if (!this.interactive) {
                return
              }
              this.dragging = true
              this.lastVx = e.fingerList[0].globalX
              this.lastVy = e.fingerList[0].globalY
              this.onPanBegin()
            })
            .onActionUpdate((e: GestureEvent) => {
              if (!this.dragging) {
                return
              }
              const vx = e.fingerList[0].globalX
              const vy = e.fingerList[0].globalY
              const dx = vx - this.lastVx
              const dy = vy - this.lastVy
              this.lastVx = vx
              this.lastVy = vy
              const scale = Math.max(0.001, this.contentScale())
              this.sticker.centerXNorm += dx / (this.imgW * scale)
              this.sticker.centerYNorm += dy / (this.imgH * scale)
              this.onPanMove(vx, vy)
            })
            .onActionEnd((e: GestureEvent) => {
              if (!this.dragging) {
                return
              }
              this.dragging = false
              const vx = e.fingerList.length > 0 ? e.fingerList[0].globalX : this.lastVx
              const vy = e.fingerList.length > 0 ? e.fingerList[0].globalY : this.lastVy
              this.onPanFinish(vx, vy)
            })
            .onActionCancel(() => {
              if (!this.dragging) {
                return
              }
              this.dragging = false
              this.onPanFinish(this.lastVx, this.lastVy)
            })
        )
      )
  }

  /** 前景色（色底时反色）。 */
  private fgColor(): string {
    if (this.sticker.style === ZLTextStyle.BG) {
      return zlContrastCss(this.sticker.color)
    }
    return zlColorCss(this.sticker.color)
  }

  /** 贴纸背景。 */
  private bgColor(): ResourceColor {
    if (this.sticker.style === ZLTextStyle.BG) {
      return zlColorCss(this.sticker.color)
    }
    return Color.Transparent
  }

  /** 阴影样式。 */
  private shadowOpts(): ShadowOptions {
    if (this.sticker.style === ZLTextStyle.SHADOW) {
      return { radius: 6, color: Color.Black, offsetX: 2, offsetY: 2 }
    }
    if (this.sticker.style === ZLTextStyle.NORMAL) {
      return { radius: 4, color: '#CC000000', offsetX: 0, offsetY: 1 }
    }
    return { radius: 0, color: Color.Transparent, offsetX: 0, offsetY: 0 }
  }
}
