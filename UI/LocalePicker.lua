local ADDON_NAME, ns = ...
local LocalePicker = {}
ns.LocalePicker = LocalePicker
local ipairs = ipairs
local LANGUAGES = {
    { code = "enUS", name = "English" },
    { code = "deDE", name = "Deutsch" },
    { code = "esES", name = "Español (España)" },
    { code = "esMX", name = "Español (México)" },
    { code = "frFR", name = "Français" },
    { code = "itIT", name = "Italiano" },
    { code = "ptBR", name = "Português (Brasil)" },
    { code = "ruRU", name = "Русский" },
    { code = "koKR", name = "한국어" },
    { code = "zhCN", name = "简体中文" },
    { code = "zhTW", name = "繁體中文" },
}
local function Choose(code)
    if not CharacterStatsDB then return end
    if code == nil or code == ns.GAME_LOCALE then
        CharacterStatsDB.localeOverride = nil
    else
        CharacterStatsDB.localeOverride = code
    end
    ReloadUI()
end
LocalePicker.Choose = Choose
function LocalePicker.Items()
    local items = { { value = "game", text = string.format("%s (%s)", ns.L.LOCALE_GAME, ns.GAME_LOCALE or "?") } }
    for _, language in ipairs(LANGUAGES) do
        items[#items + 1] = { value = language.code, text = string.format("%s (%s)", language.name, language.code) }
    end
    return items
end
