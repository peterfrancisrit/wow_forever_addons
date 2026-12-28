local history = C_LootHistory
local states = Enum.EncounterLootDropRollState
local choices = {
    [states.NeedMainSpec] = "Need", [states.NeedOffSpec] = "Need",
    [states.Greed] = "Greed", [states.Pass] = "Pass", [states.NoRoll] = "Waiting",
    [states.Transmog] = "Transmog",
}

-- Recipe subclass -> name, comparison statistic, current local skill line.
local recipes = {
    [1] = { "Leatherworking", 1536, 165 }, [2] = { "Tailoring", 1542, 197 },
    [3] = { "Engineering", 1544, 202 }, [4] = { "Blacksmithing", 1532, 164 },
    [5] = { "Cooking", 1524, 185 }, [6] = { "Alchemy", 1527, 171 },
    [7] = { "First Aid", 281, 129 }, [8] = { "Enchanting", 1535, 333 },
    [9] = { "Fishing", 1519, 356 },
}

-- Compare only slots with an unambiguous single replacement.
local slots = {
    INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3,
    INVTYPE_CHEST = 5, INVTYPE_ROBE = 5, INVTYPE_WAIST = 6, INVTYPE_LEGS = 7,
    INVTYPE_FEET = 8, INVTYPE_WRIST = 9, INVTYPE_HAND = 10, INVTYPE_CLOAK = 15,
}
local armorLimit = {
    MAGE = 1, PRIEST = 1, WARLOCK = 1, DRUID = 2, ROGUE = 2,
    HUNTER = 3, SHAMAN = 3, PALADIN = 4, WARRIOR = 4,
}

local function readable(value, kind)
    if issecretvalue(value) or type(value) ~= kind then return false end
    return kind ~= "table" or canaccesstable(value)
end

local panel = CreateFrame("Frame", nil, UIParent)
panel:SetPoint("RIGHT", UIParent, "RIGHT", -48, -45)
panel:SetSize(430, 222)
panel:EnableMouse(true)
panel:SetMovable(true)
panel:SetClampedToScreen(true)
panel:RegisterForDrag("LeftButton")
panel:SetScript("OnDragStart", panel.StartMoving)
panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
panel:Hide()

local background = panel:CreateTexture(nil, "BACKGROUND")
background:SetAllPoints()
background:SetColorTexture(0.035, 0.035, 0.055, 0.94)

local function label(parent, x, y, width, font)
    local field = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    field:SetPoint("TOPLEFT", x, y)
    field:SetWidth(width)
    field:SetJustifyH("LEFT")
    field:SetWordWrap(false)
    return field
end

label(panel, 10, -10, 230, "GameFontNormal"):SetText("Loot Roll Check")
local status = label(panel, 10, -49, 410)
local pageText = label(panel, 10, -204, 390, "GameFontDisableSmall")
local itemButton = CreateFrame("Button", nil, panel)
itemButton:SetPoint("TOPLEFT", 10, -28)
itemButton:SetSize(400, 18)
local itemText = label(itemButton, 0, -2, 400, "GameFontHighlight")

local function showTooltip(owner, link, note)
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    if link then GameTooltip:SetHyperlink(link) end
    if note then GameTooltip:AddLine(note, 1, 1, 1, true) end
    GameTooltip:Show()
end

