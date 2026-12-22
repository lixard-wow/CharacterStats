local addonName, CS = ...
local ConfigPanel = CS.ConfigPanel
local function Nothing() end
local function DisplayName(name)
    if name == "Default" then
        return CS.L.PROFILE_DEFAULT
    end
    local className = UnitClass("player")
    if className then
        local format = CS.L.PROFILE_SPEC_CLASS
        for _, specName in ipairs(CS.GetSpecNames()) do
            if name == string.format(format, specName, className) or name == specName .. " " .. className then
                return CS.GetSpecLabel(specName)
            end
        end
    end
    return name
end
local function GetSpecProfileNameSet()
    local set = {}
    for _, specName in ipairs(CS.GetSpecNames()) do
        set[specName] = true
        set[CS.GetSpecProfileName(specName)] = true
    end
    return set
end
local function BuildUniqueName(base)
    local taken = {}
    for name in pairs((CS.db and CS.db.profiles) or {}) do
        taken[name:lower()] = true
    end
    local candidate = base
    local i = 2
    while taken[candidate:lower()] do
        candidate = base .. " " .. i
        i = i + 1
    end
    return candidate
end
local function SwitchTo(name)
    CS.SwitchProfile(name)
    ConfigPanel.RefreshAfterProfileChange()
end
local function SpecsOn()
    return CS.IsSpecProfilesEnabled() == true
end
local function SpecsOff()
    return not SpecsOn()
