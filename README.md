# zlphoto-hm

找事 App 组件库 · [github.com/unthetc/zlphoto-hm](https://github.com/unthetc/zlphoto-hm)

下载找事 App：[官网](https://quzhaoshi.com/) · [鸿蒙应用市场](https://appgallery.huawei.com/app/detail?id=com.zhaoshi.harm)

HarmonyOS HAR：选图 + 图片编辑。公开开关取自 [ZLPhotoBrowser](https://github.com/longitachi/ZLPhotoBrowser) 产品已用子集。

## Modules

| Path | Role |
|------|------|
| `zlphotobrowser/` | HAR library |
| `sample/` | Standalone entry Ability（仅依赖 HAR） |

用 DevEco 打开本仓根目录，运行 `sample`。签名可用自动签名。  
开发态：`oh-package.json5` / `hvigor/hvigor-config.json5` 的 `modelVersion` 均为 **6.0.2**。

## Public API

```ts
import {
  ZLPhotoPicker,
  ZLPhotoPreview,
  ZLEditImage,
  ZLPhotoConfiguration,
  ZLPhotoUIConfiguration,
  ZLBottomToggleOption,
  ZLEditImageConfiguration,
  ZLEditTool,
  ZLMediaItem,
} from 'zlphotobrowser_harmony'

await ZLPhotoPicker.pick(ZLPhotoConfiguration.images(9), uiContext)
await ZLEditImage.open(uiContext, uri, ZLEditImageConfiguration.avatar())

// Nested
config.ui.themeColor              // '#FF07C160'
config.ui.showIndexOnSelectBtn
config.maxSelectVideoDurationSec  // 120; <=0 unlimited
config.editImageConfiguration
config.editAfterSelectThumbnailImage // avatar: tap thumb → edit; maxSelectCount=1
```

Factories：`images` / `videos` / `imagesOrVideo` / `mixed` / `ZLEditImageConfiguration.avatar()`。

Avatar（点缩略图直进**专用裁剪页**，完成即回传，宿主勿再二次 `ZLEditImage.open`）：

```ts
const config = ZLPhotoConfiguration.images(1, true)
config.editAfterSelectThumbnailImage = true
config.editImageConfiguration = ZLEditImageConfiguration.avatar() // → ZLClipImagePage
config.ui.showIndexOnSelectBtn = false
const items = await ZLPhotoPicker.pick(config, uiContext)
```

Album bottom-bar toggle:

```ts
const config = ZLPhotoConfiguration.mixed(9)
config.bottomToggle = new ZLBottomToggleOption(label, 3, true)
const items = await ZLPhotoPicker.pick(config, uiContext)
const enabled = config.bottomToggle.checked
```

The system-picker fallback (no media permission) has no bottom bar, so `checked` keeps its initial value.

iOS 字段映射见 Android README 同表。

## 接入

中心仓审核通过后：

```bash
ohpm install zlphotobrowser_harmony
```

也可从 [GitHub Release 1.0.0](https://github.com/unthetc/zlphoto-hm/releases/tag/1.0.0) 下载 HAR：

```json5
"dependencies": {
  "zlphotobrowser_harmony": "file:./libs/zlphotobrowser_harmony-1.0.0.har"
}
```

## License

Apache-2.0. See `LICENSE` and `NOTICE`.
