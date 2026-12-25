import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit'
import { bundleManager } from '@kit.AbilityKit'

const READ_MEDIA: Permissions = 'ohos.permission.READ_IMAGEVIDEO'

/** 相册读权限。 */
export class ZLMediaPermission {
  /** 是否已授权读相册。 */
  static isGranted(): boolean {
    try {
      const info = bundleManager.getBundleInfoForSelfSync(
        bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION
      )
      const tokenId = info.appInfo.accessTokenId
      const at = abilityAccessCtrl.createAtManager()
      return at.checkAccessTokenSync(tokenId, READ_MEDIA) ===
        abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED
    } catch (_e) {
      return false
    }
  }

  /** 确保相册授权。 */
  static async ensure(ctx: common.UIAbilityContext): Promise<boolean> {
    if (ZLMediaPermission.isGranted()) {
      return true
    }
    try {
      const at = abilityAccessCtrl.createAtManager()
      const r = await at.requestPermissionsFromUser(ctx, [READ_MEDIA])
      const results = r.authResults ?? []
      if (results.length > 0 && results.every((x: number) => x === 0)) {
        return true
      }
      return ZLMediaPermission.isGranted()
    } catch (_e) {
      return ZLMediaPermission.isGranted()
    }
  }
}
