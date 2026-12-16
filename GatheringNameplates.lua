local addonName, addon = ...
local unit = "softinteract"
local skillLines = { herb = 182, ore = 186, fishing = 356 }
local professionNames = { herb = "Herbalism", ore = "Mining" }
local fishingBobberID = 35591
local fishingBobber = { kind = "fishing", name = "Fishing Bobber", red = .38, green = .75, blue = .88 }
local fishingSpells = { [7620] = true, [7731] = true, [7732] = true, [18248] = true,
    [131474] = true, [131476] = true }
local gatheringSpells = {
    [2366] = "herb", [2368] = "herb", [2369] = "herb", [2371] = "herb",
    [3570] = "herb", [11993] = "herb", [1235236] = "herb",
    [2575] = "ore", [2576] = "ore", [2577] = "ore", [2578] = "ore", [2579] = "ore",
    [3564] = "ore", [10248] = "ore", [1235230] = "ore",
}
local updateInterval = 0.1
local defaults = {
    enabled = true, oreEnabled = true, fishingEnabled = false, difficultyColor = true,
    herbCast = "both", oreCast = "both", fishingCast = "both",
    showRequiredSkill = true, showFishingSkill = true, lowerText = "smart", priceSource = "auto",
    nameSize = 14, priceSize = 11, rangeOpacity = 55,
}
local settings
local skills, professionsReadable, fishingSuffix
local anchor, anchorUnit, activeGUID, expectedGUID, removedPlate, removedUnit
local shownName, shownDetail, nameSize, detailSize
local pricedItem, pricedSize, pricedSource, priceLine
local driver = CreateFrame("Frame")
local label, nameText, detailText, underline, glow
local castFill, castEdge
local sentGather, activeGather
local castStartMS, castEndMS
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

local function CastDisplay(node, guid)
    local mode = settings[node.kind .. "Cast"]
    if mode == "off" then return end

    local reader
    if node.kind == "fishing" then
        reader = UnitChannelInfo
    elseif guid and activeGather and guid == activeGather.object then
        reader = UnitCastingInfo
    end
    if not reader then return end
    -- Both APIs return milliseconds in slots 4 and 5, but the spell ID differs.
    local ok, _, _, _, startMS, endMS, _, castID, channelSpell, castSpell = pcall(reader, "player")
    if not ok then return end
    if node.kind == "fishing" then
        if not fishingSpells[Public(channelSpell)] then return end
    elseif Public(castID) ~= activeGather.id or gatheringSpells[Public(castSpell)] ~= node.kind then
        return
    end
    startMS, endMS = Public(startMS), Public(endMS)
    if type(startMS) ~= "number" or type(endMS) ~= "number"
        or not (startMS >= 0 and endMS > startMS and endMS < math.huge) then return end

    local remaining = math.min(endMS - startMS, endMS - GetTime() * 1000)
    if remaining <= 0 then return end

    -- Only the bar needs frame updates. Without a timer the normal detail stays.
    if mode == "bar" then return startMS, endMS end
    local timer = ("%.1fs"):format(math.ceil(remaining / 100) / 10)
    if mode == "timer" then return nil, nil, timer end
    return startMS, endMS, timer
end

local function FishingSkillSuffix()
    local info = Read(C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID, skillLines.fishing)
    if type(info) ~= "table" or (issecrettable and issecrettable(info))
        or Public(info.isHeader) ~= false or Public(info.skillID) ~= skillLines.fishing then return "" end
    local rank, bonus = Public(info.rank), Public(info.modifier)
    if type(rank) ~= "number" or rank <= 0 or rank % 1 ~= 0 then return "" end
    if type(bonus) == "number" and bonus ~= 0 and bonus % 1 == 0 then
        return (" (%d %+d)"):format(rank, bonus)
    end
    return (" (%d)"):format(rank)
end

local function NeedsGatheringSkill()
    return (settings.enabled or settings.oreEnabled)
        and (settings.difficultyColor or settings.lowerText == "skill" or settings.lowerText == "smart")
end

