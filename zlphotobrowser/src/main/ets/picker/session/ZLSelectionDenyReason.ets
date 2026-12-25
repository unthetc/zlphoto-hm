/** 选中失败原因。 */
export enum ZLSelectionDenyReason {
  NONE = 0,
  LIMIT = 1,
  MUTUAL_EXCLUSION = 2,
  VIDEO_DURATION = 3,
  VIDEO_COUNT = 4,
  GIF = 5
}
