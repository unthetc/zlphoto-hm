import { ZLEditChrome } from './ZLEditChrome'

/** 滤镜条单项。 */
export class FilterThumbItem {
  id: string = ''
  thumbUri: string = ''

  /** 初始化字段。 */
  constructor(id: string, thumbUri: string) {
    this.id = id
    this.thumbUri = thumbUri
  }
}

/** 滤镜横向条。 */
@Component
export struct ZLFilterBar {
  @Prop items: FilterThumbItem[] = []
  @Prop selectedId: string = 'normal'
  @Prop epoch: number = 0
  onSelect: (id: string) => void = (_id: string) => {
  }

  /** 横向滤镜项列表。 */
  build() {
    Scroll() {
      Row() {
        ForEach(this.items, (item: FilterThumbItem) => {
          Column() {
            if (item.thumbUri.length > 0) {
              Image(item.thumbUri)
                .width(ZLEditChrome.FILTER_THUMB)
                .height(ZLEditChrome.FILTER_THUMB)
                .borderRadius(4)
                .objectFit(ImageFit.Cover)
                .backgroundColor('#444444')
                .syncLoad(true)
                .border({
                  width: 2,
                  color: this.selectedId === item.id ? ZLEditChrome.ACCENT : Color.Transparent
                })
            } else {
              Column()
                .width(ZLEditChrome.FILTER_THUMB)
                .height(ZLEditChrome.FILTER_THUMB)
                .borderRadius(4)
                .backgroundColor('#555555')
                .border({
                  width: 2,
                  color: this.selectedId === item.id ? ZLEditChrome.ACCENT : Color.Transparent
                })
            }
            Text(this.labelOf(item.id))
              .fontSize(12)
              .fontColor(this.selectedId === item.id ? ZLEditChrome.ACCENT : Color.White)
              .margin({ top: 6 })
              .maxLines(1)
          }
          .width(72)
          .margin({ right: 10 })
          .onClick(() => {
            this.onSelect(item.id)
          })
        }, (item: FilterThumbItem) => `${item.id}_${this.epoch}`)
      }
      .padding({ left: 10, right: 10, top: 10, bottom: 8 })
    }
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
    .width('100%')
    .constraintSize({ minHeight: 84 })
    .backgroundColor(ZLEditChrome.SECONDARY_BG)
  }

  /** 滤镜 id → 文案资源。 */
  private labelOf(id: string): Resource {
    if (id === 'chrome') {
      return $r('app.string.zl_edit_filter_chrome')
    }
    if (id === 'fade') {
      return $r('app.string.zl_edit_filter_fade')
    }
    if (id === 'instant') {
      return $r('app.string.zl_edit_filter_instant')
    }
    if (id === 'process') {
      return $r('app.string.zl_edit_filter_process')
    }
    if (id === 'transfer') {
      return $r('app.string.zl_edit_filter_transfer')
    }
    if (id === 'sepia') {
      return $r('app.string.zl_edit_filter_sepia')
    }
    if (id === 'mono') {
      return $r('app.string.zl_edit_filter_mono')
    }
    return $r('app.string.zl_edit_filter_normal')
  }
}
