import { image } from '@kit.ImageKit'
import { photoAccessHelper } from '@kit.MediaLibraryKit'
import { dataSharePredicates } from '@kit.ArkData'
import { getSandboxContext } from '../../util/ZLSandboxCopy'

/** 缩略边长。 */
const THUMB_EDGE: number = 256
/** PixelMap LRU 上限。 */
const CACHE_MAX: number = 96
/** 缩略图并发上限。 */
const MAX_INFLIGHT: number = 12
/** 首页 await 预热张数。 */
const PREFETCH_WAIT_COUNT: number = 24

/** 缩略图缓存项。 */
class ZLThumbEntry {
  pm: image.PixelMap
  refs: number = 0

  constructor(pm: image.PixelMap) {
    this.pm = pm
  }
}

/** 媒体缩略图缓存。 */
export class ZLThumbLoader {
  private static cache: Map<string, ZLThumbEntry> = new Map()
  private static inflight: Map<string, Promise<image.PixelMap | null>> = new Map()
  private static assets: Map<string, photoAccessHelper.PhotoAsset> = new Map()
  private static helper: photoAccessHelper.PhotoAccessHelper | null = null
  private static running: number = 0
  private static waiters: Array<() => void> = []

  /** 登记媒体资源。 */
  static registerAsset(uri: string, asset: photoAccessHelper.PhotoAsset): void {
    const key = ZLThumbLoader.norm(uri)
    if (key.length === 0 || asset == null) {
      return
    }
    ZLThumbLoader.assets.set(key, asset)
  }

  /** 清空资源索引。 */
  static clearAssetIndex(): void {
    ZLThumbLoader.assets.clear()
  }

  /** 读取缩略图缓存。 */
  static peek(uri: string): image.PixelMap | null {
    const key = ZLThumbLoader.norm(uri)
    if (key.length === 0) {
      return null
    }
    const hit = ZLThumbLoader.cache.get(key)
    if (hit == null) {
      return null
    }
    ZLThumbLoader.touch(key, hit)
    return hit.pm
  }

  /** UI 绑定 +1。 */
  static retain(uri: string): void {
    const key = ZLThumbLoader.norm(uri)
    const e = ZLThumbLoader.cache.get(key)
    if (e != null) {
      e.refs++
    }
  }

  /** UI 解绑 -1。 */
  static release(uri: string): void {
    const key = ZLThumbLoader.norm(uri)
    if (key.length === 0) {
      return
    }
    const e = ZLThumbLoader.cache.get(key)
    if (e != null) {
      e.refs = Math.max(0, e.refs - 1)
    }
  }

  /** 加载缩略图。 */
  static async loadThumb(uri: string): Promise<image.PixelMap | null> {
    const key = ZLThumbLoader.norm(uri)
    if (key.length === 0) {
      return null
    }
    const hit = ZLThumbLoader.peek(key)
    if (hit != null) {
      return hit
    }
    const pending = ZLThumbLoader.inflight.get(key)
    if (pending != null) {
      return await pending
    }
    const task = ZLThumbLoader.runLimited(() => ZLThumbLoader.fetchThumb(key))
    ZLThumbLoader.inflight.set(key, task)
    try {
      return await task
    } finally {
      ZLThumbLoader.inflight.delete(key)
    }
  }

  /** 预热一页缩略。 */
  static async prefetch(uris: string[], waitFirst: boolean): Promise<void> {
    const keys: string[] = []
    for (let i = 0; i < uris.length; i++) {
      const k = ZLThumbLoader.norm(uris[i])
      if (k.length === 0 || ZLThumbLoader.peek(k) != null) {
        continue
      }
      keys.push(k)
    }
    if (keys.length === 0) {
      return
    }
    const waitN = waitFirst ? Math.min(PREFETCH_WAIT_COUNT, keys.length) : 0
    const waits: Promise<image.PixelMap | null>[] = []
    for (let i = 0; i < keys.length; i++) {
      const p = ZLThumbLoader.loadThumb(keys[i])
      if (i < waitN) {
        waits.push(p)
      }
    }
    if (waits.length > 0) {
      await Promise.all(waits)
    }
  }

  /** uri 规整。 */
  private static norm(uri: string): string {
    return (uri ?? '').trim()
  }

  /** 挪到 LRU 末尾。 */
  private static touch(key: string, entry: ZLThumbEntry): void {
    ZLThumbLoader.cache.delete(key)
    ZLThumbLoader.cache.set(key, entry)
  }

