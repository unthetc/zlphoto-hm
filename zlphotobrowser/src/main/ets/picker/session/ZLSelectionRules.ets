import { ZLPhotoConfiguration } from '../../config/ZLPhotoConfiguration'
import { ZLMediaItem } from '../../model/ZLMediaItem'
import { ZLSelectionDenyReason } from './ZLSelectionDenyReason'

/** 选中规则。 */
export class ZLSelectionRules {
  /** 是否 GIF。 */
  static isGif(uri: string, mimeType: string = ''): boolean {
    const mime = (mimeType ?? '').toLowerCase()
    if (mime.indexOf('gif') >= 0) {
      return true
    }
    const u = (uri ?? '').toLowerCase()
    return u.endsWith('.gif') || u.indexOf('.gif?') >= 0 || u.indexOf('image/gif') >= 0
  }

  /** 已选视频条数。 */
  static videoCount(selected: ZLMediaItem[]): number {
    let n = 0
    for (let i = 0; i < selected.length; i++) {
      if (selected[i].isVideo) {
        n++
      }
    }
    return n
  }

  /** 加选拒绝原因。 */
  static denyReason(
    config: ZLPhotoConfiguration,
    selected: ZLMediaItem[],
    candidate: ZLMediaItem
  ): ZLSelectionDenyReason {
    if (selected.length >= config.maxSelectCount) {
      return ZLSelectionDenyReason.LIMIT
    }
    if (!config.allowSelectGif && ZLSelectionRules.isGif(candidate.uri, candidate.mimeType)) {
      return ZLSelectionDenyReason.GIF
    }
    if (config.mutualExclusionImageVideo && selected.length > 0) {
      if (selected[0].isVideo !== candidate.isVideo) {
        return ZLSelectionDenyReason.MUTUAL_EXCLUSION
      }
    }
    if (candidate.isVideo && ZLSelectionRules.videoCount(selected) >= config.maxVideoSelectCount) {
      return ZLSelectionDenyReason.VIDEO_COUNT
    }
    if (!ZLSelectionRules.canSelectVideoDuration(config, candidate)) {
      return ZLSelectionDenyReason.VIDEO_DURATION
    }
    return ZLSelectionDenyReason.NONE
  }

  /** 视频时长是否可加选。 */
  static canSelectVideoDuration(config: ZLPhotoConfiguration, item: ZLMediaItem): boolean {
    const maxSec = config.maxSelectVideoDurationSec
    if (!item.isVideo || maxSec <= 0) {
      return true
    }
    if (item.durationMs <= 0) {
      return true
    }
    return item.durationMs <= maxSec * 1000
  }

  /** deny 对应 Toast。 */
  static formatDenyMessage(
    reason: ZLSelectionDenyReason,
    config: ZLPhotoConfiguration,
    resolveString: (name: string) => string
  ): string {
    if (reason === ZLSelectionDenyReason.LIMIT) {
      const n = config.maxSelectCount
      return ZLSelectionRules.fillNum(
        resolveString('zl_select_limit'),
        `You can select up to ${n} items`,
        n
      )
    }
    if (reason === ZLSelectionDenyReason.VIDEO_DURATION) {
      const n = config.maxSelectVideoDurationSec
      return ZLSelectionRules.fillNum(
        resolveString('zl_select_video_duration'),
        `Videos longer than ${n} seconds cannot be selected`,
        n
      )
    }
    if (reason === ZLSelectionDenyReason.VIDEO_COUNT) {
      const n = config.maxVideoSelectCount
      return ZLSelectionRules.fillNum(
        resolveString('zl_select_video_count'),
        `You can select up to ${n} video(s)`,
        n
      )
    }
    if (reason === ZLSelectionDenyReason.GIF) {
      const raw = resolveString('zl_select_gif_disabled')
      return raw.length > 0 ? raw : 'GIF cannot be selected'
    }
    const raw = resolveString('zl_select_mutual_exclusion')
    return raw.length > 0 ? raw : 'Images and videos cannot be selected together'
  }

  /** 替换 %d / %1$d。 */
  private static fillNum(raw: string, fallback: string, n: number): string {
    const base = raw.length > 0 ? raw : fallback
    return base.replace('%d', `${n}`).replace('%1$d', `${n}`)
  }
}
