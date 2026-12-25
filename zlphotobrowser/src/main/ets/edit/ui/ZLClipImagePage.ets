import { image } from '@kit.ImageKit'
import { promptAction } from '@kit.ArkUI'
import { ZLClipStatus } from '../model/ZLClipStatus'
import { BitmapSampler } from '../util/BitmapSampler'
import { EditExportHelper } from '../util/EditExportHelper'
import { copyUriToSandbox, isZlSandboxUri } from '../../util/ZLSandboxCopy'
import { zlQuerySafeInsets } from '../../util/ZLSafeInsets'
import { ZLPickerNormalizer } from '../../picker/session/ZLPickerNormalizer'
import { ZLClipFrameOverlay } from './ZLClipFrameOverlay'
import { ZLEditChrome } from './ZLEditChrome'
import { ZLEditSession } from './ZLEditSession'

/** 专用裁剪页。 */
@Component
export struct ZLClipImagePage {
  @State private loading: boolean = true
  @State private exporting: boolean = false
  @State private hasImage: boolean = false
  @State private imgW: number = 1
  @State private imgH: number = 1
  @State private clipEpoch: number = 0
  @State private clipImgL: number = 0
  @State private clipImgT: number = 0
  @State private clipImgW: number = 1
  @State private clipImgH: number = 1
  @State private bottomSafe: number = ZLEditChrome.BOTTOM_SAFE
  @State private forceSquare: boolean = false
  private sourceUri: string = ''
  /** 首次解码底图，还原时回到此图。 */
  private originalMap: image.PixelMap | null = null
  private baseMap: image.PixelMap | null = null
  /** 刷新裁剪画面。 */
  private displayMap: image.PixelMap | null = null
  private originalW: number = 1
  private originalH: number = 1
  private clipStatus: ZLClipStatus = new ZLClipStatus()
  private clipSeedL: number = -1
  private clipSeedT: number = -1
  private clipSeedR: number = -1
  private clipSeedB: number = -1
  private rotating: boolean = false

  /** 读取会话并解码。 */
  aboutToAppear(): void {
    const pending = ZLEditSession.getPending()
    if (pending == null) {
      this.finish(null)
      return
    }
    this.sourceUri = pending.uri
    this.forceSquare = pending.config.forceSquareClip
    void this.bootstrapSafeInsets()
    void this.loadImage()
  }

  /** 释放 PixelMap。 */
  aboutToDisappear(): void {
    this.releaseMaps()
  }