local function RefreshSkills()
    skills, professionsReadable, fishingSuffix = {}, false, nil
    if not (NeedsGatheringSkill() and GetProfessions and GetProfessionInfo) then return end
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
                local skill = { rank = Public(base), cap = Public(cap) }
                if type(skill.rank) == "number" and not (issecretvalue and issecretvalue(bonus)) then
                    skill.effectiveRank = skill.rank + (type(bonus) == "number" and bonus or 0)
                end
                skills[line] = skill
            end
        end
    end
end

local function DifficultyColor(node)
    if not (settings.difficultyColor and node.requiredSkill) then return end
    local skill = skills[skillLines[node.kind]]
    if not skill then return professionsReadable and difficultyColors.red end
    local effectiveRank = skill.effectiveRank
    if not effectiveRank then return end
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

local function ReadPrice(api, ...)
    local price = Read(api, ...)
    if type(price) == "number" and price > 0 and price < math.huge then return price end
end

local function AuctionatorReader()
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    return api and api.GetAuctionPriceByItemID
end

local function TSMReader()
    return type(TSM_API) == "table" and TSM_API.GetCustomPriceValue
end

local function UnitPrice(itemID, source)
    if source ~= "tsm" then
        local price = ReadPrice(AuctionatorReader(), addonName, itemID)
        if price then return price end
    end
    if source ~= "auctionator" then
        return ReadPrice(TSMReader(), "DBMinBuyout", "i:" .. itemID)
    end
end

local function PriceFor(itemID, fontSize)
    local source = settings.priceSource
    if itemID == pricedItem and fontSize == pricedSize and source == pricedSource then return priceLine end
    pricedItem, pricedSize, pricedSource, priceLine = itemID, fontSize, source, nil
    local unitPrice = UnitPrice(itemID, source)
    if not unitPrice then return end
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

local function GatheringDetail(node)
    local mode = settings.lowerText
    if mode == "skill" then return SkillFor(node) end
    if mode == "smart" and node.requiredSkill then
        local skill = skills[skillLines[node.kind]]
        if not skill and professionsReadable then
            return professionNames[node.kind] .. " not learned"
        end
        if skill and skill.effectiveRank and skill.effectiveRank < node.requiredSkill then
            return ("%d skill needed"):format(node.requiredSkill - skill.effectiveRank)
        end
    end
    local price = node.itemID and PriceFor(node.itemID, settings.priceSize or defaults.priceSize)
    if price or mode ~= "smart" then return price end
    return SkillFor(node)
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

    castFill = label:CreateTexture(nil, "ARTWORK")
    castFill:SetTexture(texture)
    castFill:SetPoint("BOTTOMLEFT", underline, "BOTTOMLEFT")
    castFill:SetHeight(10)
    castFill:Hide()

    -- Sample the bright center so the tip stays visible at both tapered ends.
    castEdge = label:CreateTexture(nil, "ARTWORK", nil, 1)
    castEdge:SetTexture(texture)
    castEdge:SetTexCoord(.48, .52, 0, .25)
    castEdge:SetPoint("BOTTOMRIGHT", castFill, "BOTTOMRIGHT")
    castEdge:SetGradient("HORIZONTAL", CreateColor(1, 1, 1, 0), CreateColor(1, 1, 1, 1))
    castEdge:SetHeight(10)
    castEdge:Hide()

    detailText = label:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    font, _, flags = detailText:GetFont()
    detailFont, detailFlags = font, flags
    detailText:SetPoint("TOP", underline, "BOTTOM", 0, -3)
    detailText:SetWordWrap(false)
    detailText:SetTextColor(.933, .933, .933)
end

local function UpdateLayout(name, detail, isBobber)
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
    local width = math.ceil(math.max(nameText:GetUnboundedStringWidth(),
        detail and detailText:GetUnboundedStringWidth() or 0)) + 2
    if not isBobber then width = math.min(286, width) end
    nameText:SetWidth(width)
    detailText:SetWidth(width)
    underline:SetWidth(math.max(144, math.min(248, width + 34)))
    label:SetSize(math.max(148, width + 22), 33 + nameSize + (detail and (3 + detailSize) or 0))
end

