local addonName, CS = ...
local ConfigPanel = {}
CS.ConfigPanel = ConfigPanel
local MIN_WIDTH = 680
local MIN_HEIGHT = 440
local DEFAULT_WIDTH = 760
local DEFAULT_HEIGHT = 540
local NAV_WIDTH = 168
local TITLE_HEIGHT = 40
local CONTENT_PAD = 16
local SCROLL_BAR_SPACE = 12
local NAV_GROUPS = {
    { labelKey = "NAV_GROUP_FRAME", pages = { "stats", "look", "layout" } },
    { labelKey = "NAV_GROUP_CHARACTER", pages = { "pane", "gear" } },
    { labelKey = "NAV_GROUP_ADDON", pages = { "profiles", "general" } },
}
local FIRST_PAGE = "stats"
local frame
local pages = {}
function ConfigPanel.RegisterPage(key, def)
    pages[key] = def
end
function ConfigPanel.RefreshStatsFrame()
    CS.Stats:Invalidate()
    CS.StatsFrame:ApplyStyle()
    if CS.PaperdollPanel:IsAttached() then
        CS.PaperdollPanel:Refresh()
    end
    CS.ChonkyColors.Apply()
    CS.MarkProfileDirty()
end
function ConfigPanel.ApplyStyleChange()
    CS.StatsFrame:ApplyStyle()
    CS.PaperdollPanel:ApplyStyle()
    CS.MarkProfileDirty()
end
function ConfigPanel.RefreshAfterProfileChange()
    CS.ApplyProfile()
    if frame then
        frame:SetScale((CS.db and CS.db.uiScale) or 1.0)
    end
end
function ConfigPanel.CreateScrollPage(container)
    local scroll = CS.ConfigWidgets.CreateScrollFrame(container)
    scroll:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", -SCROLL_BAR_SPACE, 0)
    CS.ConfigWidgets.AttachScrollBar(scroll, container)
    local width = frame and frame.content and frame.content:GetWidth()
    if width and width > SCROLL_BAR_SPACE + 1 then
        scroll.content:SetWidth(width - SCROLL_BAR_SPACE)
    end
    return scroll, scroll.content
end
function ConfigPanel.CreateEntryPage(container, entries, onChange)
    local _, content = ConfigPanel.CreateScrollPage(container)
    return CS.ConfigBuilder.Build(content, entries, {
        onChange = onChange or ConfigPanel.RefreshStatsFrame,
    })
end
local function CreateTabbedPage(container, tabs)
    local page = { frames = {} }
    local defs, byKey = {}, {}
    for _, tab in ipairs(tabs) do
        defs[#defs + 1] = { key = tab.key, label = CS.L[tab.labelKey] }
        byKey[tab.key] = tab
    end
    local bar = CS.ConfigWidgets.CreateTabBar(container, defs, function(key)
        page:SelectTab(key)
    end)
    bar:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 6)
    bar:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, 6)
    function page:SelectTab(key)
        for tabKey, tabFrame in pairs(self.frames) do
            tabFrame:SetShown(tabKey == key)
        end
        local tabFrame = self.frames[key]
        if not tabFrame then
            tabFrame = CreateFrame("Frame", nil, container)
            tabFrame:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -12)
            tabFrame:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)
            tabFrame.page = ConfigPanel.CreateEntryPage(tabFrame, byKey[key].entries(CS.L))
            CS.Theme.ApplyFonts(tabFrame)
            self.frames[key] = tabFrame
        end
        self.activeTab = key
        bar:SetActive(key)
        tabFrame.page:Refresh()
    end
    function page:Refresh()
        bar:Layout()
        self:SelectTab(self.activeTab or tabs[1].key)
    end
    return page
