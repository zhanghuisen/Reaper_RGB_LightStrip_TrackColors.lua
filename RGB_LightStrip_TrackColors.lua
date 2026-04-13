-- @description RGB Light Strip - Track color lighting effects
-- @version 4.1 (ReaImgUI)
-- @author WorkBuddy
-- @about
--   Real-time RGB light strip effect for track colors (ReaImgUI version)
--   Supports 8 lighting modes and 10 color presets
--   v4.0: Full migration to ReaImgUI — eliminates all UI alignment issues
--   v4.1: Close/minimize buttons, full English localization
-- @provides
--   [main] .
-- @link https://github.com/cfillion/reaimgui (requires ReaPack)

-- ============================================================
--  ReaImgUI Initialization
-- ============================================================
package.path = reaper.ImGui_GetBuiltinPath() .. '/?.lua'
local ImGui = require 'imgui' '0.10'

local ctx = ImGui.CreateContext('RGB Light Strip')
local clipper = ImGui.CreateListClipper(ctx)
ImGui.Attach(ctx, clipper)

-- ============================================================
--  Global State
-- ============================================================

local state = {
    active_mode     = 0,
    speed           = 1.0,
    current_preset  = 1,
    selected_tracks = {},
    use_all_tracks  = false,
    prev_mouse_cap  = 0,
    init            = false,
    original_colors = {},
    open            = true,
    minimized       = false,   -- always start normal (ignore last session)
    needs_resize    = true,    -- force full size on every script restart
}

-- ============================================================
--  Color Presets (English names)
-- ============================================================

local presets = {
    {   name = "Classic Rainbow",
        get_color = function(t, i, time)
            local hue = (t + time * 0.1) % 1.0
            return HSVtoRGB(hue, 1.0, 1.0)
        end
    },
    {   name = "Fire Blaze",
        get_color = function(t, i, time)
            local hue = (0.0 + t * 0.15) % 1.0
            local sat = math.min(1, 0.8 + t * 0.2)
            local val = math.max(0, math.min(1, 0.5 + math.sin(time * 2 + t * 3) * 0.3 + 0.2))
            return HSVtoRGB(hue, sat, val)
        end
    },
    {   name = "Deep Ocean",
        get_color = function(t, i, time)
            local hue = (0.55 + t * 0.15) % 1.0
            local sat = math.min(1, 0.7 + t * 0.3)
            local val = math.max(0, math.min(1, 0.4 + math.sin(time * 1.5 + t * 2) * 0.2 + 0.3))
            return HSVtoRGB(hue, sat, val)
        end
    },
    {   name = "Neon Cyber",
        get_color = function(t, i, time)
            local hues = {0.83, 0.5, 0.75}
            local idx = math.floor(t * 3) % 3 + 1
            local next_idx = idx % 3 + 1
            local ratio = (t * 3) % 1
            local hue = (hues[idx] + (hues[next_idx] - hues[idx]) * ratio) % 1.0
            return HSVtoRGB(hue, 1.0, 1.0)
        end
    },
    {   name = "Forest",
        get_color = function(t, i, time)
            local hue = (0.25 + t * 0.15) % 1.0
            local sat = math.min(1, 0.6 + t * 0.3)
            local val = math.max(0, math.min(1, 0.4 + math.sin(time + t * 2) * 0.2 + 0.2))
            return HSVtoRGB(hue, sat, val)
        end
    },
    {   name = "Sunset Glow",
        get_color = function(t, i, time)
            local hue = (0.75 - t * 0.25) % 1.0
            if hue < 0 then hue = hue + 1 end
            local sat = math.min(1, 0.7 + t * 0.2)
            local val = math.max(0, math.min(1, 0.6 + math.sin(time * 0.8) * 0.2))
            return HSVtoRGB(hue, sat, val)
        end
    },
    {   name = "Ice Arctic",
        get_color = function(t, i, time)
            local hue = (0.5 + t * 0.15) % 1.0
            local sat = math.min(1, 0.3 + t * 0.3)
            local val = math.max(0, math.min(1, 0.8 + math.sin(time * 2 + i * 0.5) * 0.15))
            return HSVtoRGB(hue, sat, val)
        end
    },
    {   name = "Golden Luxe",
        get_color = function(t, i, time)
            local hue = (0.12 + t * 0.08) % 1.0
            local val = math.max(0, math.min(1, 0.7 + math.sin(time * 1.5) * 0.25 + 0.05))
            return HSVtoRGB(hue, 0.8, val)
        end
    },
    {   name = "Black Flash",
        get_color = function(t, i, time)
            local flash_phase = math.sin(time * 4 + t * 12 + i * 0.3)
            if flash_phase > 0.3 then
                local brightness = 0.8 + (flash_phase - 0.3) / 0.7 * 0.2
                return math.floor(200 * brightness), math.floor(210 * brightness), math.floor(255 * brightness)
            else
                local base = 10 + t * 8
                return math.floor(base), math.floor(base + 2), math.floor(base + 8)
            end
        end
    },
    {   name = "Purple Pulse",
        get_color = function(t, i, time)
            local pulse = (math.sin(time * 2.5) + 1) / 2
            local hue = (0.75 + t * 0.08 + math.sin(time * 0.5) * 0.03) % 1.0
            local sat = math.min(1, 0.75 + t * 0.2 + pulse * 0.1)
            local val = math.max(0.08, 0.25 + pulse * 0.65)
            return HSVtoRGB(hue, sat, val)
        end
    }
}

