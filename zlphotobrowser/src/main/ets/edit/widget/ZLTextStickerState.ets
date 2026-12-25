/** 文字样式（T 按钮循环四态）。 */
export enum ZLTextStyle {
  NORMAL = 0,
  BG = 1,
  STROKE = 2,
  SHADOW = 3
}

/** 循环到下一样式。 */
export function zlTextStyleNext(style: number): number {
  if (style === ZLTextStyle.NORMAL) {
    return ZLTextStyle.BG
  }
  if (style === ZLTextStyle.BG) {
    return ZLTextStyle.STROKE
  }
  if (style === ZLTextStyle.STROKE) {
    return ZLTextStyle.SHADOW
  }
  return ZLTextStyle.NORMAL
}

/** 样式对应 T icon 资源。 */
export function zlTextStyleIcon(style: number): Resource {
  if (style === ZLTextStyle.BG) {
    return $r('app.media.zl_input_font_bg')
  }
  if (style === ZLTextStyle.STROKE) {
    return $r('app.media.zl_input_font_stroke')
  }
  if (style === ZLTextStyle.SHADOW) {
    return $r('app.media.zl_input_font_shadow')
  }
  return $r('app.media.zl_input_font')
}

/** 文字贴纸快照。 */
@Observed
export class ZLTextStickerState {
  id: number = 0
  text: string = ''
  color: number = 0xFFFFFFFF
  centerXNorm: number = 0.5
  centerYNorm: number = 0.5
  scale: number = 1
  style: number = ZLTextStyle.NORMAL

  /** 贴纸文案/色/样式快照。 */
  constructor(
    id: number,
    text: string,
    color: number,
    centerXNorm: number = 0.5,
    centerYNorm: number = 0.5,
    scale: number = 1,
    style: number = ZLTextStyle.NORMAL
  ) {
    this.id = id
    this.text = text
    this.color = color
    this.centerXNorm = centerXNorm
    this.centerYNorm = centerYNorm
    this.scale = scale
    this.style = style
  }

  /** 深拷贝。 */
  copy(): ZLTextStickerState {
    return new ZLTextStickerState(
      this.id,
      this.text,
      this.color,
      this.centerXNorm,
      this.centerYNorm,
      this.scale,
      this.style
    )
  }
}
