import { common2D, drawing } from '@kit.ArkGraphics2D'
import { image } from '@kit.ImageKit'
import { ZLEditChrome } from '../ui/ZLEditChrome'
import { zlContrastArgb } from './ZLColorUtil'
import { ZLTextStickerState, ZLTextStyle } from '../widget/ZLTextStickerState'

/** 烘焙文字贴纸。 */
export class ZLTextStickerBake {
  /** 就地绘制 stickers。 */
  static drawOnto(
    pixelMap: image.PixelMap,
    stickers: ZLTextStickerState[],
    imgW: number,
    imgH: number,
    contentScale: number
  ): void {
    if (stickers.length === 0) {
      return
    }
    const scale = Math.max(0.05, contentScale)
    const canvas = new drawing.Canvas(pixelMap)
    for (let i = 0; i < stickers.length; i++) {
      ZLTextStickerBake.drawOne(canvas, stickers[i], imgW, imgH, scale)
    }
  }

  /** 绘单枚贴纸。 */
  private static drawOne(
    canvas: drawing.Canvas,
    s: ZLTextStickerState,
    imgW: number,
    imgH: number,
    contentScale: number
  ): void {
    const fontPx = Math.max(14, Math.round(ZLEditChrome.TEXT_FONT_VP * s.scale / contentScale))
    const font = new drawing.Font()
    font.setSize(fontPx)
    const lines = s.text.split('\n')
    const lineW: number[] = []
    let maxW = 0
    for (let i = 0; i < lines.length; i++) {
      const w = font.measureText(lines[i], drawing.TextEncoding.TEXT_ENCODING_UTF8)
      lineW.push(w)
      if (w > maxW) {
        maxW = w
      }
    }
    const isBg = s.style === ZLTextStyle.BG
    const padH = isBg
      ? Math.max(4, Math.round(ZLEditChrome.TEXT_BG_PAD_H * s.scale / contentScale))
      : Math.max(4, Math.round(fontPx * 0.2))
    const padV = isBg
      ? Math.max(3, Math.round(ZLEditChrome.TEXT_BG_PAD_V * s.scale / contentScale))
      : padH
    const lineH = isBg ? Math.round(fontPx * 0.9) : Math.round(fontPx * ZLEditChrome.TEXT_LINE_HEIGHT)
    const blockH = Math.max(lineH, lines.length * lineH)
    const cx = s.centerXNorm * imgW
    const cy = s.centerYNorm * imgH
    const rw = maxW + padH * 2
    const rh = blockH + padV * 2

    if (isBg) {
      const brush = new drawing.Brush()
      brush.setColor(argbToColor(s.color))
      canvas.attachBrush(brush)
      const r = Math.min(10 * s.scale / contentScale, rw / 2, rh / 2)
      const rect: common2D.Rect = {
        left: cx - rw / 2,
        top: cy - rh / 2,
        right: cx + rw / 2,
        bottom: cy + rh / 2
      }
      canvas.drawRoundRect(new drawing.RoundRect(rect, r, r))
      canvas.detachBrush()
    }

    const fg = isBg ? zlContrastArgb(s.color) : s.color
    const textBrush = new drawing.Brush()
    textBrush.setColor(argbToColor(fg))
    canvas.attachBrush(textBrush)
    const topY = cy - blockH / 2 + lineH * 0.75
    for (let i = 0; i < lines.length; i++) {
      const blob = drawing.TextBlob.makeFromString(
        lines[i], font, drawing.TextEncoding.TEXT_ENCODING_UTF8)
      if (blob != null) {
        canvas.drawTextBlob(blob, cx - lineW[i] / 2, topY + i * lineH)
      }
    }
    canvas.detachBrush()
  }
}

/** ARGB → common2D.Color。 */
function argbToColor(argb: number): common2D.Color {
  let a = (argb >>> 24) & 0xFF
  if (a === 0) {
    a = 255
  }
  return {
    alpha: a,
    red: (argb >>> 16) & 0xFF,
    green: (argb >>> 8) & 0xFF,
    blue: argb & 0xFF
  }
}
