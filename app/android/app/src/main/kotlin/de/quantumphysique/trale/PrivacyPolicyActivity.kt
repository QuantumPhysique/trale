package de.quantumphysique.trale

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Bundle

/** Opens the privacy policy in the browser, for the link in Health Connect. */
class PrivacyPolicyActivity: Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(PRIVACY_POLICY_URL)))
        finish()
    }

    private companion object {
        // The same address as privacyPolicyUrl in constants.dart.
        const val PRIVACY_POLICY_URL =
            "https://github.com/QuantumPhysique/trale/blob/main/docs/privacy_policy.html"
    }
}