-- Mode definitions: icon + English name
local modes = {
    {name = "Flow",      icon = "~"},
    {name = "Breath",    icon = "◐"},
    {name = "Beat",      icon = "♪"},
    {name = "Sparkle",   icon = "✦"},
    {name = "Wave",      icon = "≈"},
    {name = "Gradient",  icon = "▓"},
    {name = "Scan",      icon = "▸"},
    {name = "Audio",     icon = "♫"}
}

-- ============================================================
--  Utility Functions
-- ============================================================

function RGB(r, g, b)
    r = math.max(0, math.min(255, math.floor(r)))
    g = math.max(0, math.min(255, math.floor(g)))
    b = math.max(0, math.min(255, math.floor(b)))
    return math.floor(r * 65536 + g * 256 + b)
end

function HSVtoRGB(h, s, v)
    h = h % 1.0
    if h < 0 then h = h + 1 end
    s = math.max(0, math.min(1, s))
    v = math.max(0, math.min(1, v))

    local r, g, b_val
    local i = math.floor(h * 6)
    local f = h * 6 - i
    local p = v * (1 - s)
    local q = v * (1 - f * s)
    local t_val = v * (1 - (1 - f) * s)

    i = i % 6
    if     i == 0 then r, g, b_val = v, t_val, p
    elseif i == 1 then r, g, b_val = q, v, p
    elseif i == 2 then r, g, b_val = p, v, t_val
    elseif i == 3 then r, g, b_val = p, q, v
    elseif i == 4 then r, g, b_val = t_val, p, v
    elseif i == 5 then r, g, b_val = v, p, q
    else               r, g, b_val = v, t_val, p
    end

    return math.floor(r * 255), math.floor(g * 255), math.floor(b_val * 255)
end

-- Convert preset RGB(0-255) to ImGui packed color (0xAABBGGRR, little-endian ABGR)
function PresetToImGuiColor(preset_idx)
    local p = presets[preset_idx]
    local r, g, b = p.get_color(0.5, 0, 0)
    -- ReaImgui uses 0xAABBGGRR format (ABGR in memory, displayed as ARGB)
    -- A=FF(alpha), B=blue, G=green, R=red
    return (0xFF << 24) | (math.floor(b) << 16) | (math.floor(g) << 8) | math.floor(r)
end

function QueryTargetTracks()
    local tracks = {}
    local track_count = reaper.CountSelectedTracks(0)
    if track_count == 0 then
        local total = reaper.CountTracks(0)
        for i = 0, total - 1 do
            table.insert(tracks, reaper.GetTrack(0, i))
        end
    else
        for i = 0, track_count - 1 do
            table.insert(tracks, reaper.GetSelectedTrack(0, i))
        end
    end
    return tracks
end

function RefreshTrackSelection()
    state.selected_tracks = QueryTargetTracks()
    state.use_all_tracks = (reaper.CountSelectedTracks(0) == 0)
