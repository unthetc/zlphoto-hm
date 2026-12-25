import { common } from '@kit.AbilityKit'
import { promptAction } from '@kit.ArkUI'
import { ZLEditImageConfiguration } from '../../config/ZLEditImageConfiguration'
import { ZLAlbumBucket } from '../album/ZLAlbumBucket'
import { ZLMediaItem } from '../../model/ZLMediaItem'
import { ZLMediaLibraryLoader } from '../loader/ZLMediaLibraryLoader'
import { ZLThumbLoader } from '../loader/ZLThumbLoader'
import { ZLAlbumSession } from '../session/ZLAlbumSession'
import { ZLPickerSession } from '../session/ZLPickerSession'
import { ZLSelectionRules } from '../session/ZLSelectionRules'
import { ZLPhotoUIConfiguration } from '../../config/ZLPhotoUIConfiguration'
import { ZLPickerNormalizer } from '../session/ZLPickerNormalizer'
import { ZLCameraHelper } from '../util/ZLCameraHelper'
import { zlCloseDialog } from '../../util/ZLDialogHost'
import { zlQuerySafeInsets } from '../../util/ZLSafeInsets'
import { ZLPhotoPreview } from '../../ZLPhotoPreview'
import { copyUriToSandbox } from '../../util/ZLSandboxCopy'
import { ZLAlbumBucketPanel } from './ZLAlbumBucketPanel'
import { ZLCameraGridCell, ZLMediaGridCell } from './ZLMediaGridCell'
import { ZLGridCell, ZLMediaGridDataSource } from './ZLMediaGridDataSource'
import { ZLClipImagePage } from '../../edit/ui/ZLClipImagePage'
import { ZLEditChrome } from '../../edit/ui/ZLEditChrome'
import { ZLEditSession, ZLEditSessionRequest } from '../../edit/ui/ZLEditSession'

const SPAN_COUNT: number = 4
const PAGE_SIZE: number = 60
const GRID_GAP: number = 2

/** 自绘相册页。 */
@Component
export struct ZLAlbumPage {
  @State private bucketTitle: string = ''
  @State private doneCount: number = 0
  @State private showBucketPanel: boolean = false
  @State private showEmpty: boolean = false
  @State private selectionEpoch: number = 0
  @State private buckets: ZLAlbumBucket[] = []
  @State private currentBucketId: string = ZLAlbumBucket.ALL_BUCKET_ID
  @State private topSafe: number = ZLEditChrome.TOP_SAFE_FALLBACK
  @State private bottomSafe: number = ZLEditChrome.BOTTOM_SAFE
  @State private gridEpoch: number = 0
  @State private bottomToggleOn: boolean = false
  /** 头像直进裁剪。 */
  @State private showDirectClip: boolean = false
  private session: ZLPickerSession | null = null
  private loader: ZLMediaLibraryLoader = new ZLMediaLibraryLoader()
  private dataSource: ZLMediaGridDataSource = new ZLMediaGridDataSource()
  /** 分页游标。 */
  private pageOffset: number = 0
  private loading: boolean = false
  private hasMore: boolean = true
  private finishing: boolean = false
  private allLabel: string = ''

  aboutToAppear(): void {
    const pending = ZLAlbumSession.getPending()
    if (pending == null) {
      this.finishCancel()
      return
    }
    this.session = pending.session
    this.bottomToggleOn = pending.session.config.bottomToggle?.checked ?? false
    void this.bootstrap()
  }

  /** 安全区、文案与首屏加载。 */
  private async bootstrap(): Promise<void> {
    try {
      const inset = await zlQuerySafeInsets(this.getUIContext())
      this.topSafe = inset.top
      this.bottomSafe = inset.bottom
    } catch (_e) {
    }
    this.allLabel = this.str('zl_album_all', 'Recents')
    this.bucketTitle = this.allLabel
    this.refreshDone()
    const host = this.hostContext()
    if (host != null) {
      this.loader.ensureHelper(host)
    }
    await this.loadBuckets()
    await this.reload()
  }

