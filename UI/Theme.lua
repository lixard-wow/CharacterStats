local ADDON_NAME, ns = ...
local Theme = {}
ns.Theme = Theme
local function Hex(value, alpha)
    return { tonumber(value:sub(2, 3), 16) / 255, tonumber(value:sub(4, 5), 16) / 255, tonumber(value:sub(6, 7), 16) / 255, alpha or 1 }
end
local MEDIA = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\"
local FONTS = MEDIA .. "Fonts\\"
Theme.ART = MEDIA .. "Art\\"
local BARLOW = FONTS .. "Barlow-Regular.ttf"
local BARLOW_SEMI = FONTS .. "Barlow-SemiBold.ttf"
local BARLOW_COND = FONTS .. "BarlowCondensed-Bold.ttf"
local NON_LATIN = { ruRU = true, koKR = true, zhCN = true, zhTW = true }
local function UseGameFont()
    return NON_LATIN[ns.ACTIVE_LOCALE or GetLocale()] == true or NON_LATIN[GetLocale()] == true
end
Theme.T = {
    fonts = { body = BARLOW, strong = BARLOW_SEMI, heading = BARLOW_SEMI, title = BARLOW_COND, navHeading = BARLOW_COND, button = BARLOW_SEMI },
    titleSize = 18,
    radius = 4,
    sizeBoost = 2,
}
Theme.C = {
    window = Hex("#191817"), header = Hex("#211f1d"), nav = Hex("#131211"), surface = Hex("#211f1d"),
    field = Hex("#0e0d0d"), hover = Hex("#2b2825"), border = Hex("#3b3733"), line = Hex("#3b3733"),
    accent = Hex("#c7a838"), text = Hex("#efece6"), muted = Hex("#aaa49a"), title = Hex("#efece6"), heading = Hex("#efece6"),
    button = Hex("#2b2825"), buttonBorder = Hex("#3b3733"), buttonHover = Hex("#38342f"), buttonText = Hex("#efece6"),
    primary = Hex("#c7a838"), primaryBorder = Hex("#c7a838"), primaryHover = Hex("#d9bb4e"), primaryText = Hex("#191817"),
    danger = Hex("#8a3a32"), dangerText = Hex("#f0a59b"), disabled = Hex("#67625b"),
}
local LOGO_BARS = {
    { Hex("#24a83a"), 16 },
    { Hex("#cf3038"), 9 },
    { Hex("#2478d6"), 16 },
    { Hex("#e0b030"), 10 },
}
local LOGO_BASE = Hex("#a87d4f")
function Theme.Get()
    return Theme.T, Theme.C
