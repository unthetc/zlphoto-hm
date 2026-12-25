/** 选图/预览品牌 UI。 */
export class ZLPhotoUIConfiguration {
  /** 强调色。 */
  themeColor: string = ZLPhotoUIConfiguration.DEFAULT_THEME_COLOR
  /** 角标内序号文字色。 */
  indexLabelTextColor: string = '#FFFFFFFF'
  /** 选中角标是否显示序号。 */
  showIndexOnSelectBtn: boolean = true

  /** 默认主题色 #07C160。 */
  static readonly DEFAULT_THEME_COLOR: string = '#FF07C160'

  /** 默认 UI。 */
  static default(): ZLPhotoUIConfiguration {
    return new ZLPhotoUIConfiguration()
  }
}
