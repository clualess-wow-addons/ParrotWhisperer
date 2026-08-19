local ParrotWhisperer = {}
ParrotWhisperer.messagedPlayers = {}
ParrotWhisperer.isSending = false
ParrotWhisperer.currentIndex = 1
ParrotWhisperer.MAX_MESSAGE_LENGTH = 255
ParrotWhisperer.MESSAGE_DELAY = 2
ParrotWhisperer.isVisible = true
ParrotWhisperer.excludeBusy = true
ParrotWhisperer.excludeMessaged = true

-- Zone names /who reports for players who are inside instanced content. The
-- lookup is built from the client's own map table, which is locale-correct and
-- picks up anything missing here; these literals are the enUS fallback for when
-- that lookup comes back empty. Aliases are listed where the zone string the
-- server sends may differ from the map name.
local VANILLA_INSTANCE_ZONES = {
    -- Dungeons
    "Ragefire Chasm",
    "The Deadmines", "Deadmines",
    "Wailing Caverns",
    "Shadowfang Keep",
    "Blackfathom Deeps",
    "The Stockade", "Stormwind Stockade",
    "Gnomeregan",
    "Razorfen Kraul",
    "Scarlet Monastery", "The Scarlet Monastery",
    "Razorfen Downs",
    "Uldaman",
    "Zul'Farrak",
    "Maraudon",
    "The Temple of Atal'Hakkar", "Sunken Temple",
    "Blackrock Depths",
    "Blackrock Spire", "Lower Blackrock Spire", "Upper Blackrock Spire",
    "Dire Maul",
    "Stratholme",
    "Scholomance",
    -- Raids
    "Molten Core",
    "Onyxia's Lair",
    "Blackwing Lair",
    "Zul'Gurub",
    "Ruins of Ahn'Qiraj",
    "Ahn'Qiraj", "Temple of Ahn'Qiraj",
    "Naxxramas",
}

-- uiMapIDs are sparse; every Classic Era map sits well below this.
local MAX_UI_MAP_ID = 2500

-- Built on first use rather than at load, so the client's map data is ready.
function ParrotWhisperer:GetInstanceZones()
    if self.instanceZones then return self.instanceZones end

    local zones = {}

    for _, name in ipairs(VANILLA_INSTANCE_ZONES) do
        zones[name] = true
    end

    if C_Map and C_Map.GetMapInfo and Enum and Enum.UIMapType then
        for uiMapID = 1, MAX_UI_MAP_ID do
            local info = C_Map.GetMapInfo(uiMapID)
            if info and info.name and info.mapType == Enum.UIMapType.Dungeon then
                zones[info.name] = true
            end
        end
    end

    self.instanceZones = zones
    return zones
end

function ParrotWhisperer:IsBusyZone(area)
    return area ~= nil and self:GetInstanceZones()[area] == true
end

function ParrotWhisperer:Initialize()
    if self.initialized then return end

    -- Hook the WhoFrame's OnShow to add our functionality
    WhoFrame:HookScript("OnShow", function()
        self:ModifyWhoFrame()
    end)

    self.initialized = true
end

