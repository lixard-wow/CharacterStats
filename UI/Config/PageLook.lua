local addonName, CS = ...
local ConfigPanel = CS.ConfigPanel
local CLASS_COLOR = "class"
local CARD_GAP = 8
local CARD_MAX_WIDTH = 150
local PREVIEW_HEIGHT = 112
local CARD_HEIGHT = PREVIEW_HEIGHT + 40
local function FormatPercentValue(value)
    return string.format("%.0f%%", value * 100)
end
local function FormatPixels(value)
    return string.format("%.0f %s", value, CS.L.UNIT_PX)
end
local function ActiveStyle()
    return CS.Styles.GetActive().id
end
local function NotMeters()
    return ActiveStyle() ~= "meters"
end
local function FrameHasHeaders(db)
    if db.orientation == "horizontal" then return false end
    local id = ActiveStyle()
    return id == "ledger" or (id == "meters" and db.groupedLayout ~= false)
end
local function NoHeaders(db)
    return not db.paperdollEnabled and not FrameHasHeaders(db)
end
local function HeaderColorHint(db)
    if not FrameHasHeaders(db) then return CS.L.HINT_HEADER_COLOR_PANE end
    if not db.paperdollEnabled then return CS.L.HINT_HEADER_COLOR_FRAME end
    return CS.L.HINT_HEADER_COLOR
end
local function IsStrip()
    return ActiveStyle() == "companion"
end
local function NoColon()
    local id = ActiveStyle()
    return id ~= "original" and id ~= "ledger"
end
local function NoBorder(db)
    return db.borderStyle == "none"
