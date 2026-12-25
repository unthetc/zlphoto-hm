import { image } from '@kit.ImageKit'
import { runPixelateTask } from './PixelateTask'

/** 整图像素化（马赛克底图）。 */
export class PixelateHelper {
  /** blockSize 为像素块边长。 */
  static async pixelate(source: image.PixelMap, blockSize: number = 24): Promise<image.PixelMap | null> {
    try {
      const info = await source.getImageInfo()
      const w = info.size.width
      const h = info.size.height
      if (w <= 0 || h <= 0) {
        return null
      }
      const block = Math.max(4, blockSize)
      const srcBuf = new ArrayBuffer(w * h * 4)
      await source.readPixelsToBuffer(srcBuf)
      const outBuf = await runPixelateTask(srcBuf, w, h, block)
      if (outBuf == null) {
        return null
      }
      return await image.createPixelMap(outBuf, {
        size: { width: w, height: h },
        srcPixelFormat: image.PixelMapFormat.RGBA_8888,
        pixelFormat: image.PixelMapFormat.RGBA_8888
      })
    } catch (_e) {
      return null
    }
  }
}
