local ADDON_NAME, ns = ...
local WhatsNew = {}
ns.WhatsNew = WhatsNew
local ipairs = ipairs
local WIDTH = 480
local HEADER_HEIGHT = 44
local FOOTER_HEIGHT = 50
local PAD = 16
local SCROLL_BAR_SPACE = 12
local MAX_BODY_HEIGHT = 380
local LOGIN_RETRY = 3
local frame
local function Applies(only)
    if not only then return true end
    if only == "forever" then return ns.IS_FOREVER end
    if only == "classic" then return ns.IS_CLASSIC end
    return not ns.IS_CLASSIC
end
local function VersionNumber(version)
    local major, minor, patch = tostring(version or ""):match("^(%d+)%.(%d+)%.?(%d*)")
    if not major then return 0 end
    return tonumber(major) * 1000000 + tonumber(minor) * 1000 + (tonumber(patch) or 0)
end
local function EntriesSince(version)
    local since = VersionNumber(version)
    local entries = {}
    for _, entry in ipairs(ns.CHANGELOG) do
        if VersionNumber(entry.version) > since then
            entries[#entries + 1] = entry
        end
    end
    return entries
end
local function AddText(content, text, colorKey, role, template)
    local fs = content:CreateFontString(nil, "OVERLAY", template)
    fs.themeRole = role
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    ns.ConfigWidgets.ApplyFontColor(fs, colorKey)
    return fs
end
local function BuildBody(content, entries, intro)
    local L = ns.L
    local rows = {}
    if intro then
        rows[#rows + 1] = { fs = AddText(content, intro, "textPrimary", "body", "GameFontHighlightSmall"), gap = 0, indent = 0 }
    end
    for index, entry in ipairs(entries) do
        rows[#rows + 1] = {
            fs = AddText(content, string.format(L.NEWS_VERSION, entry.version), "textPrimary", "heading", "GameFontNormal"),
            gap = #rows > 0 and 18 or 0, indent = 0,
        }
        for _, section in ipairs(entry.sections) do
            local titled = false
            for _, note in ipairs(section.notes) do
                if Applies(note.only) then
                    if not titled then
                        titled = true
                        rows[#rows + 1] = { fs = AddText(content, L[section.title], "accentGold", "heading", "GameFontHighlightSmall"), gap = 10, indent = 0 }
                    end
                    local dot = content:CreateTexture(nil, "ARTWORK")
                    dot:SetSize(4, 4)
                    ns.ConfigWidgets.ApplyTextureColor(dot, "textMuted", 1)
                    rows[#rows + 1] = { fs = AddText(content, L[note.key], "textPrimary", "body", "GameFontHighlightSmall"), gap = 5, indent = 14, dot = dot }
                end
            end
        end
    end
    return rows
end
local function Layout()
    local content = frame.scroll.content
    local width = WIDTH - PAD * 2 - SCROLL_BAR_SPACE
    content:SetWidth(width)
    local y = 0
    for _, row in ipairs(frame.rows) do
        y = y + row.gap
        row.fs:ClearAllPoints()
        row.fs:SetPoint("TOPLEFT", content, "TOPLEFT", row.indent, -y)
        row.fs:SetWidth(width - row.indent)
        if row.dot then
            row.dot:ClearAllPoints()
            row.dot:SetPoint("TOPLEFT", content, "TOPLEFT", 2, -(y + 5))
        end
        y = y + math.ceil(row.fs:GetStringHeight() or 12)
    end
    content:SetHeight(math.max(1, y))
    frame:SetHeight(HEADER_HEIGHT + PAD + math.min(y, MAX_BODY_HEIGHT) + FOOTER_HEIGHT)
    frame.scroll.UpdateBar()
end
local function Create(entries, intro)
    local Widgets, Theme, L = ns.ConfigWidgets, ns.Theme, ns.L
    frame = CreateFrame("Frame", nil, UIParent)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetSize(WIDTH, 300)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    Theme.Window(frame, HEADER_HEIGHT)
    local logo = Theme.Logo(frame)
    logo:SetPoint("LEFT", frame, "TOPLEFT", PAD, -HEADER_HEIGHT / 2)
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", logo, "RIGHT", 10, 0)
    Theme.SetTitle(title, L.NEWS_TITLE)
    Widgets.ApplyFontColor(title, "title")
    local close = Theme.CloseButton(frame, 22)
    close:SetPoint("RIGHT", frame, "TOPRIGHT", -10, -HEADER_HEIGHT / 2)
    close:SetScript("OnClick", function() frame:Hide() end)
    local scroll = Widgets.CreateScrollFrame(frame)
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -(HEADER_HEIGHT + PAD))
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -(PAD + SCROLL_BAR_SPACE), FOOTER_HEIGHT)
    Widgets.AttachScrollBar(scroll, frame)
    frame.scroll = scroll
    frame.rows = BuildBody(scroll.content, entries, intro)
    local done = Widgets.CreateFlatButton(frame, 90, 24, L.NEWS_CLOSE)
    done:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, 13)
    Widgets.StylePrimary(done)
    done:SetScript("OnClick", function() frame:Hide() end)
    local options = Widgets.CreateFlatButton(frame, 90, 24, L.TIP_OPTIONS)
    options:SetPoint("RIGHT", done, "LEFT", -8, 0)
    options:SetScript("OnClick", function()
        frame:Hide()
        ns.ConfigPanel:Open()
    end)
    Widgets.BindEscapeToClose(frame, function(self) self:Hide() end)
    Theme.ApplyFonts(frame)
    Widgets.NormalizeButtonWidths({ done, options }, 24)
end
local function Open(entries, intro)
    if frame then frame:Hide() end
    Create(entries, intro)
    Layout()
    C_Timer.After(0.5, Layout)
end
function WhatsNew.Show()
    Open(ns.CHANGELOG)
end
function WhatsNew.IsShown()
    return frame ~= nil and frame:IsShown()
end
function WhatsNew.CheckOnLogin()
    local db = ns.db
    if db.lastSeenVersion == ns.VERSION then return end
    if InCombatLockdown() then
        C_Timer.After(LOGIN_RETRY, WhatsNew.CheckOnLogin)
        return
    end
    local entries = ns.firstInstall and { ns.CHANGELOG[1] } or EntriesSince(db.lastSeenVersion)
    db.lastSeenVersion = ns.VERSION
    if db.hideWhatsNew or #entries == 0 then return end
    Open(entries, ns.firstInstall and ns.L.NEWS_WELCOME or nil)
end
