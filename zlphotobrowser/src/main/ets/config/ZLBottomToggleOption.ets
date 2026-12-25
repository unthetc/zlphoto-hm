/** 相册底栏勾选项。 */
export class ZLBottomToggleOption {
  /** 勾选项文案。 */
  title: string = ''
  /** 已选数 ≥ 该值时显示。 */
  minSelectCount: number = 1
  /** 当前是否勾选。 */
  checked: boolean = true

  /** 构造勾选项。 */
  constructor(title: string, minSelectCount: number = 1, checked: boolean = true) {
    this.title = title
    this.minSelectCount = Math.max(1, minSelectCount)
    this.checked = checked
  }
}