end

function BackupOriginalColors(track_list)
    state.original_colors = {}
    for _, track in ipairs(track_list) do
        local ptr = tostring(reaper.GetTrackGUID(track))
        local _, color = reaper.GetTrackColor(track)
        state.original_colors[ptr] = color
    end
end

function RestoreOriginalColors()
    for ptr, color in pairs(state.original_colors) do
        local track = reaper.BR_GetMediaTrackByGUID(0, ptr)
        if track then
            reaper.SetTrackColor(track, color or 0)
        end
    end
    state.original_colors = {}
end

-- ============================================================
--  Lighting Mode Implementations
-- ============================================================

function ApplyFlow(tracks, time, preset)
    local offset = (time * state.speed * 0.2) % 1.0
    local n = #tracks
    for i, track in ipairs(tracks) do
        local track_ratio = (n > 1) and ((i - 1) / (n - 1)) or 0
        local t = (track_ratio + offset) % 1.0
        local r, g, b = preset.get_color(t, i, 0)
        reaper.SetTrackColor(track, RGB(r, g, b))
    end
end

function ApplyBreathing(tracks, time, preset)
    local color_t = (time * state.speed * 0.03) % 1.0
    local r, g, b = preset.get_color(color_t, 0, 0)
    local breathe = (math.sin(time * state.speed * 1.5) + 1) / 2
    local brightness = math.max(0.15, 0.25 + breathe * 0.75)
    for i, track in ipairs(tracks) do
        reaper.SetTrackColor(track, RGB(r * brightness, g * brightness, b * brightness))
    end
end

function ApplyBeat(tracks, time, preset)
    local play_state = reaper.GetPlayState()
    local beat_pos = 0
    if play_state == 1 then
        local play_pos = reaper.GetPlayPosition()
        local tempo = reaper.Master_GetTempo()
        beat_pos = (play_pos * tempo / 60) % 1
    else
        beat_pos = (time * state.speed) % 1
    end
    local flash = math.max(0, 1 - beat_pos * 4)
    local brightness = math.max(0.15, 0.3 + flash * 0.7)
    local color_t = (time * state.speed * 0.02) % 1.0
    local r, g, b = preset.get_color(color_t, 0, 0)
    for i, track in ipairs(tracks) do
        reaper.SetTrackColor(track, RGB(r * brightness, g * brightness, b * brightness))
    end
end

function ApplySparkle(tracks, time, preset)
    local n = #tracks
    for i, track in ipairs(tracks) do
        local sparkle_phase = (time * state.speed * 3 + i * 0.7) % 1
        local sparkle = math.sin(sparkle_phase * math.pi * 2)
        if sparkle > 0.3 then
            local brightness = math.max(0.15, 0.4 + (sparkle - 0.3) / 0.7 * 0.6)
            local t = (i / math.max(n, 1))
            local r, g, b = preset.get_color(t, i, 0)
            reaper.SetTrackColor(track, RGB(r * brightness, g * brightness, b * brightness))
        else
            local dim = math.max(10, math.floor(20 + (sparkle + 1) * 15))
            reaper.SetTrackColor(track, RGB(dim, dim, dim))
        end
    end
end

function ApplyWave(tracks, time, preset)
    local n = #tracks
    for i, track in ipairs(tracks) do
        local wave_pos = time * state.speed * 2 + (i - 1) * 0.4
        local wave = math.sin(wave_pos)
        local brightness = math.max(0.15, 0.35 + (wave + 1) / 2 * 0.65)
        local t = (i - 1) / math.max(n - 1, 1)
        local r, g, b = preset.get_color(t, i, 0)
        reaper.SetTrackColor(track, RGB(r * brightness, g * brightness, b * brightness))
    end
end

function ApplyGradient(tracks, time, preset)
    local n = #tracks
    local offset = (time * state.speed * 0.05) % 1.0
    for i, track in ipairs(tracks) do
        local t = ((i - 1) / math.max(n - 1, 1) + offset) % 1.0
        local r, g, b = preset.get_color(t, i, 0)
        reaper.SetTrackColor(track, RGB(r, g, b))
    end
