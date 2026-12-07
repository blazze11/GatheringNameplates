local addonName, addon = ...
local unit = "softinteract"
local skillLines = { herb = 182, ore = 186 }
local updateInterval = 0.1
local defaults = {
    enabled = false, oreEnabled = false, difficultyColor = false, showRequiredSkill = true, lowerText = "price",
    nameSize = 14, priceSize = 11, rangeOpacity = 55,
}
local settings
local skills, professionsReadable
local anchor, anchorUnit, activeGUID, expectedGUID, removedPlate, removedUnit
local shownName, shownDetail, nameSize, detailSize
local pricedItem, pricedSize, priceLine
local driver = CreateFrame("Frame")
local label, nameText, detailText, underline, glow
local nameFont, nameFlags, detailFont, detailFlags
local elapsed, retries = 0, 0

local difficultyColors = {
    red = { 1, .32, .28 },
    orange = { 1, .63, .24 },
    yellow = { 1, .88, .33 },
    green = { .50, .88, .34 },
    gray = { .68, .68, .68 },
}

local function Public(value)
    if not (issecretvalue and issecretvalue(value)) then return value end
end

local function Read(api, ...)
    if not api then return end
    local ok, value = pcall(api, ...)
    if ok then return Public(value) end
end

local function Text(value)
    if type(value) == "string" and value ~= "" then return value end
end

local function NeedsSkill()
    return settings.difficultyColor or settings.lowerText == "skill"
end

local function RefreshSkills()
    skills, professionsReadable = {}, false
    if not (NeedsSkill() and GetProfessions and GetProfessionInfo) then return end
    local ok, first, second = pcall(GetProfessions)
    if not ok or (issecretvalue and (issecretvalue(first) or issecretvalue(second))) then return end
    professionsReadable = true
    for i = 1, 2 do
        local index = select(i, first, second)
        if type(index) == "number" then
            local read, _, _, base, cap, _, _, line, bonus = pcall(GetProfessionInfo, index)
            line = Public(line)
            if not read or type(line) ~= "number" or line <= 0 then
                professionsReadable = false
            elseif line == skillLines.herb or line == skillLines.ore then
                skills[line] = { rank = Public(base), cap = Public(cap), bonus = Public(bonus) }
            end
        end
    end
end

local function DifficultyColor(node)
    if not settings.difficultyColor then return end
    local skill = skills[skillLines[node.kind]]
    if not skill then return professionsReadable and difficultyColors.red end
    if type(skill.rank) ~= "number" then return end
    local effectiveRank = skill.rank + (type(skill.bonus) == "number" and skill.bonus or 0)
    local required = node.requiredSkill
    if effectiveRank < required then return difficultyColors.red end
    if type(skill.cap) == "number" and skill.cap > 0 and skill.rank >= skill.cap then return end
    -- Forever extends the yellow tier by 15 skill points over Classic.
    local base = required == 1 and 0 or required
    if effectiveRank < base + 25 then return difficultyColors.orange end
    if effectiveRank < base + 65 then return difficultyColors.yellow end
    if effectiveRank < base + 100 then return difficultyColors.green end
    return difficultyColors.gray
end

local function SkillFor(node)
    local skill = skills[skillLines[node.kind]]
    if not skill then return professionsReadable and "Not learned" or nil end
    if type(skill.rank) == "number" and type(skill.cap) == "number" and skill.cap > 0 then
        return ("%d/%d"):format(skill.rank, skill.cap)
    end
end

