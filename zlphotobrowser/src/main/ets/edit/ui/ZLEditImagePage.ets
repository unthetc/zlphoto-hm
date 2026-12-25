import { drawing } from '@kit.ArkGraphics2D'
import { image } from '@kit.ImageKit'
import { ZLEditImageConfiguration, ZLEditTool } from '../../config/ZLEditImageConfiguration'
import { ZLEditorAction, ZLEditorActionType, ZLEditorManager } from '../editor/ZLEditorManager'
import { ZLFilter } from '../filter/ZLFilter'
import { ZLAdjustStatus } from '../model/ZLAdjustStatus'
import { ZLClipStatus } from '../model/ZLClipStatus'
import { DrawPath } from '../path/DrawPath'
import { MosaicPath } from '../path/MosaicPath'
import { BitmapSampler } from '../util/BitmapSampler'
import { ColorMatrix44, ColorMatrixHelper } from '../util/ColorMatrixHelper'
import { EditExportHelper } from '../util/EditExportHelper'
import { PixelateHelper } from '../util/PixelateHelper'
import { PixelBakeHelper } from '../util/PixelBakeHelper'
import { copyUriToSandbox, isZlSandboxUri } from '../../util/ZLSandboxCopy'
import { ZLPickerNormalizer } from '../../picker/session/ZLPickerNormalizer'
import { ZLTextStickerState, ZLTextStyle } from '../widget/ZLTextStickerState'
import { ZLTextStickerItem } from '../widget/ZLTextStickerItem'
import { ZLClipFrameOverlay } from './ZLClipFrameOverlay'
import { ZLDrawColorBar } from './ZLDrawColorBar'
import { FilterThumbItem, ZLFilterBar } from './ZLFilterBar'
import { ZLInputTextOverlay } from './ZLInputTextOverlay'
import { ZLEditChrome } from './ZLEditChrome'
import { ZLEditSession } from './ZLEditSession'
import { zlQuerySafeInsets } from '../../util/ZLSafeInsets'

/** 底栏/二级工具模式。 */
enum EditMode {
  NONE = 0,
  DRAW = 1,
  ERASER = 2,
  CLIP = 3,
  TEXT = 4,
  MOSAIC = 5,
  FILTER = 6,
  ADJUST = 7
}

