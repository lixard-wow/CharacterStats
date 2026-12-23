local addonName, CS = ...
local ConfigPanel = CS.ConfigPanel
local SLOT_SIZE = 37
local SLOT_SCALE = 1.5
local PREVIEW_HEIGHT = 92
local PREVIEW_ICON = "Interface\\Icons\\INV_Helmet_03"
local PREVIEW_ENTRY = { track = "hero", trackRank = 4, trackMax = 6, quality = 4 }
local PREVIEW_LEVEL = "276"
local EPIC = { 0.64, 0.21, 0.93 }
local function ApplyGearBadges()
    CS.GearBadges.Apply()
    CS.PaperdollPanel:Refresh()
    CS.MarkProfileDirty()
end
local function LevelOff(db)
    return db.gearBadges == false
end
local function LevelNotOnIcon(db)
    return LevelOff(db) or (db.gearLevelPlace or "icon") ~= "icon"
end
local function UpgradeOff(db)
    return CS.IS_FOREVER or db.gearUpgrade ~= true
end
local function UpgradeNotOnIcon(db)
    local place = db.gearUpgradePlace or "icon"
    return UpgradeOff(db) or (place ~= "icon" and place ~= "under")
end
local function FlagsOff(db)
    return db.gearFlags == false
end
local function DetailsOff(db)
    return db.gearDetails == false
end
local function TrackColorsOff(db)
    return LevelOff(db) and UpgradeOff(db)
end
local function FormatPixels(value)
    return string.format("%.0f %s", value, CS.L.UNIT_PX)
