local ADDON_NAME, ns = ...
local StylePicker = {}
ns.StylePicker = StylePicker
local ipairs, pairs = ipairs, pairs
local CARD_WIDTH = 158
local CARD_HEIGHT = 196
local CARD_GAP = 10
local PREVIEW_HEIGHT = 112
local PAD = 16
local SAMPLE = {
    { id = "ilvl", label = "Item Level", short = "iLvl", value = "276.4" },
    { id = "crit", label = "Crit", short = "Crit", value = "18.4%", pct = 18.4 },
    { id = "haste", label = "Haste", short = "Haste", value = "24.1%", pct = 24.1 },
    { id = "mastery", label = "Mastery", short = "Mast", value = "41.3%", pct = 41.3 },
    { id = "versatility", label = "Vers", short = "Vers", value = "9.9%", pct = 9.9 },
}
local DESCRIPTION_KEYS = {
    original = "STYLE_ORIGINAL_DESC",
    ledger = "STYLE_LEDGER_DESC",
    meters = "STYLE_METERS_DESC",
    companion = "STYLE_STRIP_DESC",
}
local DESCRIPTION_FALLBACKS = {
    original = "The classic list from earlier versions.",
    ledger = "Big item level, stats grouped under headers.",
    meters = "A colored bar under every stat.",
}
local frame
local cards = {}
local selected
local originalStyle, originalOrientation, originalPrevious
local committed = false
local function Text(parent, size, r, g, b)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(STANDARD_TEXT_FONT, size, "")
    fs:SetTextColor(r or 1, g or 1, b or 1)
    return fs
end
local function StatColor(id)
    return ns.GetStatColor(id)
end
local function DrawListPreview(preview, grouped)
    local y = -8
    if grouped then
        local big = Text(preview, 16, StatColor("ilvl"))
        big:SetPoint("TOP", preview, "TOP", 0, y)
        big:SetText(SAMPLE[1].value)
        y = y - 22
        local header = Text(preview, 8)
        header:SetPoint("TOPLEFT", preview, "TOPLEFT", 10, y)
        header:SetText(ns.L.GROUP_SECONDARY or "Secondary")
        local line = preview:CreateTexture(nil, "ARTWORK")
        line:SetPoint("LEFT", header, "RIGHT", 4, 0)
        line:SetPoint("RIGHT", preview, "RIGHT", -10, 0)
        line:SetHeight(1)
        preview.headerText, preview.headerLine = header, line
        y = y - 14
    end
    for i = grouped and 2 or 1, #SAMPLE do
        local s = SAMPLE[i]
        local r, g, b = StatColor(s.id)
        local label = Text(preview, 10, r, g, b)
        label:SetPoint("TOPLEFT", preview, "TOPLEFT", 10, y)
        label:SetText(s.label .. ":")
        local value = Text(preview, 10, r, g, b)
        value:SetPoint("TOPRIGHT", preview, "TOPRIGHT", -10, y)
        value:SetText(s.value)
        y = y - 15
    end
