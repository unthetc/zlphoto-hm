import { image } from '@kit.ImageKit'
import { DrawPath } from '../path/DrawPath'
import { MosaicPath } from '../path/MosaicPath'
import { ZLTextStickerState } from '../widget/ZLTextStickerState'
import { ZLTextStickerBake } from './ZLTextStickerBake'

/** 烘焙叠加层。 */
export class PixelBakeHelper {
  /** 在源图像素上叠向量层。 */
  static async bake(
    source: image.PixelMap,
    drawPaths: DrawPath[],
    mosaicPaths: MosaicPath[],
    mosaicBase: image.PixelMap | null,
    stickers: ZLTextStickerState[],
    contentScale: number = 1
  ): Promise<image.PixelMap | null> {
    try {
      const info = await source.getImageInfo()
      const w = info.size.width
      const h = info.size.height
      const buf = new ArrayBuffer(w * h * 4)
      await source.readPixelsToBuffer(buf)
      const pixels = new Uint8Array(buf)

      let mosaicPixels: Uint8Array | null = null
      if (mosaicBase != null && mosaicPaths.length > 0) {
        const mBuf = new ArrayBuffer(w * h * 4)
        await mosaicBase.readPixelsToBuffer(mBuf)
        mosaicPixels = new Uint8Array(mBuf)
      }

      if (mosaicPixels != null) {
        const mp = mosaicPixels
        for (let i = 0; i < mosaicPaths.length; i++) {
          stampBrush(pixels, mosaicPaths[i].getPoints(), mosaicPaths[i].strokeWidthPx, w, h,
            (o: number) => {
              pixels[o] = mp[o]
              pixels[o + 1] = mp[o + 1]
              pixels[o + 2] = mp[o + 2]
              pixels[o + 3] = mp[o + 3]
            })
        }
      }
      for (let i = 0; i < drawPaths.length; i++) {
        const p = drawPaths[i]
        stampBrush(pixels, p.getPoints(), p.strokeWidthPx, w, h, (o: number) => {
          blendDiskPixel(pixels, o, p.color)
        })
      }

      const out = await image.createPixelMap(buf, {
        size: { width: w, height: h },
        srcPixelFormat: image.PixelMapFormat.RGBA_8888,
        pixelFormat: image.PixelMapFormat.RGBA_8888
      })
      if (out != null && stickers.length > 0) {
        ZLTextStickerBake.drawOnto(out, stickers, w, h, contentScale)
      }
      return out
    } catch (_e) {
      return null
    }
  }
}

/** 归一化点。 */
interface NormPt {
  x: number
  y: number
}

/** 沿折线圆刷盖章。 */
function stampBrush(
  dest: Uint8Array,
  points: NormPt[],
  strokePx: number,
  w: number,
  h: number,
  paint: (offset: number) => void
): void {
  const radius = Math.max(1, Math.round(strokePx / 2))
  for (let i = 0; i < points.length; i++) {
    stampDiskWith(dest, Math.round(points[i].x * w), Math.round(points[i].y * h), radius, w, h, paint)
  }
  for (let i = 1; i < points.length; i++) {
    const ax = points[i - 1].x * w
    const ay = points[i - 1].y * h
    const bx = points[i].x * w
    const by = points[i].y * h
    const dist = Math.hypot(bx - ax, by - ay)
    const steps = Math.max(1, Math.ceil(dist / Math.max(1, radius * 0.6)))
    for (let s = 1; s < steps; s++) {
      const t = s / steps
      stampDiskWith(dest, Math.round(ax + (bx - ax) * t), Math.round(ay + (by - ay) * t), radius, w, h, paint)
    }
  }
}

/** 圆刷区域内逐像素回调。 */
function stampDiskWith(
  dest: Uint8Array,
  cx: number,
  cy: number,
  radius: number,
  w: number,
  h: number,
  paint: (offset: number) => void
): void {
  for (let dy = -radius; dy <= radius; dy++) {
    for (let dx = -radius; dx <= radius; dx++) {
      if (dx * dx + dy * dy > radius * radius) {
        continue
      }
      const x = cx + dx
      const y = cy + dy
      if (x < 0 || y < 0 || x >= w || y >= h) {
        continue
      }
      paint((y * w + x) * 4)
    }
  }
}

/** 半透明叠色到已有像素。 */
function blendDiskPixel(dest: Uint8Array, o: number, argb: number): void {
  let a = ((argb >>> 24) & 0xFF) / 255
  if (a <= 0) {
    a = 1
  }
  const r = (argb >>> 16) & 0xFF
  const g = (argb >>> 8) & 0xFF
  const b = argb & 0xFF
  dest[o] = Math.round(r * a + dest[o] * (1 - a))
  dest[o + 1] = Math.round(g * a + dest[o + 1] * (1 - a))
  dest[o + 2] = Math.round(b * a + dest[o + 2] * (1 - a))
  dest[o + 3] = 255
}
