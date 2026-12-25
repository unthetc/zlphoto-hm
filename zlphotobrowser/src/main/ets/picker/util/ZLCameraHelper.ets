import { common } from '@kit.AbilityKit'
import { camera, cameraPicker } from '@kit.CameraKit'

/** 系统相机拍摄结果。 */
export class ZLCaptureResult {
  uri: string = ''
  isVideo: boolean = false

  /** 拍摄结果。 */
  constructor(uri: string, isVideo: boolean) {
    this.uri = uri
    this.isVideo = isVideo
  }
}

/** 系统相机入口。 */
export class ZLCameraHelper {
  /** 打开系统相机。 */
  static async capture(
    ctx: common.Context,
    allowImage: boolean,
    allowVideo: boolean
  ): Promise<ZLCaptureResult | null> {
    try {
      const types: cameraPicker.PickerMediaType[] = []
      if (allowImage) {
        types.push(cameraPicker.PickerMediaType.PHOTO)
      }
      if (allowVideo && !allowImage) {
        types.push(cameraPicker.PickerMediaType.VIDEO)
      }
      if (types.length === 0) {
        types.push(cameraPicker.PickerMediaType.PHOTO)
      }
      const profile: cameraPicker.PickerProfile = {
        cameraPosition: camera.CameraPosition.CAMERA_POSITION_BACK
      }
      const result = await cameraPicker.pick(ctx, types, profile)
      const uri = (result?.resultUri ?? '').trim()
      if (uri.length === 0) {
        return null
      }
      const isVideo = result.mediaType === cameraPicker.PickerMediaType.VIDEO
      return new ZLCaptureResult(uri, isVideo)
    } catch (_e) {
      return null
    }
  }
}
