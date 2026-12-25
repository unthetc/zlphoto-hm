import { ZLPhotoUIConfiguration } from './ZLPhotoUIConfiguration'

/** 底栏可展示的编辑工具。 */
export enum ZLEditTool {
  DRAW = 0,
  CLIP = 1,
  TEXT = 2,
  MOSAIC = 3,
  FILTER = 4,
  ADJUST = 5
}

/** 图编配置。 */
export class ZLEditImageConfiguration {
  tools: ZLEditTool[] = ZLEditImageConfiguration.allTools()
  forceSquareClip: boolean = false
  /** 仅裁剪工具时进页直开裁剪。 */
  showClipDirectlyIfOnlyHasClipTool: boolean = false
  /** ARGB 色板。 */
  defaultColors: number[] = ZLEditImageConfiguration.DEFAULT_COLORS
  defaultDrawColor: number = 0xFFF95051
  /** 强调色（完成钮/滤镜选中）。 */
  accentColor: string = ZLPhotoUIConfiguration.DEFAULT_THEME_COLOR

  /** 全工具默认配置。 */
  static default(): ZLEditImageConfiguration {
    return new ZLEditImageConfiguration()
  }

  /** 头像裁剪配置。 */
  static avatar(): ZLEditImageConfiguration {
    const c = new ZLEditImageConfiguration()
    c.forceSquareClip = true
    c.showClipDirectlyIfOnlyHasClipTool = true
    c.tools = [ZLEditTool.CLIP]
    return c
  }

  /** 直开裁剪页。 */
  shouldOpenClipDirectly(): boolean {
    if (!this.showClipDirectlyIfOnlyHasClipTool) {
      return false
    }
    if (this.tools.length !== 1) {
      return false
    }
    return this.tools[0] === ZLEditTool.CLIP
  }

  /** P0 六工具。 */
  static allTools(): ZLEditTool[] {
    return [
      ZLEditTool.DRAW,
      ZLEditTool.CLIP,
      ZLEditTool.TEXT,
      ZLEditTool.MOSAIC,
      ZLEditTool.FILTER,
      ZLEditTool.ADJUST
    ]
  }

  /** 默认 11 色。 */
  static readonly DEFAULT_COLORS: number[] = [
    0xFFFFFFFF,
    0xFF000000,
    0xFFF95051,
    0xFFF89C3B,
    0xFFFFC300,
    0xFF91D300,
    0xFF00C15E,
    0xFF10ADFE,
    0xFF1084EC,
    0xFF6367F0,
    0xFF7F7F7F
  ]
}
