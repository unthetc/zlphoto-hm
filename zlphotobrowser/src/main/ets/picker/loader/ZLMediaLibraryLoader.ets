import { common } from '@kit.AbilityKit'
import { photoAccessHelper } from '@kit.MediaLibraryKit'
import { dataSharePredicates } from '@kit.ArkData'
import { ZLAlbumBucket } from '../album/ZLAlbumBucket'
import { ZLMediaItem } from '../../model/ZLMediaItem'
import { getSandboxContext } from '../../util/ZLSandboxCopy'
import { ZLThumbLoader } from './ZLThumbLoader'

/** 默认分页大小。 */
const PAGE_SIZE_DEFAULT: number = 60

/** 相册桶与分页加载。 */
export class ZLMediaLibraryLoader {
  private helper: photoAccessHelper.PhotoAccessHelper | null = null

  /** 绑定 Context 并创建媒体助手。 */
  ensureHelper(ctx?: common.Context): photoAccessHelper.PhotoAccessHelper | null {
    if (this.helper != null) {
      return this.helper
    }
    try {
      const c = ctx ?? getSandboxContext()
      if (c == null) {
        return null
      }
      this.helper = photoAccessHelper.getPhotoAccessHelper(c)
      return this.helper
    } catch (_e) {
      return null
    }
  }

  /** 加载相册桶。 */
  async loadBuckets(
    allLabel: string,
    allowImage: boolean,
    allowVideo: boolean
  ): Promise<ZLAlbumBucket[]> {
    const helper = this.ensureHelper()
    if (helper == null) {
      return [new ZLAlbumBucket(ZLAlbumBucket.ALL_BUCKET_ID, allLabel, 0)]
    }
    const out: ZLAlbumBucket[] = []
    let total = 0
    let cover = ''
    try {
      const predicates = new dataSharePredicates.DataSharePredicates()
      const fetchOptions: photoAccessHelper.FetchOptions = {
        fetchColumns: [],
        predicates: predicates
      }
      const result = await helper.getAlbums(
        photoAccessHelper.AlbumType.USER,
        photoAccessHelper.AlbumSubtype.ANY,
        fetchOptions
      )
      const n = result.getCount()
      for (let i = 0; i < n; i++) {
        const album = await result.getObjectByPosition(i)
        const name = (album.albumName ?? '').trim()
        const uri = (album.albumUri ?? '').trim()
        const cnt = album.count ?? 0
        if (uri.length === 0 || cnt <= 0) {
          continue
        }
        // 按 allow 粗滤。
        total += cnt
        let coverUri = ''
        try {
          const assets = await album.getAssets(this.buildAssetFetch(allowImage, allowVideo, 0, 1))
          if (assets.getCount() > 0) {
            const first = await assets.getFirstObject()
            coverUri = (first.uri ?? '').trim()
            // 不在此预热。
            if (coverUri.length > 0 && cover.length === 0) {
              cover = coverUri
            }
          }
          assets.close()
        } catch (_e) {
        }
        out.push(new ZLAlbumBucket(uri, name.length > 0 ? name : uri, cnt, coverUri, uri))
      }
      result.close()
    } catch (_e) {
    }
    out.sort((a: ZLAlbumBucket, b: ZLAlbumBucket) => b.count - a.count)
    const all = new ZLAlbumBucket(ZLAlbumBucket.ALL_BUCKET_ID, allLabel, total, cover, '')
    return [all].concat(out)
  }

  /** 按桶分页加载。 */
  async loadPage(
    bucket: ZLAlbumBucket | null,
    allowImage: boolean,
    allowVideo: boolean,
    offset: number,
    limit: number = PAGE_SIZE_DEFAULT
  ): Promise<ZLMediaItem[]> {
    const helper = this.ensureHelper()
    if (helper == null || limit <= 0) {
      return []
    }
    try {
      const fetch = this.buildAssetFetch(allowImage, allowVideo, offset, limit)
      let result: photoAccessHelper.FetchResult<photoAccessHelper.PhotoAsset>
      if (bucket != null && !bucket.isAll() && bucket.albumUri.length > 0) {
        const album = await this.findAlbum(helper, bucket.albumUri)
        if (album == null) {
          return []
        }
        result = await album.getAssets(fetch)
      } else {
        result = await helper.getAssets(fetch)
      }
      const items = await this.mapAssets(result, allowImage, allowVideo)
      result.close()
      // 首页 await 前 N 张预热。
      const uris: string[] = []
      for (let i = 0; i < items.length; i++) {
        uris.push(items[i].uri)
      }
      await ZLThumbLoader.prefetch(uris, offset === 0)
      return items
    } catch (_e) {
      return []
    }
  }

