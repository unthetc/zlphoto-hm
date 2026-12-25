import { ZLClipStatus } from '../model/ZLClipStatus'

/** 裁剪拖拽模式。 */
enum ClipDragMode {
  NONE = 0,
  MOVE = 1,
  LEFT = 2,
  RIGHT = 3,
  TOP = 4,
  BOTTOM = 5,
  LT = 6,
  RT = 7,
  LB = 8,
  RB = 9
}

/** 裁剪遮罩与白框。 */
@Component
export struct ZLClipFrameOverlay {
  @Prop imgW: number = 1
  @Prop imgH: number = 1
  @Prop keepSquare: boolean = false
  /** 裁剪区边距模式。 */
  @Prop usePad: boolean = true
  /** 恢复裁剪框。 */
  @Prop seedL: number = -1
  @Prop seedT: number = -1
  @Prop seedR: number = -1
  @Prop seedB: number = -1
  /** 底图位置与尺寸。 */
  @Link clipImgL: number
  @Link clipImgT: number
  @Link clipImgW: number
  @Link clipImgH: number
  onClipChange: (status: ZLClipStatus) => void = (_s: ZLClipStatus) => {
  }
  @State private areaW: number = 1
  @State private areaH: number = 1
  @State private clipL: number = 0
  @State private clipT: number = 0
  @State private clipR: number = 1
  @State private clipB: number = 1
  private imageL: number = 0
  private imageT: number = 0
  private imageR: number = 1
  private imageB: number = 1
  private dragMode: ClipDragMode = ClipDragMode.NONE
  private lastX: number = 0
  private lastY: number = 0
  private layoutReady: boolean = false
  private settleTimerId: number = -1
  private settling: boolean = false
  private readonly padVp: number = 24
  private readonly handleVp: number = 28
  private readonly minSizeVp: number = 64
  private readonly settleDelayMs: number = 800
  private readonly settleAnimMs: number = 250

  /** 挂载后按区域布局。 */
  aboutToAppear(): void {
    this.layoutClip()
  }

  /** 卸下时清 settle 定时器。 */
  aboutToDisappear(): void {
    this.cleanSettleTimer()
  }

  /** 遮罩 + 白框 + 三分线。 */
  build() {
    Stack() {
      Column()
        .width('100%')
        .height(this.clipT)
        .backgroundColor('#99000000')
        .position({ x: 0, y: 0 })
        .hitTestBehavior(HitTestMode.None)
      Column()
        .width('100%')
        .height(Math.max(0, this.areaH - this.clipB))
        .backgroundColor('#99000000')
        .position({ x: 0, y: this.clipB })
        .hitTestBehavior(HitTestMode.None)
      Column()
        .width(this.clipL)
        .height(Math.max(0, this.clipB - this.clipT))
        .backgroundColor('#99000000')
        .position({ x: 0, y: this.clipT })
        .hitTestBehavior(HitTestMode.None)
      Column()
        .width(Math.max(0, this.areaW - this.clipR))
        .height(Math.max(0, this.clipB - this.clipT))
        .backgroundColor('#99000000')
        .position({ x: this.clipR, y: this.clipT })
        .hitTestBehavior(HitTestMode.None)

      Column()
        .width(Math.max(0, this.clipR - this.clipL))
        .height(Math.max(0, this.clipB - this.clipT))
        .border({ width: 2, color: Color.White })
        .position({ x: this.clipL, y: this.clipT })
        .hitTestBehavior(HitTestMode.None)

      Column()
        .width(1)
        .height(Math.max(0, this.clipB - this.clipT))
        .backgroundColor('#66FFFFFF')
        .position({ x: this.clipL + (this.clipR - this.clipL) / 3, y: this.clipT })
        .hitTestBehavior(HitTestMode.None)
      Column()
        .width(1)
        .height(Math.max(0, this.clipB - this.clipT))
        .backgroundColor('#66FFFFFF')
        .position({ x: this.clipL + (this.clipR - this.clipL) * 2 / 3, y: this.clipT })
        .hitTestBehavior(HitTestMode.None)
      Column()
        .width(Math.max(0, this.clipR - this.clipL))
        .height(1)
        .backgroundColor('#66FFFFFF')
        .position({ x: this.clipL, y: this.clipT + (this.clipB - this.clipT) / 3 })
        .hitTestBehavior(HitTestMode.None)
      Column()
        .width(Math.max(0, this.clipR - this.clipL))
        .height(1)
        .backgroundColor('#66FFFFFF')
        .position({ x: this.clipL, y: this.clipT + (this.clipB - this.clipT) * 2 / 3 })
        .hitTestBehavior(HitTestMode.None)
    }
    .width('100%')
    .height('100%')
    .clip(false)
    .onAreaChange((_o: Area, n: Area) => {
      this.areaW = Math.max(1, Number(n.width))
      this.areaH = Math.max(1, Number(n.height))
      this.layoutClip()
    })
    .onTouch((e: TouchEvent) => {
      this.handleTouch(e)
    })
  }