end

function ApplyScan(tracks, time, preset)
    local n = #tracks
    if n == 0 then return end

    local scan_pos = (time * state.speed * 1.5) % n
    local beam_width = 1.5

    for i, track in ipairs(tracks) do
        local dist = math.abs(i - scan_pos)
        local brightness = math.exp(-(dist * dist) / (2 * beam_width * beam_width))
        brightness = math.max(0.08, brightness)
        local t = (i - 1) / math.max(n - 1, 1)
        local r, g, b = preset.get_color(t, i, 0)
        reaper.SetTrackColor(track, RGB(r * brightness, g * brightness, b * brightness))
    end
end

function ApplyAudioReact(tracks, time, preset)
    local play_state = reaper.GetPlayState()
    local n = #tracks

    for i, track in ipairs(tracks) do
        local brightness

        if play_state == 1 then
            local peak = reaper.Track_GetPeakInfo(track, 0)
            brightness = math.max(0.08, math.min(1.0, 0.08 + peak * 0.7))
            brightness = brightness * 0.6 + 0.4 * (0.3 + (math.sin(time * 3 + i * 0.5) + 1) / 2 * 0.5)
        else
            local breathe = (math.sin(time * state.speed * 1.5 + i * 0.4) + 1) / 2
            brightness = math.max(0.12, 0.2 + breathe * 0.5)
        end

        local t = (i - 1) / math.max(n - 1, 1)
        local r, g, b = preset.get_color(t, i, time)
        reaper.SetTrackColor(track, RGB(r * brightness, g * brightness, b * brightness))
    end
end

function ApplyMode(mode, tracks, time)
    local preset = presets[state.current_preset]
    if     mode == 1 then ApplyFlow(tracks, time, preset)
    elseif mode == 2 then ApplyBreathing(tracks, time, preset)
    elseif mode == 3 then ApplyBeat(tracks, time, preset)
    elseif mode == 4 then ApplySparkle(tracks, time, preset)
    elseif mode == 5 then ApplyWave(tracks, time, preset)
    elseif mode == 6 then ApplyGradient(tracks, time, preset)
    elseif mode == 7 then ApplyScan(tracks, time, preset)
    elseif mode == 8 then ApplyAudioReact(tracks, time, preset)
    end
end

-- ============================================================
--  ReaImgUI Main Loop
-- ============================================================

