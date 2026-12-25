import { taskpool } from '@kit.ArkTS'

/** 后台像素块平均。 */
@Concurrent
export function pixelateConcurrent(
  buffer: ArrayBuffer,
  width: number,
  height: number,
  blockSize: number
): ArrayBuffer {
  const w = width
  const h = height
  const block = blockSize > 4 ? blockSize : 4
  const src = new Uint8Array(buffer)
  const outBuf = new ArrayBuffer(w * h * 4)
  const out = new Uint8Array(outBuf)
  for (let by = 0; by < h; by += block) {
    for (let bx = 0; bx < w; bx += block) {
      let r = 0
      let g = 0
      let b = 0
      let a = 0
      let count = 0
      const y2 = Math.min(h, by + block)
      const x2 = Math.min(w, bx + block)
      for (let y = by; y < y2; y++) {
        for (let x = bx; x < x2; x++) {
          const i = (y * w + x) * 4
          r += src[i]
          g += src[i + 1]
          b += src[i + 2]
          a += src[i + 3]
          count++
        }
      }
      if (count === 0) {
        continue
      }
      r = Math.round(r / count)
      g = Math.round(g / count)
      b = Math.round(b / count)
      a = Math.round(a / count)
      for (let y = by; y < y2; y++) {
        for (let x = bx; x < x2; x++) {
          const i = (y * w + x) * 4
          out[i] = r
          out[i + 1] = g
          out[i + 2] = b
          out[i + 3] = a
        }
      }
    }
  }
  return outBuf
}

/** 提交像素化任务。 */
export async function runPixelateTask(
  buffer: ArrayBuffer,
  width: number,
  height: number,
  block: number
): Promise<ArrayBuffer | null> {
  try {
    const out = await taskpool.execute(pixelateConcurrent, buffer, width, height, block) as ArrayBuffer
    return out
  } catch (_e) {
    return null
  }
}
