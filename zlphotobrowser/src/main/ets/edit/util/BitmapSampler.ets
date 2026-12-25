import { image } from '@kit.ImageKit'

/** 大图采样解码。 */
export class BitmapSampler {
  static readonly MAX_EDGE: number = 2048

  /** 按长边采样解码。 */
  static async decode(uri: string, maxEdge: number = BitmapSampler.MAX_EDGE): Promise<image.PixelMap | null> {
    const path = stripFileScheme(uri)
    let source: image.ImageSource | null = null
    try {
      source = image.createImageSource(path)
      if (source === null) {
        source = image.createImageSource(uri)
      }
      if (source === null) {
        return null
      }
      const info = await source.getImageInfo()
      const srcW = info.size.width
      const srcH = info.size.height
      if (srcW <= 0 || srcH <= 0) {
        return null
      }
      const dest = targetSize(srcW, srcH, maxEdge)
      return await source.createPixelMap({
        desiredSize: { width: dest.width, height: dest.height }
      })
    } catch (_e) {
      return null
    } finally {
      source = null
    }
  }

  /** 逆时针旋转。 */
  static async rotateLeft90(source: image.PixelMap): Promise<image.PixelMap | null> {
    try {
      const info = await source.getImageInfo()
      const w = info.size.width
      const h = info.size.height
      if (w <= 0 || h <= 0) {
        return null
      }
      const srcBuf = new ArrayBuffer(w * h * 4)
      await source.readPixelsToBuffer(srcBuf)
      const src = new Uint8Array(srcBuf)
      const nw = h
      const nh = w
      const outBuf = new ArrayBuffer(nw * nh * 4)
      const out = new Uint8Array(outBuf)
      for (let y = 0; y < h; y++) {
        for (let x = 0; x < w; x++) {
          const si = (y * w + x) * 4
          // (x,y) → (y, w-1-x)
          const dx = y
          const dy = w - 1 - x
          const di = (dy * nw + dx) * 4
          out[di] = src[si]
          out[di + 1] = src[si + 1]
          out[di + 2] = src[si + 2]
          out[di + 3] = src[si + 3]
        }
      }
      return await image.createPixelMap(outBuf, {
        size: { width: nw, height: nh },
        srcPixelFormat: image.PixelMapFormat.RGBA_8888,
        pixelFormat: image.PixelMapFormat.RGBA_8888
      })
    } catch (_e) {
      return null
    }
  }

  /** 按矩形裁剪。 */
  static async cropNormalized(
    source: image.PixelMap,
    left: number,
    top: number,
    right: number,
    bottom: number
  ): Promise<image.PixelMap | null> {
    try {
      const info = await source.getImageInfo()
      const w = info.size.width
      const h = info.size.height
      const l = clampInt(Math.round(left * w), 0, w - 1)
      const t = clampInt(Math.round(top * h), 0, h - 1)
      const r = clampInt(Math.round(right * w), l + 1, w)
      const b = clampInt(Math.round(bottom * h), t + 1, h)
      const cw = r - l
      const ch = b - t
      const srcBuf = new ArrayBuffer(w * h * 4)
      await source.readPixelsToBuffer(srcBuf)
      const src = new Uint8Array(srcBuf)
      const outBuf = new ArrayBuffer(cw * ch * 4)
      const out = new Uint8Array(outBuf)
      for (let y = 0; y < ch; y++) {
        for (let x = 0; x < cw; x++) {
          const si = ((t + y) * w + (l + x)) * 4
          const di = (y * cw + x) * 4
          out[di] = src[si]
          out[di + 1] = src[si + 1]
          out[di + 2] = src[si + 2]
          out[di + 3] = src[si + 3]
        }
      }
      return await image.createPixelMap(outBuf, {
        size: { width: cw, height: ch },
        srcPixelFormat: image.PixelMapFormat.RGBA_8888,
        pixelFormat: image.PixelMapFormat.RGBA_8888
      })
    } catch (_e) {
      return null
    }
  }
}

/** 尺寸目标。 */
class SizeWH {
  width: number = 1
  height: number = 1

  /** 初始化字段。 */
  constructor(width: number, height: number) {
    this.width = width
    this.height = height
  }
}

/** 等比缩到最长边上限。 */
function targetSize(srcW: number, srcH: number, maxEdge: number): SizeWH {
  const longest = Math.max(srcW, srcH)
  if (longest <= maxEdge || longest <= 0) {
    return new SizeWH(Math.max(1, srcW), Math.max(1, srcH))
  }
  const scale = maxEdge / longest
  return new SizeWH(Math.max(1, Math.round(srcW * scale)), Math.max(1, Math.round(srcH * scale)))
}

/** 去掉 file 前缀。 */
function stripFileScheme(uri: string): string {
  if (uri.startsWith('file://')) {
    return uri.substring('file://'.length)
  }
  return uri
}

/** 整型钳位。 */
function clampInt(v: number, min: number, max: number): number {
  if (v < min) {
    return min
  }
  if (v > max) {
    return max
  }
  return v
}
