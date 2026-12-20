-- The Way Home (20 Dec 2026): a night elf's pilgrimage home, first walked by Chalice Moonwater on 19 Dec 2026.
-- Begin it from the options or /shando pilgrimage. The opening is written across the screen by a wisp; then, by
-- where you stand: Moonglade (druids), Rut'theran, Darnassus, the Temple of the Moon and its vigil (the White Lady's
-- letter, read aloud by Elune), the Oracle Glade (the Oracle Tree's letter), Shadowglen and Aldrassil (the great
-- tree's letter), and last the Shadowglen moonwell: stand still there and the ending comes, fireflies, Elune's last
-- line in her own voice, and a flower of light. Each part once per character. Words: PilgrimageText.lua.
local _, ns = ...
local DIR = "Interface\\AddOns\\Shando\\pilgrimage\\"
local SILVER = "|cffc8d4ff"
local STILL = 20                       -- seconds standing still that the vigil and the ending ask for
local HEALERS = { DRUID = true, PRIEST = true, PALADIN = true, SHAMAN = true }

local function State()
    ShandoPilgrimage = ShandoPilgrimage or {}
    local s = ShandoPilgrimage
    s.seen, s.read = s.seen or {}, s.read or {}
    return s
end

local function NightElf() return select(2, UnitRace("player")) == "NightElf" end
local function Class() return select(2, UnitClass("player")) end

-- Tonight's real moon, from the date: days since a known new moon (6 Jan 2000, 18:14 UTC), modulo the synodic month.
local SYNODIC, NEW_MOON = 29.530588853, 947182440
function ns.MoonAge(now)
    return (((now or time()) - NEW_MOON) / 86400) % SYNODIC
end
function ns.MoonPhrase(now)
    local age = ns.MoonAge(now)
    local full = math.floor(SYNODIC / 2 - age + 0.5)
    local nights = full == 1 and "tomorrow night" or ("in " .. full .. " nights")
    if age < 1.5 or age > SYNODIC - 1.5 then return "She's dark tonight, between one month and the next." end
    if age < 6.4 then return "She's a thin crescent and filling, and she'll be full " .. nights .. "." end
    if age < 8.4 then return "She's half lit and filling, and she'll be full " .. nights .. "." end
    if age < 13.8 then return "She's more than half lit and still filling, and she'll be full " .. nights .. "." end
    if age < 15.8 then return "She's full tonight." end
    if age < 21.1 then return "She's just past full, and beginning to empty." end
    if age < 23.1 then return "She's half lit and emptying." end
    return "She's a thin crescent, nearly empty, and she'll be new again soon."
end

local function Fill(text)
    return (text:gsub("%%NAME%%", UnitName("player") or "little one"):gsub("%%MOON%%", ns.MoonPhrase()))
end

local function Words(text)
    for line in Fill(text):gmatch("[^\n]+") do DEFAULT_CHAT_FRAME:AddMessage(SILVER .. line .. "|r") end
end

-- The wisp: a letter written across the night, paragraph by paragraph, a wisp at the pen; then its light gathers
-- into a flower around a small moon, turns once, and fades. The whole text also goes to chat. Combat hides it.
local W = CreateFrame("Frame", nil, UIParent)
do
    local WIDTH, LINE, RATE = 640, 27, 38          -- text width (px), line height (px), letters a second
    W:SetAllPoints()
    W:SetFrameStrata("HIGH")
    W:Hide()

    local function Font(fs, size, deco)
        if not (deco and fs:SetFont("Fonts\\MORPHEUS.TTF", size, "")) then fs:SetFont(STANDARD_TEXT_FONT, size, "") end
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.9)
    end
    local head = W:CreateFontString(nil, "OVERLAY")
    Font(head, 26, true)
    head:SetPoint("BOTTOM", UIParent, "CENTER", 0, 150)
    head:SetTextColor(1, 0.89, 0.66)
    local para = W:CreateFontString(nil, "OVERLAY")
    Font(para, 20)
    para:SetWidth(WIDTH)
    para:SetPoint("TOPLEFT", UIParent, "CENTER", -WIDTH / 2, 120)
    para:SetJustifyH("LEFT")
    para:SetJustifyV("TOP")
    para:SetSpacing(7)
    para:SetTextColor(0.86, 0.91, 1)
    local meas = W:CreateFontString(nil, "OVERLAY")
    Font(meas, 20)
    meas:SetAlpha(0)

    local function Glow(size, r, g, b)
        local t = W:CreateTexture(nil, "ARTWORK")
        t:SetTexture(DIR .. "glow")
        t:SetBlendMode("ADD")
        t:SetVertexColor(r, g, b)
        t:SetSize(size, size)
        return t
    end
    local wisp = Glow(34, 0.7, 0.85, 1)
    local motes = { Glow(12, 0.8, 0.9, 1), Glow(9, 0.8, 0.9, 1), Glow(7, 0.8, 0.9, 1) }
    local N_PETAL, N_MOON = 84, 16
    local dots = {}
    for i = 1, N_PETAL + N_MOON do dots[i] = Glow(i > N_PETAL and 12 or 10, 0.8, 0.88, 1) end

    local paras, phase, idx, n, t, hold = {}, nil, 0, 0, 0, 0
    local wx, wy = 0, 0
    local queue = {}

    local function Split(text)
        local out, buf = {}, {}
        for line in (text .. "\n"):gmatch("(.-)\n") do
            if line == "" then
                if #buf > 0 then out[#out + 1] = table.concat(buf, "\n") buf = {} end
            else
                buf[#buf + 1] = line
            end
        end
        if #buf > 0 then out[#out + 1] = table.concat(buf, "\n") end
        return out
    end
    local function Hide(list) for _, d in ipairs(list) do d:Hide() end end

    -- each flower its own: petals as real flowers count them (3 lily-like, 5 rose family, 6 Elune's lily, 8 cosmos)
    local PETALS = { 3, 5, 6, 8 }
    local flower = { p = 6, full = 1, ring = 12, spin = 1 }
    local function NewFlower()
        flower.p = PETALS[math.random(#PETALS)]
        flower.full = 0.55 + math.random() * 0.45
        flower.ring = flower.p * 2
        flower.spin = math.random(2) == 1 and 1 or -1
    end

    local function Begin()  -- the next paragraph, or the flower
        idx, n, t = idx + 1, 0, 0
        para:SetAlpha(1)
        para:SetText("")
        if paras[idx] then phase = "write" else phase = "bloom" Hide({ wisp, unpack(motes) }) NewFlower() end
    end

    local function Write(item)
        local text = Fill(item.text)
        DEFAULT_CHAT_FRAME:AddMessage("|cffffe2a8" .. (item.from and ("A letter from " .. item.from .. ":") or
            (item.title or "")) .. "|r")
        for line in (text .. "\n"):gmatch("(.-)\n") do
            if line ~= "" then DEFAULT_CHAT_FRAME:AddMessage("|cffe8dcc0" .. line .. "|r") end
        end
        if item.sound then PlaySoundFile(DIR .. item.sound, "Dialog") end
        paras, idx = Split(text), 0
        head:SetText(item.from or item.title or "")
        head:SetAlpha(0)
        for _, d in ipairs(dots) do d:Hide() end
        wisp:Show() for _, m in ipairs(motes) do m:Show() end
        wx, wy = UIParent:GetWidth() * 0.5 - WIDTH / 2, UIParent:GetHeight() * 0.5 + 120
        W:Show()
        Begin()
    end
    local function Next()
        local item = table.remove(queue, 1)
        if item then Write(item) end
    end

    function ns.PilgrimWrite(item)   -- { from or title, text, sound }: queued behind any letter being written
        queue[#queue + 1] = item
        if not W:IsShown() then Next() end
    end
    function ns.PilgrimStop()        -- whatever is being written, and everything queued, gone
        W:Hide()
        wipe(queue)
    end
    function ns.PilgrimBloom()       -- the flower alone
        if InCombatLockdown() then return end
        paras, idx = {}, 0
        head:SetText("")
        W:Show()
        Begin()
    end

    local function Pen(revealed)  -- where the pen is: the end of the last line written, roughly
        local last = revealed:match("([^\n]*)$") or ""
        local lines = select(2, revealed:gsub("\n", ""))
        meas:SetText(last)
        local w = meas:GetStringWidth()
        local wraps = math.floor(w / WIDTH)
        local x = UIParent:GetWidth() * 0.5 - WIDTH / 2 + (w - wraps * WIDTH)
        local y = UIParent:GetHeight() * 0.5 + 120 - (lines + wraps) * LINE - 11
        return x, y
    end

    W:SetScript("OnUpdate", function(self, dt)
        if InCombatLockdown() then self:Hide() wipe(queue) return end
        t = t + dt
        local cx, cy = UIParent:GetWidth() * 0.5, UIParent:GetHeight() * 0.5
        if phase ~= "bloom" then head:SetAlpha(math.min(1, head:GetAlpha() + dt)) end
        if phase == "write" then
            local p = paras[idx]
            n = n + dt * RATE
            local shown = p:sub(1, math.floor(n))
            para:SetText(shown)
            local tx, ty = Pen(shown)
            wx, wy = wx + (tx - wx) * math.min(1, dt * 9), wy + (ty - wy) * math.min(1, dt * 9)
            if n >= #p then phase, t, hold = "hold", 0, math.max(3, #p / 22) end
        elseif phase == "hold" then
            wx, wy = wx + math.sin(t * 1.7) * dt * 14, wy + math.cos(t * 1.3) * dt * 10
            if t > hold then phase, t = "fade", 0 end
        elseif phase == "fade" then
            para:SetAlpha(math.max(0, 1 - t / 1.2))
            if t > 1.2 then Begin() end
        elseif phase == "bloom" then
            -- p petals, r = R(1 - full + full|cos(pθ/2)|), around a small moon; gather 4 s, turn 8 s, fade 4 s
            local R, turn = 170, t * 0.08 * flower.spin
            local gather = math.min(1, t / 4)
            local ease = gather * gather * (3 - 2 * gather)
            local alpha = math.min(1, t / 1.5) * math.max(0, math.min(1, (16 - t) / 4))
            head:SetAlpha(math.max(0, 1 - t / 2))
            for i, d in ipairs(dots) do
                local th, r
                if i <= N_PETAL then
                    th = 2 * math.pi * i / N_PETAL + turn
                    r = R * (1 - flower.full + flower.full * math.abs(math.cos(flower.p * (th - turn) / 2)))
                else
                    local k = i - N_PETAL
                    th = 2 * math.pi * k / flower.ring - turn * 2
                    r = R * 0.16
                    if k > flower.ring then r = 0 end   -- lights past the ring rest at the heart
                end
                local sx = cx - WIDTH / 2 + ((i * 97) % WIDTH)          -- each light starts where the words were
                local sy = cy + 120 - ((i * 53) % 200)
                local x = sx + (cx + r * math.cos(th) - sx) * ease
                local y = sy + (cy + r * math.sin(th) - sy) * ease
                d:ClearAllPoints()
                d:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
                d:SetAlpha(alpha * (0.55 + 0.45 * math.sin(t * 2 + i * 0.7)))
                d:Show()
            end
            if t > 16 then self:Hide() C_Timer.After(3, Next) end
            return
        end
        wisp:ClearAllPoints()
        wisp:SetPoint("CENTER", UIParent, "BOTTOMLEFT", wx, wy)
        wisp:SetAlpha(0.75 + 0.25 * math.sin(t * 5))
        for k, m in ipairs(motes) do
            local a = t * (1.6 + k * 0.4) + k * 2.1
            m:ClearAllPoints()
            m:SetPoint("CENTER", UIParent, "BOTTOMLEFT", wx + math.cos(a) * (14 + k * 5), wy + math.sin(a) * (10 + k * 4))
            m:SetAlpha(0.5)
        end
    end)
end

-- Fireflies over the moonwell: sixteen soft lights wandering for about fifty seconds.
local Fireflies
do
    local flies, flying = {}, 0
    local swarm = CreateFrame("Frame", nil, UIParent)
    swarm:SetAllPoints()
    swarm:SetFrameStrata("BACKGROUND")
    swarm:Hide()
    for i = 1, 16 do
        local t = swarm:CreateTexture(nil, "ARTWORK")
        t:SetTexture(DIR .. "glow")
        t:SetBlendMode("ADD")
        t:SetVertexColor(0.85, 1, 0.45)
        flies[i] = { tex = t, x = math.random(), y = math.random() * 0.6 + 0.15, sx = math.random() * 6.28,
            sy = math.random() * 6.28, rate = 0.15 + math.random() * 0.25, size = 10 + math.random(10) }
    end
    swarm:SetScript("OnUpdate", function(self, dt)
        flying = flying + dt
        local w, h = UIParent:GetWidth(), UIParent:GetHeight()
        local fade = math.min(1, flying / 6, math.max(0, (50 - flying) / 6))
        for _, f in ipairs(flies) do
            f.sx, f.sy = f.sx + dt * f.rate, f.sy + dt * f.rate * 1.3
            local x = (f.x + 0.06 * math.sin(f.sx) + 0.02 * math.sin(f.sx * 2.7)) * w
            local y = (f.y + 0.05 * math.sin(f.sy) + 0.015 * math.cos(f.sy * 3.1)) * h
            f.tex:ClearAllPoints()
            f.tex:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
            f.tex:SetSize(f.size, f.size)
            f.tex:SetAlpha(fade * (0.35 + 0.65 * math.max(0, math.sin(f.sx * 2.3 + f.sy))))
        end
        if flying > 56 or InCombatLockdown() then self:Hide() end
    end)
    Fireflies = function() flying = 0 swarm:Show() end
end

-- The ending, at the Shadowglen moonwell: fireflies, the phial, Elune's line in her own voice, then the flower.
function ns.PilgrimEnding()
    local T = ns.PILGRIM_TEXT
    Fireflies()
    C_Timer.After(14, function() for _, line in ipairs(T.ending) do Words(line) end end)
    C_Timer.After(20, function()
        PlaySoundFile(DIR .. "elune_home.mp3", "Dialog")
        DEFAULT_CHAT_FRAME:AddMessage("|cffe8ecff" .. T.home .. "|r")
    end)
    C_Timer.After(34, function() ns.PilgrimBloom() end)   -- once her line (12.7 s) has ended
end

local function Letter(key, delay)
    local s, T = State(), ns.PILGRIM_TEXT
    if s.read[key] then return end
    s.read[key] = true
    local l = T.letters[key]
    C_Timer.After(delay, function()
        ns.PilgrimWrite({ from = l.from, text = l.text, sound = key == "well" and "elune_letter.mp3" or nil })
    end)
end

function ns.PilgrimBegin()
    if not NightElf() then
        DEFAULT_CHAT_FRAME:AddMessage(SILVER .. "The Way Home is a night elf's pilgrimage, back to Teldrassil.|r")
        return
    end
    local s, T = State(), ns.PILGRIM_TEXT
    s.begun = true
    ns.PilgrimWrite({ title = "The Way Home", text = Class() == "DRUID" and T.opening or T.opening_other })
end

-- Where you stand: the zone, the subzone and the minimap's name, any of which may name a place.
local function Here()
    return { GetSubZoneText() or "", GetMinimapZoneText() or "", GetZoneText() or "" }
end

local still = 0     -- seconds standing still in the place that asks for it

local function Look()
    local s = ShandoPilgrimage
    if not (s and s.begun) or s.done or ShandoOff then return end
    State()
    local T = ns.PILGRIM_TEXT
    for _, name in ipairs(Here()) do
        if name == "Moonglade" and Class() == "DRUID" and not s.seen.Moonglade then
            s.seen.Moonglade = true
            C_Timer.After(8, function() ns.PilgrimWrite({ title = "Moonglade", text = T.moonglade }) end)
        elseif name == "Temple of the Moon" and not s.seen.temple then
            s.seen.temple = true
            C_Timer.After(12, function()   -- the vigil's stillness counts from when its words are said
                Words(HEALERS[Class()] and T.temple or T.temple_other)
                s.vigil = true
                still = 0
            end)
        elseif T.places[name] and not s.seen[name] then
            s.seen[name] = true
            C_Timer.After(12, function() Words(T.places[name]) end)
        end
        if name == "The Oracle Glade" then Letter("oracle", 40) end
        if name == "Aldrassil" then Letter("aldrassil", 40) end
    end
end

-- The vigil and the ending both ask you to stand still: in the temple, and in the Shadowglen moonwell.
local function Tick()
    local s = ShandoPilgrimage
    if not (s and s.begun) or s.done or ShandoOff or InCombatLockdown() then still = 0 return end
    if GetUnitSpeed("player") > 0 then still = 0 return end
    local place
    if s.vigil and not s.read.well and GetSubZoneText() == "Temple of the Moon" then
        place = "temple"
    elseif s.read.aldrassil and C_Map and C_Map.GetPlayerMapPosition then
        -- the Shadowglen moonwell, north of Aldrassil (Teldrassil 59.9, 33.1), where a young night elf once filled
        -- Tenaron Stormgrip's phial
        local pos = C_Map.GetPlayerMapPosition(1438, "player")
        if pos then
            local x, y = pos:GetXY()
            if (x - 0.599) ^ 2 + (y - 0.331) ^ 2 < 0.02 ^ 2 then place = "well" end
        end
    end
    if not place then still = 0 return end
    still = still + 1
    if still < STILL then return end
    still = 0
    if place == "temple" then
        Letter("well", 0)
    else
        s.done = true
        ns.PilgrimEnding()
    end
end

local f = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do
    f:RegisterEvent(e)
end
f:SetScript("OnEvent", Look)
C_Timer.NewTicker(1, Tick)

-- /shando pilgrimage: begin (or begin again from the start); "ending" replays the ending once it's been reached.
function ns.PilgrimCommand(arg)
    if arg == "ending" then
        if ShandoPilgrimage and ShandoPilgrimage.done then ns.PilgrimEnding()
        else DEFAULT_CHAT_FRAME:AddMessage(SILVER .. "The ending waits at the Shadowglen moonwell.|r") end
        return
    end
    ns.PilgrimStop()
    ShandoPilgrimage = nil
    ns.PilgrimBegin()
end