local function UpdateCastFill()
    local progress = castStartMS and (GetTime() * 1000 - castStartMS) / (castEndMS - castStartMS)
    if not progress or progress <= 0 or progress >= 1 then
        castFill:Hide()
        castEdge:Hide()
        return
    end

    local width = underline:GetWidth() * progress
    castFill:SetWidth(width)
    castFill:SetTexCoord(0, progress, 0, .25)
    castFill:Show()
    castEdge:SetWidth(math.min(6, width))
    castEdge:Show()
end

local function HideLabel()
    if not anchor then return end
    label:Hide()
    label:ClearAllPoints()
    anchor, anchorUnit, activeGUID, pricedItem = nil, nil, nil, nil
    castStartMS, castEndMS = nil, nil
end

local function ResolveNode()
    if expectedGUID == false then return end
    local guid = Text(Read(UnitGUID, unit))
    local plate = Read(C_NamePlate and C_NamePlate.GetNamePlateForUnit, unit)
    if type(plate) ~= "table" or (issecrettable and issecrettable(plate))
        or Read(plate.IsForbidden, plate) ~= false or Read(plate.IsVisible, plate) ~= true then return end
    local token = Text(Public(plate.namePlateUnitToken)) or Text(Read(plate.GetUnit, plate))
    if plate == removedPlate and (not token or token == removedUnit) then return end
    local plateGUID = token and token ~= unit and Text(Read(UnitGUID, token))
    if guid and plateGUID and guid ~= plateGUID then return end
    guid = guid or plateGUID or nil
    if expectedGUID and expectedGUID ~= guid then return end
    local objectID = guid and tonumber(guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
    if not objectID and (guid or Read(UnitIsGameObject, unit) ~= true) then return end

    local name = Text(Read(UnitName, unit))
    local node = objectID == fishingBobberID and fishingBobber or addon.GetGatheringNode(objectID, name)
    if not node then return end
    if node.kind == "herb" and not settings.enabled then return end
    if node.kind == "ore" and not settings.oreEnabled then return end
    if node.kind == "fishing" and not settings.fishingEnabled then return end
    return plate, token, guid, node, name or node.name
end

local function GatherAttempt(castID, spellID, target)
    local kind = gatheringSpells[Public(spellID)]
    castID = Text(Public(castID))
    if not kind or not castID then return end

    -- Keep even a rejected ID so START cannot move the cast to another plate.
    local cast = { id = castID }
    local _, _, guid, node, name = ResolveNode()
    target = Text(Public(target))
    if guid and node.kind == kind and (not target or target == name) then cast.object = guid end
    return cast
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
    local isBobber = node.kind == "fishing"
    if isBobber and settings.showFishingSkill then
        -- Refresh on a new bobber or skill change, independent of the countdown.
        if activeGUID ~= guid or not fishingSuffix then fishingSuffix = FishingSkillSuffix() end
        name = name .. fishingSuffix
    elseif node.requiredSkill and settings.showRequiredSkill ~= false then
        name = ("%s (%d)"):format(name, node.requiredSkill)
    end
    anchor, anchorUnit, activeGUID = plate, token, guid
    expectedGUID = nil
    local detail
    castStartMS, castEndMS, detail = CastDisplay(node, guid)
    if not detail and not isBobber then detail = GatheringDetail(node) end
    UpdateLayout(name, detail, isBobber)
    local color = DifficultyColor(node)
    if color then nameText:SetTextColor(unpack(color)) else nameText:SetTextColor(1, 1, 1) end
    local inRange = Read(UnitIsInInteractRange, unit) ~= false
    local opacity = 1
    if not inRange then
        underline:SetVertexColor(.50, .50, .50, castStartMS and .20 or .48)
        glow:SetVertexColor(.32, .32, .32, castStartMS and .07 or .18)
        opacity = (settings.rangeOpacity or defaults.rangeOpacity) / 100
    else
        underline:SetVertexColor(node.red, node.green, node.blue, castStartMS and .32 or .95)
        glow:SetVertexColor(node.red, node.green, node.blue, castStartMS and .12 or .52)
    end
    nameText:SetAlpha(opacity)
    detailText:SetAlpha(opacity)
    if castStartMS then
        if inRange then
            castFill:SetVertexColor(.48, .86, 1, 1)
        else
            castFill:SetVertexColor(.68, .68, .68, .66)
        end
        castEdge:SetAlpha(inRange and 1 or .55)
    end
    UpdateCastFill()
    label:Show()
    return true
end

local function ScheduleUpdate()
    elapsed, retries = updateInterval, 8
    driver:Show()
end

driver:SetScript("OnUpdate", function(self, delta)
    elapsed = elapsed + delta
    if elapsed < updateInterval then
        -- Move the fill between checks of the object and the cast.
        if castStartMS then UpdateCastFill() end
        return
    end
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

local castEvents = {
    UNIT_SPELLCAST_SENT = true, UNIT_SPELLCAST_START = true, UNIT_SPELLCAST_STOP = true,
    UNIT_SPELLCAST_INTERRUPTED = true, UNIT_SPELLCAST_FAILED = true, UNIT_SPELLCAST_FAILED_QUIET = true,
    UNIT_SPELLCAST_SUCCEEDED = true,
}

driver:SetScript("OnEvent", function(_, event, first, second, third, fourth)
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
        sentGather, activeGather = nil, nil
        HideLabel()
        RefreshSkills()
    elseif event == "CVAR_UPDATE" then
        local key = Text(Public(first))
        if not key or not watchedCVars[key:lower()] then return end
        expectedGUID = nil
    elseif event == "SKILL_LINES_CHANGED" or event == "CHAT_MSG_SKILL" or event == "PLAYER_EQUIPMENT_CHANGED" then
        if not NeedsGatheringSkill() and not (settings.fishingEnabled and settings.showFishingSkill) then return end
        RefreshSkills()
    elseif event == "AUCTION_HOUSE_CLOSED" or event == "ADDON_LOADED" then
        if event == "ADDON_LOADED" then
            local name = Public(first)
            if name ~= "Auctionator" and name ~= "TradeSkillMaster" and name ~= "TradeSkillMaster_AppHelper" then return end
        end
        pricedItem = nil
    elseif castEvents[event] then
        if Public(first) ~= "player" then return end
        if event == "UNIT_SPELLCAST_SENT" then
            -- A second Interact press can fail while the first cast continues.
            sentGather = GatherAttempt(third, fourth, second)
            return
        elseif event == "UNIT_SPELLCAST_START" then
            local castID = Public(second)
            if activeGather and activeGather.id == castID then return end
            activeGather = sentGather and sentGather.id == castID and sentGather or GatherAttempt(second, third)
            sentGather = nil
            if not activeGather or not activeGather.object then return end
        elseif activeGather and Public(second) == activeGather.id then
            activeGather = nil
        else
            return
        end
    end
    ScheduleUpdate()
end)
driver:Hide()

local function RefreshSettings()
    if not (settings.enabled or settings.oreEnabled or settings.fishingEnabled) then
        driver:UnregisterAllEvents()
        driver:Hide()
        HideLabel()
        expectedGUID, removedPlate, removedUnit = nil, nil, nil
        sentGather, activeGather = nil, nil
        return
    end
    for _, event in ipairs(events) do driver:RegisterEvent(event) end
    if settings.enabled or settings.oreEnabled then
        for event in pairs(castEvents) do driver:RegisterUnitEvent(event, "player") end
    else
        for event in pairs(castEvents) do driver:UnregisterEvent(event) end
        sentGather, activeGather = nil, nil
    end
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
    local function CastOptions()
        local options = Settings.CreateControlTextContainer()
        options:Add("both", "Both")
        options:Add("bar", "Bar only")
        options:Add("timer", "Timer only")
        options:Add("off", "Off")
        return options:GetData()
    end
    local function Nameplate(key, title, tooltip, kind, castTitle)
        local enabled = Register(key, title)
        local parent = Settings.CreateCheckbox(category, enabled, tooltip)
        local function IsEnabled() return enabled:GetValue() end
        if kind == "fishing" then
            local skill = Settings.CreateCheckbox(category, Register("showFishingSkill", "Show fishing skill"),
                "Show your Fishing rank and bonus beside the bobber name, for example Fishing Bobber (24 +3).")
            skill:SetParentInitializer(parent, IsEnabled)
        end
        local cast = Settings.CreateDropdown(category, Register(kind .. "Cast", castTitle), CastOptions,
            "The bar fills the underline. The timer shows seconds remaining in the lower row. Off keeps the normal nameplate.")
        cast:SetParentInitializer(parent, IsEnabled)
    end
    Nameplate("enabled", "Show herb nameplates",
        "Show a nameplate above the herb selected by WoW's Interact Key.", "herb", "Herb cast display")
    Nameplate("oreEnabled", "Show ore nameplates",
        "Show a nameplate above the ore deposit selected by WoW's Interact Key.", "ore", "Ore cast display")
    Nameplate("fishingEnabled", "Show fishing bobber nameplate",
        "Show a label above the bobber selected by WoW's Interact Key.", "fishing", "Fishing cast display")
    Settings.CreateCheckbox(category, Register("difficultyColor", "Color by difficulty"),
        "Color herb names by Herbalism and ore names by Mining. Red means you lack the profession or skill. At your skill cap, gatherable nodes show white. Below the cap, orange, yellow, and green show decreasing skill-up chances, and gray means the node is trivial.")
    Settings.CreateCheckbox(category, Register("showRequiredSkill", "Show required skill"),
        "Show the required skill after the node name, for example Dreamfoil (270).")
    Settings.CreateDropdown(category, Register("lowerText", "Lower text"), function()
        local options = Settings.CreateControlTextContainer()
        options:Add("price", "Price")
        options:Add("skill", "Skill")
        options:Add("smart", "Smart Text")
        return options:GetData()
    end, "Price shows the price per item. Skill shows your base rank and training cap. Smart Text shows the profession or skill points you need. When you can gather, it shows the price or, if unavailable, your skill.")
    local priceSource = Settings.CreateDropdown(category, Register("priceSource", "Price source"), function()
        local options = Settings.CreateControlTextContainer()
        local function AddSource(key, name, reader)
            local available = type(reader) == "function"
            -- Blizzard highlights a saved selection even when its menu entry is disabled.
            local label = available and name or DISABLED_FONT_COLOR:WrapTextInColorCode(name)
            options:Add(key, label).unavailable = not available
        end
        options:Add("auto", "Auto")
        AddSource("auctionator", "Auctionator", AuctionatorReader())
        AddSource("tsm", "TradeSkillMaster", TSMReader())
        return options:GetData()
    end, "Auto checks Auctionator first, then TradeSkillMaster's last recorded minimum buyout (DBMinBuyout). Choose an addon to use only its prices for Price and Smart Text. Install and enable a grayed-out addon to use it.")
    priceSource.customOptionHandler = function(root)
        for _, entry in root:EnumerateElementDescriptions() do
            if entry:GetData().unavailable then entry:SetEnabled(false) end
        end
    end
    local function Slider(key, title, min, max, step, suffix, tooltip)
        local options = Settings.CreateSliderOptions(min, max, step)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right,
            function(value) return ("%d%s"):format(value, suffix) end)
        Settings.CreateSlider(category, Register(key, title), options, tooltip)
    end
    Slider("nameSize", "Node name text size", 8, 24, 1, "", "Change the name size on herb and ore nameplates.")
    Slider("priceSize", "Lower text size", 8, 24, 1, "", "Change the size of the price, skill or cast timer.")
    Slider("rangeOpacity", "Out-of-range text opacity", 20, 100, 5, "%", "Dim the text when the node is out of Interact range.")
    Settings.RegisterAddOnCategory(category)
    RefreshSettings()

    EventUtil.ContinueOnAddOnLoaded("Blizzard_Minimap", function()
        if not AddonCompartmentFrame or not AddonCompartmentFrame.RegisterAddon then return end
        AddonCompartmentFrame:RegisterAddon({
            text = category:GetName(),
            icon = C_AddOns.GetAddOnMetadata(addonName, "IconTexture"),
            func = function() Settings.OpenToCategory(category:GetID()) end,
        })
    end)
end

local startup = CreateFrame("Frame")
startup:RegisterEvent("PLAYER_LOGIN")
startup:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    RegisterSettings()
end)
