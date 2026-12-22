local ADDON_NAME, ns = ...
local Share = {}
ns.Share = Share
local pcall = pcall
local wipe = wipe
local GetTime = GetTime
local BNSendWhisper = C_BattleNet.SendWhisper
local SendChatMessage = C_ChatInfo.SendChatMessage
local sharePopup = nil
local SHARE_INTERVAL = 0.5
local shareSessions = {}
local shareScheduled = false
local function RunShareScheduler()
    shareScheduled = false
    if InCombatLockdown() then
        if #shareSessions > 0 and C_Timer and C_Timer.After then
            shareScheduled = true
            C_Timer.After(1, RunShareScheduler)
        end
        return
    end
    local now = GetTime()
    local nextWake
    local i = 1
    while i <= #shareSessions do
        local s = shareSessions[i]
        if not s or s.nextIndex > s.count then
            table.remove(shareSessions, i)
        else
            if now >= s.nextTime then
                local msg = s.lines[s.nextIndex]
                if type(msg) == "string" and msg ~= "" then
                    if s.kind == "CHAT" and SendChatMessage then
                        local ok
                        if s.channel == "WHISPER" and s.target then
                            ok = pcall(SendChatMessage, msg, "WHISPER", nil, s.target)
                        elseif s.channel then
                            ok = pcall(SendChatMessage, msg, s.channel)
                        end
                        if not ok then
                            wipe(shareSessions)
                            ns.PrintMsg(ns.L.SHARE_FAILED or "Sharing stopped: chat is restricted right now.", "error")
                            return
                        end
                    elseif s.kind == "BNET" and BNSendWhisper and s.target then
                        pcall(BNSendWhisper, s.target, msg)
                    end
                end
                s.nextIndex = s.nextIndex + 1
                s.nextTime = s.nextTime + SHARE_INTERVAL
            end
            if s.nextIndex > s.count then
                table.remove(shareSessions, i)
            else
                if not nextWake or s.nextTime < nextWake then
                    nextWake = s.nextTime
                end
                i = i + 1
            end
        end
    end
    if #shareSessions > 0 and C_Timer and C_Timer.After then
        local delay = (nextWake and (nextWake - now)) or SHARE_INTERVAL
        if delay < 0 then delay = 0 end
        shareScheduled = true
        C_Timer.After(delay, RunShareScheduler)
    end
end
local function EnqueueShareSession(kind, channel, target, statLines)
    if type(statLines) ~= "table" or #statLines == 0 then return end
    if kind == "CHAT" then
        if not SendChatMessage then return end
        if channel == "WHISPER" and not target then return end
    elseif kind == "BNET" then
        if not BNSendWhisper or not target then return end
    else
        return
    end
    local now = GetTime()
    shareSessions[#shareSessions + 1] = {
        kind = kind,
        channel = channel,
        target = target,
        lines = statLines,
        nextIndex = 1,
        count = #statLines,
        nextTime = now,
    }
    if not shareScheduled and C_Timer and C_Timer.After then
        shareScheduled = true
        C_Timer.After(0, RunShareScheduler)
    end