end
local function BuildFontItems()
    local L = CS.L
    local items = { { value = "default", text = L.FONT_DEFAULT } }
    local LSM = CS.GetLSM and CS.GetLSM()
    if LSM then
        for _, fontName in ipairs(LSM:List("font")) do
            items[#items + 1] = { value = fontName, text = fontName }
        end
    else
        items[#items + 1] = { value = "Fonts\\ARIALN.TTF", text = L.FONT_ARIAL }
        items[#items + 1] = { value = "Fonts\\skurri.ttf", text = L.FONT_SKURRI }
        items[#items + 1] = { value = "Fonts\\MORPHEUS.TTF", text = L.FONT_MORPHEUS }
    end
    return items
end
local function BuildHeaderColorItems()
    local items = {
        { value = "default", text = CS.L.HEADER_COLOR_GOLD },
        { value = CLASS_COLOR, text = CS.L.LABEL_THEME_USE_CLASS },
    }
    for _, theme in ipairs(CS.THEMES) do
        if theme.class then
            items[#items + 1] = { value = theme.id, text = CS.GetThemeName(theme.id) }
        end
    end
    return items
end
local function CreateLookCards(row, page)
    local Widgets = CS.ConfigWidgets
    local control = { cards = {} }
    for index, style in ipairs(CS.Styles.List()) do
        local card = CreateFrame("Button", nil, row)
        card:SetHeight(CARD_HEIGHT)
        card.bg = CS.Theme.Box(card, "field", "border", CS.Theme.T.radius)
        card.preview = CS.StylePicker.CreatePreview(card, style.id, PREVIEW_HEIGHT)
        card.preview:SetPoint("TOPLEFT", card, "TOPLEFT", 2, -4)
        card.preview:SetPoint("TOPRIGHT", card, "TOPRIGHT", -2, -4)
        card.name = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        card.name.themeRole = "strong"
        card.name:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", 10, 9)
        card.name:SetText(CS.Styles.Label(style))
        card.styleId = style.id
        card:SetScript("OnEnter", function(self)
            Widgets.Paint(self.bg, "surface")
        end)
        card:SetScript("OnLeave", function(self)
            Widgets.Paint(self.bg, "field")
        end)
        card:SetScript("OnClick", function()
            if not CS.db or ActiveStyle() == style.id then return end
            CS.Styles.Select(style.id)
            ConfigPanel.ApplyStyleChange()
            page:Refresh()
        end)
        control.cards[index] = card
    end
    function control:Refresh()
        local active = ActiveStyle()
        for _, card in ipairs(self.cards) do
            local selected = card.styleId == active
            Widgets.SetBorderColor(card, selected and "accentGold" or "border", 1)
            Widgets.ApplyFontColor(card.name, selected and "accentGold" or "textPrimary")
            card.preview:RefreshColors()
        end
    end
    function control:Place(_, width)
        local count = #self.cards
        local cardWidth = math.min(CARD_MAX_WIDTH, math.floor((width - (count - 1) * CARD_GAP) / count))
        for index, card in ipairs(self.cards) do
            card:SetWidth(cardWidth)
            card:ClearAllPoints()
            card:SetPoint("TOPLEFT", row, "TOPLEFT", (index - 1) * (cardWidth + CARD_GAP), 0)
        end
        return CARD_HEIGHT + 6
    end
    return control
end
local function StyleEntries(L)
    return {
        { kind = "custom", create = CreateLookCards },
        {
            kind = "toggle", key = "groupedLayout", label = L.LABEL_GROUPED_LAYOUT,
            hidden = function(db)
                return db.orientation == "horizontal" or NotMeters()
            end,
        },
        {
            kind = "slider", key = "statBarHeight", label = L.LABEL_BAR_HEIGHT,
            min = 1, max = 12, step = 1, formatValue = FormatPixels, hidden = NotMeters,
        },
        {
            kind = "toggle", key = "showDiminishing", label = L.LABEL_SHOW_DIMINISHING,
            retailOnly = true, hidden = NotMeters,
            onChange = function()
                ConfigPanel.RefreshStatsFrame()
                CS.PaperdollPanel:Refresh()
            end,
        },
        {
            kind = "dropdown", key = "theme", label = L.LABEL_HEADER_COLOR,
            items = BuildHeaderColorItems, hidden = NoHeaders,
            get = function(db)
                if db.themeUseClassColor then return CLASS_COLOR end
                for _, theme in ipairs(CS.THEMES) do
                    if theme.id == db.theme then return theme.id end
                end
                return "default"
            end,
            set = function(db, value)
                db.themeUseClassColor = value == CLASS_COLOR
                if value ~= CLASS_COLOR then
                    db.theme = value
                end
            end,
        },
        { kind = "note", text = HeaderColorHint, hidden = NoHeaders },
    }
end
local function TextEntries(L)
    return {
        { kind = "dropdown", key = "fontFace", label = L.LABEL_FONT_FACE, items = BuildFontItems },
        { kind = "slider", key = "fontSize", label = L.LABEL_FONT_SIZE, min = 4, max = 16, step = 1, format = "%.0f" },
        {
            kind = "slider", key = "textAlpha", label = L.LABEL_TEXT_OPACITY,
            min = 0, max = 1, step = 0.05, formatValue = FormatPercentValue,
        },
        {
            kind = "toggle", key = "fontOutline", label = L.LABEL_OUTLINE,
            get = function(db) return db.fontOutline == "OUTLINE" end,
            set = function(db, value) db.fontOutline = value and "OUTLINE" or "" end,
        },
        { kind = "header", label = L.SECTION_NAMES },
        { kind = "toggle", key = "useShortNames", label = L.LABEL_SHORT_NAMES, hidden = IsStrip },
        { kind = "toggle", key = "showColon", label = L.LABEL_SHOW_COLON, hidden = NoColon },
        {
            kind = "dropdown", key = "ratingMode", label = L.LABEL_DISPLAY_MODE,
            items = {
                { value = "percent", text = L.MODE_PERCENT },
                { value = "rating", text = L.MODE_RATING },
                { value = "both", text = L.MODE_BOTH },
            },
        },
        {
            kind = "dropdown", key = "decimals", label = L.LABEL_DECIMALS,
            items = {
                { value = 0, text = "0" },
                { value = 1, text = "1" },
                { value = 2, text = "2" },
            },
            get = function(db) return CS.GetDecimals(db.decimals) end,
        },
    }
end
local function BackgroundEntries(L)
    return {
        {
            kind = "slider", key = "bgAlpha", label = L.LABEL_BG_OPACITY,
            min = 0, max = 1, step = 0.05, formatValue = FormatPercentValue,
        },
        {
            kind = "dropdown", key = "borderStyle", label = L.LABEL_BORDER_STYLE,
            items = {
                { value = "none", text = L.BORDER_NONE },
                { value = "thin", text = L.BORDER_THIN },
                { value = "thick", text = L.BORDER_THICK },
                { value = "tooltip", text = L.BORDER_TOOLTIP },
                { value = "dialog", text = L.BORDER_DIALOG },
            },
        },
        {
            kind = "slider", key = "borderAlpha", label = L.LABEL_BORDER_OPACITY,
            min = 0, max = 1, step = 0.05, formatValue = FormatPercentValue, hidden = NoBorder,
        },
        { kind = "toggle", key = "borderUseClassColor", label = L.LABEL_CLASS_COLOR, hidden = NoBorder },
        {
            kind = "color", key = "borderColor", label = L.LABEL_BORDER_COLOR,
            hidden = function(db) return NoBorder(db) or db.borderUseClassColor == true end,
        },
    }
end
ConfigPanel.RegisterPage("look", {
    labelKey = "NAV_LOOK",
    tabs = {
        { key = "style", labelKey = "SECTION_STYLE", entries = StyleEntries },
        { key = "text", labelKey = "SECTION_TEXT", entries = TextEntries },
        { key = "background", labelKey = "SECTION_BACKGROUND", entries = BackgroundEntries },
    },
})
