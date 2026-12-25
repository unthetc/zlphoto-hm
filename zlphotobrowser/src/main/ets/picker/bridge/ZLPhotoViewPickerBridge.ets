import { photoAccessHelper } from '@kit.MediaLibraryKit'
import { ZLPhotoConfiguration } from '../../config/ZLPhotoConfiguration'

/** 系统选图桥接。 */
export class ZLPhotoViewPickerBridge {
  /** 拉起系统选图。 */
  static async selectUris(config: ZLPhotoConfiguration): Promise<string[]> {
    const opts = new photoAccessHelper.PhotoSelectOptions()
    opts.MIMEType = ZLPhotoViewPickerBridge.resolveMimeType(config)
    opts.maxSelectNumber = Math.max(1, config.maxSelectCount)
    opts.isPhotoTakingSupported = config.allowTakePhoto
    try {
      const picker = new photoAccessHelper.PhotoViewPicker()
      const result = await picker.select(opts)
      if (result == null || result.photoUris == null) {
        return []
      }
      return result.photoUris
    } catch (_e) {
      // 用户取消或系统拒绝
      return []
    }
  }

  /** 解析系统选图类型。 */
  static resolveMimeType(config: ZLPhotoConfiguration): photoAccessHelper.PhotoViewMIMETypes {
    const allowImage = config.allowImage
    const allowVideo = config.allowVideo
    if (allowVideo && !allowImage) {
      return photoAccessHelper.PhotoViewMIMETypes.VIDEO_TYPE
    }
    if (allowImage && !allowVideo) {
      return photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE
    }
    // 系统混选类型。
    return photoAccessHelper.PhotoViewMIMETypes.IMAGE_VIDEO_TYPE
  }
}