end
local function BuildShareLines()
    local result = {}
    local stats = ns.Stats:CollectFiltered(true)
    local MAX_MSG_LEN = 250
    local playerName = UnitName("player") or "Unknown"
    local _, className = UnitClass("player")
    local level = UnitLevel("player") or 0
    result[#result + 1] = string.format(ns.L.SHARE_HEADER or "[CharacterStats] %s - Level %d %s", playerName, level, className or "")
    local currentLine = ""
    local separator = " || "
    for _, stat in ipairs(stats) do
        if stat.id ~= "movespeed" and not stat.isSecret then
            local labelText = stat.shortLabel or stat.label
            local valueText
            if stat.percent then
                valueText = ns.FormatPercent(stat.value, 1)
            else
                valueText = ns.FormatNumber(stat.value, 0)
            end
            local statText = string.format("%s: %s", labelText, valueText)
            if currentLine == "" then
                currentLine = statText
            elseif #currentLine + #separator + #statText <= MAX_MSG_LEN then
                currentLine = currentLine .. separator .. statText
            else
                result[#result + 1] = currentLine
                currentLine = statText
            end
        end
    end
    if currentLine ~= "" then
        result[#result + 1] = currentLine
    end
    return result
end
local function ShareStatsToChannel(channel, explicitTarget)
    local statLines = BuildShareLines()
    if #statLines == 0 then
        ns.PrintMsg(ns.L.SHARE_NOTHING or "No stats to share.", "error")
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        ns.PrintMsg(ns.L.SHARE_IN_COMBAT or "Cannot share stats during combat.", "error")
        return
    end
    if (channel == "RAID" or channel == "PARTY") and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        EnqueueShareSession("CHAT", "INSTANCE_CHAT", nil, statLines)
        ns.PrintMsg(string.format(ns.L.SHARE_SENT_INSTANCE or "Sharing %d lines to instance chat.", #statLines))
    elseif channel == "RAID" then
        EnqueueShareSession("CHAT", "RAID", nil, statLines)
        ns.PrintMsg(string.format(ns.L.SHARE_SENT_RAID or "Sharing %d lines to raid.", #statLines))
    elseif channel == "PARTY" then
        EnqueueShareSession("CHAT", "PARTY", nil, statLines)
        ns.PrintMsg(string.format(ns.L.SHARE_SENT_PARTY or "Sharing %d lines to party.", #statLines))
    elseif channel == "WHISPER" then
        local targetName = explicitTarget or UnitName("target")
        if targetName then
            EnqueueShareSession("CHAT", "WHISPER", targetName, statLines)
            ns.PrintMsg(string.format(ns.L.SHARE_SENT_TARGET or "Sharing %d lines with %s.", #statLines, targetName))
        else
            ns.PrintMsg(ns.L.SHARE_NO_TARGET or "No player targeted.", "error")
        end
    end
end
local function ShareStatsToBNet(accountId)
    if not accountId then return end
    local statLines = BuildShareLines()
    if #statLines == 0 then
        ns.PrintMsg(ns.L.SHARE_NOTHING or "No stats to share.", "error")
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        ns.PrintMsg(ns.L.SHARE_IN_COMBAT or "Cannot share stats during combat.", "error")
        return
    end
    if BNSendWhisper then
        EnqueueShareSession("BNET", nil, accountId, statLines)
        ns.PrintMsg(string.format(ns.L.SHARE_SENT_FRIEND or "Sharing %d lines with your Battle.net friend.", #statLines))
    else
        ns.PrintMsg(ns.L.SHARE_NO_BNET or "Battle.net whispers are not available.", "error")
    end
end
local function GatherFriends()
    local friends = {}
    if C_FriendList and C_FriendList.GetNumFriends then
        local num = C_FriendList.GetNumFriends()
        for i = 1, num do
            local info = C_FriendList.GetFriendInfoByIndex and C_FriendList.GetFriendInfoByIndex(i)
            if info and info.name and info.connected then
                friends[#friends + 1] = {
                    name = info.name,
                    source = "WOW",
                }
            end
        end
    end
    if BNGetNumFriends and C_BattleNet and C_BattleNet.GetFriendAccountInfo then
        local numBNet = BNGetNumFriends()
        for i = 1, numBNet do
            local accInfo = C_BattleNet.GetFriendAccountInfo(i)
            if accInfo and accInfo.gameAccountInfo then
                local ga = accInfo.gameAccountInfo
                if ga.isOnline and ga.clientProgram == "WoW" and ga.characterName then
                    local charName = ga.characterName
                    if ga.realmName and ga.realmName ~= "" then
                        charName = charName .. "-" .. ga.realmName
                    end
                    friends[#friends + 1] = {
                        name = charName,
                        source = "BNET",
                        accountId = accInfo.bnetAccountID,
                        bnetName = accInfo.accountName or accInfo.battleTag,
                    }
                end
            end
        end
    end
    return friends
end
local function CreateSharePopup()
    if sharePopup then return sharePopup end
    local Widgets = ns.ConfigWidgets
    local L = ns.L
    local TITLE_HEIGHT = 40
    local PAD = 16
    local BUTTON_WIDTH = 220
    local BUTTON_HEIGHT = 26
    local GAP = 6
    local popup = CreateFrame("Frame", "CharacterStatsSharePopup", UIParent)
    popup:SetPoint("CENTER")
    popup:SetFrameStrata("DIALOG")
    popup:SetClampedToScreen(true)
    popup:EnableMouse(true)
    popup:SetMovable(true)
    popup:RegisterForDrag("LeftButton")
    popup:SetScript("OnDragStart", popup.StartMoving)
    popup:SetScript("OnDragStop", popup.StopMovingOrSizing)
    popup:Hide()
    ns.Theme.Window(popup, TITLE_HEIGHT)
    local title = popup:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", popup, "TOPLEFT", PAD, -TITLE_HEIGHT / 2)
    ns.Theme.SetTitle(title, L.SHARE_TITLE)
    Widgets.ApplyFontColor(title, "title")
    local close = ns.Theme.CloseButton(popup, 22)
    close:SetPoint("RIGHT", popup, "TOPRIGHT", -10, -TITLE_HEIGHT / 2)
    close:SetScript("OnClick", function() popup:Hide() end)
    local y = -(TITLE_HEIGHT + PAD)
    local function AddButton(text, onClick)
        local button = Widgets.CreateFlatButton(popup, BUTTON_WIDTH, BUTTON_HEIGHT, text)
        button:SetPoint("TOPLEFT", popup, "TOPLEFT", PAD, y)
        button:SetScript("OnClick", function()
            onClick()
            popup:Hide()
        end)
        y = y - BUTTON_HEIGHT - GAP
        return button
    end
    local raidButton = AddButton(L.SHARE_RAID, function() ShareStatsToChannel("RAID") end)
    local partyButton = AddButton(L.SHARE_PARTY, function() ShareStatsToChannel("PARTY") end)
    local whisperButton = AddButton(L.SHARE_WHISPER, function() ShareStatsToChannel("WHISPER") end)
    y = y - 6
    local line = popup:CreateTexture(nil, "ARTWORK")
    line:SetPoint("TOPLEFT", popup, "TOPLEFT", PAD, y)
    line:SetSize(BUTTON_WIDTH, 1)
    Widgets.ApplyTextureColor(line, "border", 1)
    y = y - 12
    local friendLabel, friendDrop = Widgets.CreateDropdown(popup, L.SHARE_FRIENDS, BUTTON_WIDTH, { fixedWidth = true })
    friendLabel:SetPoint("TOPLEFT", popup, "TOPLEFT", PAD, y)
    y = y - 18
    friendDrop:SetPoint("TOPLEFT", popup, "TOPLEFT", PAD, y)
    y = y - 22 - GAP
    local sendButton = AddButton(L.SHARE_SEND, function()
        local entry = friendDrop:GetValue()
        if not entry then return end
        if entry.source == "BNET" and entry.accountId then
            ShareStatsToBNet(entry.accountId)
        elseif entry.name then
            ShareStatsToChannel("WHISPER", entry.name)
        end
    end)
    popup:SetSize(BUTTON_WIDTH + PAD * 2, -y - GAP + PAD)
    local function UpdateButtons()
        Widgets.SetButtonEnabled(raidButton, IsInRaid())
        Widgets.SetButtonEnabled(partyButton, IsInGroup())
        Widgets.SetButtonEnabled(whisperButton, UnitExists("target") and UnitIsPlayer("target"))
        Widgets.SetButtonEnabled(sendButton, friendDrop:GetValue() ~= nil)
    end
    friendDrop:SetOnChange(UpdateButtons)
    popup:SetScript("OnShow", function(self)
        local items = {}
        for _, entry in ipairs(GatherFriends()) do
            local text = entry.name
            if entry.source == "BNET" and entry.bnetName then
                text = text .. " |cff82c5ff(" .. entry.bnetName .. ")|r"
            end
            items[#items + 1] = { value = entry, text = text }
        end
        friendDrop:SetItems(items)
        if #items > 0 then
            friendDrop:SetValue(nil, L.SHARE_SELECT_FRIEND)
            friendDrop:Enable()
        else
            friendDrop:SetValue(nil, L.SHARE_NO_FRIENDS)
            friendDrop:Disable()
        end
        UpdateButtons()
        if self.ticker then self.ticker:Cancel() end
        self.ticker = C_Timer.NewTicker(0.3, UpdateButtons)
    end)
    popup:SetScript("OnHide", function(self)
        if self.ticker then
            self.ticker:Cancel()
            self.ticker = nil
        end
    end)
    Widgets.BindEscapeToClose(popup, function(self)
        self:Hide()
    end)
    ns.Theme.ApplyFonts(popup)
    sharePopup = popup
    return popup
end
local function ShowSharePopup()
    if InCombatLockdown and InCombatLockdown() then
        ns.PrintMsg(ns.L.SHARE_MENU_COMBAT or "Cannot open the share menu during combat.", "error")
        return
    end
    local popup = CreateSharePopup()
    if popup:IsShown() then
        popup:Hide()
    else
        popup:Show()
    end
end
function Share.TogglePopup()
    ShowSharePopup()
end
