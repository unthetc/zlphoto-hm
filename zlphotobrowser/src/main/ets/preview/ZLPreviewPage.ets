import { promptAction } from '@kit.ArkUI'
import { ZLEditImageConfiguration } from '../config/ZLEditImageConfiguration'
import { ZLPhotoConfiguration } from '../config/ZLPhotoConfiguration'
import { ZLPhotoUIConfiguration } from '../config/ZLPhotoUIConfiguration'
import { ZLEditImagePage } from '../edit/ui/ZLEditImagePage'
import { ZLEditSession, ZLEditSessionRequest } from '../edit/ui/ZLEditSession'
import { ZLEditChrome } from '../edit/ui/ZLEditChrome'
import { ZLMediaCover } from '../picker/ui/ZLMediaCover'
import { ZLPickerNormalizer } from '../picker/session/ZLPickerNormalizer'
import { zlCloseDialog } from '../util/ZLDialogHost'
import { zlQuerySafeInsets } from '../util/ZLSafeInsets'
import { copyUriToSandbox } from '../util/ZLSandboxCopy'
import { ZLPreviewChrome, ZLPreviewSelectCheck } from './ZLPreviewChrome'
import { ZLPreviewDataSource, ZLPreviewPageItem } from './ZLPreviewDataSource'
import { ZLPreviewMediaPage } from './ZLPreviewMediaPage'
import { ZLPreviewSession } from './ZLPreviewSession'
import { ZLMediaItem } from '../model/ZLMediaItem'
import { ZLSelectionDenyReason } from '../picker/session/ZLSelectionDenyReason'
import { ZLSelectionRules } from '../picker/session/ZLSelectionRules'

/** 选完后大图预览。 */
@Component
export struct ZLPreviewPage {
  @State private uris: string[] = []
  @State private selectedOrder: number[] = []
  @State private index: number = 0
  @State private showEdit: boolean = false
  @State private selectIndex: number = 0
  @State private doneCount: number = 0
  @State private showEditBtn: boolean = false
  @State private showFilm: boolean = false
  @State private filmEpoch: number = 0
  @State private topSafe: number = ZLEditChrome.TOP_SAFE_FALLBACK
  @State private bottomSafe: number = ZLEditChrome.BOTTOM_SAFE
  /** 关闭预览播放。 */
  @State private playbackActive: boolean = true
  private allowEdit: boolean = true
  private editConfig: ZLEditImageConfiguration = ZLEditImageConfiguration.default()
  private themeColor: string = ZLPhotoUIConfiguration.DEFAULT_THEME_COLOR
  private showIndexOnSelectBtn: boolean = true
  private maxSelectCount: number = 9
  private maxVideoSelectCount: number = 1
  private maxSelectVideoDurationSec: number = ZLPhotoConfiguration.DEFAULT_MAX_VIDEO_DURATION_SEC
  private allowSelectGif: boolean = true
  private mutualExclusionImageVideo: boolean = true
  private isVideoFlags: boolean[] = []
  private durationMsList: number[] = []
  private swiperController: SwiperController = new SwiperController()
  private dataSource: ZLPreviewDataSource = new ZLPreviewDataSource()

  aboutToAppear(): void {
    const pending = ZLPreviewSession.getPending()
    if (pending == null || pending.uris.length === 0) {
      this.finish(null)
      return
    }
    this.uris = pending.uris.slice()
    this.allowEdit = pending.allowEdit
    this.editConfig = pending.editConfig
    this.themeColor = pending.themeColor
    this.showIndexOnSelectBtn = pending.showIndexOnSelectBtn
    this.maxSelectCount = pending.maxSelectCount
    this.maxVideoSelectCount = pending.maxVideoSelectCount
    this.maxSelectVideoDurationSec = pending.maxSelectVideoDurationSec
    this.allowSelectGif = pending.allowSelectGif
    this.mutualExclusionImageVideo = pending.mutualExclusionImageVideo
    this.durationMsList = pending.durationMsList.slice()
    this.isVideoFlags = this.resolveVideoFlags(pending.isVideoFlags, this.uris)
    this.dataSource.submit(this.uris, this.isVideoFlags)
    this.selectedOrder = this.normalizeSelected(pending.selectedIndices, this.uris.length)
    const start = pending.startIndex
    this.index = start >= 0 && start < this.uris.length ? start : 0
    this.refreshChrome()
    void this.bootstrapSafeInsets()
    if (this.index > 0) {
      setTimeout(() => {
        try {
          this.swiperController.changeIndex(this.index, false)
        } catch (_e) {
        }
      }, 0)
    }
  }