  /** 首次裁剪布局。 */
  private layoutClip(): void {
    if (this.areaW <= 1 || this.areaH <= 1 || this.imgW <= 0 || this.imgH <= 0) {
      return
    }
    if (this.layoutReady) {
      return
    }
    const pad = this.usePad ? this.padVp : 0
    const availW = Math.max(1, this.areaW - pad * 2)
    const availH = Math.max(1, this.areaH - pad * 2)
    const scale = Math.min(availW / this.imgW, availH / this.imgH)
    const dw = this.imgW * scale
    const dh = this.imgH * scale
    const left = (this.areaW - dw) / 2
    const top = (this.areaH - dh) / 2
    this.imageL = left
    this.imageT = top
    this.imageR = left + dw
    this.imageB = top + dh
    if (this.seedL >= 0 && this.seedT >= 0 && this.seedR > this.seedL && this.seedB > this.seedT) {
      this.clipL = this.imageL + this.seedL * dw
      this.clipT = this.imageT + this.seedT * dh
      this.clipR = this.imageL + this.seedR * dw
      this.clipB = this.imageT + this.seedB * dh
    } else if (this.keepSquare) {
      const side = Math.min(dw, dh)
      const cx = (this.imageL + this.imageR) / 2
      const cy = (this.imageT + this.imageB) / 2
      this.clipL = cx - side / 2
      this.clipT = cy - side / 2
      this.clipR = cx + side / 2
      this.clipB = cy + side / 2
    } else {
      this.clipL = this.imageL
      this.clipT = this.imageT
      this.clipR = this.imageR
      this.clipB = this.imageB
    }
    this.layoutReady = true
    this.syncImageLink()
    this.emit()
  }

