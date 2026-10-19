import QtQuick

QtObject {
    id: root

    property string title: ""
    property string artist: ""
    property string album: ""
    property real duration: 0
    property real position: 0
    property var lines: []
    property bool synced: false
    property string status: "idle"
    property var request: null
    property real retryAfter: 0

    readonly property string trackKey: JSON.stringify([title, artist, album, Math.round(duration)])
    readonly property int currentIndex: lineAt(lines, position, synced)

    function parseRecord(record) {
        if (record.instrumental)
            return { lines: [], synced: false }

        var parsed = []
        var lrc = typeof record.syncedLyrics === "string" ? record.syncedLyrics : ""
        var offset = /\[offset:([+-]?\d+)\]/i.exec(lrc)
        var shift = offset ? Number(offset[1]) / 1000 : 0
        lrc.split(/\r?\n/).forEach(function(line) {
            var stamps = /\[(\d+):([0-5]\d(?:\.\d{1,3})?)\]/g
            var text = line.replace(/\[[^\]]*\]/g, "").trim()
            var match
            while ((match = stamps.exec(line)) !== null) {
                parsed.push({ time: Number(match[1]) * 60 + Number(match[2]) - shift, text: text })
            }
        })
        if (parsed.some(function(line) { return line.text !== "" })) {
            parsed.sort(function(a, b) { return a.time - b.time })
            return { lines: parsed, synced: true }
        }

        var plain = typeof record.plainLyrics === "string" ? record.plainLyrics.trim() : ""
        return {
            lines: plain ? plain.split(/\r?\n/).map(function(text) { return { time: -1, text: text } }) : [],
            synced: false
        }
    }

    function lineAt(entries, seconds, timed) {
        var active = -1
        if (timed) {
            for (var i = 0; i < entries.length && entries[i].time <= seconds; i++)
                active = i
        }
        return active
    }

    function cancelRequest() {
        deadline.stop()
        var previous = request
        request = null
        if (previous)
            previous.abort()
    }

    onTrackKeyChanged: {
        cancelRequest()
        lookup.stop()
        lines = []
        synced = false
        status = title && artist ? "loading" : "idle"
        if (status === "loading") {
            lookup.interval = Math.max(300, retryAfter - Date.now())
            lookup.start()
        }
    }

    function fetchLyrics() {
        var key = trackKey
        var xhr = new XMLHttpRequest()
        request = xhr
        var query = "track_name=" + encodeURIComponent(title)
                  + "&artist_name=" + encodeURIComponent(artist)
                  + "&album_name=" + encodeURIComponent(album)
        if (duration >= 1 && duration <= 3600)
            query += "&duration=" + Math.round(duration)
        xhr.open("GET", "https://lrclib.net/api/get?" + query)
        xhr.setRequestHeader("Lrclib-Client", "Unit-3/1.0 (https://github.com/samyns/Unit-3)")
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE || root.request !== xhr || root.trackKey !== key)
                return
            deadline.stop()
            root.request = null
            if (xhr.status === 404) {
                root.status = "missing"
            } else if (xhr.status !== 200) {
                if (xhr.status === 429) {
                    var retry = xhr.getResponseHeader("Retry-After")
                    var seconds = Number(retry)
                    root.retryAfter = Math.max(Date.now() + 60000,
                        isFinite(seconds) ? Date.now() + seconds * 1000 : Date.parse(retry) || 0)
                }
                root.status = "error"
            } else {
                try {
                    var parsed = root.parseRecord(JSON.parse(xhr.responseText))
                    root.synced = parsed.synced
                    root.lines = parsed.lines
                    root.status = parsed.lines.length ? "ready" : "missing"
                } catch (error) {
                    root.status = "error"
                }
            }
        }
        deadline.start()
        xhr.send()
    }

    property Timer lookup: Timer { onTriggered: root.fetchLyrics() }
    property Timer deadline: Timer {
        interval: 10000
        onTriggered: {
            root.cancelRequest()
            root.status = "error"
        }
    }

    Component.onDestruction: cancelRequest()
}