  build() {
    Stack() {
      Column() {
        this.TopBar()
        Stack() {
          this.GridBody()
          if (this.showEmpty) {
            Text($r('app.string.zl_album_empty'))
              .fontColor('#FF8E8E93')
              .fontSize(15)
              .width('100%')
              .textAlign(TextAlign.Center)
          }
        }
        .layoutWeight(1)
        .width('100%')
        this.BottomBar()
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#FF000000')
      .padding({ bottom: this.bottomSafe })
      .visibility(this.showDirectClip ? Visibility.Hidden : Visibility.Visible)

      if (this.showBucketPanel && !this.showDirectClip) {
        ZLAlbumBucketPanel({
          buckets: this.buckets,
          currentBucketId: this.currentBucketId,
          themeColor: this.themeColor(),
          onSelect: (bucket: ZLAlbumBucket) => {
            this.onBucketSelected(bucket)
          },
          onDismiss: () => {
            this.showBucketPanel = false
          }
        })
          .width('100%')
          .height('100%')
          .margin({ top: 52 + this.topSafe })
      }

      if (this.showDirectClip) {
        ZLClipImagePage()
          .width('100%')
          .height('100%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FF000000')
  }

  /** 顶栏：取消与桶名。 */
  @Builder
  private TopBar() {
    Row() {
      Text($r('app.string.zl_picker_cancel'))
        .fontColor(Color.White)
        .fontSize(16)
        .padding({ left: 12, right: 12, top: 10, bottom: 10 })
        .onClick(() => {
          this.finishCancel()
        })

      Row() {
        Text(this.bucketTitle)
          .fontColor(Color.White)
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(' ▼')
          .fontColor('#FF8E8E93')
          .fontSize(12)
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.showBucketPanel = !this.showBucketPanel
      })

      // 与左侧取消对称，桶名居中
      Text($r('app.string.zl_picker_cancel'))
        .fontColor(Color.Transparent)
        .fontSize(16)
        .padding({ left: 12, right: 12, top: 10, bottom: 10 })
        .hitTestBehavior(HitTestMode.None)
    }
    .width('100%')
    .height(52 + this.topSafe)
    .padding({ top: this.topSafe })
    .backgroundColor('#FF1C1C1E')
  }

  /** 底栏：预览与完成。 */
  @Builder
  private BottomBar() {
    Row() {
      Text($r('app.string.zl_preview'))
        .fontColor(Color.White)
        .fontSize(16)
        .opacity(this.doneCount > 0 ? 1 : 0.4)
        .padding({ left: 16, right: 16, top: 12, bottom: 12 })
        .onClick(() => {
          if (this.doneCount > 0) {
            void this.openPreviewSelected()
          }
        })
      if (this.showBottomToggle()) {
        this.BottomToggle()
      }
      Blank()
      Text(this.doneCount > 0
        ? $r('app.string.zl_done_count', this.doneCount)
        : $r('app.string.zl_picker_done'))
        .fontColor(Color.White)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .opacity(this.doneCount > 0 ? 1 : 0.4)
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })
        .borderRadius(8)
        .backgroundColor(this.themeColor())
        .margin({ right: 12 })
        .onClick(() => {
          if (this.doneCount > 0) {
            void this.finishComplete()
          }
        })
    }
    .width('100%')
    .height(48)
    .backgroundColor('#FF1C1C1E')
  }