end
local function SaveGeometry()
    local db = CS.db
    if not db or not frame then return end
    db.ui = db.ui or {}
    if not frame._minimized then
        db.ui.configWidth = frame:GetWidth()
        db.ui.configHeight = frame:GetHeight()
    end
    local left, top = frame:GetLeft(), frame:GetTop()
    if left and top then
        local scale = frame:GetScale()
        db.ui.configLeft = left * scale
        db.ui.configTop = top * scale
    end
end
local function RestorePosition()
    local ui = CS.db and CS.db.ui
    frame:ClearAllPoints()
    if ui and ui.configLeft and ui.configTop then
        local scale = frame:GetScale()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", ui.configLeft / scale, ui.configTop / scale)
    else
        frame:SetPoint("CENTER")
    end
end
local function GetSavedSize()
    local ui = CS.db and CS.db.ui
    local width = ui and tonumber(ui.configWidth) or DEFAULT_WIDTH
    local height = ui and tonumber(ui.configHeight) or DEFAULT_HEIGHT
    if not ui or not ui.configLeft then
        width = math.max(width, DEFAULT_WIDTH)
        height = math.max(height, DEFAULT_HEIGHT)
    end
    return math.max(width, MIN_WIDTH), math.max(height, MIN_HEIGHT)
end
local function IsPageHidden(key)
    local hidden = pages[key].hidden
    return hidden ~= nil and hidden() == true
end
function ConfigPanel.RefreshNav()
    if not frame or not frame.navButtons then return end
    local nav = frame.nav
    local y = -12
    for _, group in ipairs(frame.navGroups) do
        group.label:ClearAllPoints()
        group.label:SetPoint("TOPLEFT", nav, "TOPLEFT", 14, y)
        group.label:SetPoint("RIGHT", nav, "RIGHT", -6, 0)
        group.line:ClearAllPoints()
        group.line:SetPoint("TOPLEFT", nav, "TOPLEFT", 14, y - 18)
        group.line:SetPoint("TOPRIGHT", nav, "TOPRIGHT", -14, y - 18)
        y = y - 23
        for _, key in ipairs(group.pages) do
            local btn = frame.navButtons[key]
            local shown = not IsPageHidden(key)
            btn:SetShown(shown)
            if shown then
                btn:ClearAllPoints()
                btn:SetPoint("TOPLEFT", nav, "TOPLEFT", 0, y)
                btn:SetPoint("TOPRIGHT", nav, "TOPRIGHT", -1, y)
                y = y - 28
            end
        end
        y = y - 16
    end
