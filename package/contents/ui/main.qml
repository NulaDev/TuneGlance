import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root

    readonly property var cfg: Plasmoid.configuration

    // ───────────────────────── Player selection ─────────────────────────
    Mpris.Mpris2Model { id: mpris2Model }
    property alias mprisModel: mpris2Model
    property bool preferredFound: true

    Instantiator {
        id: playerList
        model: mpris2Model
        delegate: QtObject {
            readonly property int row: index
            readonly property string desktopEntry: model.desktopEntry ?? ""
            readonly property string identity: model.identity ?? (model.display ?? "")
            readonly property string iconName: model.iconName ?? ""
        }
        onObjectAdded: Qt.callLater(root.selectPlayer, false)
        onObjectRemoved: Qt.callLater(root.selectPlayer, false)
    }

    // Names an app can show up under; e.g. YouTube Music (th-ch) was renamed Pear Desktop and
    // appears as "chromium.instanceN" (Electron) or as its own player once its MPRIS plugin is on.
    readonly property var playerAliases: [["youtubemusic", "peardesktop", "pear"]]
    function looseName(t) { return String(t || "").toLowerCase().split(".").pop().replace(/[^a-z0-9]+/g, "") }
    function sameApp(a, b) {
        if (a === "" || b === "") return false;
        if (a === b || a.indexOf(b) >= 0 || b.indexOf(a) >= 0) return true;
        for (const group of playerAliases)
            if (group.some(x => a.indexOf(x) >= 0) && group.some(x => b.indexOf(x) >= 0)) return true;
        return false;
    }
    // 2 = exact match, 1 = same app under another name, 0 = no match
    function playerMatch(o, pref) {
        if (o.desktopEntry === pref || o.identity === pref) return 2;
        const k = looseName(pref);
        if (sameApp(looseName(o.desktopEntry), k) || sameApp(looseName(o.identity), k)) return 1;
        return 0;
    }

    function selectPlayer(force) {
        if (cfg.playerMode === 1 && cfg.preferredPlayer !== "") {
            let best = null, bestScore = 0;
            for (let i = 0; i < playerList.count; i++) {
                const o = playerList.objectAt(i);
                if (!o || o.row === 0) continue; // row 0 is the automatic multiplexer
                let sc = playerMatch(o, cfg.preferredPlayer) * 10;
                if (sc > 0) {
                    // Electron's built-in Chromium player reports a reverse-DNS name as identity and
                    // can't control the app's volume – prefer the app's own player if both exist.
                    if (!/^[\w-]+(\.[\w-]+)+$/.test(o.identity) && !/chrom/i.test(o.identity)) sc += 5;
                    if (mprisVolumeWorks[o.identity + "|" + o.desktopEntry] === true) sc += 3;
                }
                if (sc > bestScore || (sc > 0 && sc === bestScore && o.row > best.row)) { best = o; bestScore = sc; }
            }
            if (best) {
                if (mpris2Model.currentIndex !== best.row) mpris2Model.currentIndex = best.row;
                preferredFound = true;
                return;
            }
            // chosen player isn't running
            if (cfg.playerFallback) {
                preferredFound = true;
                if (mpris2Model.currentIndex !== 0) mpris2Model.currentIndex = 0;
            } else {
                preferredFound = false;
            }
        } else {
            preferredFound = true;
            if (force && mpris2Model.currentIndex !== 0) mpris2Model.currentIndex = 0;
        }
    }

    Connections {
        target: Plasmoid.configuration
        function onPlayerModeChanged() { root.selectPlayer(true) }
        function onPreferredPlayerChanged() { root.selectPlayer(true) }
        function onPlayerFallbackChanged() { root.selectPlayer(true) }
    }
    Component.onCompleted: selectPlayer(true)

    // ───────────────────────── Player state ─────────────────────────
    readonly property var player: mpris2Model.currentPlayer
    readonly property bool hasPlayer: player !== null && player !== undefined && preferredFound
                                      && (track !== "" || player.canControl)
    readonly property string track: player ? (player.track ?? "") : ""
    readonly property string artist: player ? (player.artist ?? "") : ""
    readonly property string album: player ? (player.album ?? "") : ""
    readonly property string artUrl: player && player.artUrl ? player.artUrl.toString() : ""
    // Ordered list of URLs to try for the popup art: biggest first, original last.
    readonly property var artCandidates: {
        const list = hiResArt(artUrl);
        if (onlineArt !== "" && list.indexOf(onlineArt) < 0) list.unshift(onlineArt);
        return list;
    }

    // ── Online hi-res lookup (iTunes Search API): same cover, 1200 × 1200 ──
    property string onlineArt: ""
    property string onlineArtKey: ""
    function cleanTitle(t) {
        return t.replace(/\s*[\(\[][^\)\]]*(official|video|audio|lyric|visuali[sz]er|mv|hd|4k|remaster)[^\)\]]*[\)\]]/gi, "")
                .replace(/\s+-\s+topic$/i, "").trim();
    }
    function looseKey(t) { return t.toLowerCase().replace(/[\s.,'"!?()\[\]\-–—&:;\/_*+]+/g, "") }
    function lookupOnlineArt() {
        const key = artist + "|" + track;
        if (!cfg.onlineArtwork || !hasPlayer || track === "") { onlineArt = ""; onlineArtKey = key; return; }
        if (key === onlineArtKey) return;
        onlineArtKey = key;
        onlineArt = "";
        const t = cleanTitle(track);
        const a = artist.split(/,| & | x | feat\.? | ft\.? /i)[0].replace(/\s+-\s+topic$/i, "").trim();
        const tk = looseKey(t), ak = looseKey(a);
        if (tk === "") return;
        const xhr = new XMLHttpRequest();
        xhr.timeout = 8000;
        xhr.open("GET", "https://itunes.apple.com/search?media=music&entity=song&limit=10&term="
                        + encodeURIComponent((a + " " + t).trim()));
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE || key !== root.onlineArtKey) return;
            if (xhr.status !== 200) { console.log("TuneGlance online art: lookup failed", xhr.status); return; }
            try {
                const results = JSON.parse(xhr.responseText).results || [];
                for (const r of results) {
                    const rt = root.looseKey(root.cleanTitle(r.trackName || "")), ra = root.looseKey(r.artistName || "");
                    const titleOk = rt !== "" && (rt === tk || rt.indexOf(tk) === 0 || tk.indexOf(rt) === 0);
                    const artistOk = ak === "" || (ra !== "" && (ra.indexOf(ak) >= 0 || ak.indexOf(ra) >= 0));
                    if (titleOk && artistOk && r.artworkUrl100) {
                        root.onlineArt = r.artworkUrl100.replace(/\/\d+x\d+(bb)?\.(jpg|png|webp)$/, "/1200x1200bb.jpg");
                        console.log("TuneGlance online art: matched", r.artistName, "-", r.trackName, root.onlineArt);
                        return;
                    }
                }
                console.log("TuneGlance online art: no match for", a, "-", t);
            } catch (e) { console.log("TuneGlance online art: bad response", e) }
        };
        xhr.send();
    }
    Timer { id: onlineArtTimer; interval: 250; onTriggered: root.lookupOnlineArt() }
    onArtistChanged: onlineArtTimer.restart()
    Connections {
        target: root
        function onTrackChanged() { onlineArtTimer.restart() }
    }
    Connections { target: Plasmoid.configuration; function onOnlineArtworkChanged() { root.onlineArtKey = ""; root.lookupOnlineArt() } }
    readonly property string artUrlHi: artCandidates.length > 0 ? artCandidates[0] : ""

    function hiResArt(url) {
        if (!url) return [];
        const out = [];
        const add = u => { if (u && out.indexOf(u) < 0) out.push(u) };
        if (url.indexOf("http") === 0) {
            const bare = url.split("?")[0];
            if (/googleusercontent\.com|ggpht\.com/.test(bare)) {
                // ...=w544-h544-l90-rj  /  ...=s120  →  request 1200 px at full jpeg quality
                const base = bare.replace(/=[^=\/]*$/, "");
                add(base + "=w1200-h1200-l100-rj");
                add(base + "=s1200");
                add(base + "=w544-h544-l100-rj");
            } else if (/ytimg\.com\/vi(_webp)?\//.test(bare)) {
                const m = bare.match(/^(.*\/vi(?:_webp)?\/[^\/]+\/)[^\/]+$/);
                if (m) {
                    add(m[1].replace("/vi_webp/", "/vi/") + "maxresdefault.jpg");
                    add(m[1].replace("/vi_webp/", "/vi/") + "sddefault.jpg");
                    add(m[1].replace("/vi_webp/", "/vi/") + "hqdefault.jpg");
                }
            } else if (/i\.scdn\.co\/image\//.test(bare)) {
                add(bare.replace(/ab67616d0000(4851|1e02)/, "ab67616d0000b273"));
            }
        }
        add(url);
        return out;
    }
    readonly property string playerIdentity: player ? (player.identity ?? "") : ""
    readonly property string playerIcon: player ? (player.iconName ?? "") : ""
    readonly property real lengthUs: player ? (player.length ?? 0) : 0
    readonly property real rate: player ? (player.rate ?? 1) : 1
    readonly property real volume: player ? (player.volume ?? 0) : 0
    readonly property bool isPlaying: hasPlayer && player.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property bool canGoNext: hasPlayer && !!player.canGoNext
    readonly property bool canGoPrevious: hasPlayer && !!player.canGoPrevious
    readonly property bool canPlayPause: hasPlayer && (!!player.canPlay || !!player.canPause)
    readonly property bool canSeek: hasPlayer && !!player.canSeek && lengthUs > 0
    readonly property bool canRaise: hasPlayer && !!player.canRaise
    readonly property int shuffle: player ? (player.shuffle ?? Mpris.ShuffleStatus.Unknown) : Mpris.ShuffleStatus.Unknown
    readonly property int loopStatus: player ? (player.loopStatus ?? Mpris.LoopStatus.Unknown) : Mpris.LoopStatus.Unknown
    readonly property bool shuffleOn: shuffle === Mpris.ShuffleStatus.On
    readonly property bool shuffleAvailable: hasPlayer && shuffle !== Mpris.ShuffleStatus.Unknown
    readonly property bool loopAvailable: hasPlayer && loopStatus !== Mpris.LoopStatus.Unknown

    // Locally interpolated position (microseconds) so the bars move smoothly
    property real positionUs: 0
    readonly property real progress: lengthUs > 0 ? Math.max(0, Math.min(1, positionUs / lengthUs)) : 0

    function syncPosition() { positionUs = player ? (player.position ?? 0) : 0 }
    onPlayerChanged: syncPosition()
    onTrackChanged: Qt.callLater(syncPosition)
    onIsPlayingChanged: syncPosition()
    Connections {
        target: root.player
        ignoreUnknownSignals: true
        function onPositionChanged() { root.syncPosition() }
    }
    Timer {
        property int ticks: 0
        interval: 1000
        repeat: true
        running: root.isPlaying
        onTriggered: {
            ticks++;
            if (ticks % 5 === 0 && root.player && typeof root.player.updatePosition === "function") {
                root.player.updatePosition();
                root.syncPosition();
            } else {
                const next = root.positionUs + 1000000 * (root.rate > 0 ? root.rate : 1);
                root.positionUs = root.lengthUs > 0 ? Math.min(root.lengthUs, next) : next;
            }
        }
    }

    // ───────────────────────── Actions ─────────────────────────
    function togglePlay() { if (player && canPlayPause) player.PlayPause() }
    function next() { if (player && canGoNext) player.Next() }
    function previous() { if (player && canGoPrevious) player.Previous() }
    function raise() { if (player && canRaise) player.Raise() }
    function seek(us) {
        if (!canSeek) return;
        player.position = us;
        positionUs = us;
    }
    // ───────────────────────── Volume ─────────────────────────
    // Two ways to change volume:
    //  • Player (MPRIS): asks the app to change its own volume – some apps ignore this.
    //  • App audio stream: changes the app's stream in PipeWire/PulseAudio (like the
    //    Applications tab of Plasma's audio widget) – works with every app.
    // volumeMethod: 0 = automatic (stream if found, else MPRIS), 1 = MPRIS only, 2 = stream only
    property int streamIndex: -1
    property real streamVolume: 1
    property bool streamMuted: false
    // In Automatic mode the app's own (MPRIS) volume is tried first, because that is what moves
    // the volume slider inside the app. If the app ignores it (e.g. Electron's built-in Chromium
    // MPRIS), we remember that for this player and use its audio stream instead.
    property var mprisVolumeWorks: ({})        // playerKey -> true / false (missing = untested)
    readonly property string playerKey: playerIdentity + "|" + (player ? (player.desktopEntry ?? "") : "")
    readonly property var mprisOk: mprisVolumeWorks[playerKey]
    readonly property bool useStream: streamIndex >= 0 && (cfg.volumeMethod === 2 || (cfg.volumeMethod === 0 && mprisOk === false))
    function markMpris(ok) {
        const m = Object.assign({}, mprisVolumeWorks);
        m[playerKey] = ok;
        mprisVolumeWorks = m;
        console.log("TuneGlance volume:", playerIdentity, ok ? "app volume works (MPRIS)" : "app ignores MPRIS volume → using audio stream");
    }
    // verification of an MPRIS volume change
    property real probeBefore: -1
    property real probeTarget: -1
    function probeMpris(before, target) {
        if (cfg.volumeMethod !== 0 || mprisOk !== undefined || Math.abs(target - before) < 0.005 || mprisProbe.running) return;
        probeBefore = before; probeTarget = target;
        mprisProbe.restart();
    }
    Timer {
        id: mprisProbe
        interval: 900
        onTriggered: {
            if (!root.hasPlayer) return;
            if (Math.abs(root.volume - root.probeBefore) > 0.004) {
                root.markMpris(true);
            } else {
                root.markMpris(false);
                root.refreshStream();
                streamApplyAfterProbe.restart();
            }
        }
    }
    // once the stream is known, apply the volume the user asked for
    Timer {
        id: streamApplyAfterProbe
        interval: 500
        onTriggered: if (root.useStream && root.probeTarget >= 0) { root.setVolume(root.probeTarget); root.showVolumeOsd(root.probeTarget) }
    }
    onPlayerKeyChanged: if (mprisProbe.running) mprisProbe.stop()
    readonly property real shownVolume: useStream ? (streamMuted ? 0 : streamVolume) : volume
    readonly property bool isMuted: useStream ? streamMuted : volume <= 0.001
    property real lastUnmutedVolume: 0.5

    P5Support.DataSource {
        id: exec
        engine: "executable"
        connectedSources: []
        onNewData: (source, data) => {
            disconnectSource(source);
            if (source.indexOf("list sink-inputs") >= 0) root.parseStreams(data["stdout"] || "");
        }
    }
    function run(cmd) { exec.connectSource(cmd) }
    function refreshStream() {
        if (cfg.volumeMethod === 1 || !hasPlayer) { streamIndex = -1; return; }
        run("pactl -f json list sink-inputs");
    }
    function parseStreams(out) {
        let list;
        try { list = JSON.parse(out) } catch (e) { streamIndex = -1; return; }
        if (!hasPlayer || !Array.isArray(list)) { streamIndex = -1; return; }
        const pid = String(player.instancePid ?? "");
        const ident = playerIdentity.toLowerCase();
        const deTail = String(player.desktopEntry ?? "").toLowerCase().split(".").pop();
        let best = null, bestScore = 0;
        for (const st of list) {
            const p = st.properties || {};
            const name = String(p["application.name"] || "").toLowerCase();
            const bin = String(p["application.process.binary"] || "").toLowerCase();
            const icon = String(p["application.icon_name"] || "").toLowerCase();
            const appId = String(p["pipewire.access.portal.app_id"] || p["application.id"] || "").toLowerCase();
            let score = 0;
            if (pid !== "" && pid !== "0" && String(p["application.process.id"]) === pid) score = 3;
            if (ident !== "" && (name === ident || name.indexOf(ident) >= 0)) score = Math.max(score, 2);
            if (deTail !== "" && (bin.indexOf(deTail) >= 0 || icon.indexOf(deTail) >= 0 || appId.indexOf(deTail) >= 0
                                  || name.replace(/\s+/g, "-").indexOf(deTail) >= 0)) score = Math.max(score, 2);
            if (score > bestScore || (score > 0 && score === bestScore && best && best.corked && !st.corked)) { best = st; bestScore = score; }
        }
        if (!best) { streamIndex = -1; return; }
        streamIndex = best.index;
        let maxPct = 0, n = 0;
        for (const ch in (best.volume || {})) { maxPct = Math.max(maxPct, parseInt(best.volume[ch].value_percent)); n++; }
        if (pendingVolume < 0 && !volumeTimer.running) streamVolume = n > 0 ? maxPct / 100 : 1;
        streamMuted = !!best.mute;
    }
    Timer { id: streamRefresh; interval: 700; onTriggered: root.refreshStream() }
    Timer { interval: 3000; repeat: true; running: root.expanded && root.hasPlayer && root.cfg.volumeMethod !== 1; onTriggered: root.refreshStream() }
    onPlayerIdentityChanged: streamRefresh.restart()
    onExpandedChanged: if (expanded) refreshStream()
    Connections { target: Plasmoid.configuration; function onVolumeMethodChanged() { root.refreshStream() } }

    // Slider changes are throttled so dragging doesn't flood the player / pactl
    property real pendingVolume: -1
    function setVolume(v) {
        if (!hasPlayer) return;
        pendingVolume = Math.max(0, Math.min(1, v));
        if (pendingVolume > 0.001) lastUnmutedVolume = pendingVolume;
        if (useStream) { streamVolume = pendingVolume; if (pendingVolume > 0) streamMuted = false; }
        if (!volumeTimer.running) volumeTimer.start();
    }
    function applyVolume() {
        if (!hasPlayer || pendingVolume < 0) return;
        const v = pendingVolume;
        pendingVolume = -1;
        if (useStream) {
            run("pactl set-sink-input-volume " + streamIndex + " " + Math.round(v * 100) + "%");
            run("pactl set-sink-input-mute " + streamIndex + " 0");
            streamRefresh.restart();
        } else {
            const before = volume;
            try { player.volume = v } catch (e) {
                try { player.changeVolume(v - player.volume, false) } catch (e2) { console.warn("TuneGlance: player refuses volume changes") }
            }
            probeMpris(before, v);
            if (cfg.volumeMethod === 0) streamRefresh.restart();   // keep the stream known as a fallback
        }
    }
    Timer { id: volumeTimer; interval: 40; onTriggered: root.applyVolume() }

    function changeVolume(steps) {
        if (!hasPlayer) return;
        const delta = steps * cfg.volumeStep / 100;
        const current = useStream ? (streamMuted ? 0 : streamVolume) : volume;
        const target = Math.max(0, Math.min(1, current + delta));
        if (useStream) {
            setVolume(target);
        } else {
            if (typeof player.changeVolume === "function") player.changeVolume(delta, false);
            else setVolume(target);
            probeMpris(current, target);
        }
        showVolumeOsd(target);
    }

    // ── Volume popup (Plasma OSD) with a readable label ──
    readonly property string playerDisplayName: {
        let n = playerIdentity;
        if (n === "" || (n.indexOf(".") >= 0 && n.indexOf(" ") < 0)) {
            // "com.github.th-ch.youtube-music" → "YouTube Music"
            const tail = (n || String(player ? player.desktopEntry ?? "" : "")).split(".").pop();
            n = tail.split(/[-_]/).filter(w => w !== "").map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(" ");
            n = n.replace(/\bYoutube\b/g, "YouTube");
        }
        return n;
    }
    function shellQuote(t) { return "'" + String(t).replace(/'/g, "'\\''") + "'" }
    function showVolumeOsd(v) {
        if (!cfg.osdShow) return;
        const label = cfg.osdLabel === 0 && track !== "" ? track : (playerDisplayName || track);
        const art = artUrl.indexOf("http") === 0 || artUrl.indexOf("file:") === 0 ? artUrl : "";
        const icon = cfg.osdIcon === 0 && art !== "" ? art
                   : (playerIcon !== "" ? playerIcon : "view-media-track");
        run("busctl --user call org.kde.plasmashell /org/kde/osdService org.kde.osdService mediaPlayerVolumeChanged iss "
            + Math.round(v * 100) + " " + shellQuote(label) + " " + shellQuote(icon));
    }
    function toggleMute() {
        if (!hasPlayer) return;
        if (useStream) {
            run("pactl set-sink-input-mute " + streamIndex + " " + (streamMuted ? "0" : "1"));
            streamMuted = !streamMuted;
            streamRefresh.restart();
        } else if (volume > 0.001) {
            lastUnmutedVolume = volume;
            setVolume(0);
        } else {
            setVolume(lastUnmutedVolume > 0.001 ? lastUnmutedVolume : 0.5);
        }
    }
    function toggleShuffle() {
        if (!shuffleAvailable) return;
        player.shuffle = shuffleOn ? Mpris.ShuffleStatus.Off : Mpris.ShuffleStatus.On;
    }
    function cycleLoop() {
        if (!loopAvailable) return;
        if (loopStatus === Mpris.LoopStatus.None) player.loopStatus = Mpris.LoopStatus.Playlist;
        else if (loopStatus === Mpris.LoopStatus.Playlist) player.loopStatus = Mpris.LoopStatus.Track;
        else player.loopStatus = Mpris.LoopStatus.None;
    }

    // ───────────────────────── Helpers ─────────────────────────
    readonly property font textFont: cfg.useCustomFont ? cfg.customFont : Kirigami.Theme.defaultFont

    function albumHidden(hideSingles) {
        if (!hideSingles) return false;
        return album === "" || album === track || album.indexOf(track + " - Single") === 0
               || album.indexOf(track + " (Single)") === 0;
    }
    // pos: 1 = first line, 2 = second line, 0 = hidden
    function lineText(line, titlePos, artistPos, albumPos, hideSingles) {
        const parts = [];
        if (titlePos === line && track) parts.push(track);
        if (artistPos === line && artist) parts.push(artist);
        if (albumPos === line && album && !albumHidden(hideSingles)) parts.push(album);
        return parts.join("  ·  ");
    }
    function formatTime(us) {
        const total = Math.max(0, Math.floor(us / 1000000));
        const h = Math.floor(total / 3600), m = Math.floor((total % 3600) / 60), s = total % 60;
        const ss = s < 10 ? "0" + s : "" + s;
        if (h > 0) return h + ":" + (m < 10 ? "0" + m : m) + ":" + ss;
        return m + ":" + ss;
    }

    // ───────────────────────── Plasmoid setup ─────────────────────────
    preferredRepresentation: compactRepresentation
    compactRepresentation: CompactRepresentation {}
    fullRepresentation: FullRepresentation {}

    Plasmoid.icon: "view-media-track"
    Plasmoid.status: hasPlayer ? PlasmaCore.Types.ActiveStatus
                   : (cfg.showWhenNoMedia ? PlasmaCore.Types.PassiveStatus : PlasmaCore.Types.HiddenStatus)
    Plasmoid.backgroundHints: cfg.fullBackground === 0 ? PlasmaCore.Types.DefaultBackground
                            : cfg.fullBackground === 2 ? PlasmaCore.Types.ShadowBackground
                            : PlasmaCore.Types.NoBackground

    toolTipMainText: hasPlayer ? (track || playerIdentity) : cfg.noMediaText
    toolTipSubText: {
        let lines = [];
        if (hasPlayer) {
            if (artist) lines.push(artist);
            if (album && !albumHidden(true)) lines.push(album);
            if (playerIdentity) lines.push(i18n("Playing in %1", playerIdentity));
        }
        if (!cfg.panelHideKeybindTooltip && hasPlayer) {
            lines.push("");
            lines.push(i18n("Middle-click: play/pause · Scroll: volume ±%1%", cfg.volumeStep));
        }
        return lines.join("\n");
    }
    toolTipTextFormat: Text.PlainText

    // Custom hover tooltip: title, artist and a live volume bar
    toolTipItem: hasPlayer ? tipItem : null
    property Item tipItem: Item {
        implicitWidth: tipCol.implicitWidth + Kirigami.Units.largeSpacing * 2
        implicitHeight: tipCol.implicitHeight + Kirigami.Units.largeSpacing * 2
        Layout.minimumWidth: implicitWidth
        Layout.minimumHeight: implicitHeight
        Layout.maximumWidth: implicitWidth
        Layout.maximumHeight: implicitHeight

        ColumnLayout {
            id: tipCol
            x: Kirigami.Units.largeSpacing
            y: Kirigami.Units.largeSpacing
            width: implicitWidth
            spacing: Kirigami.Units.smallSpacing
            readonly property real maxW: Kirigami.Units.gridUnit * 20
            readonly property real minW: Kirigami.Units.gridUnit * 11

            PlasmaComponents3.Label {
                Layout.preferredWidth: Math.max(tipCol.minW, Math.min(tipCol.maxW, implicitWidth))
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: root.track || root.playerIdentity
                font.bold: true
                font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.15
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            PlasmaComponents3.Label {
                Layout.preferredWidth: Math.max(tipCol.minW, Math.min(tipCol.maxW, implicitWidth))
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                visible: text !== ""
                text: [root.artist, root.albumHidden(true) ? "" : root.album].filter(x => x !== "").join("  ·  ")
                opacity: 0.8
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }
            PlasmaComponents3.Label {
                Layout.preferredWidth: Math.max(tipCol.minW, Math.min(tipCol.maxW, implicitWidth))
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                visible: root.cfg.tooltipShowPlayer && root.playerIdentity !== ""
                text: i18n("Playing in %1", root.playerIdentity)
                opacity: 0.6
                font: Kirigami.Theme.smallFont
                elide: Text.ElideRight
            }
            RowLayout {
                visible: root.cfg.tooltipShowVolume
                Layout.fillWidth: true
                Layout.topMargin: Kirigami.Units.smallSpacing
                spacing: Kirigami.Units.smallSpacing
                Kirigami.Icon {
                    Layout.preferredWidth: Kirigami.Units.iconSizes.small
                    Layout.preferredHeight: Kirigami.Units.iconSizes.small
                    source: root.isMuted || root.shownVolume <= 0.001 ? "audio-volume-muted"
                          : root.shownVolume < 0.34 ? "audio-volume-low"
                          : root.shownVolume < 0.67 ? "audio-volume-medium" : "audio-volume-high"
                }
                SeekBar {
                    Layout.fillWidth: true
                    Layout.preferredWidth: Kirigami.Units.gridUnit * 8
                    interactive: false
                    value: root.shownVolume
                    glideDuration: Kirigami.Units.longDuration
                }
                PlasmaComponents3.Label {
                    Layout.minimumWidth: Kirigami.Units.gridUnit * 2
                    horizontalAlignment: Text.AlignRight
                    text: Math.round(root.shownVolume * 100) + "%"
                    font: Kirigami.Theme.smallFont
                    opacity: 0.7
                }
            }
            PlasmaComponents3.Label {
                Layout.preferredWidth: Math.max(tipCol.minW, Math.min(tipCol.maxW, implicitWidth))
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                visible: !root.cfg.panelHideKeybindTooltip
                text: i18n("Middle-click: play/pause · Scroll: volume ±%1%", root.cfg.volumeStep)
                font: Kirigami.Theme.smallFont
                opacity: 0.6
                wrapMode: Text.WordWrap
            }
        }
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: root.isPlaying ? i18n("Pause") : i18n("Play")
            icon.name: root.isPlaying ? "media-playback-pause" : "media-playback-start"
            enabled: root.canPlayPause
            onTriggered: root.togglePlay()
        },
        PlasmaCore.Action {
            text: i18n("Previous Track")
            icon.name: "media-skip-backward"
            enabled: root.canGoPrevious
            onTriggered: root.previous()
        },
        PlasmaCore.Action {
            text: i18n("Next Track")
            icon.name: "media-skip-forward"
            enabled: root.canGoNext
            onTriggered: root.next()
        },
        PlasmaCore.Action {
            text: i18n("Open Player Window")
            icon.name: root.playerIcon || "view-media-track"
            enabled: root.canRaise
            onTriggered: root.raise()
        }
    ]
}
