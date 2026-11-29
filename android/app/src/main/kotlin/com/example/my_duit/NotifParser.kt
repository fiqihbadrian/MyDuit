package com.example.my_duit

/**
 * Turns a raw notification into amount + direction + merchant.
 *
 * Bank pushes are free-form prose, so this stays keyword based. Two things
 * decide whether the result is right in practice:
 *
 *  - The transaction amount almost always travels with the remaining balance
 *    ("Transfer Rp15.000 berhasil. Saldo Rp1.500.000"). Grabbing the first
 *    number on the line silently records the balance instead.
 *  - Indonesian apps mix "." and "," inconsistently. "Rp15.000,00" and
 *    "Rp15.000.00" both mean fifteen thousand; treating every separator as a
 *    thousands mark turns the second one into 1.5 million.
 *  - Most of what a linked app pushes is not money at all. Without a relevance
 *    gate, every chat and promo becomes a "nominal tidak terbaca" alert.
 */
object NotifParser {
    data class Parsed(
        val amount: Double?,
        val type: String,
        val merchant: String?,
        val relevant: Boolean,
    )

    /** Plain space, non-breaking space and narrow no-break space all appear in pushes. */
    private const val GAP = "[\\s\\u00A0\\u202F]*"

    /** How many words back a number's label may sit. */
    private const val CONTEXT_WORDS = 4

    private val AMOUNT = Regex("""(?i)(?:rp|idr)\.?$GAP([0-9][0-9.,]*)""")

    /** The preposition needs real whitespace: without it "di" matches inside "didebit". */
    private val MERCHANT = Regex(
        """(?i)\b(?:ke|di|dari|untuk|kepada)[\s\u00A0\u202F]+([A-Za-z0-9][A-Za-z0-9 .&'\-]{2,38})"""
    )
    private val TRAILING = Regex(
        """(?i)\s+(sebesar|senilai|sejumlah|sebanyak|saldo|sisa|tersedia|tersisa|terkini|sekarang|balance|pada|tgl|tanggal|jam|pukul|dengan|via|melalui|berhasil|sukses|telah|sudah|dari|ke|di)\b.*$"""
    )

    /** Merchant names end at the first full stop or comma; the rest is prose. */
    private val CLAUSE_END = Regex("""[.,;:!?].*$""", RegexOption.DOT_MATCHES_ALL)

    /** First words that mean the number before them is a balance, not a movement. */
    private val BALANCE_WORDS = setOf(
        "saldo", "balance", "tersedia", "tersisa", "terkini", "akhir", "saat", "ini", "anda",
        "sisa", "total", "menjadi", "sekarang", "current",
    )

    /** First words that mean the number belongs to the transaction itself. */
    private val TX_WORDS = setOf(
        "berkurang", "bertambah", "terpotong", "terdebit", "terkredit", "dikredit",
        "masuk", "keluar", "sebesar", "senilai", "sejumlah", "transaksi", "nominal",
        "bayar", "pembayaran", "pembelian", "transfer", "tarik", "setor", "beli",
        "qris", "tagihan", "biaya", "cashback", "isi", "top", "up", "topup", "debit",
        "kredit", "pengeluaran", "pemasukan",
        // Share texts read as sentences rather than as pushes: "Saya baru saja
        // mengirim Rp50.000 ke BUDI". The verb is the only thing labelling the
        // number there.
        "kirim", "mengirim",
    )

    private val INCOME_WORDS = listOf(
        "masuk", "diterima", "menerima", "anda terima", "top up", "topup", "top-up",
        "pengisian", "diisi ulang", "isi ulang", "dikredit", "kredit masuk",
        "saldo bertambah", "bertambah", "penambahan", "cashback", "cash back",
        "refund", "pengembalian dana", "transfer dari", "dari rekening", "setoran",
        "gaji", "bonus", "bunga", "dividen", "uang masuk", "dana masuk",
        // "Transaksi Kredit Rp500.000 dari BUDI" is money arriving. The bare
        // word "kredit" cannot join this list: on a credit card statement
        // "Kartu Kredit - Transaksi Rp500.000" is a purchase, and whichever
        // word lands first would win.
        "transaksi kredit",
    )

    private val EXPENSE_WORDS = listOf(
        "keluar", "dibayar", "pembayaran", "pembelian", "pengeluaran", "terdebit",
        "debit", "transfer ke", "ke rekening", "penarikan", "tarik", "biaya",
        "berkurang", "pengurangan", "qris", "belanja", "tagihan", "kartu kredit",
        "bayar", "beli", "uang keluar", "dana keluar",
        // "kirim"/"mengirim" are deliberately absent. "Saya mengirim Rp50.000
        // ke BUDI" and "BUDI mengirim Rp50.000 ke kamu" are the same words in a
        // different order, so a keyword list cannot separate them; the default
        // (expense) is at least right for the sender, who is the one holding
        // the phone and doing the sharing.
    )

    /**
     * Words that mark a notification as money-related.
     *
     * Linked apps push plenty of chat, promo and shipping noise. Without this
     * gate every one of those becomes a "nominal tidak terbaca" alert, which is
     * how a single wallet link turns into a wall of notifications.
     */
    private val TX_SIGNALS = listOf(
        "transaksi", "transfer", "pembayaran", "pembelian", "qris", "dana masuk",
        "dana keluar", "uang masuk", "uang keluar", "terdebit", "dikredit",
        "penarikan", "setor", "top up", "topup", "top-up", "isi ulang", "pengisian",
        "tagihan", "cashback", "cash back", "refund", "berkurang", "bertambah",
        "tarik tunai", "biaya admin", "belanja", "bayar", "beli", "nominal",
        // A share is a deliberate act, but an unrelated sentence pasted in by
        // accident should still not become a transaction. Only the full verb is
        // listed: "dikirim" and "pengiriman" contain "kirim", and Shopee pushes
        // "Pesanan kamu sedang dikirim" for every order.
        "mengirim",
    )

