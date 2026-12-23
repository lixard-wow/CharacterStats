local ADDON_NAME, ns = ...
local ChonkyOffer = {}
ns.ChonkyOffer = ChonkyOffer
local WIDTH = 440
local HEADER_HEIGHT = 44
local FOOTER_HEIGHT = 50
local PAD = 16
local TOGGLE_HEIGHT = 18
local TOGGLE_GAP = 10
local frame
local function RunsWindow()
    local db = ns.db
    local ignored = db.conflictsIgnored
    return db.yieldToChonky ~= false and not (ignored and ignored.chonky)
end
local function SetEverywhere(key, value)
    local db = ns.db
    db[key] = value
    for _, profile in pairs(db.profiles or {}) do
        profile[key] = value
    end
end
local function Finish()
    ns.db.chonkyOfferSeen = true
    frame:Hide()
    if ns.db.yieldToOtherAddons then
        ns.Integrations.ShowConflictPopup()
    end
end
local function Save()
    local runsWindow = frame.window:GetChecked()
    local changed = runsWindow ~= RunsWindow()
    SetEverywhere("yieldToChonky", runsWindow)
    if runsWindow then
        ns.Integrations.SetIgnored("chonky", false)
    end
    if frame.colors then
        SetEverywhere("chonkyStatColors", frame.colors:GetChecked())
    end
    ns.Integrations.RefreshCharacterFrame()
    ns.ChonkyColors.Apply()
    ns.MarkProfileDirty()
    if changed then
        ns.PrintMsg(ns.L.MSG_WINDOW_RELOAD)
    end
    Finish()
end
local function AddText(text, colorKey, role)
    local fs = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs.themeRole = role
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    ns.ConfigWidgets.ApplyFontColor(fs, colorKey)
    return fs
end
local function Layout()
    local y = HEADER_HEIGHT + PAD
    frame.body:ClearAllPoints()
    frame.body:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -y)
    frame.body:SetWidth(WIDTH - PAD * 2)
    y = y + math.ceil(frame.body:GetStringHeight() or 24) + PAD
    for _, toggle in ipairs(frame.toggles) do
        toggle:ClearAllPoints()
        toggle:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -y)
        toggle:SetWidth(WIDTH - PAD * 2)
        y = y + TOGGLE_HEIGHT + TOGGLE_GAP
    end
    frame.hint:ClearAllPoints()
    frame.hint:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -y)
    frame.hint:SetWidth(WIDTH - PAD * 2)
    y = y + math.ceil(frame.hint:GetStringHeight() or 12)
    frame:SetHeight(y + FOOTER_HEIGHT)
end
local function AddToggle(text)
    local toggle = ns.ConfigWidgets.CreateToggle(frame, text)
    toggle.text.themeRole = "body"
    frame.toggles[#frame.toggles + 1] = toggle
    return toggle
end
local function Create()
    local Widgets, Theme, L = ns.ConfigWidgets, ns.Theme, ns.L
    frame = CreateFrame("Frame", nil, UIParent)
    frame.toggles = {}
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetSize(WIDTH, 220)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    frame:EnableMouse(true)
    Theme.Window(frame, HEADER_HEIGHT)
    local logo = Theme.Logo(frame)
    logo:SetPoint("LEFT", frame, "TOPLEFT", PAD, -HEADER_HEIGHT / 2)
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", logo, "RIGHT", 10, 0)
    Theme.SetTitle(title, L.CHONKY_TITLE)
    Widgets.ApplyFontColor(title, "title")
    local close = Theme.CloseButton(frame, 22)
    close:SetPoint("RIGHT", frame, "TOPRIGHT", -10, -HEADER_HEIGHT / 2)
    close:SetScript("OnClick", Finish)
    frame.body = AddText(L.CHONKY_INTRO, "textPrimary", "body")
    frame.window = AddToggle(L.LABEL_YIELD_CHONKY)
    if ns.ChonkyColors.IsSupported() then
        frame.colors = AddToggle(L.LABEL_CHONKY_COLORS)
    end
    frame.hint = AddText(L.CHONKY_HINT, "textMuted", "body")
    local save = Widgets.CreateFlatButton(frame, 90, 24, L.CHONKY_SAVE)
    save:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, 13)
    Widgets.StylePrimary(save)
    save:SetScript("OnClick", Save)
    Widgets.NormalizeButtonWidths({ save }, 24)
    Widgets.BindEscapeToClose(frame, Finish)
    Theme.ApplyFonts(frame)
end
function ChonkyOffer.ShowOnce()
    if ns.db.chonkyOfferSeen or not ns.Integrations.IsChonkyLoaded() then return false end
    if not frame then Create() end
    frame.window:SetChecked(RunsWindow())
    if frame.colors then
        frame.colors:SetChecked(ns.db.chonkyStatColors == true)
    end
    frame:Show()
    Layout()
    C_Timer.After(0.5, Layout)
    return true
end
