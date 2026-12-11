-- Line stats (11 Dec 2026): what she has said against what she has to say, per kind of line, over her lifetime,
-- the last seven days, the last three logins or this login. /shando stats. Filter by typing; click a kind to see
-- its lines. Counts come from the tallies Shando.lua already keeps (ShandoHeard, ShandoHeardLog, ShandoRepeat);
-- nothing new is saved.
local _, ns = ...

ns.STAT_WINDOWS = { "Lifetime", "Last 7 days", "Last 3 logins", "This login" }
local WEEK = 7 * 86400

-- Every list she picks from, as { name, lines }: her kinds, each herb, herb calm and skinning.
function ns.StatGroups()
    local g = {}
    for kind, list in pairs(ns.LINES or {}) do g[#g + 1] = { kind, list } end
    for herb, list in pairs(ns.HERBS or {}) do g[#g + 1] = { "herb: " .. herb, list } end
    if ns.HERB_CALM then g[#g + 1] = { "herb calm", ns.HERB_CALM } end
    if ns.SKIN then g[#g + 1] = { "skinning", ns.SKIN } end
    return g
end

-- How many times each line key was said in a window (an index into STAT_WINDOWS).
function ns.StatCounts(window, now)
    local c = {}
    if window == 1 then
        for k, h in pairs(ShandoHeard or {}) do c[k] = h[1] end
    elseif window == 2 then  -- the log keeps the last 2000 lines said, which covers more than a week of play
        local from = (now or time()) - WEEK
        for _, e in ipairs(ShandoHeardLog or {}) do
            local k, t = e:match("^(%S+) (%d+)$")
            if k and tonumber(t) >= from then c[k] = (c[k] or 0) + 1 end
        end
    elseif window == 3 then
        for k in pairs(ShandoHeard or {}) do local n = ns.Count(k) if n > 0 then c[k] = n end end
    else
        for k, n in pairs(ns.Repeats()) do c[k] = n end
    end
    return c
end

-- One row per list: lines it has, how many of them were heard, plays, the most and fewest plays of one line.
-- filter matches the list's name, case ignored. Sorted by plays per line, most first: what repeats is at the top.
function ns.LineStats(window, filter, now)
    local c, rows = ns.StatCounts(window, now), {}
    filter = (filter or ""):lower()
    for _, g in ipairs(ns.StatGroups()) do
        local name, list = g[1], g[2]
        if #list > 0 and (filter == "" or name:lower():find(filter, 1, true)) then
            local r = { name = name, list = list, lines = #list, heard = 0, plays = 0, most = 0, least = math.huge }
            for _, l in ipairs(list) do
                local n = c[l[1]] or 0
                r.plays = r.plays + n
                if n > 0 then r.heard = r.heard + 1 end
                if n > r.most then r.most = n end
                if n < r.least then r.least = n end
            end
            r.per = r.plays / r.lines
            rows[#rows + 1] = r
        end
    end
    table.sort(rows, function(a, b) if a.per ~= b.per then return a.per > b.per end return a.name < b.name end)
    return rows, c
end

-- The panel.
local f, rowsUI, view, window, detail = nil, {}, nil, 1, nil
local ROWS, ROW_H = 22, 18

local function Cell(parent, x, w, justify)
    local s = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    s:SetPoint("LEFT", x, 0); s:SetWidth(w); s:SetJustifyH(justify or "RIGHT"); s:SetWordWrap(false)
    return s
end

local function Refresh()
    local filter = f.search:GetText()
    f.window:SetText(ns.STAT_WINDOWS[window])
    local lines = {}
    if detail then
        local _, c = ns.LineStats(window, nil)
        f.head:SetText("|cffffd100" .. detail.name .. "|r   (click to go back)")
        f.cols[1]:SetText("Plays"); f.cols[2]:SetText("Line")
        for i = 3, 6 do f.cols[i]:SetText("") end
        for _, l in ipairs(detail.list) do
            if filter == "" or (l[2] or ""):lower():find(filter:lower(), 1, true) then
                lines[#lines + 1] = { c[l[1]] or 0, l[1] .. "  " .. (l[2] or "") }
            end
        end
        table.sort(lines, function(a, b) if a[1] ~= b[1] then return a[1] > b[1] end return a[2] < b[2] end)
    else
        local rows = ns.LineStats(window, filter)
        local plays, total, heard = 0, 0, 0
        for _, r in ipairs(rows) do plays, total, heard = plays + r.plays, total + r.lines, heard + r.heard end
        f.head:SetText(("|cffffd100%d|r lines played |cffffd100%d|r times; |cffffd100%d|r of them heard"):format(
            total, plays, heard))
        local names = { "Kind", "Lines", "Heard", "Plays", "Most", "Fewest" }
        for i, n in ipairs(names) do f.cols[i]:SetText(n) end
        for _, r in ipairs(rows) do lines[#lines + 1] = r end
    end
    view = lines
    FauxScrollFrame_Update(f.scroll, #lines, ROWS, ROW_H)
    local off = FauxScrollFrame_GetOffset(f.scroll)
    for i = 1, ROWS do
        local ui, r = rowsUI[i], lines[i + off]
        ui.r = r
        if not r then ui:Hide() else
            ui:Show()
            if detail then
                ui.c[1]:SetText(r[1]); ui.c[1]:SetWidth(40)
                ui.c[2]:SetText(r[2]); ui.c[2]:SetWidth(470); ui.c[2]:SetPoint("LEFT", 50, 0); ui.c[2]:SetJustifyH("LEFT")
                for j = 3, 6 do ui.c[j]:SetText("") end
            else
                ui.c[1]:SetText(r.name); ui.c[1]:SetWidth(200)
                ui.c[2]:SetText(r.lines); ui.c[2]:SetWidth(50); ui.c[2]:SetPoint("LEFT", 210, 0); ui.c[2]:SetJustifyH("RIGHT")
                ui.c[3]:SetText(r.heard < r.lines and ("|cffff8080" .. r.heard .. "|r") or r.heard)
                ui.c[4]:SetText(r.plays); ui.c[5]:SetText(r.most); ui.c[6]:SetText(r.least)
            end
        end
    end
end

local function Build()
    f = CreateFrame("Frame", "ShandoStatsFrame", UIParent, "BackdropTemplate")
    f:SetSize(560, 520); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG")
    f:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 } })
    f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
    tinsert(UISpecialFrames, "ShandoStatsFrame")
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); t:SetPoint("TOP", 0, -18); t:SetText("Shan'do: lines said")
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", -6, -6)

    f.window = CreateFrame("Button", nil, f, "UIPanelButtonTemplate"); f.window:SetSize(130, 22); f.window:SetPoint("TOPLEFT", 22, -44)
    f.window:SetScript("OnClick", function() window = window % #ns.STAT_WINDOWS + 1 Refresh() end)
    f.search = CreateFrame("EditBox", nil, f, "InputBoxTemplate"); f.search:SetSize(200, 22); f.search:SetPoint("LEFT", f.window, "RIGHT", 70, 0)
    f.search:SetAutoFocus(false); f.search:SetScript("OnTextChanged", function() FauxScrollFrame_SetOffset(f.scroll, 0) Refresh() end)
    f.search:SetScript("OnEscapePressed", f.search.ClearFocus)
    local fl = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"); fl:SetPoint("RIGHT", f.search, "LEFT", -8, 0); fl:SetText("Filter")
    f.head = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.head:SetPoint("TOPLEFT", 24, -76)

    local hdr = CreateFrame("Frame", nil, f); hdr:SetSize(520, ROW_H); hdr:SetPoint("TOPLEFT", 20, -94)
    f.cols = { Cell(hdr, 4, 200, "LEFT"), Cell(hdr, 210, 50), Cell(hdr, 270, 50), Cell(hdr, 330, 50), Cell(hdr, 390, 50), Cell(hdr, 450, 50) }
    for _, c in ipairs(f.cols) do c:SetFontObject("GameFontNormalSmall") end

    f.scroll = CreateFrame("ScrollFrame", "ShandoStatsScroll", f, "FauxScrollFrameTemplate")
    f.scroll:SetPoint("TOPLEFT", 20, -114); f.scroll:SetPoint("BOTTOMRIGHT", -40, 36)
    f.scroll:SetScript("OnVerticalScroll", function(s, o) FauxScrollFrame_OnVerticalScroll(s, o, ROW_H, Refresh) end)
    for i = 1, ROWS do
        local b = CreateFrame("Button", nil, f); b:SetSize(520, ROW_H); b:SetPoint("TOPLEFT", 20, -114 - (i - 1) * ROW_H)
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        b.c = { Cell(b, 4, 200, "LEFT"), Cell(b, 210, 50), Cell(b, 270, 50), Cell(b, 330, 50), Cell(b, 390, 50), Cell(b, 450, 50) }
        b:SetScript("OnClick", function(self)
            if detail then detail = nil elseif self.r then detail = self.r end
            f.search:SetText(""); FauxScrollFrame_SetOffset(f.scroll, 0); Refresh()
        end)
        rowsUI[i] = b
    end
    local foot = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall"); foot:SetPoint("BOTTOMLEFT", 24, 18); foot:SetWidth(510); foot:SetJustifyH("LEFT")
    foot:SetText("Sorted by plays per line, most first. Red: lines not yet heard in this window. Last 7 days counts the last 2000 lines said.")
end

function ns.ShowStats()
    if not f then Build() end
    detail = nil
    f:Show(); Refresh()
end