    /** Merchant captures that are grammar, not a name. */
    private val MERCHANT_STOP = setOf(
        "rekening", "akun", "account", "anda", "bca", "saldo", "transaksi", "nomor",
        "no", "tanggal", "jam", "bank", "aplikasi", "aplikasimu", "wallet", "dompet",
        "cabang", "teller", "atm", "tunai", "merchant",
    )

    fun parse(title: String, body: String): Parsed {
        val text = "$title $body"
        val lower = text.lowercase()
        val picked = pickAmount(text)
        val hasTxSignal = TX_SIGNALS.any { lower.contains(it) }

        // A balance is never a transaction. When the balance is the only number
        // on the line the real amount is missing, so the capture waits in the
        // pending list instead of being recorded as the remaining balance.
        val amount = picked?.takeIf { it.kind != Kind.BALANCE }?.value

        return Parsed(
            amount = amount,
            type = direction(lower),
            merchant = merchantOf(text),
            relevant = amount != null || hasTxSignal,
        )
    }

    // ---- amount -------------------------------------------------------------

    /** Transaction amount first, then anything unlabelled, and only then a balance. */
    private fun pickAmount(text: String): Candidate? {
        val candidates = candidates(text)
        if (candidates.isEmpty()) return null

        return candidates.firstOrNull { it.kind == Kind.TRANSACTION }
            ?: candidates.firstOrNull { it.kind == Kind.PLAIN }
            ?: candidates.firstOrNull { it.kind == Kind.BALANCE }
    }

    private enum class Kind { TRANSACTION, PLAIN, BALANCE }

    private data class Candidate(val value: Double, val kind: Kind)

    private fun candidates(text: String): List<Candidate> {
        val found = mutableListOf<Candidate>()
        for (match in AMOUNT.findAll(text)) {
            val value = normalize(match.groupValues[1]).toDoubleOrNull() ?: continue
            if (value <= 0) continue
            found.add(Candidate(value, classify(text, match.range.first)))
        }
        return found
    }

    /**
     * Looks backwards for the word that owns the number.
     *
     * Only reading the word touching the number is not enough: "Saldo kamu
     * Rp85.000" puts a word between the label and the amount, and the balance
     * then looks like a plain transaction. Walking back a few words, nearest
     * first, finds the real label while still letting "Transaksi Debit
     * Rp15.000" beat the "Saldo" that follows it.
     */
    private fun classify(text: String, start: Int): Kind {
        val context = text.substring(maxOf(0, start - 48), start)
        val words = context
            .split(Regex("[^\\p{L}]+"))
            .filter { it.isNotEmpty() }
            .takeLast(CONTEXT_WORDS)

        for (word in words.asReversed()) {
            val lower = word.lowercase()
            if (lower in TX_WORDS) return Kind.TRANSACTION
            if (lower in BALANCE_WORDS) return Kind.BALANCE
        }
        return Kind.PLAIN
    }

    /**
     * Reads a run of digits as Indonesian currency.
     *
     * With both separators the last one is the decimal point, because that is
     * the only reading that keeps "1.500.000,00" and "15.000.00" apart. With a
     * single separator the group size decides: three trailing digits is a
     * thousands mark, one or two is a decimal.
     */
    private fun normalize(raw: String): String {
        val hasDot = raw.contains('.')
        val hasComma = raw.contains(',')

        return when {
            hasDot && hasComma -> {
                val decimal = if (raw.lastIndexOf('.') > raw.lastIndexOf(',')) '.' else ','
                val group = if (decimal == '.') ',' else '.'
                raw.replace(group.toString(), "").replace(decimal, '.')
            }

            hasComma -> {
                val parts = raw.split(',')
                if (parts.size == 2 && parts[1].length in 1..2) {
                    "${parts[0]}.${parts[1]}"
                } else {
                    raw.replace(",", "")
                }
            }

            hasDot -> {
                val parts = raw.split('.')
                val last = parts.last()
                if (last.length in 1..2) {
                    parts.dropLast(1).joinToString("") + "." + last
                } else {
                    raw.replace(".", "")
                }
            }

            else -> raw
        }
    }

    // ---- direction ----------------------------------------------------------

    /**
     * Whichever direction word shows up first wins, so "Pembayaran Kartu Kredit"
     * stays an expense even though "kredit" alone reads as incoming.
     */
    private fun direction(text: String): String {
        val incomeAt = firstIndexOf(text, INCOME_WORDS)
        val expenseAt = firstIndexOf(text, EXPENSE_WORDS)

        return when {
            incomeAt < 0 -> "expense"
            expenseAt < 0 -> "income"
            incomeAt <= expenseAt -> "income"
            else -> "expense"
        }
    }

    private fun firstIndexOf(text: String, words: List<String>): Int {
        var best = -1
        for (word in words) {
            val at = text.indexOf(word)
            if (at >= 0 && (best < 0 || at < best)) best = at
        }
        return best
    }

    // ---- merchant -----------------------------------------------------------

    private fun merchantOf(text: String): String? {
        val match = MERCHANT.find(text) ?: return null
        val name = match.groupValues[1]
            .replace(CLAUSE_END, "")
            .let { TRAILING.replace(it, "") }
            .trim()
            .trimEnd('.', ',', ':', '-')
            .trim()
        if (name.length < 3) return null
        if (name.substringBefore(' ').lowercase() in MERCHANT_STOP) return null
        // "transfer ke 1234567890" is an account number, not a merchant.
        if (name.none { it.isLetter() }) return null
        return name
    }
}