end
local function CreateNav()
    local Widgets = CS.ConfigWidgets
    local nav = CreateFrame("Frame", nil, frame)
    nav:SetPoint("TOPLEFT", frame.titleBar, "BOTTOMLEFT", 0, -1)
    nav:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 1)
    nav:SetWidth(NAV_WIDTH)
    CS.Theme.CornerFill(nav, "nav", CS.Theme.T.radius)
    local divider = nav:CreateTexture(nil, "ARTWORK")
    divider:SetPoint("TOPRIGHT")
    divider:SetPoint("BOTTOMRIGHT")
    divider:SetWidth(1)
    Widgets.ApplyTextureColor(divider, "border", 1)
    frame.navButtons = {}
    frame.navGroups = {}
    for _, group in ipairs(NAV_GROUPS) do
        local label = nav:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetJustifyH("LEFT")
        label:SetWordWrap(false)
        label.themeRole = "navHeading"
        label:SetText(CS.Theme.TitleText(CS.L[group.labelKey]))
        Widgets.ApplyFontColor(label, "accentGold")
        local line = nav:CreateTexture(nil, "ARTWORK")
        line:SetHeight(1)
        Widgets.ApplyTextureColor(line, "border", 1)
        frame.navGroups[#frame.navGroups + 1] = { label = label, line = line, pages = group.pages }
        for _, key in ipairs(group.pages) do
            local btn = Widgets.CreateNavButton(nav, CS.L[pages[key].labelKey])
            btn:SetScript("OnClick", function()
                ConfigPanel.ShowPage(key)
            end)
            frame.navButtons[key] = btn
        end
    end
    return nav
end
local function CreateMainFrame()
    if frame then return frame end
    local Widgets = CS.ConfigWidgets
    local L = CS.L
    frame = CreateFrame("Frame", "CharacterStatsConfigFrame", UIParent)
    frame:SetSize(GetSavedSize())
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:SetResizable(true)
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(true)
    if frame.SetResizeBounds then
        frame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT)
    end
    frame:Hide()
    CS.Theme.Window(frame, TITLE_HEIGHT + 1)
    frame.titleBar = CreateFrame("Frame", nil, frame)
    frame.titleBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    frame.titleBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
    frame.titleBar:SetHeight(TITLE_HEIGHT)
    frame.titleBar:EnableMouse(true)
    frame.titleBar:RegisterForDrag("LeftButton")
    frame.titleBar:SetScript("OnDragStart", function() frame:StartMoving() end)
    frame.titleBar:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        SaveGeometry()
    end)
    local logo = CS.Theme.Logo(frame.titleBar)
    logo:SetPoint("LEFT", frame.titleBar, "LEFT", 14, 0)
    frame.title = frame.titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("LEFT", logo, "RIGHT", 10, 0)
    CS.Theme.SetTitle(frame.title, L.ADDON_TITLE)
    Widgets.ApplyFontColor(frame.title, "title")
    frame.version = frame.titleBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.version:SetPoint("LEFT", frame.title, "RIGHT", 8, -1)
    frame.version:SetText(CS.VERSION or "")
    Widgets.ApplyFontColor(frame.version, "textMuted")
    frame.closeBtn = CS.Theme.CloseButton(frame.titleBar, 22)
    frame.closeBtn:SetPoint("RIGHT", frame.titleBar, "RIGHT", -10, 0)
    frame.closeBtn:SetScript("OnClick", ConfigPanel.Hide)
    frame.minBtn = CS.Theme.IconButton(frame.titleBar, 22, "icon_minus")
    frame.minBtn:SetPoint("RIGHT", frame.closeBtn, "LEFT", -8, 0)
    frame.minBtn:SetScript("OnClick", function()
        ConfigPanel.SetMinimized(not frame._minimized)
    end)
    frame.minBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(frame._minimized and L.TIP_EXPAND or L.TIP_MINIMIZE, 1, 1, 1)
        GameTooltip:Show()
    end)
    frame.minBtn:HookScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    frame.nav = CreateNav()
    frame.content = CreateFrame("Frame", nil, frame)
    frame.content:SetPoint("TOPLEFT", frame.nav, "TOPRIGHT", CONTENT_PAD, -CONTENT_PAD)
    frame.content:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -CONTENT_PAD + 4, CONTENT_PAD)
    frame.pageFrames = {}
    frame.resizeHandle = CreateFrame("Button", nil, frame)
    frame.resizeHandle:SetSize(16, 16)
    frame.resizeHandle:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
    frame.resizeHandle:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    frame.resizeHandle:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    frame.resizeHandle:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    frame.resizeHandle:SetScript("OnMouseDown", function()
        frame:StartSizing("BOTTOMRIGHT")
    end)
    frame.resizeHandle:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        SaveGeometry()
    end)
    tinsert(UISpecialFrames, "CharacterStatsConfigFrame")
    frame:SetScript("OnHide", function()
        CS.FlushProfileSave()
    end)
    CS.Theme.ApplyFonts(frame)
    return frame
end
local function GetPageFrame(key)
    local container = frame.pageFrames[key]
    if container then return container end
    local def = pages[key]
    container = CreateFrame("Frame", nil, frame.content)
    container:SetAllPoints(frame.content)
    container:Hide()
    if def.tabs then
        container.page = CreateTabbedPage(container, def.tabs)
    elseif def.entries then
        container.page = ConfigPanel.CreateEntryPage(container, def.entries(CS.L), def.onChange)
    else
        container.page = def.create(container)
    end
    CS.Theme.ApplyFonts(container)
    frame.pageFrames[key] = container
    return container
