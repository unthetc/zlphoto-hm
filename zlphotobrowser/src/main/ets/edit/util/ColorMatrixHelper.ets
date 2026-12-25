import { image } from '@kit.ImageKit'
import { ZLAdjustStatus } from '../model/ZLAdjustStatus'

/** 5×4 色矩阵。 */
export class ColorMatrix44 {
  values: number[] = ColorMatrix44.identityValues()

  /** 单位矩阵。 */
  static identity(): ColorMatrix44 {
    return new ColorMatrix44()
  }

  /** 单位矩阵 20 元。 */
  static identityValues(): number[] {
    return [
      1, 0, 0, 0, 0,
      0, 1, 0, 0, 0,
      0, 0, 1, 0, 0,
      0, 0, 0, 1, 0
    ]
  }

  /** 由 20 元数组构造。 */
  static fromArray(arr: number[]): ColorMatrix44 {
    const m = new ColorMatrix44()
    for (let i = 0; i < 20 && i < arr.length; i++) {
      m.values[i] = arr[i]
    }
    return m
  }

  /** 饱和度矩阵。 */
  static saturation(s: number): ColorMatrix44 {
    const invSat = 1 - s
    const R = 0.213 * invSat
    const G = 0.715 * invSat
    const B = 0.072 * invSat
    return ColorMatrix44.fromArray([
      R + s, G, B, 0, 0,
      R, G + s, B, 0, 0,
      R, G, B + s, 0, 0,
      0, 0, 0, 1, 0
    ])
  }

  /** 后乘色矩阵。 */
  postConcat(other: ColorMatrix44): void {
    const a = this.values
    const b = other.values
    const out: number[] = new Array<number>(20)
    for (let row = 0; row < 4; row++) {
      const i = row * 5
      for (let col = 0; col < 5; col++) {
        out[i + col] =
          a[i] * b[col] +
          a[i + 1] * b[5 + col] +
          a[i + 2] * b[10 + col] +
          a[i + 3] * b[15 + col] +
          (col === 4 ? a[i + 4] : 0)
      }
    }
    this.values = out
  }

  /** 对像素应用矩阵。 */
  applyPixel(r: number, g: number, b: number, a: number): number[] {
    const m = this.values
    const nr = m[0] * r + m[1] * g + m[2] * b + m[3] * a + m[4]
    const ng = m[5] * r + m[6] * g + m[7] * b + m[8] * a + m[9]
    const nb = m[10] * r + m[11] * g + m[12] * b + m[13] * a + m[14]
    const na = m[15] * r + m[16] * g + m[17] * b + m[18] * a + m[19]
    return [clampByte(nr), clampByte(ng), clampByte(nb), clampByte(na)]
  }
}

/** 调色→色矩阵。 */
export class ColorMatrixHelper {
  /** 调色参数范围。 */
  static fromAdjust(status: ZLAdjustStatus): ColorMatrix44 {
    const b = status.brightness * 255
    const c = 1 + status.contrast
    const translate = (-0.5 * c + 0.5) * 255 + b
    const contrastMatrix = ColorMatrix44.fromArray([
      c, 0, 0, 0, translate,
      0, c, 0, 0, translate,
      0, 0, c, 0, translate,
      0, 0, 0, 1, 0
    ])
    const sat = ColorMatrix44.saturation(Math.max(0, 1 + status.saturation))
    sat.postConcat(contrastMatrix)
    return sat
  }

  /** 矩阵偏移归一化。 */
  static toDrawingFilterValues(matrix: ColorMatrix44): number[] {
    const src = matrix.values
    const out: number[] = src.slice()
    out[4] = src[4] / 255
    out[9] = src[9] / 255
    out[14] = src[14] / 255
    out[19] = src[19] / 255
    return out
  }

  /** 合成两个色矩阵。 */
  static concat(first: ColorMatrix44, second: ColorMatrix44): ColorMatrix44 {
    const m = ColorMatrix44.fromArray(second.values.slice())
    m.postConcat(first)
    return m
  }

  /** 深拷贝矩阵。 */
  static copy(matrix: ColorMatrix44): ColorMatrix44 {
    return ColorMatrix44.fromArray(matrix.values.slice())
  }

  /** 写入色矩阵。 */
  static async applyToPixelMap(
    source: image.PixelMap,
    matrix: ColorMatrix44 | null
  ): Promise<image.PixelMap | null> {
    try {
      const info = await source.getImageInfo()
      const w = info.size.width
      const h = info.size.height
      const buf = new ArrayBuffer(w * h * 4)
      await source.readPixelsToBuffer(buf)
      if (matrix !== null) {
        const pixels = new Uint8Array(buf)
        const n = w * h
        for (let i = 0; i < n; i++) {
          const o = i * 4
          const out: number[] = matrix.applyPixel(pixels[o], pixels[o + 1], pixels[o + 2], pixels[o + 3])
          pixels[o] = out[0]
          pixels[o + 1] = out[1]
          pixels[o + 2] = out[2]
          pixels[o + 3] = out[3]
        }
      }
      return await image.createPixelMap(buf, {
        size: { width: w, height: h },
        srcPixelFormat: image.PixelMapFormat.RGBA_8888,
        pixelFormat: image.PixelMapFormat.RGBA_8888
      })
    } catch (_e) {
      return null
    }
  }
}

/** 浮点钳到字节。 */
function clampByte(v: number): number {
  if (v < 0) {
    return 0
  }
  if (v > 255) {
    return 255
  }
  return Math.round(v)
}