  /** 取/建 PhotoAccessHelper。 */
  private static ensureHelper(): photoAccessHelper.PhotoAccessHelper | null {
    if (ZLThumbLoader.helper != null) {
      return ZLThumbLoader.helper
    }
    try {
      const ctx = getSandboxContext()
      if (ctx == null) {
        return null
      }
      ZLThumbLoader.helper = photoAccessHelper.getPhotoAccessHelper(ctx)
      return ZLThumbLoader.helper
    } catch (_e) {
      return null
    }
  }

  /** 限制并发。 */
  private static async runLimited(
    work: () => Promise<image.PixelMap | null>
  ): Promise<image.PixelMap | null> {
    if (ZLThumbLoader.running >= MAX_INFLIGHT) {
      await new Promise<void>((resolve: () => void) => {
        ZLThumbLoader.waiters.push(resolve)
      })
    }
    ZLThumbLoader.running++
    try {
      return await work()
    } finally {
      ZLThumbLoader.running--
      const next = ZLThumbLoader.waiters.shift()
      if (next != null) {
        next()
      }
    }
  }

  /** 排队后可能已有缓存。 */
  private static async fetchThumb(uri: string): Promise<image.PixelMap | null> {
    // 再 peek。
    const cached = ZLThumbLoader.peek(uri)
    if (cached != null) {
      return cached
    }
    const registered = ZLThumbLoader.assets.get(uri)
    if (registered != null) {
      return await ZLThumbLoader.thumbFromAsset(uri, registered)
    }
    return await ZLThumbLoader.thumbViaQuery(uri)
  }

  /** 读取资源缩略图。 */
  private static async thumbFromAsset(
    uri: string,
    asset: photoAccessHelper.PhotoAsset
  ): Promise<image.PixelMap | null> {
    try {
      const pm = await asset.getThumbnail({ width: THUMB_EDGE, height: THUMB_EDGE })
      if (pm == null) {
        return null
      }
      return ZLThumbLoader.put(uri, pm)
    } catch (_e) {
      return null
    }
  }

  /** 按 uri 取缩略图。 */
  private static async thumbViaQuery(uri: string): Promise<image.PixelMap | null> {
    const helper = ZLThumbLoader.ensureHelper()
    if (helper == null) {
      return null
    }
    try {
      const predicates = new dataSharePredicates.DataSharePredicates()
      predicates.equalTo(photoAccessHelper.PhotoKeys.URI, uri)
      const fetch: photoAccessHelper.FetchOptions = {
        fetchColumns: [photoAccessHelper.PhotoKeys.URI],
        predicates: predicates
      }
      const result = await helper.getAssets(fetch)
      if (result.getCount() <= 0) {
        result.close()
        return null
      }
      const asset = await result.getFirstObject()
      result.close()
      ZLThumbLoader.registerAsset(uri, asset)
      return await ZLThumbLoader.thumbFromAsset(uri, asset)
    } catch (_e) {
      return null
    }
  }

  /** 写入缩略图缓存。 */
  private static put(key: string, pm: image.PixelMap): image.PixelMap {
    const existing = ZLThumbLoader.cache.get(key)
    if (existing != null) {
      if (existing.pm !== pm) {
        ZLThumbLoader.safeRelease(pm)
      }
      ZLThumbLoader.touch(key, existing)
      return existing.pm
    }
    ZLThumbLoader.evictIfNeeded()
    ZLThumbLoader.cache.set(key, new ZLThumbEntry(pm))
    return pm
  }

  /** 淘汰 refs=0 的最旧项。 */
  private static evictIfNeeded(): void {
    if (ZLThumbLoader.cache.size < CACHE_MAX) {
      return
    }
    const keys: string[] = []
    ZLThumbLoader.cache.forEach((_e: ZLThumbEntry, k: string) => {
      keys.push(k)
    })
    for (let i = 0; i < keys.length && ZLThumbLoader.cache.size >= CACHE_MAX; i++) {
      const k = keys[i]
      const e = ZLThumbLoader.cache.get(k)
      if (e == null || e.refs > 0) {
        continue
      }
      ZLThumbLoader.cache.delete(k)
      ZLThumbLoader.safeRelease(e.pm)
    }
  }

  /** 释放 PixelMap。 */
  private static safeRelease(pm: image.PixelMap): void {
    try {
      pm.release()
    } catch (_e) {
    }
  }
}
