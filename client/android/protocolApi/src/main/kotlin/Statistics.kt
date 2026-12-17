package org.amnezia.vpn.protocol

import android.os.Bundle

private const val RX_BYTES_KEY = "rxBytes"
private const val TX_BYTES_KEY = "txBytes"
private const val LAST_HANDSHAKE_KEY = "lastHandshake"

const val HANDSHAKE_NOT_AVAILABLE = -1L

@Suppress("DataClassPrivateConstructor")
data class Statistics private constructor(
    val rxBytes: Long = 0L,
    val txBytes: Long = 0L,
    val lastHandshakeSec: Long = HANDSHAKE_NOT_AVAILABLE
) {

    private constructor(builder: Builder) : this(builder.rxBytes, builder.txBytes, builder.lastHandshakeSec)

    @Suppress("SuspiciousEqualsCombination")
    fun isEmpty(): Boolean = this === EMPTY_STATISTICS || this == EMPTY_STATISTICS

    class Builder {
        var rxBytes: Long = 0L
            private set

        var txBytes: Long = 0L
            private set

        var lastHandshakeSec: Long = HANDSHAKE_NOT_AVAILABLE
            private set

        fun setRxBytes(rxBytes: Long) = apply { this.rxBytes = rxBytes }
        fun setTxBytes(txBytes: Long) = apply { this.txBytes = txBytes }
        fun setLastHandshakeSec(lastHandshakeSec: Long) = apply { this.lastHandshakeSec = lastHandshakeSec }

        fun build(): Statistics =
            if (rxBytes + txBytes == 0L && lastHandshakeSec == HANDSHAKE_NOT_AVAILABLE) EMPTY_STATISTICS
            else Statistics(this)
    }

    companion object {
        val EMPTY_STATISTICS: Statistics = Statistics()

        inline fun build(block: Builder.() -> Unit): Statistics = Builder().apply(block).build()
    }
}

fun Bundle.putStatistics(statistics: Statistics) {
    putLong(RX_BYTES_KEY, statistics.rxBytes)
    putLong(TX_BYTES_KEY, statistics.txBytes)
    putLong(LAST_HANDSHAKE_KEY, statistics.lastHandshakeSec)
}

fun Bundle.getStatistics(): Statistics =
    Statistics.build {
        setRxBytes(getLong(RX_BYTES_KEY))
        setTxBytes(getLong(TX_BYTES_KEY))
        setLastHandshakeSec(getLong(LAST_HANDSHAKE_KEY, HANDSHAKE_NOT_AVAILABLE))
    }
