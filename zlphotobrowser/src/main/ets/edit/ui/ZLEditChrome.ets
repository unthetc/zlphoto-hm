import { ZLPhotoUIConfiguration } from '../../config/ZLPhotoUIConfiguration'

/** 图编/预览尺寸与色值。 */
export class ZLEditChrome {
  /** 默认强调色。 */
  static readonly ACCENT: string = ZLPhotoUIConfiguration.DEFAULT_THEME_COLOR
  /** 底栏实底。 */
  static readonly BOTTOM_BAR_BG: string = '#FF000000'
  static readonly SECONDARY_BG: string = '#1A1A1A'

  /** 顶栏内容高度（不含状态栏）。 */
  static readonly TOP_BAR_H: number = 52
  /** 底栏内容区高度（不含安全区）。 */
  static readonly BOTTOM_BAR_H: number = 56
  /** 顶浮层渐变高度。 */
  static readonly TOP_SHADOW_H: number = 150
  /** 底浮层渐变预留。 */
  static readonly BOTTOM_FADE_H: number = 40
  /** 状态栏默认高度。 */
  static readonly TOP_SAFE_FALLBACK: number = 44
  /** 底部手势条默认高度。 */
  static readonly BOTTOM_SAFE: number = 28

  /** 工具触控格（含 padding）。 */
  static readonly TOOL_CELL: number = 44
  /** 工具图标边长。 */
  static readonly TOOL_ICON: number = 34
  /** undo/redo 触控格。 */
  static readonly UNDO_CELL: number = 44
  /** 裁剪页按钮边长。 */
  static readonly CLIP_ICON: number = 32
  /** 裁剪页图标触控格。 */
  static readonly CLIP_HIT: number = 48

  /** 完成钮尺寸。 */
  static readonly DONE_H: number = 36
  static readonly DONE_MIN_W: number = 72
  static readonly DONE_RADIUS: number = 18
  static readonly DONE_FONT: number = 16

  /** 色点尺寸。 */
  static readonly DOT_FILL: number = 22
  static readonly DOT_RING: number = 26
  static readonly DOT_RING_ON: number = 30
  static readonly DOT_CELL: number = 40

  /** 滤镜缩略。 */
  static readonly FILTER_THUMB: number = 56

  /** 涂鸦屏上线宽（vp）。 */
  static readonly DRAW_STROKE_VP: number = 7
  /** 文字贴纸基准字号（vp）。 */
  static readonly TEXT_FONT_VP: number = 32
  /** 色底最小宽度。 */
  static readonly TEXT_BG_MIN_W: number = 48
  /** 色底内边距。 */
  static readonly TEXT_BG_PAD_H: number = 10
  static readonly TEXT_BG_PAD_V: number = 8
  /** 行高相对字号倍数（非色底）。 */
  static readonly TEXT_LINE_HEIGHT: number = 1.25

  /** 贴纸删除区尺寸。 */
  static readonly ASHBIN_W: number = 160
  static readonly ASHBIN_H: number = 80
  static readonly ASHBIN_MARGIN_BOTTOM: number = 40
  static readonly ASHBIN_RADIUS: number = 15
}
