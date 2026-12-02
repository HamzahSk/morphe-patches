package app.morphe.patches.compatibility

import app.morphe.patcher.patch.AppTarget
import app.morphe.patcher.patch.Compatibility

object Constants {
    val BUSUU = Compatibility(
        name = "Busuu",
        packageName = "com.busuu.android.enc",
        targets = listOf(
            AppTarget(
                version = "32.41.0"
            ),
            AppTarget(
                version = null,
            )
        )
    )

    val DEEPSEEK = Compatibility(
        name = "DeepSeek",
        packageName = "com.deepseek.chat",
        targets = listOf(
            AppTarget(version = "2.10.0", versionCode = 302),
        ),
    )
}
