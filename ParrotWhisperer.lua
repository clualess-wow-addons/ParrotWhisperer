local ParrotWhisperer = {}
ParrotWhisperer.messagedPlayers = {}
ParrotWhisperer.isSending = false
ParrotWhisperer.currentIndex = 1
ParrotWhisperer.MAX_MESSAGE_LENGTH = 255
ParrotWhisperer.MESSAGE_DELAY = 2
ParrotWhisperer.isVisible = true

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
    parrotWhispererFrame:SetSize(220, 150)  -- Adjust size as needed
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

    -- Add "Send to All" button
    local sendAllButton = CreateFrame("Button", "ParrotWhispererSendAllButton", parrotWhispererFrame, "UIPanelButtonTemplate")
    sendAllButton:SetSize(100, 22)
    sendAllButton:SetPoint("TOPLEFT", scrollFrame, "BOTTOMLEFT", 0, -30)
    sendAllButton:SetText("Send to All")
    sendAllButton:SetScript("OnClick", function(self)
        if ParrotWhisperer.isSending then
            ParrotWhisperer:StopSending()
        else
            local message = ParrotWhispererInputBox:GetText()
            print("Attempting to send message: " .. message)
            ParrotWhisperer:SendToAll(message)
        end
    end)

    -- Add "Clear Memory" button
    local clearMemoryButton = CreateFrame("Button", "ParrotWhispererClearMemoryButton", parrotWhispererFrame, "UIPanelButtonTemplate")
    clearMemoryButton:SetSize(100, 22)
    clearMemoryButton:SetPoint("TOPLEFT", sendAllButton, "TOPRIGHT", 5, 0)
    clearMemoryButton:SetText("Clear Memory")
    clearMemoryButton:SetScript("OnClick", function(self)
        ParrotWhisperer:ClearMemory()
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

function ParrotWhisperer:SendToAll(message)
    if self.isSending then return end
    
    if message and message ~= "" and message ~= "Enter message here" then
        self.isSending = true
        self.currentIndex = 1
        self.message = message
        ParrotWhispererSendAllButton:SetText("Stop Sending")
        self:SendNextMessage()
    else
        print("Parrot Whisperer: Please enter a valid message.")
    end
end

function ParrotWhisperer:SendNextMessage()
    if not self.isSending then return end

    local button = _G["WhoFrameButton"..self.currentIndex]
    if button and button:IsShown() then
        local name = _G["WhoFrameButton"..self.currentIndex.."Name"]:GetText()
        if name and not self.messagedPlayers[name] then
            SendChatMessage(self.message, "WHISPER", nil, name)
            self.messagedPlayers[name] = true
            print("Parrot Whisperer: Sent message to " .. name)
            self.currentIndex = self.currentIndex + 1
            C_Timer.After(self.MESSAGE_DELAY, function() 
                if self.isSending then
                    self:SendNextMessage()
                end
            end)
        else
            print("Parrot Whisperer: Skipped " .. (name or "unknown") .. " (already messaged or nil)")
            self.currentIndex = self.currentIndex + 1
            self:SendNextMessage()  -- Immediately proceed to next player
        end
    else
        print("Parrot Whisperer: Finished sending messages to all visible players.")
        self:StopSending()
    end
end

function ParrotWhisperer:StopSending()
    self.isSending = false
    self.currentIndex = 1
    self.message = nil
    print("Parrot Whisperer: Stopped sending messages.")
    ParrotWhispererSendAllButton:SetText("Send to All")
end

function ParrotWhisperer:ClearMemory()
    wipe(self.messagedPlayers)
    print("Parrot Whisperer: Memory cleared. All players can be messaged again.")
end

-- Initialize the addon
ParrotWhisperer:Initialize()