  /** 底栏勾选项。 */
  @Builder
  private BottomToggle() {
    Row({ space: 6 }) {
      Circle()
        .width(18)
        .height(18)
        .fill(this.bottomToggleOn ? this.themeColor() : Color.Transparent)
        .stroke(Color.White)
        .strokeWidth(1.5)
      Text(this.session?.config.bottomToggle?.title ?? '')
        .fontColor(Color.White)
        .fontSize(14)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .padding({ left: 4, right: 8, top: 12, bottom: 12 })
    .onClick(() => {
      this.toggleBottomOption()
    })
  }

  /** 是否显示底栏勾选项。 */
  private showBottomToggle(): boolean {
    const opt = this.session?.config.bottomToggle ?? null
    return opt != null && this.doneCount >= opt.minSelectCount
  }

  /** 切换底栏勾选。 */
  private toggleBottomOption(): void {
    const opt = this.session?.config.bottomToggle ?? null
    if (opt == null) {
      return
    }
    opt.checked = !opt.checked
    this.bottomToggleOn = opt.checked
  }

  /** 四列媒体网格。 */
  @Builder
  private GridBody() {
    Grid() {
      LazyForEach(this.dataSource, (cell: ZLGridCell) => {
        GridItem() {
          if (cell.isCamera) {
            ZLCameraGridCell({
              onCameraClick: () => {
                void this.onCameraClick()
              }
            })
          } else if (cell.item != null) {
            ZLMediaGridCell({
              item: cell.item,
              selectionIndex: this.selectionIndexOf(cell.item),
              themeColor: this.themeColor(),
              showIndexOnSelectBtn: this.showIndexOnSelectBtn(),
              onItemClick: () => {
                if (cell.item != null) {
                  void this.onGridItemClick(cell.item)
                }
              },
              onCheckClick: () => {
                if (cell.item != null) {
                  this.onToggle(cell.item)
                }
              }
            })
          }
        }
      }, (cell: ZLGridCell) => {
        if (cell.isCamera) {
          return `cam_${this.gridEpoch}`
        }
        const uri = cell.item?.uri ?? ''
        return `m_${uri}`
      })
    }
    .columnsTemplate('1fr 1fr 1fr 1fr')
    .columnsGap(GRID_GAP)
    .rowsGap(GRID_GAP)
    .width('100%')
    .height('100%')
    .padding(GRID_GAP)
    .onScrollIndex((_first: number, last: number) => {
      const total = this.dataSource.totalCount()
      if (last >= total - SPAN_COUNT) {
        void this.loadMore()
      }
    })
  }

  /** 选中序号。 */
  private selectionIndexOf(item: ZLMediaItem): number {
    const _e = this.selectionEpoch
    if (_e < 0) {
      return 0
    }
    const s = this.session
    if (s == null) {
      return 0
    }
    return s.selectionIndex(item)
  }

  /** 切换选中。 */
  private onToggle(item: ZLMediaItem): void {
    const s = this.session
    if (s == null) {
      return
    }
    const ok = s.toggle(item)
    if (!ok) {
      this.toastDenied(s)
      return
    }
    this.selectionEpoch++
    this.refreshDone()
  }

  /** 主题色。 */
  private themeColor(): string {
    const s = this.session
    return s != null ? s.config.ui.themeColor : ZLPhotoUIConfiguration.DEFAULT_THEME_COLOR
  }

  /** 角标是否显示序号。 */
  private showIndexOnSelectBtn(): boolean {
    const s = this.session
    return s != null ? s.config.ui.showIndexOnSelectBtn : true
  }

  /** 选中失败 Toast。 */
  private toastDenied(s: ZLPickerSession): void {
    const msg = ZLSelectionRules.formatDenyMessage(
      s.lastDenyReason,
      s.config,
      (name: string): string => this.str(name, '')
    )
    try {
      this.getUIContext().getPromptAction().showToast({ message: msg, duration: 2000 })
    } catch (_e) {
      promptAction.showToast({ message: msg, duration: 2000 })
    }
  }

  /** 刷新完成钮数量。 */
  private refreshDone(): void {
    const s = this.session
    this.doneCount = s != null ? s.selectedCount() : 0
  }

  /** 加载相册桶。 */
  private async loadBuckets(): Promise<void> {
    const s = this.session
    if (s == null) {
      return
    }
    const list = await this.loader.loadBuckets(
      this.allLabel,
      s.config.allowImage,
      s.config.allowVideo
    )
    this.buckets = list
  }

  /** 切换桶后重载。 */
  private onBucketSelected(bucket: ZLAlbumBucket): void {
    this.currentBucketId = bucket.bucketId
    this.bucketTitle = bucket.displayName
    this.showBucketPanel = false
    void this.reload()
  }

  /** 从头加载当前桶。 */
  private async reload(): Promise<void> {
    this.pageOffset = 0
    this.hasMore = true
    this.loading = false
    ZLThumbLoader.clearAssetIndex()
    this.dataSource.submit([], this.showCamera())
    this.gridEpoch++
    await this.loadMore()
  }

  /** 分页加载媒体。 */
  private async loadMore(): Promise<void> {
    const s = this.session
    if (s == null || this.loading || !this.hasMore) {
      return
    }
    this.loading = true
    const cursor = this.pageOffset
    const bucket = this.findBucket(this.currentBucketId)
    try {
      const page = await this.loader.loadPage(
        bucket,
        s.config.allowImage,
        s.config.allowVideo,
        cursor,
        PAGE_SIZE
      )
      if (page.length < PAGE_SIZE) {
        this.hasMore = false
      }
      this.pageOffset += page.length
      if (cursor === 0) {
        this.dataSource.submit(page, this.showCamera())
        this.gridEpoch++
      } else {
        this.dataSource.append(page)
      }
      this.showEmpty = this.dataSource.mediaCount() === 0 && !this.showCamera()
    } finally {
      this.loading = false
    }
  }

  /** 是否显示拍摄格。 */
  private showCamera(): boolean {
    const s = this.session
    if (s == null) {
      return false
    }
    return s.config.allowTakePhoto && (s.config.allowImage || s.config.allowVideo)
  }

  /** 按 id 找桶。 */
  private findBucket(id: string): ZLAlbumBucket | null {
    for (let i = 0; i < this.buckets.length; i++) {
      if (this.buckets[i].bucketId === id) {
        return this.buckets[i]
      }
    }
    return null
  }

  /** 处理格子点击。 */
  private async onGridItemClick(item: ZLMediaItem): Promise<void> {
    if (await this.tryDirectEditOrFinish(item)) {
      return
    }
    await this.openPreviewItem(item)
  }

  /** 单选点选后进编辑。 */
  private async tryDirectEditOrFinish(item: ZLMediaItem): Promise<boolean> {
    const s = this.session
    if (s == null) {
      return false
    }
    const c = s.config
    if (!c.editAfterSelectThumbnailImage || c.maxSelectCount !== 1 || item.isVideo) {
      return false
    }
    if (ZLSelectionRules.isGif(item.uri, item.mimeType)) {
      if (!c.allowSelectGif) {
        if (!s.selectOnly(item)) {
          this.toastDenied(s)
        }
        return true
      }
      if (!s.selectOnly(item)) {
        this.toastDenied(s)
        return true
      }
      await this.finishComplete()
      return true
    }
    if (!c.allowEdit) {
      return false
    }
    const editCfg = c.editImageConfiguration
    editCfg.accentColor = c.ui.themeColor
    // 拷贝临时媒体。
    const hint = ZLPickerNormalizer.buildFileNameHint(item.uri, false, 0)
    const sandbox = await copyUriToSandbox(item.uri, hint)
    const editUri = sandbox.length > 0 ? sandbox : item.uri
    // 相册 Dialog 内嵌裁剪。
    const edited = await this.openEmbeddedClip(editUri, editCfg)
    if (edited == null || edited.length === 0) {
      return true
    }
    const out = new ZLMediaItem(
      edited,
      item.mimeType,
      item.width,
      item.height,
      0,
      false,
      item.sizeBytes,
      item.dateAddedMs
    )
    if (!s.selectOnly(out)) {
      this.toastDenied(s)
      return true
    }
    await this.finishComplete()
    return true
  }

  /** 内嵌裁剪页。 */
  private openEmbeddedClip(uri: string, config: ZLEditImageConfiguration): Promise<string | null> {
    return new Promise<string | null>((resolve: (r: string | null) => void) => {
      ZLEditSession.setPending(new ZLEditSessionRequest(uri, config, (edited: string | null) => {
        this.showDirectClip = false
        resolve(edited)
      }, true))
      this.showDirectClip = true
    })
  }

  /** 打开预览。 */
  private async openPreviewItem(item: ZLMediaItem): Promise<void> {
    const s = this.session
    if (s == null) {
      return
    }
    const media = this.dataSource.mediaSnapshot()
    if (media.length === 0) {
      return
    }
    await this.openPreviewInternal(media, item)
  }

  /** 底栏预览（从已选进）。 */
  private async openPreviewSelected(): Promise<void> {
    const s = this.session
    if (s == null) {
      return
    }
    const selected = s.selectedItems()
    if (selected.length === 0) {
      return
    }
    const media = this.dataSource.mediaSnapshot()
    const first = selected[0]
    await this.openPreviewInternal(media.length > 0 ? media : selected, first)
  }

  /** 打开预览。 */
  private async openPreviewInternal(media: ZLMediaItem[], focus: ZLMediaItem): Promise<void> {
    const s = this.session
    if (s == null) {
      return
    }
    const uris: string[] = []
    const isVideoFlags: boolean[] = []
    const durationMsList: number[] = []
    const selectedIndices: number[] = []
    let startIndex = 0
    for (let i = 0; i < media.length; i++) {
      uris.push(media[i].uri)
      isVideoFlags.push(media[i].isVideo)
      durationMsList.push(media[i].durationMs)
      if (media[i].selectionKey() === focus.selectionKey()) {
        startIndex = i
      }
      if (s.isSelected(media[i])) {
        selectedIndices.push(i)
      }
    }
    const editCfg = s.config.editImageConfiguration
    editCfg.accentColor = s.config.ui.themeColor
    const result = await ZLPhotoPreview.open(
      this.getUIContext(),
      uris,
      s.config.allowEdit,
      editCfg,
      false,
      selectedIndices,
      (indices: number[]) => {
        this.syncSelectionFromPreview(media, indices)
      },
      startIndex,
      isVideoFlags,
      s.config.ui.themeColor,
      s.config.ui.showIndexOnSelectBtn,
      s.config,
      durationMsList
    )
    if (result != null && result.length > 0) {
      await this.finishWithUris(result, media)
    }
  }

  /** 预览返回同步选中表。 */
  private syncSelectionFromPreview(media: ZLMediaItem[], indices: number[]): void {
    const s = this.session
    if (s == null) {
      return
    }
    const next: ZLMediaItem[] = []
    for (let i = 0; i < indices.length; i++) {
      const idx = indices[i]
      if (idx >= 0 && idx < media.length) {
        next.push(media[idx])
      }
    }
    s.replaceItems(next)
    this.selectionEpoch++
    this.refreshDone()
  }

  /** 拍摄入口。 */
  private async onCameraClick(): Promise<void> {
    const s = this.session
    const host = this.hostContext()
    if (s == null || host == null) {
      this.toastKey('zl_camera_failed', 'Unable to open camera')
      return
    }
    const captured = await ZLCameraHelper.capture(host, s.config.allowImage, s.config.allowVideo)
    if (captured == null) {
      return
    }
    const item = new ZLMediaItem(
      captured.uri,
      captured.isVideo ? 'video/mp4' : 'image/jpeg',
      0,
      0,
      0,
      captured.isVideo
    )
    this.dataSource.prepend(item)
    this.gridEpoch++
    this.showEmpty = false
    void this.loadBuckets()
    if (!captured.isVideo && await this.tryDirectEditOrFinish(item)) {
      return
    }
    s.toggle(item)
    this.selectionEpoch++
    this.refreshDone()
  }

  /** 完成：沙箱归一后回传。 */
  private async finishComplete(): Promise<void> {
    const s = this.session
    if (s == null || this.finishing) {
      return
    }
    const selected = s.selectedItems()
    if (selected.length === 0) {
      return
    }
    const uris: string[] = []
    for (let i = 0; i < selected.length; i++) {
      uris.push(selected[i].uri)
    }
    await this.finishWithUris(uris, selected)
  }

  /** 按 uri 归一并关闭。 */
  private async finishWithUris(uris: string[], hintItems: ZLMediaItem[]): Promise<void> {
    if (this.finishing) {
      return
    }
    this.finishing = true
    const hintByUri: Map<string, ZLMediaItem> = new Map()
    for (let i = 0; i < hintItems.length; i++) {
      hintByUri.set(hintItems[i].uri, hintItems[i])
    }
    const s = this.session
    const preferVideo = s != null && s.isVideoOnly()
    const items = await ZLPickerNormalizer.normalize(uris, preferVideo)
    for (let i = 0; i < items.length; i++) {
      const raw = uris[i] ?? ''
      const hint = hintByUri.get(raw) ?? hintByUri.get(items[i].uri)
      if (hint == null) {
        continue
      }
      items[i].isVideo = hint.isVideo
      if (hint.mimeType.length > 0) {
        items[i].mimeType = hint.mimeType
      }
      items[i].width = hint.width
      items[i].height = hint.height
      items[i].durationMs = hint.durationMs
    }
    this.closeDialog()
    ZLAlbumSession.complete(items)
  }

  /** 取消选图。 */
  private finishCancel(): void {
    if (this.finishing) {
      return
    }
    this.finishing = true
    this.closeDialog()
    ZLAlbumSession.complete([])
  }

  /** 关闭相册 Dialog。 */
  private closeDialog(): void {
    ZLThumbLoader.clearAssetIndex()
    try {
      zlCloseDialog(this.getUIContext(), ZLAlbumSession.getDialogNode())
    } catch (_e) {
    }
  }

  /** Context。 */
  private hostContext(): common.Context | null {
    try {
      const c = this.getUIContext().getHostContext()
      return c != null ? c as common.Context : null
    } catch (_e) {
      return null
    }
  }

  /** 读资源串。 */
  private str(name: string, fallback: string): string {
    try {
      const ctx = getContext(this) as common.Context
      return ctx.resourceManager.getStringByNameSync(name)
    } catch (_e) {
      return fallback
    }
  }

  /** 按资源键 Toast。 */
  private toastKey(name: string, fallback: string): void {
    const msg = this.str(name, fallback)
    try {
      this.getUIContext().getPromptAction().showToast({ message: msg, duration: 2000 })
    } catch (_e) {
      promptAction.showToast({ message: msg, duration: 2000 })
    }
  }
}
