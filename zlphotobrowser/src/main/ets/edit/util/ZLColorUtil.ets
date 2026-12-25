/** ARGB 色工具。 */

/** ARGB 转 CSS rgba。 */
export function zlColorCss(argb: number): string {
  const a = ((argb >>> 24) & 0xFF) / 255
  const r = (argb >>> 16) & 0xFF
  const g = (argb >>> 8) & 0xFF
  const b = argb & 0xFF
  return `rgba(${r},${g},${b},${a})`
}

/** 对比字色。 */
export function zlContrastCss(argb: number): string {
  return zlColorCss(zlContrastArgb(argb))
}

/** 对比字色。 */
export function zlContrastArgb(argb: number): number {
  const r = (argb >>> 16) & 0xFF
  const g = (argb >>> 8) & 0xFF
  const b = argb & 0xFF
  const lum = 0.299 * r + 0.587 * g + 0.114 * b
  return lum > 160 ? 0xFF000000 : 0xFFFFFFFF
}

/** 描边外圈：基色压暗。 */
export function zlDimCss(argb: number): string {
  const r = Math.round(((argb >>> 16) & 0xFF) * 0.55)
  const g = Math.round(((argb >>> 8) & 0xFF) * 0.55)
  const b = Math.round((argb & 0xFF) * 0.55)
  return `rgba(${r},${g},${b},1)`
}

/** 描边内填：近黑改白，否则同色。 */
export function zlStrokeFillCss(argb: number): string {
  const r = (argb >>> 16) & 0xFF
  const g = (argb >>> 8) & 0xFF
  const b = argb & 0xFF
  if (r < 30 && g < 30 && b < 30) {
    return 'rgba(255,255,255,1)'
  }
  return zlColorCss(argb)
}
