package com.zenith.artha

/**
 * The wallet apps Artha knows how to read notifications from.
 *
 * Only packages listed here (or explicitly enabled by the user) are ever
 * inspected, which keeps unrelated notifications out of the pipeline.
 */
object WalletCatalog {

    /** Known wallet package names mapped to the name shown in the app. */
    val SUPPORTED: Map<String, String> = linkedMapOf(
        "com.esewa.android" to "eSewa",
        "com.khalti" to "Khalti",
        "com.imepay" to "IME Pay",
    )

    fun isSupported(packageName: String): Boolean = SUPPORTED.containsKey(packageName)

    fun displayName(packageName: String): String =
        SUPPORTED[packageName] ?: packageName
}
