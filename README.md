# 🌈 RGB Light Strip - Track Colors

**Turn your REAPER track colors into a live RGB light strip — 8 modes, one click, zero boredom.**

![REAPER](https://img.shields.io/badge/REAPER-Compatible-blue) ![Lua](https://img.shields.io/badge/Lua-5.3-green) ![License](https://img.shields.io/badge/License-MIT-yellow)

## ✨ Preview

> *Your DAW session goes from boring gray to a pulsing light show.*

![Demo GIF](demo.gif) *(add your demo GIF here)*

## 🎮 Lighting Modes (8 total)

| Mode | Icon | What it does |
|------|------|-------------|
| **Flow** | ~ | Smooth color flow across all tracks |
| **Breath** | ◐ | Gentle fade in / fade out |
| **Beat** | ♪ | Pulse to the rhythm |
| **Sparkle** | ✦ | Random sparkles across tracks |
| **Wave** | ≈ | Wave pattern from left to right |
| **Gradient** | ▓ | Smooth gradient transition |
| **Scan** | ▸ | Scan spotlight effect |
| **Audio** | ♫ | Reacts to real-time audio volume |

## 🎨 Color Presets (10 built-in)

| # | Preset | Vibe |
|---|--------|------|
| 1 | Classic Rainbow | Full spectrum cycling |
| 2 | Fire Blaze | Hot red-orange flicker |
| 3 | Deep Ocean | Cool blue depths |
| 4 | Neon Cyber | Pink-cyan-magenta synthwave |
| 5 | Forest | Natural green tones |
| 6 | Sunset Glow | Warm orange-purple dusk |
| 7 | Ice Arctic | Crystalline cyan-white |
| 8 | Golden Luxe | Rich amber gold |
| 9 | Black Flash | Strobe lightning effect |
| 10 | Purple Pulse | Deep violet heartbeat |

## ⚙️ Features

- ✅ **Real-time rendering** — smooth 60fps color updates via ReaImgUI
- ✅ **Minimize to toolbar** — collapses to a tiny bar so it doesn't block your workspace
- ✅ **Speed control** — drag slider to slow down or speed up any mode
- ✅ **Auto color restore** — closing the window restores all original track colors instantly
- ✅ **Smart track targeting** — works on selected tracks or all tracks automatically
- ✅ **Always starts full-size** — no more stuck mini-mode after restart

## 📋 Requirements

| Dependency | How to get it |
|------------|--------------|
| **REAPER 6.x+** | [reaper.fm](https://www.reaper.fm/) |
| **ReaPack** (package manager) | Install via REAPER → Extensions → ReaPack → Import repositories |
| **ReaImgUI** (ImGui extension) | Via ReaPack: search `reaimgui` by cfillion and install |
| **SWS Extension** (optional, for color restore) | [sws-extension.org](https://www.sws-extension.org/) |

### Quick Install (ReaImgUI)

1. Open REAPER → **Extensions** → **ReaPack** → **Import...**
2. Paste this URL: `https://github.com/cfillion/reaimgui/raw/main/index.xml`
3. Search for **"reaimgui"**, click install, restart REAPER

## 🚀 Installation

1. Download `RGB_LightStrip_TrackColors.lua`
2. Place it in your REAPER scripts folder:
   - Windows: `C:\Users\[You]\AppData\Roaming\REAPER\Scripts\`
   - Mac: `~/Library/Application Support/REAPER/Scripts/`
3. In REAPER: **Actions** → **Load ReaScript** → select this file
4. Run it! (or bind to a shortcut / custom action)

## 🎛️ Usage

1. **Pick a mode** — click any of the 8 mode buttons at the top
2. **Choose a color preset** — click a color swatch to change the palette
3. **Adjust speed** — drag the slider (0.5x ~ 3.0x)
4. **Select tracks** (optional) — only selected tracks animate; if none selected, all tracks light up
5. **Minimize** — click `_` to shrink to a compact bar; click `+` to restore
6. **Close** — click `X` to stop and restore original colors

## 🔧 Version History

| Version | Changes |
|---------|---------|
| **v4.1** | Close/minimize button fix; always-start-full-size behavior |
| **v4.0** | Full migration to ReaImgUI (Dear ImGui) — eliminates all UI alignment issues |
| **v3.0** | Complete GUI rewrite: single-row mode buttons, inline speed control |
| **v2.7** | Added Scan (spotlight) + Audio React modes |

## 📄 License

MIT License — free to use, modify, and distribute.

## 🙏 Credits

- **ReaImgUI** by [cfillion](https://github.com/cfillion/reaimgui) — Dear ImGui binding for REAPER
- Built with ❤️ for the REAPER community

---

*Got issues? Found a bug? Open an [Issue](https://github.com/zhanghuisen/Reaper_RGB_LightStrip_TrackColors.lua/issues)!*
