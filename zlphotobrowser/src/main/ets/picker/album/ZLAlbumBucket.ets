/** 相册桶。 */
export class ZLAlbumBucket {
  static readonly ALL_BUCKET_ID: string = '__all__'

  bucketId: string = ZLAlbumBucket.ALL_BUCKET_ID
  displayName: string = ''
  count: number = 0
  /** 封面 uri。 */
  coverUri: string = ''
  /** MediaLibrary albumUri。 */
  albumUri: string = ''

  /** 相册桶入参。 */
  constructor(
    bucketId: string,
    displayName: string,
    count: number = 0,
    coverUri: string = '',
    albumUri: string = ''
  ) {
    this.bucketId = bucketId
    this.displayName = displayName
    this.count = count
    this.coverUri = coverUri
    this.albumUri = albumUri
  }

  /** 是否「全部」桶。 */
  isAll(): boolean {
    return this.bucketId === ZLAlbumBucket.ALL_BUCKET_ID
  }
}
