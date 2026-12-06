local _, class = UnitClass("player")
if class ~= "PRIEST" then return end

local panel = CreateFrame("Frame", nil, UIParent)
panel:SetPoint("RIGHT", UIParent, "RIGHT", -48, 80)
panel:SetWidth(258)
panel:Hide()

local background = panel:CreateTexture(nil, "BACKGROUND")
background:SetAllPoints()
background:SetColorTexture(0.035, 0.035, 0.055, 0.88)

local scale = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
scale:SetPoint("BOTTOMRIGHT", -8, 5)
scale:SetText("Full bar = max health")

local function createRow(unit, red, green, blue)
    local row = CreateFrame("Frame", nil, panel)
    row.unit = unit
    row:SetSize(242, 30)
    row:Hide()

    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.name:SetPoint("LEFT")
    row.name:SetWidth(90)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    row.label = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.label:SetPoint("TOPLEFT", 98, 0)
    row.label:SetPoint("TOPRIGHT")
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)

    row.bar = CreateFrame("StatusBar", nil, row)
    row.bar:SetPoint("BOTTOMLEFT", 98, 0)
    row.bar:SetPoint("BOTTOMRIGHT")
    row.bar:SetHeight(15)
    row.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    row.bar:SetStatusBarColor(red, green, blue)
    local track = row.bar:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    track:SetColorTexture(0.15, 0.15, 0.19, 1)

    row.amount = row.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.amount:SetPoint("CENTER")
    return row
end

local priest = createRow("player", 0.75, 0.56, 0.2)
local tank = createRow("focus", 0.26, 0.55, 0.78)
local rows = { priest, tank }

local function showRow(row, shown)
    if row:IsShown() == shown then return end
    row:SetShown(shown)
    local offset = 6
    for _, item in ipairs(rows) do
        if item:IsShown() then
            item:ClearAllPoints()
            item:SetPoint("TOPLEFT", panel, "TOPLEFT", 8, -offset)
            offset = offset + 35
        end
    end
    panel:SetHeight(offset + 14)
    panel:SetShown(offset > 6)
end

local function isTankFocus()
    if not UnitExists("focus") or not UnitIsPlayer("focus") or not UnitIsFriend("player", "focus") then
        return false
    end
    if not (UnitInParty("focus") or UnitPlayerOrPetInRaid("focus")) then return false end
    if not C_Secrets.CanCompareUnitTokens("focus", "player") then return false end
    local isSelf = UnitIsUnit("focus", "player")
    return not issecretvalue(isSelf) and isSelf == false
end

local function readableTable(value)
    return not issecretvalue(value) and type(value) == "table" and canaccesstable(value)
end

-- Each Forever rank uses its first spell effect for school damage absorption.
local shieldRanks = {
    [17] = true, [592] = true, [600] = true, [3747] = true, [6065] = true,
    [6066] = true, [10898] = true, [10899] = true, [10900] = true, [10901] = true,
}

local function readAbsorb(unit)
    local spellName = C_Spell.GetSpellName(17)
    if spellName and not C_Secrets.ShouldSpellAuraBeSecret(spellName) then
        local aura = C_UnitAuras.GetAuraDataBySpellName(unit, spellName, "HELPFUL|PLAYER")
        if not issecretvalue(aura) and aura == nil and not C_Secrets.ShouldAurasBeSecret() then
            return nil, "absent"
        end
        if readableTable(aura) and not issecretvalue(aura.spellId) and shieldRanks[aura.spellId]
            and not issecretvalue(aura.sourceUnit) and aura.sourceUnit == "player"
            and readableTable(aura.points) then
            local remaining = aura.points[1]
            if not issecretvalue(remaining) and type(remaining) == "number" and remaining > 0 then
                return remaining, spellName
            end
        end
    end

    local total = UnitGetTotalAbsorbs(unit)
    if not issecretvalue(total) then
        if total == nil then return nil, "unavailable" end
        if total == 0 then return nil, "absent" end
    end
    return total, "Total absorb"
end

local function refresh(row)
    local unit = row.unit
    if row == tank and not isTankFocus() then
        row.observable = nil
        showRow(row, false)
        return
    end
    local observable = UnitIsConnected(unit) and UnitIsVisible(unit)
    row.observable = observable
    local amount, label
    if observable then
        amount, label = readAbsorb(unit)
        if label == "absent" then
            showRow(row, false)
            return
        end
    end

    local name = UnitName(unit)
    if not issecretvalue(name) and not name then name = row == priest and "Priest" or "Tank" end
    row.name:SetText(name)
    if observable and label ~= "unavailable" then
        local maximum = UnitHealthMax(unit)
        row.label:SetText(label)
        if issecretvalue(maximum) or (maximum and maximum > 0) then
            row.bar:SetMinMaxValues(0, maximum)
            row.bar:SetValue(amount)
            row.amount:SetFormattedText("%d", amount)
        else
            row.bar:SetValue(0)
            row.amount:SetFormattedText("%d (no scale)", amount)
        end
    else
        row.label:SetText("Shield unavailable")
        row.bar:SetValue(0)
        row.amount:SetText("—")
    end
    showRow(row, true)
end

-- Each listener already knows its unit, even if an event payload is restricted.
for _, row in ipairs(rows) do
    for _, event in ipairs({ "UNIT_AURA", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_MAXHEALTH",
        "UNIT_NAME_UPDATE", "UNIT_CONNECTION", "UNIT_PHASE", "UNIT_FLAGS" }) do
        row:RegisterUnitEvent(event, row.unit)
    end
    row:SetScript("OnEvent", refresh)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")
events:RegisterEvent("PLAYER_FOCUS_CHANGED")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" or event == "ADDON_RESTRICTION_STATE_CHANGED" then
        refresh(priest)
    end
    refresh(tank)
end)

-- Crossing the visible range need not change an aura. Only poll visibility,
-- then read the shields once if the focus became visible or went out of sight.
C_Timer.NewTicker(1, function()
    if tank.observable ~= nil then
        local observable = UnitIsConnected("focus") and UnitIsVisible("focus")
        if observable ~= tank.observable then refresh(tank) end
    end
end)
