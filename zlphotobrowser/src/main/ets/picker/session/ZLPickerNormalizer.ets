import { ZLMediaItem } from '../../model/ZLMediaItem'
import { copyUriToSandbox } from '../../util/ZLSandboxCopy'

/** 选中 uri 归一。 */
export class ZLPickerNormalizer {
  /** 转换选中结果。 */
  static async normalize(uris: string[], preferVideo: boolean): Promise<ZLMediaItem[]> {
    const out: ZLMediaItem[] = []
    for (let i = 0; i < uris.length; i++) {
      const raw = (uris[i] ?? '').trim()
      if (raw.length === 0) {
        continue
      }
      const isVideo = preferVideo || ZLPickerNormalizer.guessIsVideo(raw)
      const hint = ZLPickerNormalizer.buildFileNameHint(raw, isVideo, i)
      const sandboxUri = await copyUriToSandbox(raw, hint)
      if (sandboxUri.length === 0) {
        continue
      }
      const mime = isVideo ? ZLPickerNormalizer.guessVideoMime(raw) : ZLPickerNormalizer.guessImageMime(raw)
      out.push(new ZLMediaItem(sandboxUri, mime, 0, 0, 0, isVideo))
    }
    return out
  }

  /** 按扩展名猜测是否视频。 */
  static guessIsVideo(uri: string): boolean {
    const lower = uri.toLowerCase()
    return lower.indexOf('.mp4') >= 0
      || lower.indexOf('.mov') >= 0
      || lower.indexOf('.m4v') >= 0
      || lower.indexOf('.webm') >= 0
      || lower.indexOf('.mkv') >= 0
      || lower.indexOf('/video') >= 0
  }

  /** 图片 MIME。 */
  static guessImageMime(uri: string): string {
    const lower = uri.toLowerCase()
    if (lower.indexOf('.png') >= 0) {
      return 'image/png'
    }
    if (lower.indexOf('.webp') >= 0) {
      return 'image/webp'
    }
    if (lower.indexOf('.gif') >= 0) {
      return 'image/gif'
    }
    if (lower.indexOf('.heic') >= 0 || lower.indexOf('.heif') >= 0) {
      return 'image/heic'
    }
    return 'image/jpeg'
  }

  /** 视频 MIME。 */
  static guessVideoMime(uri: string): string {
    const lower = uri.toLowerCase()
    if (lower.indexOf('.mov') >= 0) {
      return 'video/quicktime'
    }
    if (lower.indexOf('.webm') >= 0) {
      return 'video/webm'
    }
    return 'video/mp4'
  }

  /** 生成沙箱文件名提示。 */
  static buildFileNameHint(uri: string, isVideo: boolean, index: number): string {
    const slash = uri.lastIndexOf('/')
    const name = slash >= 0 ? uri.substring(slash + 1) : ''
    if (name.length > 0 && name.indexOf('.') >= 0) {
      return `zl_${Date.now()}_${index}_${name}`
    }
    return isVideo ? `zl_${Date.now()}_${index}.mp4` : `zl_${Date.now()}_${index}.jpg`
  }
}
