/** 归一化路径点。 */
export class DrawPoint {
  x: number = 0
  y: number = 0

  /** 路径点。 */
  constructor(x: number, y: number) {
    this.x = x
    this.y = y
  }
}

/** 涂鸦路径。 */
export class DrawPath {
  color: number = 0xFFF95051
  /** 图像像素线宽（导出烘焙用）。 */
  strokeWidthPx: number = 6
  imageWidth: number = 1
  imageHeight: number = 1
  private points: DrawPoint[] = []

  /** 以图像像素坐标起点创建笔画。 */
  constructor(
    color: number,
    strokeWidthPx: number,
    startX: number,
    startY: number,
    imageWidth: number,
    imageHeight: number
  ) {
    this.color = color
    this.strokeWidthPx = Math.max(2, strokeWidthPx)
    this.imageWidth = Math.max(1, imageWidth)
    this.imageHeight = Math.max(1, imageHeight)
    this.points.push(new DrawPoint(startX / this.imageWidth, startY / this.imageHeight))
  }

  /** 追加触摸点（图像像素）。 */
  addPoint(x: number, y: number): void {
    const nx = clamp01(x / this.imageWidth)
    const ny = clamp01(y / this.imageHeight)
    const last = this.points[this.points.length - 1]
    const minDist = Math.max(1.2, this.strokeWidthPx * 0.25)
    const dist = Math.hypot(nx - last.x, ny - last.y) * this.imageWidth
    if (dist < minDist) {
      return
    }
    this.points.push(new DrawPoint(nx, ny))
  }

  /** 结束笔画。 */
  finish(): void {
  }

  /** 归一化点列表。 */
  getPoints(): DrawPoint[] {
    return this.points.slice()
  }

  /** 橡皮命中（图像像素坐标）。 */
  hitTest(x: number, y: number, extraRadius: number): boolean {
    const nx = x / this.imageWidth
    const ny = y / this.imageHeight
    const threshold = (this.strokeWidthPx / 2 + extraRadius) / this.imageWidth
    for (let i = 0; i < this.points.length; i++) {
      const p = this.points[i]
      if (Math.hypot(p.x - nx, p.y - ny) <= threshold) {
        return true
      }
    }
    for (let i = 1; i < this.points.length; i++) {
      const a = this.points[i - 1]
      const b = this.points[i]
      for (let s = 0; s <= 8; s++) {
        const t = s / 8
        const px = a.x + (b.x - a.x) * t
        const py = a.y + (b.y - a.y) * t
        if (Math.hypot(px - nx, py - ny) <= threshold) {
          return true
        }
      }
    }
    return false
  }

  /** 屏幕坐标描边。 */
  strokeOnScreen(
    ctx: CanvasRenderingContext2D,
    originX: number,
    originY: number,
    scale: number
  ): void {
    if (this.points.length === 0) {
      return
    }
    const s = Math.max(0.001, scale)
    const w = this.imageWidth
    const h = this.imageHeight
    ctx.save()
    ctx.strokeStyle = argbToCss(this.color)
    ctx.lineWidth = Math.max(2, this.strokeWidthPx * s)
    ctx.lineCap = 'round'
    ctx.lineJoin = 'round'
    ctx.beginPath()
    const x0 = originX + this.points[0].x * w * s
    const y0 = originY + this.points[0].y * h * s
    ctx.moveTo(x0, y0)
    if (this.points.length === 1) {
      ctx.lineTo(x0 + 0.5, y0)
    } else {
      for (let i = 1; i < this.points.length; i++) {
        ctx.lineTo(
          originX + this.points[i].x * w * s,
          originY + this.points[i].y * h * s
        )
      }
    }
    ctx.stroke()
    ctx.restore()
  }
}

/** 钳到 [0,1]。 */
function clamp01(v: number): number {
  if (v < 0) {
    return 0
  }
  if (v > 1) {
    return 1
  }
  return v
}

/** ARGB 转 CSS 颜色。 */
function argbToCss(argb: number): string {
  let a = ((argb >>> 24) & 0xFF) / 255
  if (a <= 0) {
    a = 1
  }
  const r = (argb >>> 16) & 0xFF
  const g = (argb >>> 8) & 0xFF
  const b = argb & 0xFF
  return `rgba(${r},${g},${b},${a})`
}