end
local function DrawMetersPreview(preview)
    local y = -8
    for i = 2, #SAMPLE do
        local s = SAMPLE[i]
        local r, g, b = StatColor(s.id)
        local label = Text(preview, 10, r, g, b)
        label:SetPoint("TOPLEFT", preview, "TOPLEFT", 10, y)
        label:SetText(s.label)
        local value = Text(preview, 10, r, g, b)
        value:SetPoint("TOPRIGHT", preview, "TOPRIGHT", -10, y)
        value:SetText(s.value)
        local track = preview:CreateTexture(nil, "ARTWORK")
        track:SetPoint("TOPLEFT", preview, "TOPLEFT", 10, y - 14)
        track:SetPoint("TOPRIGHT", preview, "TOPRIGHT", -10, y - 14)
        track:SetHeight(3)
        track:SetColorTexture(1, 1, 1, 0.08)
        local fill = preview:CreateTexture(nil, "OVERLAY")
        fill:SetPoint("TOPLEFT", track, "TOPLEFT", 0, 0)
        fill:SetHeight(3)
        preview.fills = preview.fills or {}
        preview.fills[#preview.fills + 1] = { texture = fill, share = s.pct / 50 }
        fill:SetColorTexture(r, g, b, 0.9)
        y = y - 25
    end
end
local function DrawStripPreview(preview)
    preview.cells = {}
    for i = 1, 6 do
        local s = SAMPLE[((i - 1) % 4) + 2]
        if i == 1 then s = SAMPLE[1] end
        local col = (i - 1) % 3
        local row = math.floor((i - 1) / 3)
        local r, g, b = StatColor(s.id)
        local label = Text(preview, 8, r, g, b)
        label:SetAlpha(0.7)
        preview.cells[i] = { text = label, column = col + 0.5, y = -24 - row * 38 }
        label:SetText(s.short)
        local value = Text(preview, 11, r, g, b)
        value:SetPoint("TOP", label, "BOTTOM", 0, -2)
        value:SetText(s.value)
    end
end
local PREVIEWS = {
    original = function(preview) DrawListPreview(preview, false) end,
    ledger = function(preview) DrawListPreview(preview, true) end,
    meters = DrawMetersPreview,
    companion = DrawStripPreview,
}
local function SizePreview(preview, width)
    if not width or width < 40 then return end
    for _, fill in ipairs(preview.fills or {}) do
        fill.texture:SetWidth((width - 20) * fill.share)
    end
    for _, cell in ipairs(preview.cells or {}) do
        cell.text:ClearAllPoints()
        cell.text:SetPoint("TOP", preview, "TOPLEFT", 8 + (width - 16) / 3 * cell.column, cell.y)
    end
end
function StylePicker.CreatePreview(parent, styleId, height)
    local preview = CreateFrame("Frame", nil, parent)
    preview:SetHeight(height)
    if PREVIEWS[styleId] then
        PREVIEWS[styleId](preview)
    end
    for _, region in ipairs({ preview:GetRegions() }) do
        region.themeSkip = true
    end
    function preview:RefreshColors()
        if not self.headerText then return end
        local r, g, b = ns.GetAccentColor()
        self.headerText:SetTextColor(r, g, b)
        self.headerLine:SetColorTexture(r, g, b, 0.3)
    end
    preview:SetScript("OnSizeChanged", SizePreview)
    preview:RefreshColors()
    return preview
end
local function UpdateCards()
    for id, card in pairs(cards) do
        if id == selected then
            ns.ConfigWidgets.SetBorderColor(card, "accentGold", 1)
            ns.ConfigWidgets.ApplyFontColor(card.name, "accentGold")
        else
            ns.ConfigWidgets.SetBorderColor(card, "border", 1)
            ns.ConfigWidgets.ApplyFontColor(card.name, "textPrimary")
        end
    end
end
local function MarkSeen()
    if ns.db then
        ns.db.stylePickerSeen = true
    end
end
local function PreviewStyle(id)
    if not ns.db or not id then return end
    ns.db.style = originalStyle
    ns.db.orientation = originalOrientation
    ns.db.stripPreviousOrientation = originalPrevious
    ns.Styles.Select(id)
    if ns.StatsFrame then
        ns.StatsFrame:ApplyStyle()
    end
    if ns.PaperdollPanel then
        ns.PaperdollPanel:ApplyStyle()
    end
end
local function RevertPreview()
    if committed or not ns.db or not originalStyle then return end
    if ns.db.style ~= originalStyle then
        PreviewStyle(originalStyle)
    end
end
local function Apply()
    committed = true
    if ns.db and selected then
        PreviewStyle(selected)
        if ns.ConfigPanel and ns.ConfigPanel.ApplyStyleChange then
            ns.ConfigPanel.ApplyStyleChange()
            ns.ConfigPanel.RefreshActivePage()
        end
    end
    MarkSeen()
    frame:Hide()
end
local HEADER_HEIGHT = 44
local function Create()
    if frame then return frame end
    local Widgets = ns.ConfigWidgets
    local L = ns.L
    local styles = ns.Styles.List()
    local width = PAD * 2 + #styles * CARD_WIDTH + (#styles - 1) * CARD_GAP
    frame = CreateFrame("Frame", "CharacterStatsStylePicker", UIParent)
    frame:SetSize(width, HEADER_HEIGHT + 42 + CARD_HEIGHT + 58)
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    ns.Theme.Window(frame, HEADER_HEIGHT)
    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", frame, "TOPLEFT", PAD, -HEADER_HEIGHT / 2)
    ns.Theme.SetTitle(title, L.PICKER_TITLE or "Choose a look for CharacterStats")
    Widgets.ApplyFontColor(title, "title")
    local subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -(HEADER_HEIGHT + 14))
    subtitle:SetPoint("RIGHT", frame, "RIGHT", -PAD, 0)
    subtitle:SetJustifyH("LEFT")
    subtitle:SetText(L.PICKER_SUBTITLE or "Click a look to preview it live, then click Use This Look to keep it. Change it any time with /cs style.")
    Widgets.ApplyFontColor(subtitle, "textMuted")
    for index, style in ipairs(styles) do
        local card = CreateFrame("Button", nil, frame)
        card:SetSize(CARD_WIDTH, CARD_HEIGHT)
        card:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + (index - 1) * (CARD_WIDTH + CARD_GAP), -(HEADER_HEIGHT + 42))
        ns.Theme.Box(card, "surface", "border", ns.Theme.T.radius)
        local preview = StylePicker.CreatePreview(card, style.id, PREVIEW_HEIGHT)
        preview:SetPoint("TOPLEFT", card, "TOPLEFT", 8, -8)
        preview:SetPoint("TOPRIGHT", card, "TOPRIGHT", -8, -8)
        ns.Theme.Box(preview, "field", "field", 0)
        card.preview = preview
        card.name = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        card.name.themeRole = "heading"
        card.name:SetPoint("TOPLEFT", preview, "BOTTOMLEFT", 2, -10)
        card.name:SetText(ns.Styles.Label(style))
        card.desc = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        card.desc:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -4)
        card.desc:SetPoint("RIGHT", card, "RIGHT", -10, 0)
        card.desc:SetJustifyH("LEFT")
        card.desc:SetText(L[DESCRIPTION_KEYS[style.id] or ""] or DESCRIPTION_FALLBACKS[style.id] or "")
        Widgets.ApplyFontColor(card.desc, "textMuted")
        card:SetScript("OnClick", function()
            selected = style.id
            UpdateCards()
            PreviewStyle(style.id)
        end)
        card:SetScript("OnDoubleClick", function()
            selected = style.id
            Apply()
        end)
        cards[style.id] = card
    end
    local useButton = Widgets.CreateFlatButton(frame, 140, 26, L.PICKER_USE or "Use This Look")
    useButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, PAD)
    Widgets.StylePrimary(useButton)
    useButton:SetScript("OnClick", Apply)
    local laterButton = Widgets.CreateFlatButton(frame, 110, 26, L.PICKER_LATER or "Pick Later")
    laterButton:SetPoint("RIGHT", useButton, "LEFT", -8, 0)
    laterButton:SetScript("OnClick", function()
        MarkSeen()
        frame:Hide()
    end)
    Widgets.NormalizeButtonWidths({ useButton, laterButton }, 14)
    Widgets.BindEscapeToClose(frame, function(self)
        MarkSeen()
        self:Hide()
    end)
    frame:SetScript("OnHide", RevertPreview)
    ns.Theme.ApplyFonts(frame)
    frame:Hide()
    return frame
end
function StylePicker.Show()
    if InCombatLockdown() then
        ns.PrintMsg(ns.L.MSG_COMBAT_OPTIONS or "Cannot open options during combat.", "error")
        return
    end
    Create()
    selected = ns.Styles.GetActive().id
    originalStyle = selected
    originalOrientation = ns.db.orientation
    originalPrevious = ns.db.stripPreviousOrientation
    committed = false
    UpdateCards()
    for _, card in pairs(cards) do
        card.preview:RefreshColors()
    end
    frame:Show()
end
