# zlphotobrowser_harmony

找事 App 组件库 · [github.com/unthetc/zlphoto-hm](https://github.com/unthetc/zlphoto-hm)

下载找事 App：[官网](https://quzhaoshi.com/) · [鸿蒙应用市场](https://appgallery.huawei.com/app/detail?id=com.zhaoshi.harm)

HarmonyOS 选图 + 图片编辑 HAR。公开开关取自 [ZLPhotoBrowser](https://github.com/longitachi/ZLPhotoBrowser) 产品已用子集。

## 安装

```bash
ohpm install zlphotobrowser_harmony
```

本地 HAR：

```json5
"dependencies": {
  "zlphotobrowser_harmony": "file:./libs/zlphotobrowser_harmony-1.0.0.har"
}
```

## 使用

```ts
import {
  ZLPhotoPicker,
  ZLPhotoConfiguration,
} from 'zlphotobrowser_harmony'

const items = await ZLPhotoPicker.pick(ZLPhotoConfiguration.images(9), uiContext)
```

## License

Apache-2.0。见 `LICENSE` 与 `NOTICE`。
