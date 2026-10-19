import QtQuick
import QtTest
import "../config/quickshell/widgets"

TestCase {
    name: "Lyrics"
    Lyrics { id: lyrics }

    function test_timedLines() {
        var result = lyrics.parseRecord({ syncedLyrics: "[ar:Artist]\n[00:10.50]Second\n[00:01.2][00:20.000]First\n[00:15.00]" })
        verify(result.synced)
        compare(result.lines.length, 4)
        compare(result.lines[0], { time: 1.2, text: "First" })
        compare(result.lines[1], { time: 10.5, text: "Second" })
        compare(result.lines[2], { time: 15, text: "" })
        compare(result.lines[3], { time: 20, text: "First" })
        compare(lyrics.lineAt(result.lines, 0, true), -1)
        compare(lyrics.lineAt(result.lines, 10.5, true), 1)
        compare(lyrics.lineAt(result.lines, 16, true), 2)
        compare(lyrics.lineAt(result.lines, 21, true), 3)
        compare(lyrics.lineAt(result.lines, 2, true), 0)
    }

    function test_plainAndMissing() {
        var result = lyrics.parseRecord({ plainLyrics: "<verse>\r\nSecond line" })
        verify(!result.synced)
        compare(result.lines[0].text, "<verse>")
        compare(result.lines[1].text, "Second line")
        compare(lyrics.lineAt(result.lines, 30, false), -1)
        compare(lyrics.parseRecord({ instrumental: true, plainLyrics: "ignored" }).lines.length, 0)
        compare(lyrics.parseRecord({ syncedLyrics: null, plainLyrics: null }).lines.length, 0)
        compare(lyrics.parseRecord({ syncedLyrics: "[bad]broken", plainLyrics: "Fallback" }).lines[0].text, "Fallback")
    }

    function test_offset() {
        var result = lyrics.parseRecord({ syncedLyrics: "[offset:500]\n[00:01.00]Line" })
        compare(result.lines[0].time, 0.5)
    }

    function test_trackChangeClearsOldLyrics() {
        var aborted = false
        lyrics.lines = [{ time: 0, text: "Old track" }]
        lyrics.synced = true
        lyrics.status = "ready"
        lyrics.request = { abort: function() { aborted = true } }
        lyrics.title = "New track"
        verify(aborted)
        compare(lyrics.request, null)
        compare(lyrics.lines.length, 0)
        verify(!lyrics.synced)
        compare(lyrics.currentIndex, -1)
        compare(lyrics.status, "idle")
        lyrics.title = ""
    }
}
