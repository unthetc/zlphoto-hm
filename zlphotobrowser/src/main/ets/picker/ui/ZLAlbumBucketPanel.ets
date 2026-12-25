import { ZLPhotoUIConfiguration } from '../../config/ZLPhotoUIConfiguration'
import { ZLAlbumBucket } from '../album/ZLAlbumBucket'
import { ZLMediaCover } from './ZLMediaCover'

/** 相册桶下拉面板。 */
@Component
export struct ZLAlbumBucketPanel {
  buckets: ZLAlbumBucket[] = []
  currentBucketId: string = ZLAlbumBucket.ALL_BUCKET_ID
  @Prop themeColor: string = ZLPhotoUIConfiguration.DEFAULT_THEME_COLOR
  onSelect: (bucket: ZLAlbumBucket) => void = (_b: ZLAlbumBucket) => {
  }
  onDismiss: () => void = () => {
  }

  build() {
    Stack() {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#66000000')
        .onClick(() => {
          this.onDismiss()
        })

      Column() {
        List() {
          ForEach(this.buckets, (bucket: ZLAlbumBucket) => {
            ListItem() {
              Row() {
                if (bucket.coverUri.length > 0) {
                  ZLMediaCover({
                    uri: bucket.coverUri,
                    fit: ImageFit.Cover
                  })
                    .width(48)
                    .height(48)
                    .borderRadius(4)
                    .clip(true)
                } else {
                  Column()
                    .width(48)
                    .height(48)
                    .borderRadius(4)
                    .backgroundColor('#FF2C2C2E')
                }
                Column() {
                  Text(bucket.displayName)
                    .fontColor(Color.White)
                    .fontSize(15)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Text(`${bucket.count}`)
                    .fontColor('#FF8E8E93')
                    .fontSize(12)
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                .margin({ left: 12 })
                .layoutWeight(1)

                if (bucket.bucketId === this.currentBucketId) {
                  Text('✓')
                    .fontColor(this.themeColor)
                    .fontSize(18)
                    .margin({ right: 8 })
                }
              }
              .width('100%')
              .height(64)
              .padding({ left: 16, right: 12 })
              .onClick(() => {
                this.onSelect(bucket)
              })
            }
          }, (bucket: ZLAlbumBucket) => `b_${bucket.bucketId}`)
        }
        .width('100%')
        .constraintSize({ maxHeight: '55%' })
        .scrollBar(BarState.Off)
      }
      .width('100%')
      .backgroundColor('#FF1C1C1E')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .alignContent(Alignment.TopStart)
  }
}