end
local function ProfileItems()
    local items = {}
    for _, name in ipairs(CS.GetProfileList()) do
        items[#items + 1] = { value = name, text = DisplayName(name) }
    end
    return items
end
local function SpecProfileItems()
    local items = ProfileItems()
    local listed = {}
    for _, item in ipairs(items) do
        listed[item.value] = true
    end
    for _, specName in ipairs(CS.GetSpecNames()) do
        local name = CS.GetSpecProfile(specName)
        if not listed[name] then
            listed[name] = true
            items[#items + 1] = { value = name, text = DisplayName(name) }
        end
    end
    return items
end
local function NewProfile(page)
    local L = CS.L
    CS.ConfigWidgets.CreateInputPopup(L.POPUP_NEW_PROFILE_TITLE, L.POPUP_NEW_PROFILE_DESC, BuildUniqueName(L.PROFILE_NEW_BASE), function(name)
        if GetSpecProfileNameSet()[name] or not CS.CreateProfile(name) then
            return false
        end
        SwitchTo(name)
        page:Refresh()
        return true
    end, L.BTN_OK, L.BTN_CANCEL)
end
local function CopyProfile(page)
    local L = CS.L
    local source = CS.GetActiveProfile()
    local suggested = BuildUniqueName(string.format(L.PROFILE_COPY_BASE, DisplayName(source)))
    CS.ConfigWidgets.CreateInputPopup(L.POPUP_COPY_PROFILE_TITLE, L.POPUP_COPY_PROFILE_DESC, suggested, function(name)
        if GetSpecProfileNameSet()[name] then
            return false
        end
        CS.FlushProfileSave()
        if not CS.CopyProfile(source, name) then
            return false
        end
        page:Refresh()
        return true
    end, L.BTN_OK, L.BTN_CANCEL)
end
local function DeleteProfile(page)
    local L = CS.L
    local reserved = GetSpecProfileNameSet()
    local deletable = {}
    for _, item in ipairs(ProfileItems()) do
        if item.value ~= "Default" and not reserved[item.value] then
            deletable[#deletable + 1] = item
        end
    end
    if #deletable == 0 then
        CS.ConfigWidgets.CreatePopup(L.POPUP_DELETE_PROFILE_TITLE, L.POPUP_DELETE_NONE, nil, L.BTN_OK, L.BTN_CANCEL)
        return
    end
    CS.ConfigWidgets.CreateSelectPopup(L.POPUP_DELETE_PROFILE_TITLE, L.POPUP_DELETE_SELECT, deletable, deletable[1].value, function(name)
        if not name or name == "Default" or reserved[name] or not (CS.db and CS.db.profiles) then
            return false
        end
        if name == CS.GetActiveProfile() then
            SwitchTo("Default")
        end
        CS.db.profiles[name] = nil
        page:Refresh()
        return true
    end, L.BTN_DELETE, L.BTN_CANCEL)
end
local function ResetProfile(page)
    local L = CS.L
    local body = string.format(L.POPUP_RESET_PROFILE_DESC, DisplayName(CS.GetActiveProfile()))
    CS.ConfigWidgets.CreatePopup(L.POPUP_RESET_PROFILE_TITLE, body, function()
        CS.ResetActiveProfile()
        ConfigPanel.RefreshAfterProfileChange()
        page:Refresh()
    end, L.BTN_RESET, L.BTN_CANCEL)
end
local function ResetEverything(page)
    local L = CS.L
    CS.ConfigWidgets.CreatePopup(L.POPUP_RESET_PROFILES_TITLE, L.POPUP_RESET_PROFILES_DESC, function()
        CS.ResetToDefaults()
        ConfigPanel.RefreshAfterProfileChange()
        page:Refresh()
    end, L.BTN_RESET, L.BTN_CANCEL)
end
local function BuildEntries(L)
    local entries = {
        {
            kind = "dropdown", label = L.LABEL_ACTIVE_PROFILE, items = ProfileItems, dynamicItems = true,
            get = function() return CS.GetActiveProfile() end,
            set = function(_, value) SwitchTo(value) end,
            onChange = Nothing, hidden = SpecsOn,
        },
        {
            kind = "note", hidden = SpecsOff,
            text = function() return string.format(L.HINT_SPEC_ACTIVE, DisplayName(CS.GetActiveProfile())) end,
        },
        {
            kind = "buttons",
            buttons = {
                { label = L.BTN_NEW, onClick = NewProfile, hidden = SpecsOn },
                { label = L.BTN_COPY, onClick = CopyProfile, hidden = SpecsOn },
                { label = L.BTN_DELETE, onClick = DeleteProfile, hidden = SpecsOn },
                { label = L.BTN_RESET_PROFILE, onClick = ResetProfile },
            },
        },
    }
    local specs = CS.GetSpecNames()
    if #specs > 0 then
        entries[#entries + 1] = { kind = "header", label = L.HEADER_SPEC_PROFILES }
        entries[#entries + 1] = {
            kind = "toggle", label = L.LABEL_SPEC_AUTO_SWITCH,
            get = SpecsOn,
            set = function(_, value) CS.SetSpecProfilesEnabled(value) end,
            onChange = ConfigPanel.RefreshAfterProfileChange,
        }
        entries[#entries + 1] = { kind = "note", text = L.HINT_SPEC_PROFILES, hidden = SpecsOn }
        for _, specName in ipairs(specs) do
            entries[#entries + 1] = {
                kind = "dropdown", label = CS.GetSpecLabel(specName), items = SpecProfileItems, dynamicItems = true,
                get = function() return CS.GetSpecProfile(specName) end,
                set = function(_, value)
                    CS.SetSpecProfile(specName, value)
                    if specName == CS.GetCurrentSpecName() then
                        SwitchTo(value)
                    end
                end,
                onChange = Nothing, hidden = SpecsOff,
            }
        end
    end
    if CS.IS_FOREVER then
        entries[#entries + 1] = {
            kind = "note", text = L.HINT_DUAL_SPEC_LOCKED,
            hidden = function() return SpecsOff() or CS.HasDualSpec() end,
        }
    end
    entries[#entries + 1] = { kind = "header", label = L.SECTION_START_OVER }
    entries[#entries + 1] = { kind = "buttons", buttons = { { label = L.BTN_RESET_ALL, onClick = ResetEverything, danger = true } } }
    entries[#entries + 1] = { kind = "note", text = L.HINT_RESET_ALL }
    return entries
end
ConfigPanel.RegisterPage("profiles", {
    labelKey = "NAV_PROFILES",
    entries = BuildEntries,
})
