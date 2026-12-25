.pragma library
// Shared by all settings pages: keeps the search text when you switch pages.
var state = { query: "" };

var index = {
 "general": {
  "title": "General",
  "sections": {
   "Music player": [
    "Player Choose automatically Follows whichever player is currently active",
    "Always this player Select a player Refresh the list of running players",
    "If it isn't running, follow any player fallback"
   ],
   "When nothing is playing": [
    "Keep the widget visible When off, the widget shrinks away when no player is running and slides back in when music starts. hide no media found",
    "Text to show No media found"
   ],
   "Font": [
    "Custom font Choose"
   ]
  }
 },
 "panel": {
  "title": "Panel",
  "sections": {
   "What to show": [
    "Album cover / icon",
    "Song text",
    "Previous button skip backward control",
    "Play / pause button control",
    "Next button skip forward control"
   ],
   "Width": [
    "Fit width to the song text The widget grows to show the whole title, up to the limit below. Longer titles scroll. size",
    "Grow up to: Titles longer than this scroll instead of stretching the widget across the panel. fit limit maximum huge long text size",
    "Maximum width: Longer text scrolls or is cut off. size",
    "Use a fixed width size",
    "Fixed width: size",
    "Fill free space in the panel Stretches like a panel spacer. expand size"
   ],
   "Album cover": [
    "Show the album cover art artwork icon",
    "Show the icon when there is no cover fallback",
    "Icon choose",
    "Size: cover icon",
    "Corner radius: round cover"
   ],
   "Song text": [
    "Title: Hidden First line Second line song title position",
    "Artist: Hidden First line Second line artists position",
    "Album: Hidden First line Second line album title position",
    "Hide the album name for singles Hides the album when it has the same name as the song.",
    "Alignment: Left Center Right song text alignment",
    "Text that doesn't fit: Cut off with … Fade out Cut off Used when the text isn't scrolling. truncated elide"
   ],
   "Text scrolling": [
    "Scroll text that doesn't fit marquee enabled long huge",
    "When: Always Only when the mouse is over it Except when the mouse is over it overflows hover",
    "Speed: scroll",
    "Pause while the music is paused scrolling not playing",
    "Jump back to the start when paused reset position"
   ],
   "Buttons": [
    "Size: controls playback",
    "Space between buttons controls spacing"
   ],
   "Background": [
    "Show song progress media progress",
    "Tint with album cover colours Needs the album cover to be shown. colors",
    "Corner radius: background radius round"
   ],
   "Hover tooltip": [
    "Volume bar",
    "Player name playing in",
    "Mouse shortcuts hint keybinds middle-click scroll"
   ]
  }
 },
 "popup": {
  "title": "Popup",
  "sections": {
   "What to show": [
    "Album cover",
    "Song text",
    "Progress bar seek",
    "Previous / play / next buttons playback controls",
    "Shuffle button",
    "Repeat button loop",
    "Volume slider volume control",
    "Player switcher A row of player icons at the top to switch between running players. media player selector"
   ],
   "Size": [
    "Minimum width: resizable",
    "Maximum width: resizable"
   ],
   "Album cover": [
    "High-resolution artwork Some players only send a small thumbnail. When on, the same song is looked up in Apple's iTunes catalogue (title and artist are sent to itunes.apple.com) and its 1200 × 1200 cover is shown. Falls back to the player's image if nothing matches. quality online",
    "Rounded corners round album cover",
    "Corner radius: album cover radius",
    "Image when there is no cover placeholder",
    "Album name tooltip on hover album art tooltip",
    "Blurred cover as popup background use album cover as background"
   ],
   "Song text": [
    "Position: Above the progress bar Below the progress bar song text position",
    "Alignment: Left Center Right song text alignment",
    "Title: Hidden First line Second line song title position",
    "Artist: Hidden First line Second line artists position",
    "Album: Hidden First line Second line album title position",
    "Hide the album name for singles Hides the album when it has the same name as the song.",
    "Scrolling speed: text scrolling"
   ],
   "Buttons": [
    "Spread across the full width fill available space playback controls"
   ],
   "On the desktop": [
    "Background: Standard Transparent Transparent with shadow Only matters if the widget is placed on the desktop; on the panel the popup always uses Plasma's popup background."
   ]
  }
 },
 "volume": {
  "title": "Volume",
  "sections": {
   "Volume control": [
    "Change the volume of: Automatic The app (its own volume slider) The app's audio stream (Plasma mixer) The app option moves the volume slider inside the music app, but some apps ignore it. The audio stream option changes the app's volume in Plasma's audio mixer and works with every app. Automatic tries the app first and switches to the audio stream if the app ignores it. mpris pipewire pulseaudio method",
    "Mouse wheel step: scroll volume step"
   ],
   "Volume popup": [
    "Show a popup when scrolling osd",
    "Label: Song title Player name (e.g. YouTube Music) osd volume popup label",
    "Icon: Album cover Player icon osd volume popup icon art"
   ]
  }
 }
};

function norm(t) { return String(t).toLowerCase().replace(/[:\u2026]/g, ""); }

function sectionCount(page, section, q) {
    if (q === "" || norm(section).indexOf(q) >= 0) return 1;
    var items = index[page].sections[section] || [];
    var n = 0;
    for (var i = 0; i < items.length; i++) if (norm(items[i]).indexOf(q) >= 0) n++;
    return n;
}

function pageCount(page, q) {
    var n = 0, secs = index[page].sections;
    for (var s in secs) {
        if (norm(s).indexOf(q) >= 0) { n += Math.max(1, secs[s].length); continue; }
        for (var i = 0; i < secs[s].length; i++) if (norm(secs[s][i]).indexOf(q) >= 0) n++;
    }
    return n;
}

function otherPages(page, q, foundFmt, noneText) {
    var parts = [];
    for (var p in index) {
        if (p === page) continue;
        var n = pageCount(p, q);
        if (n > 0) parts.push(index[p].title + " (" + n + ")");
    }
    return parts.length === 0 ? noneText : foundFmt.replace("%1", parts.join(" \u00b7 "));
}