  /** 读安全区高度。 */
  private async bootstrapSafeInsets(): Promise<void> {
    try {
      const inset = await zlQuerySafeInsets(this.getUIContext())
      this.topSafe = inset.top
      this.bottomSafe = inset.bottom
    } catch (_e) {
    }
  }

  /** 预览布局。 */
  build() {
    Stack() {
      Column() {
        Swiper(this.swiperController) {
          LazyForEach(this.dataSource, (item: ZLPreviewPageItem) => {
            ZLPreviewMediaPage({
              uri: item.uri,
              isVideo: item.isVideo,
              isFocused: item.index === this.index,
              playbackActive: this.playbackActive
            })
          }, (item: ZLPreviewPageItem) => `p_${item.index}_${item.uri}_${item.isVideo ? 'v' : 'i'}`)
        }
        .width('100%')
        .layoutWeight(1)
        .index(this.index)
        .loop(false)
        .indicator(false)
        .cachedCount(1)
        .onChange((idx: number) => {
          this.index = idx
          this.refreshChrome()
        })
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Color.Black)
      .visibility(this.showEdit ? Visibility.Hidden : Visibility.Visible)

      if (!this.showEdit) {
        Column() {
          this.TopBar()
          Blank()
            .layoutWeight(1)
            .width('100%')
            .hitTestBehavior(HitTestMode.None)
          this.BottomBar()
        }
        .width('100%')
        .height('100%')
        .hitTestBehavior(HitTestMode.Transparent)
      }

      if (this.showEdit) {
        ZLEditImagePage()
          .width('100%')
          .height('100%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Black)
  }

  /** 顶栏：取消与选中勾。 */
  @Builder
  private TopBar() {
    Row() {
      Text($r('app.string.zl_picker_cancel'))
        .fontColor(Color.White)
        .fontSize(16)
        .padding({ left: 12, right: 12, top: 10, bottom: 10 })
        .onClick(() => {
          this.finish(null)
        })
      Blank()
      ZLPreviewSelectCheck({
        selectIndex: this.selectIndex,
        themeColor: this.themeColor,
        showIndexOnSelectBtn: this.showIndexOnSelectBtn,
        onToggle: () => {
          this.toggleCurrent()
        }
      })
        .margin({ right: 16 })
    }
    .width('100%')
    .height(52 + this.topSafe)
    .padding({ top: this.topSafe })
    .alignItems(VerticalAlign.Center)
    .backgroundColor(ZLPreviewChrome.TOP_BAR_BG)
  }

  /** 底栏：胶卷/编辑/完成。 */
  @Builder
  private BottomBar() {
    Column() {
      if (this.showFilm) {
        Scroll() {
          Row({ space: 8 }) {
            ForEach(this.selectedOrder, (pageIdx: number) => {
              this.FilmThumb(pageIdx)
            }, (pageIdx: number) => `f_${pageIdx}_${this.uris[pageIdx] ?? ''}_${this.filmEpoch}`)
          }
          .padding({ left: 12, right: 12 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .height(ZLPreviewChrome.THUMB_SIZE)
        .margin({ bottom: 8 })
      }

      Row() {
        if (this.showEditBtn) {
          Text($r('app.string.zl_preview_edit'))
            .fontColor(Color.White)
            .fontSize(17)
            .padding({ left: 4, right: 14, top: 10, bottom: 10 })
            .onClick(() => {
              void this.openEmbeddedEdit()
            })
        }
        Blank()
        Text(this.doneCount > 0
          ? $r('app.string.zl_done_count', this.doneCount)
          : $r('app.string.zl_picker_done'))
          .fontColor(Color.White)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .textAlign(TextAlign.Center)
          .padding({ left: 16, right: 16 })
          .height(ZLPreviewChrome.DONE_BTN_HEIGHT)
          .constraintSize({ minWidth: 76 })
          .borderRadius(ZLPreviewChrome.DONE_BTN_RADIUS)
          .backgroundColor(this.themeColor)
          .opacity(ZLPreviewChrome.doneOpacity(this.doneCount))
          .onClick(() => {
            this.completePick()
          })
      }
      .width('100%')
      .height(ZLPreviewChrome.ACTION_ROW_H)
      .padding({ left: 16, right: 16 })
    }
    .width('100%')
    .padding({ top: 10, bottom: this.bottomSafe })
    .backgroundColor(ZLPreviewChrome.BOTTOM_BAR_BG)
  }

  /** 胶卷格（ZLMediaCover）。 */
  @Builder
  private FilmThumb(pageIdx: number) {
    Stack() {
      ZLMediaCover({
        uri: this.uris[pageIdx] ?? '',
        isVideo: this.isVideoAt(pageIdx),
        fit: ImageFit.Cover
      })
        .width('100%')
        .height('100%')
      if (pageIdx === this.index) {
        Column()
          .width('100%')
          .height('100%')
          .border({ width: 2, color: this.themeColor })
          .hitTestBehavior(HitTestMode.None)
      }
    }
    .width(ZLPreviewChrome.THUMB_SIZE)
    .height(ZLPreviewChrome.THUMB_SIZE)
    .onClick(() => {
      this.jumpTo(pageIdx)
    })
  }

  /** 判断是否视频。 */
  private resolveVideoFlags(raw: boolean[], uris: string[]): boolean[] {
    const out: boolean[] = []
    for (let i = 0; i < uris.length; i++) {
      if (raw != null && i < raw.length) {
        out.push(raw[i])
      } else {
        out.push(ZLPickerNormalizer.guessIsVideo(uris[i]))
      }
    }
    return out
  }

  /** 下标是否视频。 */
  private isVideoAt(idx: number): boolean {
    return idx >= 0 && idx < this.isVideoFlags.length && this.isVideoFlags[idx]
  }

  /** 规范化已选下标。 */
  private normalizeSelected(raw: number[] | undefined, total: number): number[] {
    if (raw === undefined || raw === null) {
      const all: number[] = []
      for (let i = 0; i < total; i++) {
        all.push(i)
      }
      return all
    }
    const out: number[] = []
    const seen: boolean[] = []
    for (let i = 0; i < total; i++) {
      seen.push(false)
    }
    for (let i = 0; i < raw.length; i++) {
      const idx = raw[i]
      if (idx >= 0 && idx < total && !seen[idx]) {
        seen[idx] = true
        out.push(idx)
      }
    }
    return out
  }

  /** 刷新勾选/胶卷/编辑可见。 */
  private refreshChrome(bumpFilm: boolean = false): void {
    this.selectIndex = ZLPreviewChrome.selectionIndex(this.selectedOrder, this.index)
    this.doneCount = this.selectedOrder.length
    this.showFilm = this.selectedOrder.length > 0
    this.showEditBtn = this.allowEdit && !this.isVideoAt(this.index)
    if (bumpFilm) {
      this.filmEpoch++
    }
  }

  /** 切换当前页选中。 */
  private toggleCurrent(): void {
    if (this.index < 0 || this.index >= this.uris.length) {
      return
    }
    const pos = this.selectedOrder.indexOf(this.index)
    const next: number[] = this.selectedOrder.slice()
    if (pos >= 0) {
      next.splice(pos, 1)
    } else {
      if (!this.canSelectIndex(this.index, next)) {
        return
      }
      next.push(this.index)
    }
    this.selectedOrder = next
    this.refreshChrome(true)
  }

  /** 预览加选校验。 */
  private canSelectIndex(pageIdx: number, already: number[]): boolean {
    const selected: ZLMediaItem[] = []
    for (let i = 0; i < already.length; i++) {
      selected.push(this.mediaAt(already[i]))
    }
    const candidate = this.mediaAt(pageIdx)
    const cfg = this.previewSelectConfig()
    const reason = ZLSelectionRules.denyReason(cfg, selected, candidate)
    if (reason === ZLSelectionDenyReason.NONE) {
      return true
    }
    const msg = ZLSelectionRules.formatDenyMessage(reason, cfg, (name: string): string => {
      try {
        return this.getUIContext().getHostContext()?.resourceManager.getStringByNameSync(name) ?? ''
      } catch (_e) {
        return ''
      }
    })
    try {
      this.getUIContext().getPromptAction().showToast({ message: msg, duration: 2000 })
    } catch (_e2) {
      promptAction.showToast({ message: msg, duration: 2000 })
    }
    return false
  }

  /** 从页面字段拼规则配置。 */
  private previewSelectConfig(): ZLPhotoConfiguration {
    const c = new ZLPhotoConfiguration()
    c.maxSelectCount = this.maxSelectCount
    c.maxVideoSelectCount = this.maxVideoSelectCount
    c.maxSelectVideoDurationSec = this.maxSelectVideoDurationSec
    c.allowSelectGif = this.allowSelectGif
    c.mutualExclusionImageVideo = this.mutualExclusionImageVideo
    return c
  }

  /** 按下标建媒体项。 */
  private mediaAt(pageIdx: number): ZLMediaItem {
    const uri = this.uris[pageIdx] ?? ''
    const isVideo = this.isVideoAt(pageIdx)
    const dur = pageIdx < this.durationMsList.length ? this.durationMsList[pageIdx] : 0
    return new ZLMediaItem(uri, isVideo ? 'video/*' : 'image/*', 0, 0, dur, isVideo)
  }

  /** 胶卷跳到对应页。 */
  private jumpTo(pageIdx: number): void {
    if (pageIdx < 0 || pageIdx >= this.uris.length) {
      return
    }
    this.index = pageIdx
    this.swiperController.changeIndex(pageIdx, true)
    this.refreshChrome()
  }

  /** 完成预览。 */
  private completePick(): void {
    if (this.selectedOrder.length === 0) {
      if (this.index < 0 || this.index >= this.uris.length) {
        return
      }
      this.selectedOrder = [this.index]
    }
    const result: string[] = []
    for (let i = 0; i < this.selectedOrder.length; i++) {
      const pageIdx = this.selectedOrder[i]
      const uri = this.uris[pageIdx]
      if (uri !== undefined && uri.length > 0) {
        result.push(uri)
      }
    }
    if (result.length === 0) {
      return
    }
    this.finish(result)
  }

  /** 预览内嵌图编。 */
  private async openEmbeddedEdit(): Promise<void> {
    if (!this.showEditBtn || this.uris.length === 0) {
      return
    }
    const idx = this.index
    if (idx < 0 || idx >= this.uris.length) {
      return
    }
    const src = this.uris[idx]
    if (src.length === 0) {
      return
    }
    const hint = ZLPickerNormalizer.buildFileNameHint(src, false, idx)
    const sandbox = await copyUriToSandbox(src, hint)
    const editUri = sandbox.length > 0 ? sandbox : src
    if (editUri !== src) {
      const next: string[] = this.uris.slice()
      next[idx] = editUri
      this.uris = next
      this.isVideoFlags[idx] = false
      this.dataSource.submit(this.uris, this.isVideoFlags)
    }
    ZLEditSession.setPending(new ZLEditSessionRequest(
      editUri,
      this.editConfig,
      (edited: string | null) => {
        this.showEdit = false
        if (edited !== null && edited.length > 0) {
          const next: string[] = this.uris.slice()
          next[idx] = edited
          this.uris = next
          this.isVideoFlags[idx] = false
          this.dataSource.submit(this.uris, this.isVideoFlags)
          this.refreshChrome(true)
        }
      },
      true
    ))
    this.showEdit = true
  }

  /** 关闭预览。 */
  private finish(result: string[] | null): void {
    this.playbackActive = false
    const pending = ZLPreviewSession.getPending()
    if (result === null && pending != null && pending.onBack != null) {
      try {
        pending.onBack(this.selectedOrder.slice())
      } catch (_e) {
      }
    }
    const node = ZLPreviewSession.getDialogNode()
    try {
      zlCloseDialog(this.getUIContext(), node)
    } catch (_e) {
    }
    ZLPreviewSession.complete(result)
  }
}