  build() {
    Column() {
      Stack({ alignContent: Alignment.BottomStart }) {
        Stack({ alignContent: Alignment.Center }) {
          if (this.loading) {
            LoadingProgress().width(48).height(48).color(Color.White)
          } else if (this.hasImage && this.displayMap != null) {
            Stack() {
              // 裁剪页预布局。
              if (this.clipImgW <= 2 || this.clipImgH <= 2) {
                Image(this.displayMap)
                  .width('100%')
                  .height('100%')
                  .objectFit(ImageFit.Contain)
                  .key(`zl_clip_only_boot_${this.clipEpoch}`)
              } else {
                Image(this.displayMap)
                  .width(this.clipImgW)
                  .height(this.clipImgH)
                  .objectFit(ImageFit.Fill)
                  .position({ x: this.clipImgL, y: this.clipImgT })
                  .key(`zl_clip_only_img_${this.clipEpoch}`)
              }
              ZLClipFrameOverlay({
                imgW: this.imgW,
                imgH: this.imgH,
                keepSquare: this.forceSquare,
                usePad: true,
                seedL: this.clipSeedL,
                seedT: this.clipSeedT,
                seedR: this.clipSeedR,
                seedB: this.clipSeedB,
                clipImgL: $clipImgL,
                clipImgT: $clipImgT,
                clipImgW: $clipImgW,
                clipImgH: $clipImgH,
                onClipChange: (s: ZLClipStatus) => {
                  this.clipStatus = s.copy()
                }
              })
                .width('100%')
                .height('100%')
                .key(`zl_clip_only_${this.clipEpoch}_${this.forceSquare ? 1 : 0}`)
            }
            .width('100%')
            .height('100%')
          }
        }
        .width('100%')
        .height('100%')

        Image($r('app.media.zl_clip_rotate'))
          .width(ZLEditChrome.CLIP_HIT)
          .height(ZLEditChrome.CLIP_HIT)
          .objectFit(ImageFit.Contain)
          .padding((ZLEditChrome.CLIP_HIT - ZLEditChrome.CLIP_ICON) / 2)
          .margin({ left: 16, bottom: 10 })
          .opacity(this.hasImage && !this.loading ? 1 : 0.4)
          .onClick(() => {
            void this.rotateLeft()
          })
      }
      .width('100%')
      .layoutWeight(1)
      .backgroundColor('#FF000000')

      this.BottomBar()
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FF000000')
  }

  @Builder
  private BottomBar() {
    Column() {
      Divider()
        .color('#3DF0F0F0')
        .strokeWidth(1)
        .width('100%')
      Row() {
        Image($r('app.media.zl_clip_close'))
          .width(ZLEditChrome.CLIP_HIT)
          .height(ZLEditChrome.CLIP_HIT)
          .objectFit(ImageFit.Contain)
          .padding((ZLEditChrome.CLIP_HIT - ZLEditChrome.CLIP_ICON) / 2)
          .onClick(() => {
            this.finish(null)
          })
        Blank().layoutWeight(1)
        Text($r('app.string.zl_edit_clip_revert'))
          .fontSize(17)
          .fontColor(Color.White)
          .padding({ left: 12, right: 12, top: 12, bottom: 12 })
          .onClick(() => {
            void this.revertToOriginal()
          })
        Blank().layoutWeight(1)
        Image($r('app.media.zl_clip_done'))
          .width(ZLEditChrome.CLIP_HIT)
          .height(ZLEditChrome.CLIP_HIT)
          .objectFit(ImageFit.Contain)
          .padding((ZLEditChrome.CLIP_HIT - ZLEditChrome.CLIP_ICON) / 2)
          .opacity(this.exporting || !this.hasImage ? 0.45 : 1)
          .onClick(() => {
            void this.exportClip()
          })
      }
      .width('100%')
      .height(72)
      .padding({ left: 16, right: 16 })
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding({ bottom: this.bottomSafe })
    .backgroundColor('#CC000000')
  }

  /** 底安全区。 */
  private async bootstrapSafeInsets(): Promise<void> {
    try {
      const inset = await zlQuerySafeInsets(this.getUIContext())
      this.bottomSafe = inset.bottom
    } catch (_e) {
    }
  }

  /** 解码裁剪图。 */
  private async loadImage(): Promise<void> {
    this.loading = true
    this.hasImage = false
    let decodeUri = this.sourceUri
    if (!isZlSandboxUri(decodeUri)) {
      const hint = ZLPickerNormalizer.buildFileNameHint(decodeUri, false, 0)
      const sandbox = await copyUriToSandbox(decodeUri, hint)
      if (sandbox.length > 0) {
        decodeUri = sandbox
      }
    }
    this.sourceUri = decodeUri
    const pm = await BitmapSampler.decode(decodeUri)
    if (pm == null) {
      this.loading = false
      this.toastLoadFailed()
      this.finish(null)
      return
    }
    this.originalMap = pm
    this.baseMap = pm
    this.displayMap = pm
    try {
      const info = await pm.getImageInfo()
      this.imgW = Math.max(1, info.size.width)
      this.imgH = Math.max(1, info.size.height)
      this.originalW = this.imgW
      this.originalH = this.imgH
    } catch (_e) {
      this.imgW = 1
      this.imgH = 1
      this.originalW = 1
      this.originalH = 1
    }
    // 叠层未 layout 前先铺满。
    this.clipImgL = 0
    this.clipImgT = 0
    this.clipImgW = 1
    this.clipImgH = 1
    this.clipSeedL = -1
    this.clipSeedT = -1
    this.clipSeedR = -1
    this.clipSeedB = -1
    this.hasImage = true
    this.clipEpoch++
    this.loading = false
  }

  /** 还原到初始图与默认裁剪框。 */
  private async revertToOriginal(): Promise<void> {
    if (this.rotating || this.loading || this.originalMap == null) {
      return
    }
    if (this.displayMap !== this.baseMap && this.displayMap !== this.originalMap) {
      this.safeRelease(this.displayMap)
    }
    if (this.baseMap !== this.originalMap) {
      this.safeRelease(this.baseMap)
    }
    this.baseMap = this.originalMap
    this.displayMap = this.originalMap
    this.imgW = this.originalW
    this.imgH = this.originalH
    this.clipSeedL = -1
    this.clipSeedT = -1
    this.clipSeedR = -1
    this.clipSeedB = -1
    this.clipImgL = 0
    this.clipImgT = 0
    this.clipImgW = 1
    this.clipImgH = 1
    this.clipEpoch++
  }

  /** 逆时针旋转。 */
  private async rotateLeft(): Promise<void> {
    if (this.rotating || this.baseMap == null || this.loading) {
      return
    }
    this.rotating = true
    try {
      const old = this.clipStatus.copy()
      const rotated = await BitmapSampler.rotateLeft90(this.baseMap)
      if (rotated == null) {
        return
      }
      // (l,t,r,b) → (t, 1-r, b, 1-l)
      this.clipSeedL = old.top
      this.clipSeedT = 1 - old.right
      this.clipSeedR = old.bottom
      this.clipSeedB = 1 - old.left
      if (this.displayMap !== this.baseMap && this.displayMap !== this.originalMap) {
        this.safeRelease(this.displayMap)
      }
      if (this.baseMap !== this.originalMap) {
        this.safeRelease(this.baseMap)
      }
      this.baseMap = rotated
      this.displayMap = rotated
      try {
        const info = await rotated.getImageInfo()
        this.imgW = info.size.width
        this.imgH = info.size.height
      } catch (_e) {
      }
      this.clipEpoch++
    } finally {
      this.rotating = false
    }
  }

  /** 按当前框裁剪并导出。 */
  private async exportClip(): Promise<void> {
    if (this.exporting || this.baseMap == null) {
      return
    }
    this.exporting = true
    try {
      let outMap: image.PixelMap = this.baseMap
      let owned: image.PixelMap | null = null
      if (!this.clipStatus.isIdentity()) {
        const cropped = await BitmapSampler.cropNormalized(
          this.baseMap,
          this.clipStatus.left,
          this.clipStatus.top,
          this.clipStatus.right,
          this.clipStatus.bottom
        )
        if (cropped != null) {
          owned = cropped
          outMap = cropped
        }
      }
      const out = await EditExportHelper.writeSandboxJpeg(outMap, 92)
      if (owned != null) {
        this.safeRelease(owned)
      }
      this.finish(out)
    } finally {
      this.exporting = false
    }
  }

  /** 关闭裁剪页。 */
  private finish(result: string | null): void {
    const embedded = ZLEditSession.isEmbedded()
    if (!embedded) {
      const node = ZLEditSession.getDialogNode()
      if (node != null) {
        try {
          this.getUIContext().getPromptAction().closeCustomDialog(node)
        } catch (_e) {
        }
      }
    }
    ZLEditSession.complete(result)
  }

  /** 解码失败提示。 */
  private toastLoadFailed(): void {
    try {
      this.getUIContext().getPromptAction().showToast({
        message: $r('app.string.zl_edit_load_failed'),
        duration: 2000
      })
    } catch (_e) {
      promptAction.showToast({ message: 'Load failed', duration: 2000 })
    }
  }

  /** 释放底图与原图。 */
  private releaseMaps(): void {
    if (this.displayMap !== this.baseMap && this.displayMap !== this.originalMap) {
      this.safeRelease(this.displayMap)
    }
    if (this.baseMap !== this.originalMap) {
      this.safeRelease(this.baseMap)
    }
    this.safeRelease(this.originalMap)
    this.displayMap = null
    this.baseMap = null
    this.originalMap = null
    this.hasImage = false
  }

  /** 安全释放 PixelMap。 */
  private safeRelease(pm: image.PixelMap | null): void {
    if (pm == null) {
      return
    }
    try {
      pm.release()
    } catch (_e) {
    }
  }
}
