import { image } from '@kit.ImageKit'
import { fileIo as fs } from '@kit.CoreFileKit'

/** 合成图写沙箱 JPEG。 */
export class EditExportHelper {
  /** 写出 JPEG。 */
  static async writeSandboxJpeg(
    pixelMap: image.PixelMap,
    quality: number = 92,
    filesDirHint?: string
  ): Promise<string | null> {
    let packer: image.ImagePacker | null = null
    try {
      packer = image.createImagePacker()
      const packed: ArrayBuffer = await packer.packToData(pixelMap, {
        format: 'image/jpeg',
        quality: quality
      })
      if (packed === null || packed.byteLength === 0) {
        return null
      }
      const baseDir = resolveFilesDir(filesDirHint)
      const dir = `${baseDir}/zl_edit`
      ensureDir(dir)
      const outPath = `${dir}/edit_${Date.now()}.jpg`
      const file = fs.openSync(outPath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC)
      try {
        fs.writeSync(file.fd, packed)
      } finally {
        fs.closeSync(file)
      }
      return outPath.startsWith('file://') ? outPath : `file://${outPath}`
    } catch (_e) {
      return null
    } finally {
      // ImagePacker 无统一 release。
      packer = null
    }
  }
}

/** 解析可写目录。 */
function resolveFilesDir(hint?: string): string {
  if (hint !== undefined && hint !== null && hint.length > 0) {
    return hint
  }
  try {
    const ctx = getContext()
    if (ctx !== undefined && ctx !== null) {
      const files = (ctx as ContextFiles).filesDir
      if (files !== undefined && files.length > 0) {
        return files
      }
      const cache = (ctx as ContextFiles).cacheDir
      if (cache !== undefined && cache.length > 0) {
        return cache
      }
    }
  } catch (_e) {
  }
  return '/data/storage/el2/base/haps/entry/files'
}

/** Context 目录字段最小形状。 */
interface ContextFiles {
  filesDir?: string
  cacheDir?: string
}

/** 确保目录存在。 */
function ensureDir(dir: string): void {
  try {
    if (!fs.accessSync(dir)) {
      fs.mkdirSync(dir, true)
    }
  } catch (_e) {
    try {
      fs.mkdirSync(dir, true)
    } catch (_e2) {
    }
  }
}
