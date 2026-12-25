/** 归一化裁剪框。 */
export class ZLClipStatus {
  left: number = 0
  top: number = 0
  right: number = 1
  bottom: number = 1

  /** 归一化裁剪矩形。 */
  constructor(left: number = 0, top: number = 0, right: number = 1, bottom: number = 1) {
    this.left = left
    this.top = top
    this.right = right
    this.bottom = bottom
  }

  /** 是否近似全图。 */
  isIdentity(): boolean {
    return this.left <= 0.001 && this.top <= 0.001 && this.right >= 0.999 && this.bottom >= 0.999
  }

  /** 深拷贝。 */
  copy(): ZLClipStatus {
    return new ZLClipStatus(this.left, this.top, this.right, this.bottom)
  }
}
