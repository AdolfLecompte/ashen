pragma Singleton
import Quickshell

// One way to match a search box against text, so the wallpaper picker, the
// clipboard and Settings agree on what "found" means.
Singleton {
    // Lowercase with accents folded: "camara" finds "Cámara".
    function norm(s) {
        return String(s).normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase()
    }

    // 0 = no match. Every word of the query must appear, in any order; a word
    // that opens the text or opens a word of it ranks above one found mid-word.
    function score(text, query) {
        const words = root.norm(query).trim().split(/\s+/).filter(w => w.length > 0)
        if (words.length === 0) return 1
        const t = root.norm(text)
        let total = 0
        for (const w of words) {
            const i = t.indexOf(w)
            if (i < 0) return 0
            total += i === 0 ? 3 : (/[\s\-_.\/]/.test(t[i - 1]) ? 2 : 1)
        }
        return total
    }

    function matches(text, query) { return root.score(text, query) > 0 }

    id: root
}
