import { fileIo as fs } from '@kit.CoreFileKit'
import { common } from '@kit.AbilityKit'

/** 缓存的 Context。 */
let cachedContext: common.Context | null = null

/** 注入 Context。 */
export function setSandboxContext(ctx: common.Context): void {
  cachedContext = ctx
}

/** 取已注入 Context。 */
export function getSandboxContext(): common.Context | null {
  return cachedContext
}

/** 解析可用 Context。 */
function resolveContext(): common.Context {
  if (cachedContext != null) {
    return cachedContext
  }
  return getContext() as common.Context
}

/** 是否已是沙箱路径。 */
export function isZlSandboxUri(uri: string): boolean {
  const raw = (uri ?? '').trim()
  if (raw.length === 0) {
    return false
  }
  return raw.indexOf('/zlphotobrowser/') >= 0 || raw.indexOf('/zl_edit/') >= 0
}

/** 拷贝临时 uri 到沙箱。 */
export async function copyUriToSandbox(srcUri: string, fileNameHint?: string): Promise<string> {
  const raw = (srcUri ?? '').trim()
  if (raw.length === 0) {
    return ''
  }
  if (isZlSandboxUri(raw)) {
    return raw.startsWith('file://') ? raw : `file://${raw}`
  }
  const safeName = sanitizeFileName(fileNameHint ?? `zl_${Date.now()}`)
  const ctx = resolveContext()
  const destPath = `${ctx.filesDir}/zlphotobrowser/${safeName}`
  await ensureParentDir(destPath)

  const candidates: string[] = [raw]
  if (!raw.startsWith('file://')) {
    candidates.push(`file://${raw}`)
  }
  const stripped = raw.startsWith('file://') ? raw.substring('file://'.length) : raw
  if (stripped.length > 0 && stripped !== raw) {
    candidates.push(stripped)
  }

  for (let i = 0; i < candidates.length; i++) {
    const candidate = candidates[i]
    try {
      const copied = await copyOpenFd(candidate, destPath)
      if (copied.length > 0) {
        return toFileUri(copied)
      }
    } catch (_e) {
    }
  }
  // 拷贝失败回退。
  return raw
}

/** 打开源 uri 并流式写入目标路径。 */
async function copyOpenFd(srcUri: string, destPath: string): Promise<string> {
  const srcFile = fs.openSync(srcUri, fs.OpenMode.READ_ONLY)
  try {
    const destFile = fs.openSync(destPath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC)
    try {
      const bufSize = 256 * 1024
      const buf = new ArrayBuffer(bufSize)
      let read = 0
      while ((read = fs.readSync(srcFile.fd, buf)) > 0) {
        fs.writeSync(destFile.fd, buf, { length: read })
      }
    } finally {
      fs.closeSync(destFile)
    }
  } finally {
    fs.closeSync(srcFile)
  }
  return destPath
}

/** 统一为 file:// 前缀。 */
function toFileUri(path: string): string {
  if (path.startsWith('file://')) {
    return path
  }
  return `file://${path}`
}

/** 确保父目录存在。 */
async function ensureParentDir(filePath: string): Promise<void> {
  const dir = filePath.substring(0, filePath.lastIndexOf('/'))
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

/** 净化文件名并补默认扩展。 */
function sanitizeFileName(name: string): string {
  const base = name.replace(/[^a-zA-Z0-9._-]/g, '_')
  if (base.indexOf('.') >= 0) {
    return base
  }
  return `${base}.jpg`
}
