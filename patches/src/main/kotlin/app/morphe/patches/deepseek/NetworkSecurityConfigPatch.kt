package app.morphe.patches.deepseek

import app.morphe.patcher.patch.PatchException
import app.morphe.patcher.patch.patch
import app.morphe.patcher.patch.resourceFile
import app.morphe.patcher.patch.resourceXml
import app.morphe.patches.compatibility.Constants.DEEPSEEK

@Suppress("unused")
val networkSecurityConfig = patch(
    name = "Add network security config",
    description = "Allows cleartext traffic and trusts user and system certificates.",
) {
    compatibleWith(DEEPSEEK)

    execute {
        resourceFile("res/xml/morphe_network_security_config.xml", false).writeText(
            """<?xml version="1.0" encoding="utf-8"?>
                |<network-security-config>
                |    <base-config cleartextTrafficPermitted="true">
                |        <trust-anchors>
                |            <certificates src="user" />
                |            <certificates src="system" />
                |        </trust-anchors>
                |    </base-config>
                |</network-security-config>
            """.trimMargin(),
        )

        resourceXml("AndroidManifest.xml").use { manifest ->
            val application = manifest.root.children.singleOrNull { it.tag == "application" }
                ?: throw PatchException("Could not find the application element in AndroidManifest.xml")

            application.setAttribute(
                "android:networkSecurityConfig",
                "@xml/morphe_network_security_config",
            )
        }
    }
}
