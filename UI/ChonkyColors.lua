local ADDON_NAME, ns = ...
local ChonkyColors = {}
ns.ChonkyColors = ChonkyColors
local ROW_PREFIX = "CCS_Row_"
local ROWS = {
    attribute_primary = "primary",
    attribute_stamina = "sta",
    attribute_health = "health",
    attribute_power = "power",
    secondary_crit = "crit",
    secondary_haste = "haste",
    secondary_mastery = "mastery",
    secondary_versatility = "versatility",
    attack_power = "attackpower",
    attack_spell = "spellpower",
    defense_armor = "armor",
    defense_dodge = "dodge",
    defense_parry = "parry",
    defense_block = "block",
    defense_stagger = "stagger",
    general_leech = "leech",
    general_avoidance = "avoidance",
    general_speed = "speed",
    general_movespeed = "movespeed",
    general_health = "health",
    general_power = "power",
    general_energyregen = "energyregen",
    general_manaregen = "manaregen",
    attributes_strength = "str",
    attributes_agility = "agi",
    attributes_stamina = "sta",
    attributes_intellect = "int",
    attributes_spirit = "spirit",
    modifiers_spellpower = "spellpower",
    modifiers_attackpower = "attackpower",
    modifiers_crit = "crit",
    modifiers_haste = "haste",
    modifiers_hit = "hit",
    modifiers_expertise = "expertise",
    modifiers_healing = "spellhealing",
    modifiers_rangedpower = "rangedattackpower",
    modifiers_armorpen = "armorpenetration",
    modifiers_spellpen = "spellpenetration",
    weapons_mainhanddamage = "mainhanddamage",
    weapons_offhanddamage = "offhanddamage",
    weapons_rangeddamage = "rangeddamage",
    defense_defense = "defense",
    resistance_arcane = "resarcane",
    resistance_fire = "resfire",
    resistance_frost = "resfrost",
    resistance_nature = "resnature",
    resistance_shadow = "resshadow",
}
local FALLBACK_POWER_COLORS = {
    RAGE = { r = 1, g = 0, b = 0 },
    ENERGY = { r = 1, g = 1, b = 0 },
}
local OPEN_DELAYS = { 0, 0.3, 1 }
local texts = {}
local painting = false
local hookedWindow = false
local function Enabled()
    return ns.db ~= nil and ns.db.chonkyStatColors == true
end
local function SetColor(text, r, g, b, a)
    painting = true
    text:SetTextColor(r, g, b, a)
    painting = false
end
local function PowerColor(token)
    local colors = rawget(_G, "PowerBarColor")
    local color = type(colors) == "table" and colors[token] or FALLBACK_POWER_COLORS[token]
    if color and color.r then
        return color.r, color.g, color.b
    end
    return nil
end
local function GetColor(statId)
    if statId == "energyregen" then
        return PowerColor("ENERGY")
    end
    if statId == "power" then
        local _, token = UnitPowerType("player")
        if ns.IsSecretValue(token) or token == nil then return nil end
        if token ~= "MANA" then return PowerColor(token) end
    elseif statId == "primary" then
        statId = ns.GetSpecPrimaryStat()
    end
    if not statId then return nil end
    return ns.GetStatColor(statId)
end
local function StripText(text)
    local raw = text:GetText()
    if ns.IsSecretValue(raw) or type(raw) ~= "string" then return end
    local plain = ns.BlizzardStats.StripColors(raw)
    if plain == raw then return end
    local info = texts[text]
    info.raw, info.plain = raw, plain
    painting = true
    text:SetText(plain)
    painting = false
end
local function RestoreText(text)
    local info = texts[text]
    local raw = info.raw
    if not raw then return end
    info.raw = nil
    local current = text:GetText()
    if ns.IsSecretValue(current) or current ~= info.plain then return end
    painting = true
    text:SetText(raw)
    painting = false
end
local function Restore(text)
    local info = texts[text]
    if not info.painted then return end
    info.painted = false
    SetColor(text, info.r, info.g, info.b, info.a or 1)
    RestoreText(text)
end
local function Paint(text)
    local info = texts[text]
    local r, g, b = GetColor(info.statId)
    if not r then
        Restore(text)
        return
    end
    SetColor(text, r, g, b, 1)
    info.painted = true
    StripText(text)
end
local function Track(text, statId)
    if type(text) ~= "table" or not text.SetTextColor or texts[text] then return end
    local r, g, b, a = text:GetTextColor()
    texts[text] = { statId = statId, r = r, g = g, b = b, a = a }
    hooksecurefunc(text, "SetTextColor", function(self, nr, ng, nb, na)
        if painting then return end
        local info = texts[self]
        info.r, info.g, info.b, info.a = nr, ng, nb, na
        info.painted = false
        if Enabled() then Paint(self) end
    end)
    hooksecurefunc(text, "SetText", function(self)
        if painting then return end
        local info = texts[self]
        info.raw = nil
        if info.painted then StripText(self) end
    end)
end
local function FindRows()
    for key, statId in pairs(ROWS) do
        local row = rawget(_G, ROW_PREFIX .. key)
        if type(row) == "table" then
            Track(row.leftText, statId)
            Track(row.rightText, statId)
        end
    end
end
local function Update()
    if Enabled() then
        FindRows()
        for text in pairs(texts) do
            Paint(text)
        end
        return
    end
    for text in pairs(texts) do
        Restore(text)
    end
end
local function OnWindowShow()
    if not Enabled() then return end
    for _, delay in ipairs(OPEN_DELAYS) do
        C_Timer.After(delay, Update)
    end
end
function ChonkyColors.IsSupported()
    return (ns.IS_RETAIL or ns.IS_FOREVER) and ns.Integrations.IsChonkyLoaded()
end
function ChonkyColors.Apply()
    if not ChonkyColors.IsSupported() then return end
    if Enabled() and not hookedWindow and CharacterFrame then
        hookedWindow = true
        CharacterFrame:HookScript("OnShow", OnWindowShow)
    end
    Update()
end
