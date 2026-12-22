local ADDON_NAME, ns = ...
local StylePicker = {}
ns.StylePicker = StylePicker
local ipairs = ipairs
local SAMPLE = {
    { id = "ilvl", label = "Item Level", short = "iLvl", value = "276.4" },
    { id = "crit", label = "Crit", short = "Crit", value = "18.4%", pct = 18.4 },
    { id = "haste", label = "Haste", short = "Haste", value = "24.1%", pct = 24.1 },
    { id = "mastery", label = "Mastery", short = "Mast", value = "41.3%", pct = 41.3 },
    { id = "versatility", label = "Vers", short = "Vers", value = "9.9%", pct = 9.9 },
}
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
        header:SetText(ns.L.GROUP_SECONDARY)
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
