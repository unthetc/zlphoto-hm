import { ZLBottomToggleOption } from './ZLBottomToggleOption'
import { ZLEditImageConfiguration } from './ZLEditImageConfiguration'
import { ZLPhotoUIConfiguration } from './ZLPhotoUIConfiguration'

/** 选图/预览行为配置。 */
export class ZLPhotoConfiguration {
  maxSelectCount: number = 9
  allowImage: boolean = true
  allowVideo: boolean = true
  allowTakePhoto: boolean = true
  allowEdit: boolean = true
  /** 单选点缩略图进编辑。 */
  editAfterSelectThumbnailImage: boolean = false
  mutualExclusionImageVideo: boolean = true
  /** 视频最长秒数。 */
  maxSelectVideoDurationSec: number = ZLPhotoConfiguration.DEFAULT_MAX_VIDEO_DURATION_SEC
  /** 最多可选视频条数。 */
  maxVideoSelectCount: number = 1
  /** 允许选 GIF。 */
  allowSelectGif: boolean = true
  ui: ZLPhotoUIConfiguration = ZLPhotoUIConfiguration.default()
  editImageConfiguration: ZLEditImageConfiguration = ZLEditImageConfiguration.default()
  /** 底栏勾选项。 */
  bottomToggle: ZLBottomToggleOption | null = null

  static readonly DEFAULT_MAX_VIDEO_DURATION_SEC: number = 120

  /** 校验并写入字段。 */
  constructor(
    maxSelectCount: number = 9,
    allowImage: boolean = true,
    allowVideo: boolean = true,
    allowTakePhoto: boolean = true,
    allowEdit: boolean = true,
    mutualExclusionImageVideo: boolean = true,
    maxSelectVideoDurationSec: number = ZLPhotoConfiguration.DEFAULT_MAX_VIDEO_DURATION_SEC,
    ui: ZLPhotoUIConfiguration = ZLPhotoUIConfiguration.default(),
    editImageConfiguration: ZLEditImageConfiguration = ZLEditImageConfiguration.default(),
    maxVideoSelectCount: number = 1,
    allowSelectGif: boolean = true
  ) {
    this.maxSelectCount = Math.max(1, maxSelectCount)
    this.allowImage = allowImage
    this.allowVideo = allowVideo
    this.allowTakePhoto = allowTakePhoto
    this.allowEdit = allowEdit
    this.mutualExclusionImageVideo = mutualExclusionImageVideo
    this.maxSelectVideoDurationSec = maxSelectVideoDurationSec
    this.ui = ui
    this.editImageConfiguration = editImageConfiguration
    this.maxVideoSelectCount = Math.max(1, maxVideoSelectCount)
    this.allowSelectGif = allowSelectGif
    if (!this.allowImage && !this.allowVideo) {
      this.allowImage = true
    }
  }

  /** 仅图片多选。 */
  static images(maxSelectCount: number = 9, allowEdit: boolean = true): ZLPhotoConfiguration {
    return new ZLPhotoConfiguration(maxSelectCount, true, false, true, allowEdit, true)
  }

  /** 仅视频。 */
  static videos(maxSelectCount: number = 1): ZLPhotoConfiguration {
    const n = Math.max(1, maxSelectCount)
    return new ZLPhotoConfiguration(n, false, true, true, false, true,
      ZLPhotoConfiguration.DEFAULT_MAX_VIDEO_DURATION_SEC,
      ZLPhotoUIConfiguration.default(),
      ZLEditImageConfiguration.default(),
      n,
      false)
  }

  /** 图视频互斥。 */
  static imagesOrVideo(maxImages: number = 9, allowEdit: boolean = true): ZLPhotoConfiguration {
    return new ZLPhotoConfiguration(maxImages, true, true, true, allowEdit, true,
      ZLPhotoConfiguration.DEFAULT_MAX_VIDEO_DURATION_SEC,
      ZLPhotoUIConfiguration.default(),
      ZLEditImageConfiguration.default(),
      1,
      true)
  }

  /** 图视频混选。 */
  static mixed(maxSelectCount: number = 9, allowEdit: boolean = true): ZLPhotoConfiguration {
    const n = Math.max(1, maxSelectCount)
    return new ZLPhotoConfiguration(n, true, true, true, allowEdit, false,
      ZLPhotoConfiguration.DEFAULT_MAX_VIDEO_DURATION_SEC,
      ZLPhotoUIConfiguration.default(),
      ZLEditImageConfiguration.default(),
      n,
      true)
  }
}