local function PriceFor(itemID, fontSize)
    if itemID == pricedItem and fontSize == pricedSize then return priceLine end
    pricedItem, pricedSize, priceLine = itemID, fontSize, nil
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    local unitPrice = Read(api and api.GetAuctionPriceByItemID, addonName, itemID)
    if type(unitPrice) ~= "number" or unitPrice <= 0 then return end
    local formatCoins = C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString
    local coins = Text(Read(formatCoins, unitPrice, fontSize))
    if not coins then
        local gold = math.floor(unitPrice / 10000)
        local silver = math.floor(unitPrice / 100) % 100
        coins = (gold > 0 and ("%dg "):format(gold) or "")
            .. ((gold > 0 or silver > 0) and ("%ds "):format(silver) or "")
            .. ("%dc"):format(unitPrice % 100)
    end
    priceLine = ("%s each"):format(coins)
    return priceLine
end

local function CreateLabel()
    local texture = ("Interface\\AddOns\\%s\\Media\\GatheringNameplate.tga"):format(addonName)
    label = CreateFrame("Frame", nil, UIParent)
    label:SetFrameStrata("MEDIUM")
    label:EnableMouse(false)
    label:Hide()

    nameText = label:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    local font, _, flags = nameText:GetFont()
    nameFont, nameFlags = font, flags
    nameText:SetPoint("TOP", 0, -4)
    nameText:SetWordWrap(false)

    underline = label:CreateTexture(nil, "ARTWORK")
    underline:SetTexture(texture)
    underline:SetTexCoord(0, 1, .2421875, .25)
    underline:SetPoint("TOP", nameText, "BOTTOM", 0, -2)
    underline:SetHeight(1)

    glow = label:CreateTexture(nil, "BACKGROUND")
    glow:SetTexture(texture)
    glow:SetTexCoord(0, 1, 0, .25)
    glow:SetPoint("BOTTOMLEFT", underline, "BOTTOMLEFT")
    glow:SetPoint("BOTTOMRIGHT", underline, "BOTTOMRIGHT")
    glow:SetHeight(17)

    detailText = label:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    font, _, flags = detailText:GetFont()
    detailFont, detailFlags = font, flags
    detailText:SetPoint("TOP", underline, "BOTTOM", 0, -3)
    detailText:SetWordWrap(false)
    detailText:SetTextColor(.933, .933, .933)
end

local function UpdateLayout(name, detail)
    local nextNameSize = settings.nameSize or defaults.nameSize
    local nextDetailSize = settings.priceSize or defaults.priceSize
    if name == shownName and detail == shownDetail and nextNameSize == nameSize and nextDetailSize == detailSize then
        return
    end
    if nextNameSize ~= nameSize then nameText:SetFont(nameFont, nextNameSize, nameFlags) end
    if nextDetailSize ~= detailSize then detailText:SetFont(detailFont, nextDetailSize, detailFlags) end
    nameSize, detailSize = nextNameSize, nextDetailSize
    shownName, shownDetail = name, detail
    nameText:SetText(name)
    detailText:SetText(detail)
    detailText:SetShown(detail ~= nil)
    local width = math.min(286, math.ceil(math.max(nameText:GetUnboundedStringWidth(),
        detail and detailText:GetUnboundedStringWidth() or 0)) + 2)
    nameText:SetWidth(width)
    detailText:SetWidth(width)
    underline:SetWidth(math.max(144, math.min(248, width + 34)))
    label:SetSize(math.max(148, width + 22), 33 + nameSize + (detail and (3 + detailSize) or 0))
end

local function HideLabel()
    if not anchor then return end
    label:Hide()
    label:ClearAllPoints()
    anchor, anchorUnit, activeGUID, pricedItem = nil, nil, nil, nil
end