function ParrotWhisperer:ModifyWhoFrame()
    if WhoFrame.parrotWhispererAdded then return end

    -- Add toggle button to WhoFrame
    local toggleButton = CreateFrame("Button", "ParrotWhispererToggleButton", WhoFrame, "UIPanelButtonTemplate")
    toggleButton:SetSize(150, 22)  -- Increased width to 150
    toggleButton:SetPoint("TOPRIGHT", WhoFrame, "TOPRIGHT", -10, -25)  -- Positioned at top right, below title
    toggleButton:SetText("Hide Parrot Whisperer")
    toggleButton:SetScript("OnClick", function(self)
        ParrotWhisperer:ToggleVisibility()
    end)

    -- Create a parent frame for all ParrotWhisperer elements
    local parrotWhispererFrame = CreateFrame("Frame", "ParrotWhispererFrame", WhoFrame)
    parrotWhispererFrame:SetSize(220, 200)  -- Adjust size as needed
    parrotWhispererFrame:SetPoint("TOPLEFT", WhoFrame, "TOPRIGHT", 10, -5)
    parrotWhispererFrame:SetMovable(true)
    parrotWhispererFrame:EnableMouse(true)
    parrotWhispererFrame:RegisterForDrag("LeftButton")
    parrotWhispererFrame:SetScript("OnDragStart", parrotWhispererFrame.StartMoving)
    parrotWhispererFrame:SetScript("OnDragStop", parrotWhispererFrame.StopMovingOrSizing)

    -- Add title (now part of the movable frame)
    local title = parrotWhispererFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", parrotWhispererFrame, "TOPLEFT", 0, 0)
    title:SetText("Parrot Whisperer")

    -- Create a scrollable, multi-line text box
    local scrollFrame = CreateFrame("ScrollFrame", "ParrotWhispererScrollFrame", parrotWhispererFrame, "UIPanelScrollFrameTemplate")
    scrollFrame:SetSize(200, 60)
    scrollFrame:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)

    local inputBox = CreateFrame("EditBox", "ParrotWhispererInputBox", scrollFrame)
    inputBox:SetMultiLine(true)
    inputBox:SetFontObject(ChatFontNormal)
    inputBox:SetWidth(scrollFrame:GetWidth() - 20)
    inputBox:SetText("Enter message here")
    inputBox:SetAutoFocus(false)
    inputBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    scrollFrame:SetScrollChild(inputBox)

    -- Create a transparent overlay to capture clicks
    local overlay = CreateFrame("Button", nil, scrollFrame)
    overlay:SetAllPoints(scrollFrame)
    overlay:SetScript("OnMouseDown", function()
        inputBox:SetFocus()
    end)

    -- Add character counter
    local charCounter = scrollFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    charCounter:SetPoint("TOPLEFT", scrollFrame, "BOTTOMLEFT", 0, -5)
    charCounter:SetText("0/" .. ParrotWhisperer.MAX_MESSAGE_LENGTH)

    -- Add "Exclude busy" toggle
    local excludeBusyCheckbox = CreateFrame("CheckButton", "ParrotWhispererExcludeBusyCheckbox", parrotWhispererFrame, "UICheckButtonTemplate")
    excludeBusyCheckbox:SetSize(24, 24)
    excludeBusyCheckbox:SetPoint("TOPLEFT", scrollFrame, "BOTTOMLEFT", 0, -20)
    excludeBusyCheckbox.Text:SetText("Exclude busy (dungeon/raid)")
    excludeBusyCheckbox:SetChecked(ParrotWhisperer.excludeBusy)
    excludeBusyCheckbox:SetScript("OnClick", function(self)
        ParrotWhisperer.excludeBusy = self:GetChecked() and true or false
    end)

    -- Add "Exclude already messaged" toggle
    local excludeMessagedCheckbox = CreateFrame("CheckButton", "ParrotWhispererExcludeMessagedCheckbox", parrotWhispererFrame, "UICheckButtonTemplate")
    excludeMessagedCheckbox:SetSize(24, 24)
    excludeMessagedCheckbox:SetPoint("TOPLEFT", excludeBusyCheckbox, "BOTTOMLEFT", 0, 1)
    excludeMessagedCheckbox.Text:SetText("Exclude already messaged")
    excludeMessagedCheckbox:SetChecked(ParrotWhisperer.excludeMessaged)
    excludeMessagedCheckbox:SetScript("OnClick", function(self)
        ParrotWhisperer.excludeMessaged = self:GetChecked() and true or false
    end)

    -- Add "Send to All" button
    local sendAllButton = CreateFrame("Button", "ParrotWhispererSendAllButton", parrotWhispererFrame, "UIPanelButtonTemplate")
    sendAllButton:SetSize(100, 22)
    sendAllButton:SetPoint("TOPLEFT", scrollFrame, "BOTTOMLEFT", 0, -72)
    sendAllButton:SetText("Send to All")
    sendAllButton:SetScript("OnClick", function(self)
        if ParrotWhisperer.isSending then
            print("Parrot Whisperer: Stopped sending messages.")
            ParrotWhisperer:StopSending()
        else
            local message = ParrotWhispererInputBox:GetText()
            ParrotWhisperer:SendToAll(message)
        end
    end)

    inputBox:SetScript("OnEditFocusGained", function(self)
        if self:GetText() == "Enter message here" then
            self:SetText("")
            charCounter:SetText("0/" .. ParrotWhisperer.MAX_MESSAGE_LENGTH)
        end
    end)
    inputBox:SetScript("OnEditFocusLost", function(self)
        if self:GetText() == "" then
            self:SetText("Enter message here")
            charCounter:SetText("0/" .. ParrotWhisperer.MAX_MESSAGE_LENGTH)
        end
    end)
    inputBox:SetScript("OnTextChanged", function(self)
        local text = self:GetText()
        local length = string.len(text)
        if length > ParrotWhisperer.MAX_MESSAGE_LENGTH then
            self:SetText(string.sub(text, 1, ParrotWhisperer.MAX_MESSAGE_LENGTH))
            length = ParrotWhisperer.MAX_MESSAGE_LENGTH
        end
        charCounter:SetText(length .. "/" .. ParrotWhisperer.MAX_MESSAGE_LENGTH)
    end)

    WhoFrame.ParrotWhispererInputBox = inputBox
    WhoFrame.parrotWhispererAdded = true
    ParrotWhisperer.frame = parrotWhispererFrame
    ParrotWhisperer.toggleButton = toggleButton
