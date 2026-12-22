local addonName, CS = ...
local ConfigPanel = CS.ConfigPanel
local function IsHorizontal(db)
    return db.orientation == "horizontal"
end
local function IsList()
    local id = CS.Styles.GetActive().id
    return id == "ledger" or id == "original"
end
local function NoRowSpacing(db)
    local id = CS.Styles.GetActive().id
    return id == "companion" or (id == "meters" and IsHorizontal(db))
end
local function BuildEntries(L)
    return {
        {
            kind = "toggle", key = "showFrame", label = L.LABEL_SHOW_FRAME,
            onChange = function(value)
                if value then CS.StatsFrame:Show() else CS.StatsFrame:Hide() end
                CS.MarkProfileDirty()
            end,
        },
        { kind = "toggle", key = "locked", label = L.LABEL_LOCK },
        {
            kind = "toggle", key = "clampToScreen", label = L.LABEL_CLAMP,
            onChange = function(value)
                local statsFrame = CS.StatsFrame:GetFrame()
                if statsFrame then statsFrame:SetClampedToScreen(value) end
                CS.MarkProfileDirty()
            end,
        },
        {
            kind = "buttons",
            buttons = {
                {
                    label = L.TIP_RESET_POSITION,
                    onClick = function()
                        CS.StatsFrame:ResetPosition()
                        CS.MarkProfileDirty()
                    end,
                },
            },
        },
        { kind = "header", label = L.SECTION_ARRANGEMENT },
        {
            kind = "slider", key = "frameScale", label = L.LABEL_FRAME_SCALE,
            min = 0.5, max = 2, step = 0.05,
            formatValue = function(value) return string.format("%.0f%%", value * 100) end,
        },
        {
            kind = "dropdown", key = "orientation", label = L.LABEL_ORIENTATION,
            items = {
                { value = "vertical", text = L.ORIENT_VERTICAL },
                { value = "horizontal", text = L.ORIENT_HORIZONTAL },
            },
        },
        {
            kind = "dropdown", key = "alignMode", label = L.LABEL_ALIGNMENT,
            items = {
                { value = "left", text = L.ALIGN_LEFT },
                { value = "center", text = L.ALIGN_CENTER },
                { value = "right", text = L.ALIGN_RIGHT },
                { value = "justify", text = L.ALIGN_JUSTIFY },
            },
            hidden = function(db) return IsHorizontal(db) or not IsList() end,
        },
        {
            kind = "toggle", key = "showSeparator", label = L.LABEL_SHOW_SEPARATOR,
            hidden = function(db) return not IsHorizontal(db) or not IsList() end,
        },
        {
            kind = "color", key = "separatorColor", label = L.LABEL_SEPARATOR_COLOR,
            hidden = function(db) return not IsHorizontal(db) or not IsList() or not db.showSeparator end,
        },
        {
            kind = "slider", key = "rowPadding", label = L.LABEL_ROW_SPACING,
            min = -3, max = 3, step = 1,
            formatValue = function(value) return string.format("%.0f %s", value, L.UNIT_PX) end,
            hidden = NoRowSpacing,
        },
    }
end
ConfigPanel.RegisterPage("layout", {
    labelKey = "SECTION_LAYOUT",
    entries = BuildEntries,
})
