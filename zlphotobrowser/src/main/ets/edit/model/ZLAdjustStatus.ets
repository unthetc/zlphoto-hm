/** 调色状态。 */
export class ZLAdjustStatus {
  brightness: number = 0
  contrast: number = 0
  saturation: number = 0

  /** 亮度/对比度/饱和度。 */
  constructor(brightness: number = 0, contrast: number = 0, saturation: number = 0) {
    this.brightness = brightness
    this.contrast = contrast
    this.saturation = saturation
  }

  /** 是否未调色。 */
  isIdentity(): boolean {
    return this.brightness === 0 && this.contrast === 0 && this.saturation === 0
  }

  /** 深拷贝。 */
  copy(): ZLAdjustStatus {
    return new ZLAdjustStatus(this.brightness, this.contrast, this.saturation)
  }

  /** 与另一态是否相等。 */
  equals(other: ZLAdjustStatus): boolean {
    return this.brightness === other.brightness &&
      this.contrast === other.contrast &&
      this.saturation === other.saturation
  }
}