  /** 按 albumUri 查找相册对象。 */
  private async findAlbum(
    helper: photoAccessHelper.PhotoAccessHelper,
    albumUri: string
  ): Promise<photoAccessHelper.Album | null> {
    try {
      const predicates = new dataSharePredicates.DataSharePredicates()
      const fetchOptions: photoAccessHelper.FetchOptions = {
        fetchColumns: [],
        predicates: predicates
      }
      const result = await helper.getAlbums(
        photoAccessHelper.AlbumType.USER,
        photoAccessHelper.AlbumSubtype.ANY,
        fetchOptions
      )
      const n = result.getCount()
      for (let i = 0; i < n; i++) {
        const album = await result.getObjectByPosition(i)
        if ((album.albumUri ?? '') === albumUri) {
          result.close()
          return album
        }
      }
      result.close()
    } catch (_e) {
    }
    return null
  }

  /** 构建资源查询。 */
  private buildAssetFetch(
    allowImage: boolean,
    allowVideo: boolean,
    offset: number,
    limit: number
  ): photoAccessHelper.FetchOptions {
    const predicates = new dataSharePredicates.DataSharePredicates()
    predicates.orderByDesc(photoAccessHelper.PhotoKeys.DATE_ADDED)
    if (allowImage && !allowVideo) {
      predicates.equalTo(photoAccessHelper.PhotoKeys.PHOTO_TYPE, photoAccessHelper.PhotoType.IMAGE)
    } else if (!allowImage && allowVideo) {
      predicates.equalTo(photoAccessHelper.PhotoKeys.PHOTO_TYPE, photoAccessHelper.PhotoType.VIDEO)
    }
    if (offset > 0 || limit > 0) {
      predicates.limit(limit, Math.max(0, offset))
    }
    // PhotoKeys 无 MIME_TYPE。
    const cols: string[] = [
      photoAccessHelper.PhotoKeys.URI,
      photoAccessHelper.PhotoKeys.PHOTO_TYPE,
      photoAccessHelper.PhotoKeys.WIDTH,
      photoAccessHelper.PhotoKeys.HEIGHT,
      photoAccessHelper.PhotoKeys.DURATION,
      photoAccessHelper.PhotoKeys.DATE_ADDED,
      photoAccessHelper.PhotoKeys.DISPLAY_NAME,
      photoAccessHelper.PhotoKeys.SIZE
    ]
    return { fetchColumns: cols, predicates: predicates }
  }

  /** FetchResult → ZLMediaItem[]。 */
  private async mapAssets(
    result: photoAccessHelper.FetchResult<photoAccessHelper.PhotoAsset>,
    allowImage: boolean,
    allowVideo: boolean
  ): Promise<ZLMediaItem[]> {
    const out: ZLMediaItem[] = []
    const n = result.getCount()
    for (let i = 0; i < n; i++) {
      const asset = await result.getObjectByPosition(i)
      const uri = (asset.uri ?? '').trim()
      if (uri.length === 0) {
        continue
      }
      const photoType = asset.photoType
      const isVideo = photoType === photoAccessHelper.PhotoType.VIDEO
      if (isVideo && !allowVideo) {
        continue
      }
      if (!isVideo && !allowImage) {
        continue
      }
      const displayName = (asset.get(photoAccessHelper.PhotoKeys.DISPLAY_NAME) as string) ?? ''
      const mime = ZLMediaLibraryLoader.guessMime(displayName, uri, isVideo)
      const w = Number(asset.get(photoAccessHelper.PhotoKeys.WIDTH) ?? 0)
      const h = Number(asset.get(photoAccessHelper.PhotoKeys.HEIGHT) ?? 0)
      const dur = Number(asset.get(photoAccessHelper.PhotoKeys.DURATION) ?? 0)
      const sizeBytes = Number(asset.get(photoAccessHelper.PhotoKeys.SIZE) ?? 0)
      // 添加时间转毫秒。
      let dateAddedMs = Number(asset.get(photoAccessHelper.PhotoKeys.DATE_ADDED) ?? 0)
      if (dateAddedMs > 0 && dateAddedMs < 1e12) {
        dateAddedMs = dateAddedMs * 1000
      }
      ZLThumbLoader.registerAsset(uri, asset)
      out.push(new ZLMediaItem(uri, mime, w, h, dur, isVideo, sizeBytes, dateAddedMs))
    }
    return out
  }

  /** 推断媒体 MIME。 */
  private static guessMime(displayName: string, uri: string, isVideo: boolean): string {
    const lower = `${displayName} ${uri}`.toLowerCase()
    if (isVideo) {
      if (lower.indexOf('.mov') >= 0) {
        return 'video/quicktime'
      }
      if (lower.indexOf('.webm') >= 0) {
        return 'video/webm'
      }
      return 'video/mp4'
    }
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
}
