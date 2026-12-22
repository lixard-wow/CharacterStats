local addonName, CS = ...
local ConfigPanel = CS.ConfigPanel
local function BuildEntries(L)
    return {
        {
            kind = "toggle", key = "showMinimapButton", label = L.LABEL_SHOW_MINIMAP,
            onChange = function(value)
                if value then CS.MinimapButton:Show() else CS.MinimapButton:Hide() end
                CS.MarkProfileDirty()
            end,
        },
        { kind = "toggle", key = "itemTooltipDR", label = L.LABEL_ITEM_TOOLTIP_DR, retailOnly = true },
        {
            kind = "dropdown", key = "localeOverride", label = L.LABEL_ADDON_LANGUAGE,
            items = function() return CS.LocalePicker.Items() end,
            get = function() return (CharacterStatsDB and CharacterStatsDB.localeOverride) or "game" end,
            set = function(_, value)
                if value ~= ((CharacterStatsDB and CharacterStatsDB.localeOverride) or "game") then
                    CS.LocalePicker.Choose(value ~= "game" and value or nil)
                end
            end,
        },
        { kind = "header", label = L.SECTION_WINDOW },
        {
            kind = "slider", key = "uiScale", label = L.LABEL_OPTIONS_SCALE,
            min = 0.5, max = 1.5, step = 0.05,
            formatValue = function(value) return string.format("%.0f%%", value * 100) end,
            commitOnRelease = true,
            onChange = function(value)
                ConfigPanel.SetWindowScale(value)
                CS.MarkProfileDirty()
            end,
        },
        { kind = "header", label = L.NEWS_TITLE },
        {
            kind = "toggle", key = "hideWhatsNew", label = L.LABEL_WHATS_NEW,
            get = function(db) return not db.hideWhatsNew end,
            set = function(db, value) db.hideWhatsNew = not value end,
        },
        {
            kind = "buttons",
            buttons = { { label = L.NEWS_TITLE, onClick = function() CS.WhatsNew.Show() end } },
        },
        { kind = "header", label = L.HEADER_COMMANDS },
        { kind = "note", text = table.concat({ L.CMD_TOGGLE, L.CMD_CONFIG }, "\n") },
    }
end
ConfigPanel.RegisterPage("general", {
    labelKey = "NAV_GENERAL",
    entries = BuildEntries,
})