local function ResolveNode()
    if expectedGUID == false then return end
    local guid = Text(Read(UnitGUID, unit))
    local plate = Read(C_NamePlate and C_NamePlate.GetNamePlateForUnit, unit)
    if type(plate) ~= "table" or (issecrettable and issecrettable(plate))
        or Read(plate.IsForbidden, plate) ~= false or Read(plate.IsVisible, plate) ~= true then return end
    local token = Text(Public(plate.namePlateUnitToken))
    if plate == removedPlate and (not token or token == removedUnit) then return end
    local plateGUID = token and token ~= unit and Text(Read(UnitGUID, token))
    if guid and plateGUID and guid ~= plateGUID then return end
    guid = guid or plateGUID or nil
    if expectedGUID and expectedGUID ~= guid then return end
    local objectID = guid and tonumber(guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
    if not objectID and (guid or Read(UnitIsGameObject, unit) ~= true) then return end

    local name = Text(Read(UnitName, unit))
    local node = addon.GetGatheringNode(objectID, name)
    if not node then return end
    if node.kind == "herb" and not settings.enabled then return end
    if node.kind == "ore" and not settings.oreEnabled then return end
    return plate, token, guid, node, name or node.name
end

local function RefreshLabel()
    local plate, token, guid, node, name = ResolveNode()
    if not plate then return false end
    if not label then CreateLabel() end
    if anchor ~= plate then
        HideLabel()
        if not pcall(label.SetPoint, label, "BOTTOM", plate, "TOP", 0, 5) then
            label:ClearAllPoints()
            return false
        end
    end
    anchor, anchorUnit, activeGUID = plate, token, guid
    expectedGUID = nil
    if settings.showRequiredSkill ~= false then
        name = ("%s (%d)"):format(name, node.requiredSkill)
    end
    local detail
    if settings.lowerText == "skill" then
        detail = SkillFor(node)
    else
        detail = PriceFor(node.itemID, settings.priceSize or defaults.priceSize)
    end
    UpdateLayout(name, detail)
    local color = DifficultyColor(node)
    if color then nameText:SetTextColor(unpack(color)) else nameText:SetTextColor(1, 1, 1) end
    local opacity = 1
    if Read(UnitIsInInteractRange, unit) == false then
        underline:SetVertexColor(.50, .50, .50, .48)
        glow:SetVertexColor(.32, .32, .32, .18)
        opacity = (settings.rangeOpacity or defaults.rangeOpacity) / 100
    else
        underline:SetVertexColor(node.red, node.green, node.blue, .95)
        glow:SetVertexColor(node.red, node.green, node.blue, .52)
    end
    nameText:SetAlpha(opacity)
    detailText:SetAlpha(opacity)
    label:Show()
    return true
end

local function ScheduleUpdate()
    elapsed, retries = updateInterval, 8
    driver:Show()
end

driver:SetScript("OnUpdate", function(self, delta)
    elapsed = elapsed + delta
    if elapsed < updateInterval then return end
    elapsed = 0
    if RefreshLabel() then return end
    HideLabel()
    retries = retries - 1
    if retries <= 0 then self:Hide() end
end)

local watchedCVars = {
    softtargetinteract = true, softtargeticongameobject = true,
    softtargetnameplateinteract = true, softtargeticoninteract = true,
}
local events = {
    "PLAYER_SOFT_INTERACT_CHANGED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED",
    "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "CVAR_UPDATE",
    "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL", "PLAYER_EQUIPMENT_CHANGED", "AUCTION_HOUSE_CLOSED", "ADDON_LOADED",
}

driver:SetScript("OnEvent", function(_, event, first, second)
    if event == "PLAYER_SOFT_INTERACT_CHANGED" then
        expectedGUID = Text(Public(second))
        if not expectedGUID and Text(Public(first)) and not (issecretvalue and issecretvalue(second)) then
            expectedGUID = false
        end
        if not expectedGUID or expectedGUID ~= activeGUID then HideLabel() end
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        if not anchorUnit or Public(first) ~= anchorUnit then return end
        removedPlate, removedUnit = anchor, anchorUnit
        HideLabel()
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        if Public(first) == removedUnit then removedPlate, removedUnit = nil, nil end
    elseif event == "PLAYER_ENTERING_WORLD" then
        expectedGUID, removedPlate, removedUnit = nil, nil, nil
        HideLabel()
        RefreshSkills()
    elseif event == "CVAR_UPDATE" then
        local key = Text(Public(first))
        if not key or not watchedCVars[key:lower()] then return end
        expectedGUID = nil
    elseif event == "SKILL_LINES_CHANGED" or event == "CHAT_MSG_SKILL" or event == "PLAYER_EQUIPMENT_CHANGED" then
        if not NeedsSkill() then return end
        RefreshSkills()
    elseif event == "AUCTION_HOUSE_CLOSED" or event == "ADDON_LOADED" then
        if event == "ADDON_LOADED" and Public(first) ~= "Auctionator" then return end
        pricedItem = nil
    end
    ScheduleUpdate()
end)
driver:Hide()

local function RefreshSettings()
    if not (settings.enabled or settings.oreEnabled) then
        driver:UnregisterAllEvents()
        driver:Hide()
        HideLabel()
        expectedGUID, removedPlate, removedUnit = nil, nil, nil
        return
    end
    for _, event in ipairs(events) do driver:RegisterEvent(event) end
    RefreshSkills()
    ScheduleUpdate()
end

local function LoadSettings()
    if type(GatheringNameplatesDB) == "table" then return GatheringNameplatesDB end
    local saved = {}
    local legacy = ForeverReadoutHerbSettings
    if type(legacy) == "table" then
        for key, default in pairs(defaults) do
            local value = legacy[key]
            if type(value) == type(default) then saved[key] = value end
        end
    end
    GatheringNameplatesDB = saved
    return saved
end

local function RegisterSettings()
    settings = LoadSettings()
    local category = Settings.RegisterVerticalLayoutCategory("Gathering Nameplates")
    local function Register(key, title)
        local default = defaults[key]
        local setting = Settings.RegisterAddOnSetting(category, "GATHERINGNAMEPLATES_" .. key,
            key, settings, type(default), title, default)
        setting:SetValueChangedCallback(RefreshSettings)
        return setting
    end
    Settings.CreateCheckbox(category, Register("enabled", "Show herb nameplates"),
        "Show a nameplate above the herb selected by WoW's Interact Key.")
    Settings.CreateCheckbox(category, Register("oreEnabled", "Show ore nameplates"),
        "Show a nameplate above the ore deposit selected by WoW's Interact Key.")
    Settings.CreateCheckbox(category, Register("difficultyColor", "Color by difficulty"),
        "Color herb names by Herbalism and ore names by Mining. Red means you lack the profession or skill. At your skill cap, gatherable nodes show white. Below the cap, orange, yellow, and green show decreasing skill-up chances, and gray means the node is trivial.")
    Settings.CreateCheckbox(category, Register("showRequiredSkill", "Show required skill"),
        "Show the required skill after the node name, for example Dreamfoil (270).")
    Settings.CreateDropdown(category, Register("lowerText", "Lower text"), function()
        local options = Settings.CreateControlTextContainer()
        options:Add("price", "Price")
        options:Add("skill", "Skill")
        return options:GetData()
    end, "Show Auctionator's price per item or your base skill and training cap.")
    local function Slider(key, title, min, max, step, suffix, tooltip)
        local options = Settings.CreateSliderOptions(min, max, step)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right,
            function(value) return ("%d%s"):format(value, suffix) end)
        Settings.CreateSlider(category, Register(key, title), options, tooltip)
    end
    Slider("nameSize", "Node name text size", 8, 24, 1, "", "Change the name size on herb and ore nameplates.")
    Slider("priceSize", "Lower text size", 8, 24, 1, "", "Change the size of the price or skill text.")
    Slider("rangeOpacity", "Out-of-range text opacity", 20, 100, 5, "%", "Dim the text when the node is out of Interact range.")
    Settings.RegisterAddOnCategory(category)
    RefreshSettings()
end

local startup = CreateFrame("Frame")
startup:RegisterEvent("PLAYER_LOGIN")
startup:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    RegisterSettings()
end)
