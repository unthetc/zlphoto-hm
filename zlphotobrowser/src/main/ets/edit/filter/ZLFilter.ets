import { image } from '@kit.ImageKit'
import { ColorMatrix44, ColorMatrixHelper } from '../util/ColorMatrixHelper'

/** 色矩阵滤镜。 */
export class ZLFilter {
  id: string = 'normal'
  /** 展示名资源键（HAR string）。 */
  nameResKey: string = 'zl_edit_filter_normal'
  private matrix: ColorMatrix44 | null = null

  /** 滤镜。 */
  constructor(id: string, nameResKey: string, matrix: ColorMatrix44 | null = null) {
    this.id = id
    this.nameResKey = nameResKey
    this.matrix = matrix
  }

  /** 是否原图滤镜。 */
  isNormal(): boolean {
    return this.matrix === null
  }

  /** 色矩阵。 */
  getMatrix(): ColorMatrix44 | null {
    return this.matrix
  }

  /** 对源图应用滤镜。 */
  async apply(source: image.PixelMap): Promise<image.PixelMap | null> {
    return ColorMatrixHelper.applyToPixelMap(source, this.matrix)
  }

  /** 原图占位。 */
  static readonly NORMAL: ZLFilter = new ZLFilter('normal', 'zl_edit_filter_normal', null)

  /** 内置滤镜列表。 */
  static defaults(): ZLFilter[] {
    return [
      ZLFilter.NORMAL,
      new ZLFilter('chrome', 'zl_edit_filter_chrome', chromeMatrix()),
      new ZLFilter('fade', 'zl_edit_filter_fade', fadeMatrix()),
      new ZLFilter('instant', 'zl_edit_filter_instant', ColorMatrix44.fromArray([
        1.2, 0.1, 0.1, 0, 10,
        0.05, 1.1, 0.05, 0, 5,
        0.05, 0.05, 0.9, 0, 0,
        0, 0, 0, 1, 0
      ])),
      new ZLFilter('process', 'zl_edit_filter_process', ColorMatrix44.fromArray([
        0.9, 0.1, 0.2, 0, 0,
        0.1, 1.0, 0.1, 0, 0,
        0.2, 0.1, 1.1, 0, 20,
        0, 0, 0, 1, 0
      ])),
      new ZLFilter('transfer', 'zl_edit_filter_transfer', transferMatrix()),
      new ZLFilter('sepia', 'zl_edit_filter_sepia', sepiaMatrix()),
      new ZLFilter('mono', 'zl_edit_filter_mono', ColorMatrix44.saturation(0))
    ]
  }

  /** 按 id 查找滤镜。 */
  static findById(id: string): ZLFilter {
    const all = ZLFilter.defaults()
    for (let i = 0; i < all.length; i++) {
      if (all[i].id === id) {
        return all[i]
      }
    }
    return ZLFilter.NORMAL
  }
}

/** 铬黄倾向矩阵。 */
function chromeMatrix(): ColorMatrix44 {
  return ColorMatrix44.fromArray([
    1.3, 0.1, -0.1, 0, -20,
    0, 1.2, 0.1, 0, -10,
    0, 0, 0.9, 0, 20,
    0, 0, 0, 1, 0
  ])
}

/** 褪色矩阵。 */
function fadeMatrix(): ColorMatrix44 {
  return ColorMatrix44.fromArray([
    0.9, 0.05, 0.05, 0, 20,
    0.05, 0.9, 0.05, 0, 20,
    0.05, 0.05, 0.9, 0, 20,
    0, 0, 0, 1, 0
  ])
}

/** 转印矩阵。 */
function transferMatrix(): ColorMatrix44 {
  return ColorMatrix44.fromArray([
    1.1, 0.2, 0, 0, 0,
    0.1, 1.0, 0.1, 0, 0,
    0, 0.1, 1.2, 0, 0,
    0, 0, 0, 1, 0
  ])
}

/** 褐偏矩阵。 */
function sepiaMatrix(): ColorMatrix44 {
  return ColorMatrix44.fromArray([
    0.393, 0.769, 0.189, 0, 0,
    0.349, 0.686, 0.168, 0, 0,
    0.272, 0.534, 0.131, 0, 0,
    0, 0, 0, 1, 0
  ])
}