function loop()
    local window_flags = ImGui.WindowFlags_NoCollapse

    if state.minimized then
        window_flags = window_flags + ImGui.WindowFlags_NoResize
        ImGui.SetNextWindowSize(ctx, 280, 48, ImGui.Cond_Always)
    else
        -- Use Cond_Always when we need a forced resize (after mini→normal switch),
        -- otherwise Cond_FirstUseEver for normal behavior
        if state.needs_resize then
            ImGui.SetNextWindowSize(ctx, 800, 520, ImGui.Cond_Always)
            ImGui.SetNextWindowPos(ctx, 150, 80, ImGui.Cond_Always)
            state.needs_resize = false   -- clear flag after one frame
        else
            ImGui.SetNextWindowSize(ctx, 800, 520, ImGui.Cond_FirstUseEver)
            ImGui.SetNextWindowPos(ctx, 150, 80, ImGui.Cond_FirstUseEver)
        end
    end

    local visible, open = ImGui.Begin(ctx, 'RGB Light Strip', true, window_flags)

    -- X button = exit script (only way to fully close)
    if not open then
        RestoreOriginalColors()
        ImGui.End(ctx)
        return
    end

    if not visible then
        ImGui.End(ctx)
        reaper.defer(loop)
        return
    end

    if state.minimized then
        -- ========== MINI MODE: Compact floating bar ==========
        -- Layout: [+] Mode:Preset  [S]   (expand button ALWAYS first)

        -- Expand button first - guaranteed visible
        if ImGui.Button(ctx, '+', 28, 24) then
            state.minimized = false
            state.needs_resize = true   -- force full UI size on next frame
        end
        if ImGui.IsItemHovered(ctx) then
            ImGui.SetTooltip(ctx, 'Expand to full UI')
        end

        ImGui.SameLine(ctx)

        -- Status text
        local mode_name = state.active_mode > 0 and modes[state.active_mode].name or '--'
        local preset_short = presets[state.current_preset].name
        -- Truncate preset name if too long (>10 chars)
        if #preset_short > 12 then preset_short = string.sub(preset_short, 1, 10) .. '..' end

        ImGui.Text(ctx, ' ' .. mode_name .. ':' .. preset_short)
        ImGui.SameLine(ctx)

        -- Stop button
        if state.active_mode > 0 then
            if ImGui.Button(ctx, '[S]', 28, 24) then
                state.active_mode = 0
                RestoreOriginalColors()
            end
            if ImGui.IsItemHovered(ctx) then
                ImGui.SetTooltip(ctx, 'Stop')
            end
        end

    else
        -- ========== NORMAL MODE: Full UI ==========

        -- === Top bar: Title + Minimize button ===
        ImGui.Text(ctx, 'RGB Light Strip')
        ImGui.SameLine(ctx)

        ImGui.PushStyleColor(ctx, ImGui.Col_Button,        0x1A2535FF)
        ImGui.PushStyleColor(ctx, ImGui.Col_ButtonHovered, 0x2A3A55FF)
        ImGui.PushStyleColor(ctx, ImGui.Col_ButtonActive,   0x3A4A65FF)

        if ImGui.Button(ctx, '_', 34, 22) then
            state.minimized = true
            -- No needs_resize needed: mini mode uses Cond_Always every frame
        end
        if ImGui.IsItemHovered(ctx) then
            ImGui.SetTooltip(ctx, 'Minimize to mini bar')
        end

        ImGui.PopStyleColor(ctx, 3)
        ImGui.Separator(ctx)

        -- ==================== Lighting Mode Section ====================
        ImGui.Text(ctx, 'Lighting Modes')
        ImGui.Separator(ctx)

        for i = 1, #modes do
            if i > 1 then ImGui.SameLine(ctx) end

            ImGui.PushID(ctx, 'mode_' .. i)

            local is_active = (state.active_mode == i)

            if is_active then
                ImGui.PushStyleColor(ctx, ImGui.Col_Button,        0xFF2070B8)
                ImGui.PushStyleColor(ctx, ImGui.Col_ButtonHovered, 0xFF3080C8)
                ImGui.PushStyleColor(ctx, ImGui.Col_ButtonActive,   0xFF4090D8)
                ImGui.PushStyleColor(ctx, ImGui.Col_Text,          0xFFFFFFFF)
            else
                ImGui.PushStyleColor(ctx,ImGui.Col_Button,         0xFF2A3545)
                ImGui.PushStyleColor(ctx,ImGui.Col_ButtonHovered,   0xFF3A485C)
                ImGui.PushStyleColor(ctx,ImGui.Col_ButtonActive,    0xFF4A5B73)
                ImGui.PushStyleColor(ctx,ImGui.Col_Text,            0xFFA0B0C0)
            end

            local label = string.format('%s\n%s', modes[i].icon, modes[i].name)

            if ImGui.Button(ctx, label, 90, 64) then
                if state.active_mode == i then
                    state.active_mode = 0
                    RestoreOriginalColors()
                else
                    if state.active_mode == 0 then
                        BackupOriginalColors(state.selected_tracks)
                    end
                    state.active_mode = i
                    RefreshTrackSelection()
                end
            end

            if ImGui.IsItemHovered(ctx) then
                ImGui.SetTooltip(ctx, modes[i].name .. ' (' .. modes[i].icon .. ')')
            end

            ImGui.PopStyleColor(ctx, 4)
            ImGui.PopID(ctx)
        end

        -- ==================== Color Presets Section ====================
        ImGui.Spacing(ctx)
        ImGui.Spacing(ctx)
        ImGui.Text(ctx, 'Color Presets')
        ImGui.Separator(ctx)

        ImGui.Text(ctx, 'Current:')
        ImGui.SameLine(ctx)
        local preview_color = PresetToImGuiColor(state.current_preset)
        ImGui.ColorButton(ctx, '##preview', preview_color,
            ImGui.ColorEditFlags_NoAlpha | ImGui.ColorEditFlags_NoPicker | ImGui.ColorEditFlags_NoTooltip,
            -1, 28)

        ImGui.SameLine(ctx)
        ImGui.PushStyleColor(ctx, ImGui.Col_Text, 0x7082F2FF)
        ImGui.Text(ctx, presets[state.current_preset].name)
        ImGui.PopStyleColor(ctx)

        ImGui.Spacing(ctx)

        local swatch_size = 140
        local cols_per_row = 5

        for i = 1, #presets do
            if i > 1 and (i - 1) % cols_per_row ~= 0 then
                ImGui.SameLine(ctx)
            end

            ImGui.PushID(ctx, 'preset_' .. i)

            local swatch_color = PresetToImGuiColor(i)
            local is_selected = (state.current_preset == i)

            if is_selected then
                ImGui.PushStyleColor(ctx, ImGui.Col_Border, 0x5090FFFF)
            end

            local flags = ImGui.ColorEditFlags_NoAlpha
                         | ImGui.ColorEditFlags_NoInputs
                         | ImGui.ColorEditFlags_NoPicker
                         | ImGui.ColorEditFlags_NoTooltip

            if ImGui.ColorButton(ctx, '##sw' .. i, swatch_color, flags, swatch_size, 52) then
                state.current_preset = i
            end

            if ImGui.IsItemHovered(ctx) then
                ImGui.SetTooltip(ctx, presets[i].name)
            end

            if is_selected then
                ImGui.PopStyleColor(ctx)
            end

            ImGui.PopID(ctx)
        end

        -- ==================== Speed Control ====================
        ImGui.Spacing(ctx)
        ImGui.Spacing(ctx)
        ImGui.Text(ctx, 'Speed')
        ImGui.SameLine(ctx)
        ImGui.SetNextItemWidth(ctx, -160)

        local rv, new_speed = ImGui.SliderDouble(ctx, '##speed', state.speed, 0.1, 5.0, '%.1fx')
        if rv then
            state.speed = new_speed
        end

        -- ==================== Bottom Action Bar ====================
        ImGui.Spacing(ctx)
        ImGui.Separator(ctx)
        ImGui.Spacing(ctx)

        local track_cnt = #state.selected_tracks

        local status_text
        if state.use_all_tracks then
            status_text = string.format('All Tracks (%d)', track_cnt)
        else
            status_text = string.format('Selected (%d)', track_cnt)
        end

        ImGui.PushStyleColor(ctx, ImGui.Col_Text, 0xC0D9FFFF)
        ImGui.Text(ctx, status_text)
        ImGui.PopStyleColor(ctx)
        ImGui.SameLine(ctx)

        if ImGui.Button(ctx, 'Refresh', 100, 30) then
            RefreshTrackSelection()
            if state.active_mode > 0 then
                RestoreOriginalColors()
                BackupOriginalColors(state.selected_tracks)
            end
        end

        ImGui.SameLine(ctx)

        local toggle_label = state.use_all_tracks and 'Use Selected' or 'Use All'
        if ImGui.Button(ctx, toggle_label, 120, 30) then
            state.use_all_tracks = not state.use_all_tracks
            state.selected_tracks = QueryTargetTracks()
            if state.active_mode > 0 then
                RestoreOriginalColors()
                BackupOriginalColors(state.selected_tracks)
            end
        end

        ImGui.SameLine(ctx)

        if state.active_mode > 0 then
            if ImGui.Button(ctx, 'Stop', 80, 30) then
                state.active_mode = 0
                RestoreOriginalColors()
            end
        else
            ImGui.BeginDisabled(ctx, true)
            ImGui.Button(ctx, 'Stop', 80, 30)
            ImGui.EndDisabled(ctx)
        end
    end

    ImGui.End(ctx)

    -- Apply lighting effects every frame
    if state.active_mode > 0 and #state.selected_tracks > 0 then
        local time = reaper.time_precise()
        ApplyMode(state.active_mode, state.selected_tracks, time)
    end

    reaper.defer(loop)
end

-- Initialize and start main loop
if not state.init then
    RefreshTrackSelection()
    BackupOriginalColors(state.selected_tracks)
    state.init = true
end

reaper.defer(loop)