end
function ConfigPanel.ShowPage(key)
    if not frame or not pages[key] then return end
    ConfigPanel.RefreshNav()
    if IsPageHidden(key) then key = FIRST_PAGE end
    for pageKey, container in pairs(frame.pageFrames) do
        if pageKey ~= key then
            container:Hide()
        end
    end
    for pageKey, btn in pairs(frame.navButtons) do
        btn:SetActive(pageKey == key)
    end
    local container = GetPageFrame(key)
    container:Show()
    container.page:Refresh()
    frame._activePage = key
end
function ConfigPanel.RefreshActivePage()
    if not frame or not frame:IsShown() or not frame._activePage then return end
    if IsPageHidden(frame._activePage) then
        ConfigPanel.ShowPage(FIRST_PAGE)
        return
    end
    ConfigPanel.RefreshNav()
    local container = frame.pageFrames[frame._activePage]
    if container then
        container.page:Refresh()
    end
end
function ConfigPanel.GetFrame()
    return frame
end
local function PinTopLeft()
    local left, top = frame:GetLeft(), frame:GetTop()
    if not left or not top then return nil end
    local scale = frame:GetScale()
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    return left * scale, top * scale
end
local SCALE_ANIM_TIME = 0.18
function ConfigPanel.SetWindowScale(scale)
    if not frame or not scale then return end
    local from = frame:GetScale()
    if math.abs(scale - from) < 0.001 then return end
    local screenLeft, screenTop = PinTopLeft()
    local elapsed = 0
    frame:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + dt
        local t = math.min(elapsed / SCALE_ANIM_TIME, 1)
        local eased = 1 - (1 - t) * (1 - t)
        local s = from + (scale - from) * eased
        self:SetScale(s)
        if screenLeft then
            self:ClearAllPoints()
            self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", screenLeft / s, screenTop / s)
        end
        if t >= 1 then
            self:SetScript("OnUpdate", nil)
        end
    end)
end
function ConfigPanel.SetMinimized(on)
    if not frame then return end
    on = on and true or false
    if (frame._minimized or false) == on then return end
    PinTopLeft()
    frame._minimized = on
    frame.nav:SetShown(not on)
    frame.content:SetShown(not on)
    frame.resizeHandle:SetShown(not on)
    if on then
        frame._expandedHeight = frame:GetHeight()
        if frame.SetResizeBounds then
            frame:SetResizeBounds(MIN_WIDTH, TITLE_HEIGHT + 2)
        end
        frame:SetHeight(TITLE_HEIGHT + 2)
    else
        frame:SetHeight(math.max(frame._expandedHeight or DEFAULT_HEIGHT, MIN_HEIGHT))
        if frame.SetResizeBounds then
            frame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT)
        end
    end
    frame.minBtn.icon:SetTexture(CS.Theme.ART .. (on and "icon_chevron_down" or "icon_minus"))
end
function ConfigPanel.Open()
    ConfigPanel.Show()
end
function ConfigPanel.Show()
    if InCombatLockdown() then
        CS.PrintMsg(CS.L.MSG_COMBAT_OPTIONS, "error")
        return
    end
    local created = frame == nil
    CreateMainFrame()
    frame:SetScript("OnUpdate", nil)
    frame:SetScale((CS.db and CS.db.uiScale) or 1.0)
    if created then
        RestorePosition()
    end
    ConfigPanel.SetMinimized(false)
    frame:Show()
    ConfigPanel.ShowPage(frame._activePage or FIRST_PAGE)
end
function ConfigPanel.Hide()
    if frame then
        frame:Hide()
    end
end
function ConfigPanel.Toggle()
    if frame and frame:IsShown() then
        ConfigPanel.Hide()
    else
        ConfigPanel.Show()
    end
end
function ConfigPanel.IsShown()
    return frame and frame:IsShown()
end
return ConfigPanel