end
function Theme.Logo(parent)
    local logo = CreateFrame("Frame", nil, parent)
    logo:SetSize(#LOGO_BARS * 7 + 4, 18)
    local base = logo:CreateTexture(nil, "ARTWORK")
    base:SetPoint("BOTTOMLEFT")
    base:SetPoint("BOTTOMRIGHT")
    base:SetHeight(2)
    base:SetColorTexture(LOGO_BASE[1], LOGO_BASE[2], LOGO_BASE[3], 1)
    for i, bar in ipairs(LOGO_BARS) do
        local tex = logo:CreateTexture(nil, "ARTWORK")
        tex:SetPoint("BOTTOMLEFT", logo, "BOTTOMLEFT", 3 + (i - 1) * 7, 2)
        tex:SetSize(5, bar[2])
        tex:SetColorTexture(bar[1][1], bar[1][2], bar[1][3], 1)
    end
    return logo
end
local pendingFonts = {}
local retrying = false
local function Redraw(fs)
    local text = fs:GetText()
    if text then
        fs:SetText("")
        fs:SetText(text)
    end
end
local function RetryFonts()
    retrying = false
    for fs, req in pairs(pendingFonts) do
        req.tries = req.tries + 1
        if fs:SetFont(req.file, req.size, req.flags) or req.tries > 10 then
            pendingFonts[fs] = nil
        end
        Redraw(fs)
    end
    if next(pendingFonts) then
        retrying = true
        C_Timer.After(0.3, RetryFonts)
    end
end
function Theme.SetFont(fs, file, size, flags)
    flags = flags or ""
    if not file or UseGameFont() then
        fs:SetFont(STANDARD_TEXT_FONT, size, flags)
        return
    end
    if fs:SetFont(file, size, flags) then
        pendingFonts[fs] = nil
        Redraw(fs)
        return
    end
    fs:SetFont(STANDARD_TEXT_FONT, size, flags)
    Redraw(fs)
    pendingFonts[fs] = { file = file, size = size, flags = flags, tries = 0 }
    if not retrying then
        retrying = true
        C_Timer.After(0.3, RetryFonts)
    end
end
function Theme.TitleText(text)
    return UseGameFont() and text or text:upper()
end
local function ApplyFontTo(fs, T)
    local _, size, flags = fs:GetFont()
    size = size or 12
    local role = fs.themeRole or "body"
    if role == "title" then
        size = T.titleSize or size
    elseif not fs.themeSized then
        fs.themeSized = true
        size = size + (T.sizeBoost or 0)
        fs.themeSize = size
    else
        size = fs.themeSize or size
    end
    Theme.SetFont(fs, T.fonts[role] or T.fonts.body, math.floor(size + 0.5), flags)
    if role == "title" and fs.rawTitle then
        fs:SetText(Theme.TitleText(fs.rawTitle))
    end
end
function Theme.ApplyFonts(root)
    local T = Theme.T
    if not root then return end
    for _, region in ipairs({ root:GetRegions() }) do
        if region.GetObjectType and region:GetObjectType() == "FontString" and not region.themeSkip then
            ApplyFontTo(region, T)
        end
    end
    for _, child in ipairs({ root:GetChildren() }) do
        Theme.ApplyFonts(child)
    end
end
function Theme.SetTitle(fs, text)
    fs.themeRole = "title"
    fs.rawTitle = text
    fs:SetText(Theme.TitleText(text))
end
function Theme.Shape(tex, radius)
    if radius and radius > 0 and tex.SetTextureSliceMargins then
        tex:SetTexture(Theme.ART .. "round" .. radius)
        tex:SetTextureSliceMargins(radius, radius, radius, radius)
        if Enum and Enum.UITextureSliceMode and tex.SetTextureSliceMode then
            tex:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
        end
    else
        if tex.SetTextureSliceMargins then
            tex:SetTextureSliceMargins(0, 0, 0, 0)
        end
        tex:SetColorTexture(1, 1, 1, 1)
    end
end
function Theme.Tint(tex, c, alpha)
    if not tex or not c then return end
    tex:SetVertexColor(c[1], c[2], c[3], alpha or c[4] or 1)
end
function Theme.Box(frame, fillKey, borderKey, radius, sublevel)
    local _, C = Theme.Get()
    local base = sublevel or 0
    local edge = frame:CreateTexture(nil, "BACKGROUND", nil, base - 2)
    edge:SetAllPoints()
    local fill = frame:CreateTexture(nil, "BACKGROUND", nil, base - 1)
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", -1, 1)
    Theme.Shape(edge, radius)
    Theme.Shape(fill, radius)
    Theme.Tint(edge, C[borderKey or "border"])
    Theme.Tint(fill, C[fillKey or "window"])
    frame.edge, frame.fill = edge, fill
    return fill, edge
end
function Theme.CornerFill(frame, colorKey, radius, layer, sublevel)
    local _, C = Theme.Get()
    local c = C[colorKey]
    local textures = {}
    local function Square()
        local t = frame:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel or 0)
        t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
        textures[#textures + 1] = t
        return t
    end
    if not radius or radius <= 0 then
        Square():SetAllPoints()
        return textures
    end
    local round = frame:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel or 0)
    round:SetAllPoints()
    Theme.Shape(round, radius)
    Theme.Tint(round, c)
    textures[#textures + 1] = round
    local upper = Square()
    upper:SetPoint("TOPLEFT")
    upper:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, radius)
    local lower = Square()
    lower:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", radius, 0)
    lower:SetPoint("BOTTOMRIGHT")
    lower:SetHeight(radius)
    return textures
end
function Theme.Window(frame, headerHeight)
    local T, C = Theme.Get()
    Theme.Box(frame, "window", "border", T.radius)
    local header = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(headerHeight - 1)
    Theme.Shape(header, T.radius)
    Theme.Tint(header, C.header)
    local square = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    square:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    square:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    square:SetHeight(T.radius)
    square:SetColorTexture(C.header[1], C.header[2], C.header[3], 1)
    local line = frame:CreateTexture(nil, "BORDER")
    line:SetPoint("TOPLEFT", 1, -headerHeight)
    line:SetPoint("TOPRIGHT", -1, -headerHeight)
    line:SetHeight(1)
    line:SetColorTexture(C.line[1], C.line[2], C.line[3], 1)
    frame.headerLine = line
end
function Theme.CloseButton(parent, size)
    return Theme.IconButton(parent, size, "icon_close")
end
function Theme.IconButton(parent, size, iconName)
    local _, C = Theme.Get()
    local T = Theme.T
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(size, size)
    local fill = Theme.Box(button, "button", "buttonBorder", T.radius)
    local icon = button:CreateTexture(nil, "ARTWORK")
    button.icon = icon
    icon:SetTexture(Theme.ART .. iconName)
    icon:SetSize(math.floor(size * 0.5 + 0.5), math.floor(size * 0.5 + 0.5))
    icon:SetPoint("CENTER")
    Theme.Tint(icon, C.muted)
    button:SetScript("OnEnter", function()
        Theme.Tint(fill, Theme.C.buttonHover)
        Theme.Tint(icon, Theme.C.text)
    end)
    button:SetScript("OnLeave", function()
        Theme.Tint(fill, Theme.C.button)
        Theme.Tint(icon, Theme.C.muted)
    end)
    return button
end