end

function ParrotWhisperer:ToggleVisibility()
    if self.isVisible then
        self.frame:Hide()
        self.toggleButton:SetText("Show Parrot Whisperer")
    else
        self.frame:Show()
        self.toggleButton:SetText("Hide Parrot Whisperer")
    end
    self.isVisible = not self.isVisible
end

-- The who results are live and we send across many seconds: a fresh /who landing
-- mid-run would shift every index under us and we'd whisper the wrong people.
-- Copy out what we need before the first message goes.
function ParrotWhisperer:SnapshotWhoResults()
    local queue = {}

    for i = 1, C_FriendList.GetNumWhoResults() do
        local info = C_FriendList.GetWhoInfo(i)

        if info and info.fullName and info.fullName ~= "" then
            queue[#queue + 1] = { name = info.fullName, area = info.area }
        end
    end

    return queue
end

function ParrotWhisperer:SendToAll(message)
    if self.isSending then return end

    if message and message ~= "" and message ~= "Enter message here" then
        self.isSending = true
        self.currentIndex = 1
        self.message = message
        self.queue = self:SnapshotWhoResults()
        self.sentCount = 0
        self.skippedBusyCount = 0
        self.skippedMessagedCount = 0
        ParrotWhispererSendAllButton:SetText("Stop Sending")
        self:SendNextMessage()
    else
        print("Parrot Whisperer: Please enter a valid message.")
    end
end

function ParrotWhisperer:SendNextMessage()
    if not self.isSending then return end

    local queue = self.queue or {}

    while self.currentIndex <= #queue do
        local entry = queue[self.currentIndex]
        local name = entry.name

        self.currentIndex = self.currentIndex + 1

        if self.excludeMessaged and self.messagedPlayers[name] then
            self.skippedMessagedCount = self.skippedMessagedCount + 1
        elseif self.excludeBusy and self:IsBusyZone(entry.area) then
            self.skippedBusyCount = self.skippedBusyCount + 1
        else
            SendChatMessage(self.message, "WHISPER", nil, name)
            self.messagedPlayers[name] = true
            self.sentCount = self.sentCount + 1
            C_Timer.After(self.MESSAGE_DELAY, function()
                if self.isSending then
                    self:SendNextMessage()
                end
            end)
            return
        end
    end

    self:StopSending()
end

function ParrotWhisperer:StopSending()
    self.isSending = false
    self.currentIndex = 1
    self.message = nil
    self.queue = nil
    print(string.format("Parrot Whisperer: %d whispered, %d skipped (busy), %d skipped (already messaged).",
        self.sentCount or 0, self.skippedBusyCount or 0, self.skippedMessagedCount or 0))
    ParrotWhispererSendAllButton:SetText("Send to All")
end

-- Initialize the addon
ParrotWhisperer:Initialize()

local loginFrame = CreateFrame("Frame")
loginFrame:RegisterEvent("PLAYER_LOGIN")
loginFrame:SetScript("OnEvent", function()
    -- print() skips the client's {square}->icon chat substitution, so apply it ourselves
    C_Timer.After(3, function()
        print(C_ChatInfo.ReplaceIconAndGroupExpressions("{square} |cffffd200ParrotWhisperer:|r |cff69ccf0Found a bug? Report it on GitHub (PRs welcome) - github.com/clualess-wow-addons/ParrotWhisperer|r"))
    end)
end)