local rows = {}
for index = 1, 5 do
    local row = CreateFrame("Frame", nil, panel)
    row:SetPoint("TOPLEFT", 10, -69 - (index - 1) * 25)
    row:SetSize(410, 23)
    row:EnableMouse(true)
    row.name = label(row, 0, -4, 119)
    row.choice = label(row, 123, -4, 103)
    row.check = label(row, 229, -4, 181)
    row:SetScript("OnEnter", function(self)
        if self.link or self.note then showTooltip(self, self.link, self.note) end
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[index] = row
end

local drops, byKey, units, requestedItems = {}, {}, {}, {}
local selected, page = 1, 1
local pending, nextInspect = nil, 0
local changingComparison = false

local function updateRoster()
    units = {}
    local function add(unit)
        local guid = UnitGUID(unit)
        if readable(guid, "string") then units[guid] = unit end
    end
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do add("raid" .. i) end
    else
        for i = 1, GetNumSubgroupMembers() do add("party" .. i) end
    end
    add("player")
end

local function itemInfo(link)
    local name, _, _, level, _, _, _, _, location, _, _, class, subclass, bind = C_Item.GetItemInfo(link)
    if not readable(name, "string") then
        local id = C_Item.GetItemInfoInstant(link)
        if readable(id, "number") and not requestedItems[id] then
            requestedItems[id] = true
            C_Item.RequestLoadItemDataByID(id)
        end
        return
    end
    return name, level, location, class, subclass, bind
end

local function readGear(unit, slot)
    local link = GetInventoryItemLink(unit, slot)
    if readable(link, "string") then return link end
end

local function checkNeed(drop, roll, level, location, class, subclass, slot, recipe)
    local guid = roll.playerGUID
    local unit = readable(guid, "string") and units[guid]
    local reading = readable(guid, "string") and drop.checks[guid]
    if class == nil then return "Unknown", "Item data is unavailable." end
    if class == Enum.ItemClass.Recipe then
        if not recipe then return "Unknown recipe type" end
        local name, _, skillLine = unpack(recipe)
        if unit == "player" then
            local skill = C_SkillInfo.GetSkillLineInfoByID(skillLine)
            if readable(skill, "table") and readable(skill.rank, "number") and skill.rank > 0 then
                return name .. " " .. skill.rank, "Current skill. The item tooltip shows the recipe requirements."
            end
        elseif reading and reading.skill then
            return name .. " recorded: " .. reading.skill,
                "Highest recorded skill. Current profession and recipe knowledge are unconfirmed."
        end
        return name .. " unverified", "The required profession is known. Current skill and recipe knowledge are unconfirmed."
    end

    local token = roll.playerClass
    local limit = readable(token, "string") and armorLimit[token]
    if class == Enum.ItemClass.Armor and limit and readable(subclass, "number")
        and subclass > limit and subclass <= 4 then
        return "Should've Greeded", "This armor type is above the maximum this class can equip."
    end
    if not slot then
        if location and location ~= "" then return "Manual gear check", "This slot or item effect needs a manual comparison." end
        return "No equipment comparison"
    end
    local worn = unit == "player" and readGear(unit, slot) or (reading and reading.link)
    if not worn then return "Gear unknown", "No readable equipped item for this slot." end
    local wornName, wornLevel = itemInfo(worn)
    if not readable(wornLevel, "number") or not readable(level, "number") then
        return "Gear loading", nil, worn
    end
    local difference = level - wornLevel
    local text = difference == 0 and "Same item level" or ("Item level %+.0f"):format(difference)
    return text, ("Equipped when checked: %s (%d). Item level alone cannot establish an upgrade."):format(wornName, wornLevel), worn
end

local function stash(encounter, info)
    if not readable(info, "table") or not readable(info.lootListKey, "number") then return end
    local key = encounter .. ":" .. info.lootListKey
    local drop = byKey[key]
    if not drop then
        drop = { checks = {} }
        byKey[key] = drop
        drops[#drops + 1] = drop
    end
    drop.info = info
end

local function readEncounter(encounter)
    if not readable(encounter, "number") then return end
    local items = history.GetSortedDropsForEncounter(encounter)
    if not readable(items, "table") then return end
    for _, info in ipairs(items) do stash(encounter, info) end
end

local function render()
    local drop = drops[selected]
    local info = drop and drop.info
    local link = info and readable(info.itemHyperlink, "string") and info.itemHyperlink
    local name, level, location, class, subclass, bind
    if link then name, level, location, class, subclass, bind = itemInfo(link) end
    local recipe = class == Enum.ItemClass.Recipe and recipes[subclass] or nil
    local slot = slots[location]
    drop = drop or {}
    drop.recipe, drop.slot = recipe, slot
    itemButton.link = link
    itemText:SetText(name or link or "No group loot rolls yet")
    local winner = info and info.winner
    local winnerName = readable(winner, "table") and winner.playerName
    local binding = bind == Enum.ItemBind.OnEquip and "BoE" or bind == Enum.ItemBind.OnAcquire and "BoP"
    local details = {}
    if binding then details[#details + 1] = binding end
    if recipe then details[#details + 1] = recipe[1] .. " recipe" end
    if readable(winnerName, "string") then
        details[#details + 1] = "Winner: " .. winnerName
    elseif info and not issecretvalue(info.allPassed) and info.allPassed then
        details[#details + 1] = "All passed"
    end
    local rolls = info and info.rollInfos
    if not readable(rolls, "table") then rolls = {} end
    local maxPage = math.max(1, math.ceil(#rolls / #rows))
    page = math.min(page, maxPage)
    for index, row in ipairs(rows) do
        local roll = rolls[(page - 1) * #rows + index]
        row.link, row.note = nil, nil
        if readable(roll, "table") then
            local player, state, number = roll.playerName, roll.state, roll.roll
            local choice = readable(state, "number") and choices[state] or "Unknown"
            row.name:SetText(readable(player, "string") and player or "Unknown player")
            row.choice:SetText(choice .. (readable(number, "number") and " (" .. number .. ")" or ""))
            local result
            if choice == "Need" then
                result, row.note, row.link = checkNeed(drop, roll, level, location, class, subclass, slot, recipe)
            end
            row.check:SetText(result or "")
            row:Show()
        else
            row:Hide()
        end
    end
    status:SetText(table.concat(details, "  |  "))
    pageText:SetText(("Item %d/%d    Players %d/%d (mouse wheel)"):format(drop.info and selected or 0, #drops, page, maxPage))
    return drop.info and drop, rolls, maxPage
end

local function changeItem(direction)
    selected = math.max(1, math.min(#drops, selected + direction))
    page = 1
    render()
end

local function button(text, x, action)
    local control = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    control:SetPoint("TOPRIGHT", x, -5)
    control:SetSize(34, 20)
    control:SetText(text)
    control:SetScript("OnClick", action)
end
button("<", -85, function() changeItem(-1) end)
button(">", -47, function() changeItem(1) end)
button("X", -9, function() panel:Hide() end)
itemButton:SetScript("OnEnter", function(self)
    if self.link then showTooltip(self, self.link) end
end)
itemButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
panel:EnableMouseWheel(true)
panel:SetScript("OnMouseWheel", function(_, delta)
    local _, _, maxPage = render()
    page = math.max(1, math.min(maxPage, page - delta))
    render()
end)

local function comparisonOpen()
    return AchievementFrameComparison and AchievementFrameComparison:IsVisible()
end

if SetAchievementComparisonUnit and ClearAchievementComparisonUnit then
    local function comparisonChanged()
        if not changingComparison and pending and pending.recipe then pending = nil end
    end
    hooksecurefunc("SetAchievementComparisonUnit", comparisonChanged)
    hooksecurefunc("ClearAchievementComparisonUnit", comparisonChanged)
end

local function inspectSelected()
    if not panel:IsShown() then return end
    local now = GetTime()
    if pending and now >= pending.expires then pending = nil end
    if pending or now < nextInspect or InCombatLockdown() or (InspectFrame and InspectFrame:IsShown()) then return end
    local drop = drops[selected]
    if not drop or (not drop.recipe and not drop.slot) then return end
    local rolls = drop.info.rollInfos
    if not readable(rolls, "table") then return end
    for _, roll in ipairs(rolls) do
        if readable(roll, "table") and readable(roll.state, "number") and choices[roll.state] == "Need"
            and readable(roll.playerGUID, "string") then
            local guid = roll.playerGUID
            local unit = units[guid]
            local canInspect = unit and unit ~= "player" and CanInspect(unit)
            local inRange = unit and CheckInteractDistance(unit, 1)
            local reading = drop.checks[guid]
            local mayRetry = not reading or (not reading.link and not reading.skill
                and reading.attempts < 2 and now >= reading.retryAt)
            if mayRetry and not issecretvalue(canInspect) and canInspect
                and not issecretvalue(inRange) and inRange then
                local recipe = drop.recipe
                if recipe and (comparisonOpen() or not SetAchievementComparisonUnit
                    or not GetComparisonStatistic or not ClearAchievementComparisonUnit) then return end
                drop.checks[guid] = { attempts = reading and reading.attempts + 1 or 1, retryAt = now + 10 }
                pending = { drop = drop, guid = guid, recipe = recipe, slot = drop.slot, expires = now + 8 }
                nextInspect = now + (recipe and 5 or 2)
                if recipe then
                    changingComparison = true
                    local cleared = pcall(ClearAchievementComparisonUnit)
                    local ok, accepted
                    if cleared then ok, accepted = pcall(SetAchievementComparisonUnit, unit) end
                    changingComparison = false
                    if not ok or issecretvalue(accepted) or accepted == false then pending = nil end
                elseif not pcall(NotifyInspect, unit) then
                    pending = nil
                end
                return
            end
        end
    end
end

local ticker
panel:SetScript("OnShow", function()
    ticker = C_Timer.NewTicker(1, inspectSelected)
end)
panel:SetScript("OnHide", function()
    if ticker then ticker:Cancel(); ticker = nil end
end)

local function receiveInspection(event, guid)
    if not pending or not readable(guid, "string") or guid ~= pending.guid then return end
    local request = pending
    if (event == "INSPECT_ACHIEVEMENT_READY") ~= (request.recipe ~= nil) then return end
    pending = nil
    local unit = units[guid]
    local current = unit and UnitGUID(unit)
    if not readable(current, "string") or current ~= guid or InCombatLockdown() then return end
    local reading = request.drop.checks[guid]
    if request.recipe then
        if comparisonOpen() then return end
        local ok, value = pcall(GetComparisonStatistic, request.recipe[2])
        if ok and readable(value, "string") then value = tonumber(value) end
        if ok and readable(value, "number") and value > 0 then reading.skill = value end
    else
        reading.link = readGear(unit, request.slot)
    end
    if panel:IsShown() then render() end
end

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "LOOT_HISTORY_CLEAR_HISTORY",
    "LOOT_HISTORY_UPDATE_ENCOUNTER", "LOOT_HISTORY_UPDATE_DROP", "INSPECT_READY",
    "INSPECT_ACHIEVEMENT_READY", "ITEM_DATA_LOAD_RESULT", "UNIT_INVENTORY_CHANGED",
}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event, first, second)
    if event == "INSPECT_READY" or event == "INSPECT_ACHIEVEMENT_READY" then
        receiveInspection(event, first)
        return
    end
    local previousCount = #drops
    if event == "PLAYER_ENTERING_WORLD" then
        updateRoster()
        local encounters = history.GetAllEncounterInfos()
        if readable(encounters, "table") then
            for _, encounter in ipairs(encounters) do
                if readable(encounter, "table") then readEncounter(encounter.encounterID) end
            end
        end
    elseif event == "GROUP_ROSTER_UPDATE" then
        updateRoster()
    elseif event == "LOOT_HISTORY_CLEAR_HISTORY" then
        drops, byKey, requestedItems = {}, {}, {}
        selected, page, pending = 1, 1, nil
        panel:Hide()
    elseif event == "LOOT_HISTORY_UPDATE_ENCOUNTER" then
        readEncounter(first)
    elseif event == "LOOT_HISTORY_UPDATE_DROP" and readable(first, "number") and readable(second, "number") then
        stash(first, history.GetSortedInfoForDrop(first, second))
    elseif event == "UNIT_INVENTORY_CHANGED" and (not readable(first, "string") or first ~= "player") then
        return
    end
    if #drops > previousCount then
        if selected == previousCount or not panel:IsShown() then selected, page = #drops, 1 end
        panel:Show()
    end
    if panel:IsShown() then render() end
end)

SLASH_LOOTROLLCHECK1 = "/lrc"
SlashCmdList.LOOTROLLCHECK = function()
    panel:SetShown(not panel:IsShown())
    if panel:IsShown() then render() end
end