end
local function SidePlaces(L, withIcon)
    local items = {}
    if withIcon then
        items[1] = { value = "icon", text = L.PLACE_ICON }
    end
    items[#items + 1] = { value = "top", text = L.PLACE_TOP }
    items[#items + 1] = { value = "middle", text = L.PLACE_MIDDLE }
    items[#items + 1] = { value = "bottom", text = L.PLACE_BOTTOM }
    return items
end
local function CreateSlotPreview(row)
    local Widgets = CS.ConfigWidgets
    local control = {}
    local box = CreateFrame("Frame", nil, row)
    box:SetPoint("TOPLEFT")
    box:SetPoint("TOPRIGHT")
    box:SetHeight(PREVIEW_HEIGHT)
    box:SetClipsChildren(true)
    CS.Theme.Box(box, "field", "border", CS.Theme.T.radius)
    local slot = CreateFrame("Frame", nil, box)
    slot:SetScale(SLOT_SCALE)
    slot:SetSize(SLOT_SIZE, SLOT_SIZE)
    slot:SetPoint("LEFT", box, "LEFT", 14, 0)
    local edge = slot:CreateTexture(nil, "BACKGROUND")
    edge:SetPoint("TOPLEFT", -1, 1)
    edge:SetPoint("BOTTOMRIGHT", 1, -1)
    edge:SetColorTexture(EPIC[1], EPIC[2], EPIC[3], 1)
    local icon = slot:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexture(PREVIEW_ICON)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local level = slot:CreateFontString(nil, "OVERLAY")
    level.themeSkip = true
    local upgrade = slot:CreateFontString(nil, "OVERLAY")
    upgrade.themeSkip = true
    upgrade:SetWordWrap(false)
    slot.level, slot.upgrade = level, upgrade
    slot.detail = { side = "right", button = slot, IsShown = function() return false end }
    local hint = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("LEFT", box, "LEFT", 240, 0)
    hint:SetPoint("RIGHT", box, "RIGHT", -12, 0)
    hint:SetJustifyH("LEFT")
    hint:SetText(CS.L.HINT_SLOT_PREVIEW)
    Widgets.ApplyFontColor(hint, "textMuted")
    function control:Refresh(db)
        local r, g, b = CS.GearBadges.GetItemColor(db, PREVIEW_ENTRY)
        level:SetFont(STANDARD_TEXT_FONT, db.gearLevelSize or 13, "OUTLINE")
        level:SetText(PREVIEW_LEVEL)
        level:SetTextColor(r, g, b)
        level:SetShown(not LevelOff(db))
        upgrade:SetFont(STANDARD_TEXT_FONT, db.gearUpgradeSize or 12, "OUTLINE")
        upgrade:SetText(CS.GearBadges.GetUpgradeText(PREVIEW_ENTRY, db.gearUpgradeDisplay))
        upgrade:SetTextColor(r, g, b)
        upgrade:SetShown(not UpgradeOff(db))
        CS.GearBadges.LayoutSlot(slot, db)
    end
    function control:Place()
        return PREVIEW_HEIGHT + 4
    end
    return control
end
local function ItemLevelEntries(L)
    return {
        { kind = "custom", create = CreateSlotPreview },
        { kind = "toggle", key = "gearBadges", label = L.LABEL_GEAR_BADGES, onChange = ApplyGearBadges },
        {
            kind = "slider", key = "gearLevelSize", label = L.LABEL_GEAR_LEVEL_SIZE,
            min = 6, max = 20, step = 1, format = "%.0f", onChange = ApplyGearBadges, hidden = LevelOff,
        },
        {
            kind = "dropdown", key = "gearLevelPlace", label = L.LABEL_GEAR_LEVEL_PLACE,
            items = SidePlaces(L, true), onChange = ApplyGearBadges, hidden = LevelOff,
        },
        { kind = "anchor", key = "gearLevelAnchor", label = L.LABEL_GEAR_LEVEL_POSITION, onChange = ApplyGearBadges, hidden = LevelNotOnIcon },
        {
            kind = "slider", key = "gearLevelX", label = L.LABEL_GEAR_LEVEL_X,
            min = -20, max = 20, step = 1, formatValue = FormatPixels, onChange = ApplyGearBadges, hidden = LevelNotOnIcon,
        },
        {
            kind = "slider", key = "gearLevelY", label = L.LABEL_GEAR_LEVEL_Y,
            min = -20, max = 20, step = 1, formatValue = FormatPixels, onChange = ApplyGearBadges, hidden = LevelNotOnIcon,
        },
    }
end
local TRACK_COLORS = {
    { "gearColorMyth", "TRACK_MYTH" },
    { "gearColorCrafted", "TRACK_CRAFTED" },
    { "gearColorHero", "TRACK_HERO" },
    { "gearColorChampion", "TRACK_CHAMPION" },
    { "gearColorVeteran", "TRACK_VETERAN" },
    { "gearColorAdventurer", "TRACK_ADVENTURER" },
    { "gearColorExplorer", "TRACK_EXPLORER" },
    { "gearColorOther", "TRACK_OTHER" },
}
local function UpgradeEntries(L)
    local entries = {
        { kind = "custom", create = CreateSlotPreview },
        { kind = "toggle", key = "gearUpgrade", label = L.LABEL_GEAR_UPGRADE_SHOW, onChange = ApplyGearBadges },
        {
            kind = "dropdown", key = "gearUpgradeDisplay", label = L.LABEL_GEAR_UPGRADE,
            items = {
                { value = "rank", text = L.UPGRADE_DISPLAY_RANK },
                { value = "full", text = L.UPGRADE_DISPLAY_FULL },
            },
            onChange = ApplyGearBadges, hidden = UpgradeOff,
        },
        {
            kind = "slider", key = "gearUpgradeSize", label = L.LABEL_GEAR_UPGRADE_SIZE,
            min = 6, max = 20, step = 1, format = "%.0f", onChange = ApplyGearBadges, hidden = UpgradeOff,
        },
        {
            kind = "dropdown", key = "gearUpgradePlace", label = L.LABEL_GEAR_UPGRADE_PLACE,
            items = SidePlaces(L, true),
            get = function(db)
                local place = db.gearUpgradePlace or "icon"
                return place == "under" and "icon" or place
            end,
            onChange = ApplyGearBadges, hidden = UpgradeOff,
        },
        { kind = "anchor", key = "gearUpgradeAnchor", label = L.LABEL_GEAR_UPGRADE_POSITION, onChange = ApplyGearBadges, hidden = UpgradeNotOnIcon },
        {
            kind = "slider", key = "gearUpgradeX", label = L.LABEL_GEAR_LEVEL_X,
            min = -20, max = 20, step = 1, formatValue = FormatPixels, onChange = ApplyGearBadges, hidden = UpgradeNotOnIcon,
        },
        {
            kind = "slider", key = "gearUpgradeY", label = L.LABEL_GEAR_LEVEL_Y,
            min = -20, max = 20, step = 1, formatValue = FormatPixels, onChange = ApplyGearBadges, hidden = UpgradeNotOnIcon,
        },
    }
    if CS.IS_RETAIL then
        entries[#entries + 1] = { kind = "header", label = L.SECTION_TRACK_COLORS, hidden = TrackColorsOff }
        entries[#entries + 1] = { kind = "note", text = L.HINT_GEAR_COLORS, hidden = TrackColorsOff }
        for _, color in ipairs(TRACK_COLORS) do
            entries[#entries + 1] = { kind = "color", key = color[1], label = L[color[2]], onChange = ApplyGearBadges, hidden = TrackColorsOff }
        end
    end
    return entries
end
local function EnchantEntries(L)
    return {
        { kind = "toggle", key = "gearFlags", label = L.LABEL_GEAR_FLAGS, onChange = ApplyGearBadges },
        { kind = "color", key = "gearColorEnchant", label = L.LABEL_GEAR_COLOR_ENCHANT, onChange = ApplyGearBadges, hidden = FlagsOff },
        { kind = "color", key = "gearColorSocket", label = L.LABEL_GEAR_COLOR_SOCKET, onChange = ApplyGearBadges, hidden = FlagsOff },
        { kind = "header", label = L.SECTION_NEXT_TO_SLOT },
        { kind = "toggle", key = "gearDetails", label = L.LABEL_GEAR_DETAILS, onChange = ApplyGearBadges },
        {
            kind = "dropdown", key = "enchantDisplay", label = L.LABEL_ENCHANT_DISPLAY,
            items = {
                { value = "icon", text = L.ENCHANT_DISPLAY_ICON },
                { value = "text", text = L.ENCHANT_DISPLAY_TEXT },
            },
            onChange = ApplyGearBadges, hidden = DetailsOff,
        },
        {
            kind = "dropdown", key = "gearEnchantPlace", label = L.LABEL_GEAR_ENCHANT_PLACE,
            items = SidePlaces(L), onChange = ApplyGearBadges, hidden = DetailsOff,
        },
        {
            kind = "dropdown", key = "gearGemPlace", label = L.LABEL_GEAR_GEM_PLACE,
            items = SidePlaces(L), onChange = ApplyGearBadges, hidden = DetailsOff,
        },
    }
end
local tabs = {
    { key = "level", labelKey = "TAB_ITEM_LEVEL", entries = ItemLevelEntries },
    { key = "enchants", labelKey = "TAB_ENCHANTS", entries = EnchantEntries },
}
if not CS.IS_FOREVER then
    table.insert(tabs, 2, { key = "upgrade", labelKey = "TAB_UPGRADE", entries = UpgradeEntries })
end
ConfigPanel.RegisterPage("gear", {
    labelKey = "SECTION_GEAR_SLOTS",
    hidden = function() return CS.Integrations.SlotInfoTaken() end,
    tabs = tabs,
})