/** 全屏图编页。 */
@Component
export struct ZLEditImagePage {
  @State private loading: boolean = true
  @State private mode: EditMode = EditMode.NONE
  @State private drawColor: number = 0xFFF95051
  @State private canUndo: boolean = false
  @State private canRedo: boolean = false
  @State private filterId: string = 'normal'
  @State private adjustBrightness: number = 0
  @State private adjustContrast: number = 0
  @State private adjustSaturation: number = 0
  @State private textDraft: string = ''
  @State private textColor: number = 0xFFFFFFFF
  @State private textStyleDraft: number = ZLTextStyle.NORMAL
  @State private showTextInput: boolean = false
  @State private editingStickerId: number = -1
  @State private previewEpoch: number = 0
  @State private clipEpoch: number = 0
  @State private exporting: boolean = false
  @State private mosaicBusy: boolean = false
  @State private clipKeepSquare: boolean = false
  /** 旋转后恢复白框。 */
  @State private clipSeedL: number = -1
  @State private clipSeedT: number = -1
  @State private clipSeedR: number = -1
  @State private clipSeedB: number = -1
  /** 裁剪态底图框。 */
  @State private clipImgL: number = 0
  @State private clipImgT: number = 0
  @State private clipImgW: number = 1
  @State private clipImgH: number = 1
  @State private filterItems: FilterThumbItem[] = []
  @State private canvasW: number = 1
  @State private canvasH: number = 1
  @State private topSafe: number = ZLEditChrome.TOP_SAFE_FALLBACK
  @State private bottomSafe: number = ZLEditChrome.BOTTOM_SAFE
  /** 拖贴纸时隐藏顶底浮层。 */
  @State private chromeHidden: boolean = false
  /** 贴纸拖到删除区时高亮。 */
  @State private ashbinHot: boolean = false
  @State private filterThumbEpoch: number = 0
  /** 预览滤镜。 */
  @State private previewMatrixValues: number[] = ColorMatrix44.identityValues()
  private config: ZLEditImageConfiguration = ZLEditImageConfiguration.default()
  private sourceUri: string = ''
  private baseMap: image.PixelMap | null = null
  /** 预览底图。 */
  private displayMap: image.PixelMap | null = null
  private mosaicBase: image.PixelMap | null = null
  private imgW: number = 1
  private imgH: number = 1
  private drawPaths: DrawPath[] = []
  private mosaicPaths: MosaicPath[] = []
  /** 文字贴纸列表（原生层渲染）。 */
  @State private stickers: ZLTextStickerState[] = []
  /** 拖向删除区的贴纸。 */
  @State private dragDimId: number = -1
  private currentDraw: DrawPath | null = null
  private currentMosaic: MosaicPath | null = null
  private clipStatus: ZLClipStatus = new ZLClipStatus()
  private adjust: ZLAdjustStatus = new ZLAdjustStatus()
  private adjustCommitted: ZLAdjustStatus = new ZLAdjustStatus()
  private filter: ZLFilter = ZLFilter.NORMAL
  private editor: ZLEditorManager = new ZLEditorManager()
  private canvasSettings: RenderingContextSettings = new RenderingContextSettings(true)
  private canvasCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.canvasSettings)
  private nextStickerId: number = 1
  private dragStickerStart: ZLTextStickerState | null = null

  /** 读取会话配置并解码底图。 */
  aboutToAppear(): void {
    const pending = ZLEditSession.getPending()
    if (pending == null) {
      this.finish(null)
      return
    }
    this.sourceUri = pending.uri
    this.config = pending.config
    this.drawColor = this.config.defaultDrawColor
    this.textColor = this.config.defaultColors.length > 0 ? this.config.defaultColors[0] : 0xFFFFFFFF
    // 仅裁剪时直开裁剪。
    if (this.config.forceSquareClip || this.config.showClipDirectlyIfOnlyHasClipTool) {
      this.mode = EditMode.CLIP
      this.clipKeepSquare = this.config.forceSquareClip
    }
    this.editor.listener = {
      onActionsUpdated: (u: boolean, r: boolean) => {
        this.canUndo = u
        this.canRedo = r
      },
      onUndo: (a: ZLEditorAction) => {
        this.applyUndo(a)
      },
      onRedo: (a: ZLEditorAction) => {
        this.applyRedo(a)
      }
    }
    void this.loadImage()
    void this.bootstrapSafeInsets()
  }

  /** 读取安全区高度。 */
  private async bootstrapSafeInsets(): Promise<void> {
    try {
      const inset = await zlQuerySafeInsets(this.getUIContext())
      this.topSafe = inset.top
      this.bottomSafe = inset.bottom
    } catch (_e) {
    }
  }

  /** 页销毁时释放 PixelMap。 */
  aboutToDisappear(): void {
    this.filterItems = []
    this.releaseMaps()
  }

  /** 图编主布局。 */
  build() {
    Stack() {
      // 图编画布布局。
      if (this.mode !== EditMode.CLIP) {
        Stack({ alignContent: Alignment.Center }) {
          if (this.loading) {
            LoadingProgress().width(48).height(48).color(Color.White)
          } else if (this.displayMap != null) {
            Image(this.displayMap)
              .objectFit(ImageFit.Contain)
              .width('100%')
              .height('100%')
              .colorFilter(drawing.ColorFilter.createMatrixColorFilter(this.previewMatrixValues))
              .key(`zl_prev_${this.previewEpoch}`)
              .hitTestBehavior(HitTestMode.None)
            // 图层顺序。
            Canvas(this.canvasCtx)
              .width('100%')
              .height('100%')
              .hitTestBehavior(this.canvasHitsDraw() ? HitTestMode.Default : HitTestMode.None)
              .onReady(() => {
                this.canvasW = this.canvasCtx.width
                this.canvasH = this.canvasCtx.height
                this.redrawCanvas()
              })
              .onAreaChange((_o: Area, n: Area) => {
                this.canvasW = Number(n.width)
                this.canvasH = Number(n.height)
                this.redrawCanvas()
              })
              .onTouch((e: TouchEvent) => {
                this.handleTouch(e)
              })
            ForEach(this.stickers, (s: ZLTextStickerState) => {
              ZLTextStickerItem({
                sticker: s,
                imgW: this.imgW,
                imgH: this.imgH,
                canvasW: this.canvasW,
                canvasH: this.canvasH,
                dimmed: this.dragDimId === s.id,
                interactive: !this.canvasHitsDraw(),
                onPanBegin: () => {
                  this.beginStickerDrag(s)
                },
                onPanMove: (vx: number, vy: number) => {
                  this.onStickerDragging(s, vx, vy)
                },
                onPanFinish: (vx: number, vy: number) => {
                  this.endStickerDrag(s, vx, vy)
                },
                onEdit: () => {
                  this.openStickerEditor(s)
                }
              })
            }, (s: ZLTextStickerState) => `st_${s.id}`)
          }
        }
        .width('100%')
        .height('100%')
        .backgroundColor(Color.Black)
        .clip(false)
      } else {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor(Color.Black)
      }

      // 图编页布局。
      Column() {
        Column() {
          Row() {
            Text($r('app.string.zl_edit_cancel'))
              .fontColor(Color.White)
              .fontSize(17)
              .padding({ left: 14, right: 10, top: 12, bottom: 12 })
              .onClick(() => {
                this.onCancel()
              })
            Blank()
            Image(this.canUndo ? $r('app.media.zl_undo') : $r('app.media.zl_undo_disable'))
              .width(ZLEditChrome.UNDO_CELL)
              .height(ZLEditChrome.UNDO_CELL)
              .objectFit(ImageFit.Contain)
              .padding(8)
              .opacity(this.canUndo ? 1 : 0.55)
              .onClick(() => {
                if (this.canUndo) {
                  this.editor.undo()
                  this.redrawCanvas()
                }
              })
            Image(this.canRedo ? $r('app.media.zl_redo') : $r('app.media.zl_redo_disable'))
              .width(ZLEditChrome.UNDO_CELL)
              .height(ZLEditChrome.UNDO_CELL)
              .objectFit(ImageFit.Contain)
              .padding(8)
              .margin({ right: 6 })
              .opacity(this.canRedo ? 1 : 0.55)
              .onClick(() => {
                if (this.canRedo) {
                  this.editor.redo()
                  this.redrawCanvas()
                }
              })
          }
          .width('100%')
          .height(ZLEditChrome.TOP_BAR_H)
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .height(ZLEditChrome.TOP_SHADOW_H + this.topSafe)
        .padding({ top: this.topSafe })
        .linearGradient({
          direction: GradientDirection.Bottom,
          colors: [['#59000000', 0], ['#00000000', 1]]
        })
        // Default：可点取消/撤销。
        .hitTestBehavior(HitTestMode.Default)

        if (this.mode === EditMode.CLIP && this.displayMap != null) {
          // 裁剪态底图布局。
          Stack() {
            Image(this.displayMap)
              .width(this.clipImgW)
              .height(this.clipImgH)
              .objectFit(ImageFit.Fill)
              .position({ x: this.clipImgL, y: this.clipImgT })
              .colorFilter(drawing.ColorFilter.createMatrixColorFilter(this.previewMatrixValues))
              .key(`zl_clip_img_${this.previewEpoch}_${this.clipEpoch}`)
            ZLClipFrameOverlay({
              imgW: this.imgW,
              imgH: this.imgH,
              keepSquare: this.clipKeepSquare || this.config.forceSquareClip,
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
                this.applyClipLocal(s)
              }
            })
              .width('100%')
              .height('100%')
              .key(`zl_clip_${this.clipEpoch}_${this.clipKeepSquare ? 1 : 0}`)
          }
          .width('100%')
          .layoutWeight(1)
          .clip(false)
        } else {
          Blank()
            .layoutWeight(1)
            .width('100%')
            .hitTestBehavior(HitTestMode.None)
        }

        Column() {
          if (this.mode !== EditMode.CLIP) {
            Column()
              .width('100%')
              .height(ZLEditChrome.BOTTOM_FADE_H)
              .linearGradient({
                direction: GradientDirection.Bottom,
                colors: [['#00000000', 0], ['#59000000', 1]]
              })
          }

          if (this.mode === EditMode.DRAW || this.mode === EditMode.ERASER) {
            ZLDrawColorBar({
              colors: this.config.defaultColors,
              selectedColor: this.drawColor,
              eraserSelected: this.mode === EditMode.ERASER,
              onEraser: () => {
                this.mode = EditMode.ERASER
              },
              onColor: (c: number) => {
                this.drawColor = c
                this.mode = EditMode.DRAW
              }
            })
          } else if (this.mode === EditMode.FILTER) {
            ZLFilterBar({
              items: this.filterItems,
              selectedId: this.filterId,
              epoch: this.filterThumbEpoch,
              onSelect: (id: string) => {
                this.applyFilter(ZLFilter.findById(id))
              }
            })
          } else if (this.mode === EditMode.ADJUST) {
            this.AdjustBar()
          } else if (this.mode === EditMode.CLIP) {
            this.ClipBar()
          }

          Row() {
            Scroll() {
              Row() {
                if (this.hasTool(ZLEditTool.DRAW)) {
                  this.ToolIcon(EditMode.DRAW)
                }
                if (this.hasTool(ZLEditTool.CLIP)) {
                  this.ToolIcon(EditMode.CLIP)
                }
                if (this.hasTool(ZLEditTool.TEXT)) {
                  this.ToolIcon(EditMode.TEXT)
                }
                if (this.hasTool(ZLEditTool.MOSAIC)) {
                  this.ToolIcon(EditMode.MOSAIC)
                }
                if (this.hasTool(ZLEditTool.FILTER)) {
                  this.ToolIcon(EditMode.FILTER)
                }
                if (this.hasTool(ZLEditTool.ADJUST)) {
                  this.ToolIcon(EditMode.ADJUST)
                }
              }
              .alignItems(VerticalAlign.Center)
            }
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)
            .layoutWeight(1)
            .height('100%')

            Text($r('app.string.zl_edit_done'))
              .fontColor(Color.White)
              .fontSize(ZLEditChrome.DONE_FONT)
              .fontWeight(FontWeight.Bold)
              .textAlign(TextAlign.Center)
              .padding({ left: 16, right: 16 })
              .height(ZLEditChrome.DONE_H)
              .constraintSize({ minWidth: ZLEditChrome.DONE_MIN_W })
              .borderRadius(ZLEditChrome.DONE_RADIUS)
              .backgroundColor(this.config.accentColor)
              .margin({ left: 12 })
              .opacity(this.exporting ? 0.5 : 1)
              .onClick(() => {
                void this.onDone()
              })
          }
          .width('100%')
          .height(ZLEditChrome.BOTTOM_BAR_H)
          .padding({ left: 12, right: 14 })
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .padding({ bottom: this.bottomSafe })
        .backgroundColor(ZLEditChrome.BOTTOM_BAR_BG)
        // Default 吃掉底栏区域命中。
        .hitTestBehavior(HitTestMode.Default)
      }
      .width('100%')
      .height('100%')
      // 拖贴纸时不抢命中。
      .hitTestBehavior(this.chromeHidden
        ? HitTestMode.None
        : (this.mode === EditMode.CLIP ? HitTestMode.Default : HitTestMode.Transparent))
      .opacity(this.chromeHidden ? 0 : 1)

      if (this.chromeHidden) {
        Column() {
          Image(this.ashbinHot ? $r('app.media.zl_ashbin_open') : $r('app.media.zl_ashbin'))
            .width(25)
            .height(25)
            .objectFit(ImageFit.Contain)
            .margin({ top: 15 })
          Text($r('app.string.zl_edit_text_remove_tip'))
            .width('100%')
            .height(34)
            .fontSize(12)
            .fontColor(Color.White)
            .textAlign(TextAlign.Center)
        }
        .width(ZLEditChrome.ASHBIN_W)
        .height(ZLEditChrome.ASHBIN_H)
        .alignItems(HorizontalAlign.Center)
        .borderRadius(ZLEditChrome.ASHBIN_RADIUS)
        .clip(true)
        .backgroundColor(this.ashbinHot ? '#FAF14F4F' : '#CC282828')
        .position({
          x: (this.canvasW - ZLEditChrome.ASHBIN_W) / 2,
          // 删除区底边距。
          y: this.canvasH - ZLEditChrome.ASHBIN_MARGIN_BOTTOM - ZLEditChrome.ASHBIN_H
        })
        .hitTestBehavior(HitTestMode.None)
      }

      if (this.showTextInput) {
        ZLInputTextOverlay({
          colors: this.config.defaultColors,
          initialText: this.textDraft,
          initialColor: this.textColor,
          initialStyle: this.textStyleDraft,
          onCancel: () => {
            this.showTextInput = false
            this.editingStickerId = -1
            this.mode = EditMode.NONE
          },
          onConfirm: (text: string, color: number, style: number) => {
            this.commitText(text, color, style)
          }
        })
          .key(`zl_txt_${this.editingStickerId}_${this.textDraft.length}`)
      }
      if (this.mosaicBusy) {
        Column() {
          LoadingProgress().width(48).height(48).color(Color.White)
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#66000000')
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
  }

  /** 是否启用工具。 */
  private hasTool(tool: ZLEditTool): boolean {
    const tools = this.config.tools
    for (let i = 0; i < tools.length; i++) {
      if (tools[i] === tool) {
        return true
      }
    }
    return false
  }

  /** 工具是否高亮（涂鸦含橡皮）。 */
  private isToolOn(m: EditMode): boolean {
    if (m === EditMode.DRAW) {
      return this.mode === EditMode.DRAW || this.mode === EditMode.ERASER
    }
    return this.mode === m
  }

  /** 底栏工具 icon。 */
  @Builder
  ToolIcon(m: EditMode) {
    // clip/text 无 selected 图。
    if (this.toolNeedsTint(m)) {
      Image(this.toolIconRes(m))
        .width(ZLEditChrome.TOOL_ICON)
        .height(ZLEditChrome.TOOL_ICON)
        .objectFit(ImageFit.Contain)
        .padding((ZLEditChrome.TOOL_CELL - ZLEditChrome.TOOL_ICON) / 2)
        .margin({ right: 2 })
        .fillColor(this.isToolOn(m) ? ZLEditChrome.ACCENT : Color.White)
        .onClick(() => {
          this.onToolClick(m)
        })
    } else {
      Image(this.toolIconRes(m))
        .width(ZLEditChrome.TOOL_ICON)
        .height(ZLEditChrome.TOOL_ICON)
        .objectFit(ImageFit.Contain)
        .padding((ZLEditChrome.TOOL_CELL - ZLEditChrome.TOOL_ICON) / 2)
        .margin({ right: 2 })
        .onClick(() => {
          this.onToolClick(m)
        })
    }
  }

  /** 裁剪/文字选中着色。 */
  private toolNeedsTint(m: EditMode): boolean {
    return m === EditMode.CLIP || m === EditMode.TEXT
  }

  /** 按工具与选中态返回 media 资源。 */
  private toolIconRes(m: EditMode): Resource {
    const on = this.isToolOn(m)
    if (m === EditMode.DRAW) {
      return on ? $r('app.media.zl_draw_line_selected') : $r('app.media.zl_draw_line')
    }
    if (m === EditMode.CLIP) {
      return $r('app.media.zl_clip')
    }
    if (m === EditMode.TEXT) {
      return $r('app.media.zl_text_sticker')
    }
    if (m === EditMode.MOSAIC) {
      return on ? $r('app.media.zl_mosaic_selected') : $r('app.media.zl_mosaic')
    }
    if (m === EditMode.FILTER) {
      return on ? $r('app.media.zl_filter_selected') : $r('app.media.zl_filter')
    }
    return on ? $r('app.media.zl_adjust_selected') : $r('app.media.zl_adjust')
  }

  @Builder
  AdjustBar() {
    Column() {
      this.OneSlider($r('app.string.zl_edit_brightness'), this.adjustBrightness, (v: number) => {
        this.adjustBrightness = v
        this.previewAdjust()
      })
      this.OneSlider($r('app.string.zl_edit_contrast'), this.adjustContrast, (v: number) => {
        this.adjustContrast = v
        this.previewAdjust()
      })
      this.OneSlider($r('app.string.zl_edit_saturation'), this.adjustSaturation, (v: number) => {
        this.adjustSaturation = v
        this.previewAdjust()
      })
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 10, bottom: 10 })
    .backgroundColor(ZLEditChrome.SECONDARY_BG)
  }

  @Builder
  OneSlider(label: Resource, value: number, onChange: (v: number) => void) {
    Row() {
      Text(label).fontSize(13).fontColor(Color.White).width(68)
      Slider({ value: (value + 1) * 50, min: 0, max: 100, step: 1 })
        .layoutWeight(1)
        .selectedColor(ZLEditChrome.ACCENT)
        .onChange((v: number) => {
          onChange(v / 50 - 1)
        })
        .onTouch((e: TouchEvent) => {
          if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
            this.commitAdjust()
          }
        })
    }
    .width('100%')
    .height(40)
  }

  @Builder
  ClipBar() {
    Row() {
      Text($r('app.string.zl_edit_clip_rotate'))
        .fontSize(15)
        .fontColor(Color.White)
        .padding({ left: 14, right: 14, top: 12, bottom: 12 })
        .onClick(() => {
          void this.rotateClipLeft()
        })
      Text($r('app.string.zl_edit_clip_square'))
        .fontSize(15)
        .fontColor(this.clipKeepSquare ? ZLEditChrome.ACCENT : Color.White)
        .padding({ left: 14, right: 14, top: 12, bottom: 12 })
        .onClick(() => {
          // 重置正方形裁剪框。
          this.clearClipSeed()
          this.clipKeepSquare = true
          this.clipEpoch++
        })
      Text($r('app.string.zl_edit_clip_free'))
        .fontSize(15)
        .fontColor(!this.clipKeepSquare ? ZLEditChrome.ACCENT : Color.White)
        .padding({ left: 14, right: 14, top: 12, bottom: 12 })
        .enabled(!this.config.forceSquareClip)
        .opacity(this.config.forceSquareClip ? 0.4 : 1)
        .onClick(() => {
          if (this.config.forceSquareClip) {
            return
          }
          // 裁剪框贴紧整图。
          this.clearClipSeed()
          this.clipKeepSquare = false
          this.clipEpoch++
        })
      Text($r('app.string.zl_edit_clip_apply'))
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(ZLEditChrome.ACCENT)
        .padding({ left: 14, right: 14, top: 12, bottom: 12 })
        .onClick(() => {
          void this.applyClipNow()
        })
    }
    .width('100%')
    .height(52)
    .justifyContent(FlexAlign.SpaceEvenly)
    .backgroundColor(ZLEditChrome.SECONDARY_BG)
  }

  /** 清空旋转恢复种子。 */
  private clearClipSeed(): void {
    this.clipSeedL = -1
    this.clipSeedT = -1
    this.clipSeedR = -1
    this.clipSeedB = -1
  }

  /** 裁剪态逆时针旋转 90°。 */
  private async rotateClipLeft(): Promise<void> {
    if (this.baseMap == null || this.mode !== EditMode.CLIP) {
      return
    }
    const old = this.clipStatus.copy()
    const rotated = await BitmapSampler.rotateLeft90(this.baseMap)
    if (rotated == null) {
      return
    }
    // (l,t,r,b) → (t, 1-r, b, 1-l)
    const next = new ZLClipStatus(
      old.top,
      1 - old.right,
      old.bottom,
      1 - old.left
    )
    if (this.displayMap !== this.baseMap) {
      this.safeRelease(this.displayMap)
    }
    this.safeRelease(this.mosaicBase)
    this.safeRelease(this.baseMap)
    this.baseMap = rotated
    this.displayMap = rotated
    this.mosaicBase = null
    this.drawPaths = []
    this.mosaicPaths = []
    this.stickers = []
    this.editor.clear()
    this.applyClipLocal(next)
    this.clipSeedL = next.left
    this.clipSeedT = next.top
    this.clipSeedR = next.right
    this.clipSeedB = next.bottom
    try {
      const info = await rotated.getImageInfo()
      this.imgW = info.size.width
      this.imgH = info.size.height
    } catch (_e) {
    }
    this.syncPreviewColorFilter()
    this.previewEpoch++
    this.clipEpoch++
  }

  /** 同步裁剪矩形。 */
  private applyClipLocal(s: ZLClipStatus): void {
    this.clipStatus = s
  }

  /** 解码底图。 */
  private async loadImage(): Promise<void> {
    this.loading = true
    if (!isZlSandboxUri(this.sourceUri)) {
      const hint = ZLPickerNormalizer.buildFileNameHint(this.sourceUri, false, 0)
      const sandbox = await copyUriToSandbox(this.sourceUri, hint)
      if (sandbox.length > 0) {
        this.sourceUri = sandbox
      }
    }
    const pm = await BitmapSampler.decode(this.sourceUri)
    if (pm == null) {
      this.loading = false
      this.finish(null)
      return
    }
    this.baseMap = pm
    try {
      const info = await pm.getImageInfo()
      this.imgW = info.size.width
      this.imgH = info.size.height
    } catch (_e) {
      this.imgW = 1
      this.imgH = 1
    }
    this.displayMap = pm
    this.previewEpoch++
    this.loading = false
    if (this.mode === EditMode.CLIP) {
      this.clipEpoch++
    }
    this.syncPreviewColorFilter()
    this.redrawCanvas()
    void this.buildFilterThumbs()
  }

  /** 首次进入马赛克时生成底图。 */
  private async ensureMosaicBase(): Promise<void> {
    if (this.mosaicBase != null || this.baseMap == null) {
      return
    }
    this.mosaicBusy = true
    try {
      this.mosaicBase = await PixelateHelper.pixelate(this.baseMap, 24)
    } finally {
      this.mosaicBusy = false
    }
  }

  /** 滤镜条缩略→沙箱 JPEG。 */
  private async buildFilterThumbs(): Promise<void> {
    if (this.sourceUri.length === 0) {
      return
    }
    let thumbSrc = await BitmapSampler.decode(this.sourceUri, 160)
    if (thumbSrc == null && this.baseMap != null) {
      // 从底图生成滤镜缩略。
      thumbSrc = this.baseMap
    }
    const list: FilterThumbItem[] = []
    const filters = ZLFilter.defaults()
    for (let i = 0; i < filters.length; i++) {
      const f = filters[i]
      let uri = ''
      if (thumbSrc != null) {
        try {
          const baked = await f.apply(thumbSrc)
          if (baked != null) {
            const out = await EditExportHelper.writeSandboxJpeg(baked, 78)
            if (out != null) {
              uri = out
            }
            if (baked !== thumbSrc && baked !== this.baseMap) {
              this.safeRelease(baked)
            }
          }
        } catch (_e) {
          uri = ''
        }
      }
      list.push(new FilterThumbItem(f.id, uri))
    }
    if (thumbSrc != null && thumbSrc !== this.baseMap) {
      this.safeRelease(thumbSrc)
    }
    this.filterItems = list
    this.filterThumbEpoch++
  }

  /** 合并预览滤镜。 */
  private syncPreviewColorFilter(): void {
    this.adjust = new ZLAdjustStatus(this.adjustBrightness, this.adjustContrast, this.adjustSaturation)
    const filterM = this.filter.getMatrix()
    const hasAdjust = !this.adjust.isIdentity()
    if (filterM == null && !hasAdjust) {
      this.previewMatrixValues = ColorMatrix44.identityValues()
      return
    }
    let matrix: ColorMatrix44
    if (filterM != null && hasAdjust) {
      matrix = ColorMatrixHelper.concat(filterM, ColorMatrixHelper.fromAdjust(this.adjust))
    } else if (filterM != null) {
      matrix = ColorMatrixHelper.copy(filterM)
    } else {
      matrix = ColorMatrixHelper.fromAdjust(this.adjust)
    }
    this.previewMatrixValues = ColorMatrixHelper.toDrawingFilterValues(matrix)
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

  /** 释放底图/预览/马赛克底图。 */
  private releaseMaps(): void {
    if (this.displayMap !== this.baseMap) {
      this.safeRelease(this.displayMap)
    }
    this.safeRelease(this.mosaicBase)
    this.safeRelease(this.baseMap)
    this.displayMap = null
    this.mosaicBase = null
    this.baseMap = null
  }

  /** 结束编辑。 */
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

  /** 取消编辑并关闭。 */
  private onCancel(): void {
    this.finish(null)
  }

  /** 导出编辑结果。 */
  private async onDone(): Promise<void> {
    if (this.exporting || this.baseMap == null) {
      return
    }
    if (this.mode === EditMode.CLIP) {
      await this.applyClipNow()
    }
    this.exporting = true
    try {
      const composed = await this.composeFinal()
      if (composed == null) {
        this.finish(null)
        return
      }
      const out = await EditExportHelper.writeSandboxJpeg(composed, 92)
      if (composed !== this.baseMap && composed !== this.displayMap) {
        this.safeRelease(composed)
      }
      this.finish(out)
    } finally {
      this.exporting = false
    }
  }

  /** 应用当前裁剪框到底图。 */
  private async applyClipNow(): Promise<void> {
    if (this.baseMap == null) {
      return
    }
    if (this.clipStatus.isIdentity()) {
      this.clearClipSeed()
      this.mode = EditMode.NONE
      this.previewEpoch++
      this.redrawCanvas()
      return
    }
    const old = this.clipStatus.copy()
    const cropped = await BitmapSampler.cropNormalized(
      this.baseMap, this.clipStatus.left, this.clipStatus.top, this.clipStatus.right, this.clipStatus.bottom)
    if (cropped == null) {
      return
    }
    if (this.displayMap !== this.baseMap) {
      this.safeRelease(this.displayMap)
    }
    this.safeRelease(this.mosaicBase)
    this.safeRelease(this.baseMap)
    this.baseMap = cropped
    this.displayMap = cropped
    this.filter = ZLFilter.NORMAL
    this.filterId = ZLFilter.NORMAL.id
    this.adjust = new ZLAdjustStatus()
    this.adjustCommitted = new ZLAdjustStatus()
    this.adjustBrightness = 0
    this.adjustContrast = 0
    this.adjustSaturation = 0
    this.drawPaths = []
    this.mosaicPaths = []
    this.stickers = []
    this.clearClipSeed()
    this.applyClipLocal(new ZLClipStatus())
    this.mode = EditMode.NONE
    this.editor.clear()
    this.editor.storeAction(ZLEditorAction.clip(old, new ZLClipStatus()))
    try {
      const info = await cropped.getImageInfo()
      this.imgW = info.size.width
      this.imgH = info.size.height
    } catch (_e) {
    }
    // 延后生成马赛克底图。
    this.mosaicBase = null
    this.syncPreviewColorFilter()
    this.previewEpoch++
    this.redrawCanvas()
    void this.buildFilterThumbs()
  }

  /** 导出编辑图。 */
  private async composeFinal(): Promise<image.PixelMap | null> {
    if (this.baseMap == null) {
      return null
    }
    if (this.mosaicPaths.length > 0) {
      await this.ensureMosaicBase()
    }
    let owned: image.PixelMap | null = null
    let filtered: image.PixelMap
    if (this.filter.isNormal()) {
      filtered = this.baseMap
    } else {
      const applied = await this.filter.apply(this.baseMap)
      if (applied == null) {
        filtered = this.baseMap
      } else {
        filtered = applied
        if (filtered !== this.baseMap) {
          owned = filtered
        }
      }
    }
    if (!this.adjust.isIdentity()) {
      const matrix = ColorMatrixHelper.fromAdjust(this.adjust)
      const adjusted = await ColorMatrixHelper.applyToPixelMap(filtered, matrix)
      if (adjusted != null) {
        if (owned != null && owned !== adjusted) {
          this.safeRelease(owned)
        }
        owned = adjusted
        filtered = adjusted
      }
    }
    const baked = await PixelBakeHelper.bake(
      filtered, this.drawPaths, this.mosaicPaths, this.mosaicBase, this.stickers, this.contentScale())
    if (baked != null) {
      if (owned != null && owned !== baked) {
        this.safeRelease(owned)
      }
      return baked
    }
    return filtered
  }

  /** 切换底栏工具。 */
  private onToolClick(m: EditMode): void {
    if (m === EditMode.TEXT) {
      this.mode = EditMode.TEXT
      this.editingStickerId = -1
      this.textDraft = ''
      this.textColor = this.config.defaultColors.length > 0 ? this.config.defaultColors[0] : 0xFFFFFFFF
      this.textStyleDraft = ZLTextStyle.NORMAL
      this.showTextInput = true
      return
    }
    this.showTextInput = false
    this.editingStickerId = -1
    if (m === EditMode.CLIP) {
      this.mode = EditMode.CLIP
      // 默认自由裁（整图进框）。
      this.clearClipSeed()
      this.applyClipLocal(new ZLClipStatus())
      this.clipKeepSquare = this.config.forceSquareClip
      this.clipEpoch++
      return
    }
    if (m === EditMode.MOSAIC) {
      this.mode = this.mode === EditMode.MOSAIC ? EditMode.NONE : EditMode.MOSAIC
      if (this.mode === EditMode.MOSAIC) {
        void this.ensureMosaicBase()
      }
      return
    }
    this.mode = this.mode === m ? EditMode.NONE : m
  }

  /** 切换滤镜。 */
  private applyFilter(f: ZLFilter): void {
    if (this.filter.id === f.id) {
      return
    }
    const old = this.filter
    this.filter = f
    this.filterId = f.id
    this.editor.storeAction(ZLEditorAction.filter(old, f))
    this.syncPreviewColorFilter()
  }

  /** 滑杆拖动：即时更新预览矩阵。 */
  private previewAdjust(): void {
    this.syncPreviewColorFilter()
  }

  /** 松手提交调色 undo。 */
  private commitAdjust(): void {
    const next = new ZLAdjustStatus(this.adjustBrightness, this.adjustContrast, this.adjustSaturation)
    this.syncPreviewColorFilter()
    if (this.adjustCommitted.equals(next)) {
      return
    }
    const old = this.adjustCommitted.copy()
    this.adjust = next
    this.adjustCommitted = next.copy()
    this.editor.storeAction(ZLEditorAction.adjust(old, next.copy()))
  }

  /** 确认文字贴纸。 */
  private commitText(text: string, color: number, style: number): void {
    const t = text.trim()
    this.showTextInput = false
    this.mode = EditMode.NONE
    if (t.length === 0) {
      this.editingStickerId = -1
      return
    }
    if (this.editingStickerId >= 0) {
      const idx = this.findStickerIndex(this.editingStickerId)
      if (idx >= 0) {
        const old = this.stickers[idx].copy()
        this.stickers[idx].text = t
        this.stickers[idx].color = color
        this.stickers[idx].style = style
        this.editor.storeAction(ZLEditorAction.sticker(old, this.stickers[idx].copy()))
        this.stickers = this.stickers.slice()
      }
      this.editingStickerId = -1
      return
    }
    const sticker = new ZLTextStickerState(this.nextStickerId++, t, color, 0.5, 0.5, 1, style)
    this.stickers = this.stickers.concat([sticker])
    this.editor.storeAction(ZLEditorAction.sticker(null, sticker.copy()))
  }

  /** 画布是否接管涂鸦/马赛克触摸。 */
  private canvasHitsDraw(): boolean {
    return this.mode === EditMode.DRAW || this.mode === EditMode.ERASER || this.mode === EditMode.MOSAIC
  }

  /** 查找贴纸下标。 */
  private findStickerIndex(id: number): number {
    for (let i = 0; i < this.stickers.length; i++) {
      if (this.stickers[i].id === id) {
        return i
      }
    }
    return -1
  }

  /** 画布触摸分发。 */
  private handleTouch(e: TouchEvent): void {
    if (e.touches.length === 0 && e.type !== TouchType.Up && e.type !== TouchType.Cancel) {
      return
    }
    const t = e.touches.length > 0 ? e.touches[0] : null
    const ix = t != null ? this.mapX(t.x) : 0
    const iy = t != null ? this.mapY(t.y) : 0

    if (this.mode === EditMode.DRAW) {
      this.handleDrawTouch(e, ix, iy)
      return
    }
    if (this.mode === EditMode.ERASER) {
      const ty = t != null ? t.y : -1
      if ((e.type === TouchType.Down || e.type === TouchType.Move) &&
        (ty < 0 || !this.isTouchInChromeBand(ty))) {
        this.eraseAt(ix, iy)
      }
      return
    }
    if (this.mode === EditMode.MOSAIC) {
      const ty = t != null ? t.y : -1
      if (e.type === TouchType.Down && ty >= 0 && this.isTouchInChromeBand(ty)) {
        return
      }
      this.handleMosaicTouch(e, ix, iy)
    }
  }

  /** 底图 Contain 缩放比。 */
  private contentScale(): number {
    return Math.min(
      this.canvasW / Math.max(1, this.imgW),
      this.canvasH / Math.max(1, this.imgH)
    )
  }

  /** 底图左上角在画布上的原点。 */
  private contentOriginX(): number {
    return (this.canvasW - this.imgW * this.contentScale()) / 2
  }

  /** 底图顶部在画布上的原点。 */
  private contentOriginY(): number {
    return (this.canvasH - this.imgH * this.contentScale()) / 2
  }

  /** 图像线宽。 */
  private displayStrokeWidthPx(): number {
    const scale = Math.max(0.05, this.contentScale())
    return Math.max(3, Math.round(ZLEditChrome.DRAW_STROKE_VP / scale))
  }

  /** 涂鸦笔画 Down/Move/Up。 */
  private handleDrawTouch(e: TouchEvent, ix: number, iy: number): void {
    if (e.type === TouchType.Down) {
      const t = e.touches.length > 0 ? e.touches[0] : null
      if (t != null && this.isTouchInChromeBand(t.y)) {
        this.currentDraw = null
        return
      }
      this.currentDraw = new DrawPath(this.drawColor, this.displayStrokeWidthPx(), ix, iy, this.imgW, this.imgH)
    } else if (e.type === TouchType.Move && this.currentDraw != null) {
      this.currentDraw.addPoint(ix, iy)
      this.redrawCanvas()
    } else if ((e.type === TouchType.Up || e.type === TouchType.Cancel) && this.currentDraw != null) {
      this.currentDraw.finish()
      this.drawPaths.push(this.currentDraw)
      this.editor.storeAction(ZLEditorAction.draw(this.currentDraw))
      this.currentDraw = null
      this.redrawCanvas()
    }
  }

  /** 是否点在浮层。 */
  private isTouchInChromeBand(y: number): boolean {
    const topH = ZLEditChrome.TOP_SHADOW_H + this.topSafe
    const bottomH = ZLEditChrome.BOTTOM_FADE_H + 52 + ZLEditChrome.BOTTOM_BAR_H + this.bottomSafe
    return y < topH || y > this.canvasH - bottomH
  }

  /** 马赛克笔画。 */
  private handleMosaicTouch(e: TouchEvent, ix: number, iy: number): void {
    if (this.mosaicBusy || this.mosaicBase == null) {
      return
    }
    if (e.type === TouchType.Down) {
      const brush = Math.max(24, Math.round(this.displayStrokeWidthPx() * 2.2))
      this.currentMosaic = new MosaicPath(brush, ix, iy, this.imgW, this.imgH)
    } else if (e.type === TouchType.Move && this.currentMosaic != null) {
      this.currentMosaic.addPoint(ix, iy)
      this.redrawCanvas()
    } else if ((e.type === TouchType.Up || e.type === TouchType.Cancel) && this.currentMosaic != null) {
      this.currentMosaic.finish()
      this.mosaicPaths.push(this.currentMosaic)
      this.editor.storeAction(ZLEditorAction.mosaic(this.currentMosaic))
      this.currentMosaic = null
      this.redrawCanvas()
    }
  }

  /** 拖贴纸开始：藏浮层、出删除区。 */
  private beginStickerDrag(s: ZLTextStickerState): void {
    this.dragStickerStart = s.copy()
    this.chromeHidden = true
    this.ashbinHot = false
    this.dragDimId = -1
  }

  /** 拖动中：命中删除区高亮。 */
  private onStickerDragging(s: ZLTextStickerState, vx: number, vy: number): void {
    const hot = this.isOverAshbin(vx, vy)
    if (hot !== this.ashbinHot) {
      this.ashbinHot = hot
    }
    const dim = hot ? s.id : -1
    if (dim !== this.dragDimId) {
      this.dragDimId = dim
    }
  }

  /** 结束贴纸拖动。 */
  private endStickerDrag(s: ZLTextStickerState, vx: number, vy: number): void {
    const start = this.dragStickerStart
    this.dragStickerStart = null
    this.chromeHidden = false
    this.ashbinHot = false
    this.dragDimId = -1
    if (this.isOverAshbin(vx, vy) && start != null) {
      this.stickers = this.stickers.filter((x: ZLTextStickerState) => x.id !== s.id)
      this.editor.storeAction(ZLEditorAction.sticker(start, null))
      return
    }
    if (start != null &&
      (Math.abs(s.centerXNorm - start.centerXNorm) > 0.002 ||
        Math.abs(s.centerYNorm - start.centerYNorm) > 0.002)) {
      this.editor.storeAction(ZLEditorAction.sticker(start, s.copy()))
    }
  }

  /** 屏坐标是否落在删除区。 */
  private isOverAshbin(vx: number, vy: number): boolean {
    const l = (this.canvasW - ZLEditChrome.ASHBIN_W) / 2
    const t = this.canvasH - ZLEditChrome.ASHBIN_MARGIN_BOTTOM - ZLEditChrome.ASHBIN_H
    const r = l + ZLEditChrome.ASHBIN_W
    const b = t + ZLEditChrome.ASHBIN_H
    return vx >= l && vx <= r && vy >= t && vy <= b
  }

  /** 打开贴纸全屏再编辑。 */
  private openStickerEditor(s: ZLTextStickerState): void {
    this.editingStickerId = s.id
    this.textDraft = s.text
    this.textColor = s.color
    this.textStyleDraft = s.style
    this.mode = EditMode.TEXT
    this.showTextInput = true
  }

  /** 视图 X → 图像像素 X。 */
  private mapX(x: number): number {
    return (x - this.contentOriginX()) / Math.max(0.001, this.contentScale())
  }

  /** 视图 Y → 图像像素 Y。 */
  private mapY(y: number): number {
    return (y - this.contentOriginY()) / Math.max(0.001, this.contentScale())
  }

  /** 橡皮命中删除涂鸦路径。 */
  private eraseAt(x: number, y: number): void {
    const removed: DrawPath[] = []
    const remain: DrawPath[] = []
    for (let i = 0; i < this.drawPaths.length; i++) {
      const p = this.drawPaths[i]
      if (p.hitTest(x, y, 12)) {
        removed.push(p)
      } else {
        remain.push(p)
      }
    }
    if (removed.length === 0) {
      return
    }
    this.drawPaths = remain
    this.editor.storeAction(ZLEditorAction.eraser(removed))
    this.redrawCanvas()
  }

  /** 重绘叠加层。 */
  private redrawCanvas(): void {
    const ctx = this.canvasCtx
    if (this.canvasW <= 1 || this.canvasH <= 1) {
      return
    }
    ctx.clearRect(0, 0, this.canvasW, this.canvasH)
    const scale = this.contentScale()
    const left = this.contentOriginX()
    const top = this.contentOriginY()

    ctx.save()
    ctx.translate(left, top)
    ctx.scale(scale, scale)
    const allMosaic: MosaicPath[] = this.mosaicPaths.slice()
    if (this.currentMosaic != null) {
      allMosaic.push(this.currentMosaic)
    }
    this.paintMosaicReveal(ctx, allMosaic)
    ctx.restore()

    for (let i = 0; i < this.drawPaths.length; i++) {
      this.drawPaths[i].strokeOnScreen(ctx, left, top, scale)
    }
    if (this.currentDraw != null) {
      this.currentDraw.strokeOnScreen(ctx, left, top, scale)
    }
  }

  /** 绘制马赛克。 */
  private paintMosaicReveal(ctx: CanvasRenderingContext2D, paths: MosaicPath[]): void {
    if (paths.length === 0 || this.mosaicBase == null) {
      return
    }
    const iw = this.imgW
    const ih = this.imgH
    ctx.save()
    ctx.beginPath()
    for (let pi = 0; pi < paths.length; pi++) {
      const path = paths[pi]
      const pts = path.getPoints()
      const radius = Math.max(2, path.strokeWidthPx / 2)
      if (pts.length === 0) {
        continue
      }
      for (let i = 0; i < pts.length; i++) {
        const x = pts[i].x * iw
        const y = pts[i].y * ih
        ctx.moveTo(x + radius, y)
        ctx.arc(x, y, radius, 0, Math.PI * 2)
      }
      for (let i = 1; i < pts.length; i++) {
        const ax = pts[i - 1].x * iw
        const ay = pts[i - 1].y * ih
        const bx = pts[i].x * iw
        const by = pts[i].y * ih
        const dist = Math.hypot(bx - ax, by - ay)
        const step = Math.max(radius * 0.85, 1)
        const steps = Math.max(1, Math.ceil(dist / step))
        for (let s = 1; s < steps; s++) {
          const t = s / steps
          const x = ax + (bx - ax) * t
          const y = ay + (by - ay) * t
          ctx.moveTo(x + radius, y)
          ctx.arc(x, y, radius, 0, Math.PI * 2)
        }
      }
    }
    ctx.clip()
    try {
      ctx.drawImage(this.mosaicBase, 0, 0, iw, ih)
    } catch (_e) {
    }
    ctx.restore()
  }

  /** 撤销回放贴纸增删改。 */
  private applyStickerUndo(a: ZLEditorAction): void {
    if (a.oldSticker != null && a.newSticker != null) {
      const idx = this.findStickerIndex(a.newSticker.id)
      if (idx >= 0) {
        const next = this.stickers.slice()
        next[idx] = a.oldSticker.copy()
        this.stickers = next
      }
    } else if (a.newSticker != null) {
      const id = a.newSticker.id
      this.stickers = this.stickers.filter((s: ZLTextStickerState) => s.id !== id)
    } else if (a.oldSticker != null) {
      this.stickers = this.stickers.concat([a.oldSticker.copy()])
    }
  }

  /** 重做回放贴纸增删改。 */
  private applyStickerRedo(a: ZLEditorAction): void {
    if (a.oldSticker != null && a.newSticker != null) {
      const idx = this.findStickerIndex(a.oldSticker.id)
      if (idx >= 0) {
        const next = this.stickers.slice()
        next[idx] = a.newSticker.copy()
        this.stickers = next
      }
    } else if (a.newSticker != null) {
      this.stickers = this.stickers.concat([a.newSticker.copy()])
    } else if (a.oldSticker != null) {
      const id = a.oldSticker.id
      this.stickers = this.stickers.filter((s: ZLTextStickerState) => s.id !== id)
    }
  }

  /** 撤销单条 action。 */
  private applyUndo(a: ZLEditorAction): void {
    if (a.type === ZLEditorActionType.DRAW && a.drawPath != null) {
      this.drawPaths = this.drawPaths.filter((p: DrawPath) => p !== a.drawPath)
    } else if (a.type === ZLEditorActionType.ERASER) {
      for (let i = 0; i < a.eraserRemoved.length; i++) {
        this.drawPaths.push(a.eraserRemoved[i])
      }
    } else if (a.type === ZLEditorActionType.MOSAIC && a.mosaicPath != null) {
      this.mosaicPaths = this.mosaicPaths.filter((p: MosaicPath) => p !== a.mosaicPath)
    } else if (a.type === ZLEditorActionType.STICKER) {
      this.applyStickerUndo(a)
    } else if (a.type === ZLEditorActionType.FILTER && a.oldFilter != null) {
      this.filter = a.oldFilter
      this.filterId = a.oldFilter.id
      this.syncPreviewColorFilter()
    } else if (a.type === ZLEditorActionType.ADJUST && a.oldAdjust != null) {
      this.adjust = a.oldAdjust.copy()
      this.adjustCommitted = a.oldAdjust.copy()
      this.adjustBrightness = this.adjust.brightness
      this.adjustContrast = this.adjust.contrast
      this.adjustSaturation = this.adjust.saturation
      this.syncPreviewColorFilter()
    } else if (a.type === ZLEditorActionType.CLIP && a.oldClip != null) {
      this.applyClipLocal(a.oldClip.copy())
      this.clipEpoch++
    }
  }

  /** 重做单条 action。 */
  private applyRedo(a: ZLEditorAction): void {
    if (a.type === ZLEditorActionType.DRAW && a.drawPath != null) {
      this.drawPaths.push(a.drawPath)
    } else if (a.type === ZLEditorActionType.ERASER) {
      const removed = a.eraserRemoved
      this.drawPaths = this.drawPaths.filter((p: DrawPath) => removed.indexOf(p) < 0)
    } else if (a.type === ZLEditorActionType.MOSAIC && a.mosaicPath != null) {
      this.mosaicPaths.push(a.mosaicPath)
    } else if (a.type === ZLEditorActionType.STICKER) {
      this.applyStickerRedo(a)
    } else if (a.type === ZLEditorActionType.FILTER && a.newFilter != null) {
      this.filter = a.newFilter
      this.filterId = a.newFilter.id
      this.syncPreviewColorFilter()
    } else if (a.type === ZLEditorActionType.ADJUST && a.newAdjust != null) {
      this.adjust = a.newAdjust.copy()
      this.adjustCommitted = a.newAdjust.copy()
      this.adjustBrightness = this.adjust.brightness
      this.adjustContrast = this.adjust.contrast
      this.adjustSaturation = this.adjust.saturation
      this.syncPreviewColorFilter()
    } else if (a.type === ZLEditorActionType.CLIP && a.newClip != null) {
      this.applyClipLocal(a.newClip.copy())
      this.clipEpoch++
    }
  }
}