  /** 裁剪框手势。 */
  private handleTouch(e: TouchEvent): void {
    if (this.settling) {
      return
    }
    if (e.touches.length === 0 && e.type !== TouchType.Up && e.type !== TouchType.Cancel) {
      return
    }
    const x = e.touches.length > 0 ? e.touches[0].x : this.lastX
    const y = e.touches.length > 0 ? e.touches[0].y : this.lastY
    if (e.type === TouchType.Down) {
      this.cleanSettleTimer()
      this.lastX = x
      this.lastY = y
      this.dragMode = this.hitTest(x, y)
      return
    }
    if (e.type === TouchType.Move && this.dragMode !== ClipDragMode.NONE) {
      const dx = x - this.lastX
      const dy = y - this.lastY
      this.lastX = x
      this.lastY = y
      this.applyDrag(dx, dy)
      this.emit()
      return
    }
    if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
      if (this.dragMode !== ClipDragMode.NONE) {
        this.startSettleTimer()
      }
      this.dragMode = ClipDragMode.NONE
    }
  }

  /** 取消待执行的贴合放大。 */
  private cleanSettleTimer(): void {
    if (this.settleTimerId >= 0) {
      clearTimeout(this.settleTimerId)
      this.settleTimerId = -1
    }
  }

  /** 松手 0.8s 后贴合放大。 */
  private startSettleTimer(): void {
    this.cleanSettleTimer()
    this.settleTimerId = setTimeout((): void => {
      this.settleTimerId = -1
      this.moveClipContentToCenter()
    }, this.settleDelayMs)
  }

  /** 裁剪框贴合放大。 */
  private moveClipContentToCenter(): void {
    const pad = this.usePad ? this.padVp : 0
    const maxL = pad
    const maxT = pad
    const maxR = this.areaW - pad
    const maxB = this.areaH - pad
    const maxW = Math.max(1, maxR - maxL)
    const maxH = Math.max(1, maxB - maxT)
    const clipW = this.clipR - this.clipL
    const clipH = this.clipB - this.clipT
    if (clipW < 1 || clipH < 1) {
      return
    }
    const scale = Math.min(maxW / clipW, maxH / clipH)
    if (scale < 1.01) {
      return
    }
    const focusX = (this.clipL + this.clipR) / 2
    const focusY = (this.clipT + this.clipB) / 2
    const midX = (maxL + maxR) / 2
    const midY = (maxT + maxB) / 2
    const newClipW = clipW * scale
    const newClipH = clipH * scale
    const newClipL = midX - newClipW / 2
    const newClipT = midY - newClipH / 2
    const newClipR = newClipL + newClipW
    const newClipB = newClipT + newClipH
    const newImageL = midX + (this.imageL - focusX) * scale
    const newImageT = midY + (this.imageT - focusY) * scale
    const newImageR = midX + (this.imageR - focusX) * scale
    const newImageB = midY + (this.imageB - focusY) * scale
    this.settling = true
    this.getUIContext().animateTo({ duration: this.settleAnimMs, curve: Curve.EaseOut }, (): void => {
      this.clipL = newClipL
      this.clipT = newClipT
      this.clipR = newClipR
      this.clipB = newClipB
      this.imageL = newImageL
      this.imageT = newImageT
      this.imageR = newImageR
      this.imageB = newImageB
      this.syncImageLink()
    })
    setTimeout((): void => {
      this.settling = false
      this.emit()
    }, this.settleAnimMs + 16)
  }

  /** 同步底图框。 */
  private syncImageLink(): void {
    this.clipImgL = this.imageL
    this.clipImgT = this.imageT
    this.clipImgW = Math.max(1, this.imageR - this.imageL)
    this.clipImgH = Math.max(1, this.imageB - this.imageT)
  }

  /** 命中。 */
  private hitTest(x: number, y: number): ClipDragMode {
    const h = this.handleVp
    if (x < this.clipL - h || x > this.clipR + h || y < this.clipT - h || y > this.clipB + h) {
      return ClipDragMode.NONE
    }
    const nearL = Math.abs(x - this.clipL) <= h
    const nearR = Math.abs(x - this.clipR) <= h
    const nearT = Math.abs(y - this.clipT) <= h
    const nearB = Math.abs(y - this.clipB) <= h
    if (nearL && nearT) {
      return ClipDragMode.LT
    }
    if (nearR && nearT) {
      return ClipDragMode.RT
    }
    if (nearL && nearB) {
      return ClipDragMode.LB
    }
    if (nearR && nearB) {
      return ClipDragMode.RB
    }
    if (nearL) {
      return ClipDragMode.LEFT
    }
    if (nearR) {
      return ClipDragMode.RIGHT
    }
    if (nearT) {
      return ClipDragMode.TOP
    }
    if (nearB) {
      return ClipDragMode.BOTTOM
    }
    if (x >= this.clipL && x <= this.clipR && y >= this.clipT && y <= this.clipB) {
      return ClipDragMode.MOVE
    }
    return ClipDragMode.NONE
  }

  /** 应用拖拽。 */
  private applyDrag(dx: number, dy: number): void {
    switch (this.dragMode) {
      case ClipDragMode.MOVE:
        this.moveBy(dx, dy)
        break
      case ClipDragMode.LEFT:
        this.resizeLeft(dx)
        break
      case ClipDragMode.RIGHT:
        this.resizeRight(dx)
        break
      case ClipDragMode.TOP:
        this.resizeTop(dy)
        break
      case ClipDragMode.BOTTOM:
        this.resizeBottom(dy)
        break
      case ClipDragMode.LT:
        this.resizeCornerLT(dx, dy)
        break
      case ClipDragMode.RT:
        this.resizeCornerRT(dx, dy)
        break
      case ClipDragMode.LB:
        this.resizeCornerLB(dx, dy)
        break
      case ClipDragMode.RB:
        this.resizeCornerRB(dx, dy)
        break
      default:
        break
    }
  }

  /** 平移。 */
  private moveBy(dx: number, dy: number): void {
    let odx = dx
    let ody = dy
    const w = this.clipR - this.clipL
    const h = this.clipB - this.clipT
    if (this.clipL + odx < this.imageL) {
      odx = this.imageL - this.clipL
    }
    if (this.clipR + odx > this.imageR) {
      odx = this.imageR - this.clipR
    }
    if (this.clipT + ody < this.imageT) {
      ody = this.imageT - this.clipT
    }
    if (this.clipB + ody > this.imageB) {
      ody = this.imageB - this.clipB
    }
    this.clipL += odx
    this.clipR = this.clipL + w
    this.clipT += ody
    this.clipB = this.clipT + h
  }

  /** 拖左边。 */
  private resizeLeft(dx: number): void {
    if (this.keepSquare) {
      const right = this.clipR
      const maxSide = Math.min(right - this.imageL, this.imageB - this.imageT)
      const side = this.clamp(right - (this.clipL + dx), this.minSizeVp, maxSide)
      this.placeSquareVertical(right - side, right, side, (this.clipT + this.clipB) / 2)
    } else {
      this.clipL = this.clamp(this.clipL + dx, this.imageL, this.clipR - this.minSizeVp)
    }
  }

  /** 拖右边。 */
  private resizeRight(dx: number): void {
    if (this.keepSquare) {
      const left = this.clipL
      const maxSide = Math.min(this.imageR - left, this.imageB - this.imageT)
      const side = this.clamp(this.clipR + dx - left, this.minSizeVp, maxSide)
      this.placeSquareVertical(left, left + side, side, (this.clipT + this.clipB) / 2)
    } else {
      this.clipR = this.clamp(this.clipR + dx, this.clipL + this.minSizeVp, this.imageR)
    }
  }

  /** 拖顶边。 */
  private resizeTop(dy: number): void {
    if (this.keepSquare) {
      const bottom = this.clipB
      const maxSide = Math.min(bottom - this.imageT, this.imageR - this.imageL)
      const side = this.clamp(bottom - (this.clipT + dy), this.minSizeVp, maxSide)
      this.placeSquareHorizontal(bottom - side, bottom, side, (this.clipL + this.clipR) / 2)
    } else {
      this.clipT = this.clamp(this.clipT + dy, this.imageT, this.clipB - this.minSizeVp)
    }
  }

  /** 拖底边。 */
  private resizeBottom(dy: number): void {
    if (this.keepSquare) {
      const top = this.clipT
      const maxSide = Math.min(this.imageB - top, this.imageR - this.imageL)
      const side = this.clamp(this.clipB + dy - top, this.minSizeVp, maxSide)
      this.placeSquareHorizontal(top, top + side, side, (this.clipL + this.clipR) / 2)
    } else {
      this.clipB = this.clamp(this.clipB + dy, this.clipT + this.minSizeVp, this.imageB)
    }
  }

  /** 左上角。 */
  private resizeCornerLT(dx: number, dy: number): void {
    if (this.keepSquare) {
      const right = this.clipR
      const bottom = this.clipB
      const maxSide = Math.min(right - this.imageL, bottom - this.imageT)
      const side = this.clamp(
        Math.max(right - (this.clipL + dx), bottom - (this.clipT + dy)),
        this.minSizeVp,
        maxSide
      )
      this.clipL = right - side
      this.clipT = bottom - side
      this.clipR = right
      this.clipB = bottom
    } else {
      this.clipL = this.clamp(this.clipL + dx, this.imageL, this.clipR - this.minSizeVp)
      this.clipT = this.clamp(this.clipT + dy, this.imageT, this.clipB - this.minSizeVp)
    }
  }

  /** 右上角。 */
  private resizeCornerRT(dx: number, dy: number): void {
    if (this.keepSquare) {
      const left = this.clipL
      const bottom = this.clipB
      const maxSide = Math.min(this.imageR - left, bottom - this.imageT)
      const side = this.clamp(
        Math.max((this.clipR + dx) - left, bottom - (this.clipT + dy)),
        this.minSizeVp,
        maxSide
      )
      this.clipL = left
      this.clipT = bottom - side
      this.clipR = left + side
      this.clipB = bottom
    } else {
      this.clipR = this.clamp(this.clipR + dx, this.clipL + this.minSizeVp, this.imageR)
      this.clipT = this.clamp(this.clipT + dy, this.imageT, this.clipB - this.minSizeVp)
    }
  }

  /** 左下角。 */
  private resizeCornerLB(dx: number, dy: number): void {
    if (this.keepSquare) {
      const right = this.clipR
      const top = this.clipT
      const maxSide = Math.min(right - this.imageL, this.imageB - top)
      const side = this.clamp(
        Math.max(right - (this.clipL + dx), (this.clipB + dy) - top),
        this.minSizeVp,
        maxSide
      )
      this.clipL = right - side
      this.clipT = top
      this.clipR = right
      this.clipB = top + side
    } else {
      this.clipL = this.clamp(this.clipL + dx, this.imageL, this.clipR - this.minSizeVp)
      this.clipB = this.clamp(this.clipB + dy, this.clipT + this.minSizeVp, this.imageB)
    }
  }

  /** 右下角。 */
  private resizeCornerRB(dx: number, dy: number): void {
    if (this.keepSquare) {
      const left = this.clipL
      const top = this.clipT
      const maxSide = Math.min(this.imageR - left, this.imageB - top)
      const side = this.clamp(
        Math.max((this.clipR + dx) - left, (this.clipB + dy) - top),
        this.minSizeVp,
        maxSide
      )
      this.clipL = left
      this.clipT = top
      this.clipR = left + side
      this.clipB = top + side
    } else {
      this.clipR = this.clamp(this.clipR + dx, this.clipL + this.minSizeVp, this.imageR)
      this.clipB = this.clamp(this.clipB + dy, this.clipT + this.minSizeVp, this.imageB)
    }
  }

  /** 竖直放正方形。 */
  private placeSquareVertical(left: number, right: number, side: number, keepCenterY: number): void {
    let top = keepCenterY - side / 2
    let bottom = top + side
    if (top < this.imageT) {
      top = this.imageT
      bottom = top + side
    }
    if (bottom > this.imageB) {
      bottom = this.imageB
      top = bottom - side
    }
    this.clipL = left
    this.clipR = right
    this.clipT = top
    this.clipB = bottom
  }

  /** 水平放正方形。 */
  private placeSquareHorizontal(top: number, bottom: number, side: number, keepCenterX: number): void {
    let left = keepCenterX - side / 2
    let right = left + side
    if (left < this.imageL) {
      left = this.imageL
      right = left + side
    }
    if (right > this.imageR) {
      right = this.imageR
      left = right - side
    }
    this.clipL = left
    this.clipR = right
    this.clipT = top
    this.clipB = bottom
  }

  /** 夹紧。 */
  private clamp(v: number, minV: number, maxV: number): number {
    return Math.min(Math.max(v, minV), maxV)
  }

  /** 回传归一化矩形。 */
  private emit(): void {
    const iw = Math.max(1, this.imageR - this.imageL)
    const ih = Math.max(1, this.imageB - this.imageT)
    this.onClipChange(new ZLClipStatus(
      (this.clipL - this.imageL) / iw,
      (this.clipT - this.imageT) / ih,
      (this.clipR - this.imageL) / iw,
      (this.clipB - this.imageT) / ih
    ))
  }
}
