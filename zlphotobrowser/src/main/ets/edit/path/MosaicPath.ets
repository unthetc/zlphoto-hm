import { DrawPoint } from './DrawPath'

/** 马赛克笔刷路径。 */
export class MosaicPath {
  strokeWidthPx: number = 28
  imageWidth: number = 1
  imageHeight: number = 1
  private points: DrawPoint[] = []

  /** 以图像像素坐标起点创建笔画。 */
  constructor(strokeWidthPx: number, startX: number, startY: number, imageWidth: number, imageHeight: number) {
    this.strokeWidthPx = strokeWidthPx
    this.imageWidth = Math.max(1, imageWidth)
    this.imageHeight = Math.max(1, imageHeight)
    this.points.push(new DrawPoint(startX / this.imageWidth, startY / this.imageHeight))
  }

  /** 追加触摸点（图像像素坐标）。 */
  addPoint(x: number, y: number): void {
    const nx = clamp01(x / this.imageWidth)
    const ny = clamp01(y / this.imageHeight)
    const last = this.points[this.points.length - 1]
    const minDist = Math.max(1.5, this.strokeWidthPx * 0.2)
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
