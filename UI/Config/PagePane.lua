local addonName, CS = ...
local ConfigPanel = CS.ConfigPanel
local function RefreshPane()
    CS.PaperdollPanel:Refresh()
    CS.MarkProfileDirty()
end
local function ApplyCharacterFrame()
    CS.PaperdollPanel:ApplyStyle()
    CS.CharacterButton.Apply()
    CS.CharacterWidth.Apply()
    CS.GearBadges.Apply()
    CS.PaperdollPanel:Refresh()
    ConfigPanel.RefreshNav()
end
local function PaneTaken()
    return CS.Integrations.StatsPaneTaken()
end
local function WindowTaken()
    return CS.Integrations.CharacterFrameTaken()
end
local function PaneOff(db)
    return PaneTaken() or db.paperdollEnabled ~= true
end
local function FormatPixels(value)
    return string.format("%.0f %s", value, CS.L.UNIT_PX)
end
local function DescribeConflicts()
    local L = CS.L
    local found = CS.Integrations.Describe() or {}
    if #found == 0 then
        return L.CONFLICT_NONE
    end
    local lines = { L.CONFLICT_HEADER }
    for _, rule in ipairs(found) do
        local state = CS.Integrations.IsYielding(rule) and L.CONFLICT_STATE_YIELD or L.CONFLICT_STATE_KEPT
        lines[#lines + 1] = string.format("  %s - %s (%s)", rule.name, CS.Integrations.KindLabel(rule.kind), state)
    end
    return table.concat(lines, "\n")
end
local function BuildEntries(L)
    return {
        {
            kind = "toggle", key = "paperdollEnabled", label = L.LABEL_PAPERDOLL, hidden = PaneTaken,
            onChange = function(value)
                if value then CS.PaperdollPanel:Init() else CS.PaperdollPanel:Detach() end
                CS.MarkProfileDirty()
            end,
        },
        { kind = "toggle", key = "paperdollStatColors", label = L.LABEL_PAPERDOLL_STAT_COLORS, hidden = PaneOff, onChange = RefreshPane },
        {
            kind = "slider", key = "paperdollBarHeight", label = L.LABEL_PAPERDOLL_BAR_HEIGHT,
            min = 1, max = 10, step = 1, formatValue = FormatPixels, onChange = RefreshPane,
            hidden = function(db) return PaneOff(db) or CS.Styles.GetActive().id ~= "meters" end,
        },
        { kind = "header", label = L.SECTION_CHARACTER_WINDOW, hidden = WindowTaken },
        {
            kind = "toggle", key = "characterButton", label = L.LABEL_CHARACTER_BUTTON, hidden = WindowTaken,
            onChange = function()
                CS.CharacterButton.Apply()
                CS.MarkProfileDirty()
            end,
        },
        {
            kind = "slider", key = "characterFrameExtraWidth", label = L.LABEL_CHARACTER_WIDTH, hidden = CS.CharacterWidth.IsTaken,
            min = 0, max = 120, step = 5, formatValue = FormatPixels,
            available = function() return CS.CharacterWidth.IsSupported() end,
            onChange = function()
                CS.CharacterWidth.Apply()
                CS.MarkProfileDirty()
            end,
        },
        { kind = "header", label = L.SECTION_OTHER_ADDONS },
        {
            kind = "toggle", key = "yieldToChonky", label = L.LABEL_YIELD_CHONKY,
            available = CS.Integrations.IsChonkyLoaded,
            onChange = function(value)
                if value then CS.Integrations.SetIgnored("chonky", false) end
                ApplyCharacterFrame()
                CS.MarkProfileDirty()
                CS.PrintMsg(L.MSG_WINDOW_RELOAD)
            end,
        },
        {
            kind = "toggle", key = "chonkyStatColors", label = L.LABEL_CHONKY_COLORS,
            available = CS.ChonkyColors.IsSupported,
            onChange = function()
                CS.ChonkyColors.Apply()
                CS.MarkProfileDirty()
            end,
        },
        {
            kind = "toggle", key = "yieldToOtherAddons", label = L.LABEL_YIELD,
            onChange = function()
                ApplyCharacterFrame()
                CS.MarkProfileDirty()
            end,
        },
        { kind = "note", text = DescribeConflicts },
        {
            kind = "buttons",
            buttons = {
                {
                    label = L.CONFLICT_CHECK_NOW,
                    onClick = function(page)
                        if not CS.Integrations.ShowConflictPopup() then
                            CS.PrintMsg(CS.L.CONFLICT_NONE_ACTIVE)
                        end
                        page:Refresh()
                    end,
                },
                {
                    label = L.CONFLICT_RESET,
                    onClick = function(page)
                        CS.Integrations.ResetIgnored()
                        ApplyCharacterFrame()
                        page:Refresh()
                    end,
                },
            },
        },
    }
end
ConfigPanel.RegisterPage("pane", {
    labelKey = "NAV_PANE",
    entries = BuildEntries,
})
