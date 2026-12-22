local ADDON, ns = ...

---------------------------------------------------------------------------
-- Tooltip line: "Upgrade score 92 (+20 vs equipped)" on every gear tooltip,
-- including the "Equipped" comparison tooltip.
---------------------------------------------------------------------------
local function linkFrom(tooltip, data)
    local link
    if tooltip and tooltip.GetItem then
        local ok, _, l = pcall(tooltip.GetItem, tooltip)
        if ok and type(l) == "string" and not (issecretvalue and issecretvalue(l)) then link = l end
    end
    if not link and type(data) == "table" then
        if type(data.hyperlink) == "string" then link = data.hyperlink end
        if not link and data.guid and C_Item.GetItemLinkByGUID then
            local ok, l = pcall(C_Item.GetItemLinkByGUID, data.guid)
            if ok and type(l) == "string" then link = l end
        end
    end
    return link
end
ns.LinkFrom = linkFrom

local function addScoreLine(tooltip, data)
    if not ns.db or not ns.db.tooltip then return end
    local link = linkFrom(tooltip, data)
    if not link then return end
    local score, usable, loc = ns.ItemScore(link)
    if not score then return end
    local text
    if ns.IsEquipped(link) then
        text = ("|cff66ccffUpgrade score %s|r (equipped)"):format(score)
    elseif not usable then
        text = ("|cff66ccffUpgrade score %s|r |cffff4444(you can't use it)|r"):format(score)
    else
        local eq = ns.EquippedScore(loc)
        if eq then
            local d = score - eq
            local ahead = ns.Ahead(score, eq)
            local color = ahead > 0 and "|cff33ff33" or (ahead < 0 and "|cffff4444" or "|cffaaaaaa")
            text = ("|cff66ccffUpgrade score %s|r %s(%+.1f vs equipped)|r"):format(score, color, d)
        elseif eq == false then
            text = ("|cff66ccffUpgrade score %s|r |cffaaaaaa(not compared with your off hand)|r"):format(score)
        else
            text = ("|cff66ccffUpgrade score %s|r"):format(score)
        end
    end
    local spec = ns.ActiveSpec()
    if spec then text = text .. (" |cff888888%s|r"):format(spec.name) end -- whose weights these are
    tooltip:AddLine(text)
end

---------------------------------------------------------------------------
-- Default bags (no Bagnon): our own small arrow on container buttons
---------------------------------------------------------------------------
-- the mark on a button (bag slot, loot row, roll icon, toast, quest reward, merchant...): a
-- green arrow up (better), a yellow one (better once you reach its level), a red arrow down
-- (worse), "=" (the same) or a red X (can't use it)
local function newMark(parent)
    local m = CreateFrame("Frame", nil, parent)
    local t = m:CreateTexture(nil, "OVERLAY", nil, 7)
    local okAtlas = pcall(t.SetAtlas, t, "bags-greenarrow", true)
    if not okAtlas or not t:GetAtlas() then
        t:SetTexture("Interface\\Buttons\\UI-MicroStream-Green")
        t:SetSize(16, 16)
    end
    t:SetPoint("TOPLEFT", 1, -1)
    m.arrow = t
    m.text = m:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    m.text:SetPoint("TOPLEFT", 3, -1)
    return m
end

local function paintMark(m, verdict)
    if verdict == "up" or verdict == "later" or verdict == "down" then
        m.text:Hide()
        if verdict == "up" then
            m.arrow:SetRotation(0); m.arrow:SetDesaturated(false); m.arrow:SetVertexColor(1, 1, 1)
        elseif verdict == "later" then
            m.arrow:SetRotation(0); m.arrow:SetDesaturated(true); m.arrow:SetVertexColor(1, 0.85, 0.2)
        else
            m.arrow:SetRotation(math.pi); m.arrow:SetDesaturated(true); m.arrow:SetVertexColor(1, 0.25, 0.25)
        end
        m.arrow:Show()
    else
        m.arrow:Hide()
        if verdict == "same" then
            m.text:SetText("="); m.text:SetTextColor(0.85, 0.85, 0.85)
        else
            m.text:SetText("X"); m.text:SetTextColor(1, 0.25, 0.25)
        end
        m.text:Show()
    end
    m:Show()
end

local function markOn(button, verdict, skipUp)
    local m = button.foreverGearMark
    if not verdict or (skipUp and verdict == "up") then
        if m then m:Hide() end
        return
    end
    if not m then
        m = newMark(button)
        m:SetAllPoints()
        m:SetFrameLevel(button:GetFrameLevel() + 5)
        button.foreverGearMark = m
    end
    paintMark(m, verdict)
end

local function verdictOf(link)
    if not (ns.db and ns.db.arrows) or type(link) ~= "string" then return nil end
    local ok, v = pcall(ns.Verdict, link)
    return ok and v or nil
end

---------------------------------------------------------------------------
-- Bag arrows: Bagnon draws its own upgrade arrow and asks Pawn; we answer instead.
---------------------------------------------------------------------------
local function refreshBagnon()
    local B = _G.Bagnon or _G.BagBrother
    if B and B.Frames and B.Frames.Update then pcall(B.Frames.Update, B.Frames) end
end

---------------------------------------------------------------------------
-- Baganator draws icon marks only through "corner widgets": ours shows all the marks, top
-- right by default (top left holds Baganator's item level; Customise > Icons moves it).
-- The "upgrade plugin" only feeds Baganator's Upgrades category and search; we register
-- that too, and Baganator picks it when no other is chosen.
---------------------------------------------------------------------------
local BAGANATOR_ID = "forever_gear"
local baganatorHooked = false

local function baganatorCorner(m, details)
    local link = details and details.itemLink
    if not (ns.db and ns.db.arrows) or type(link) ~= "string" then return false end
    if details.itemID and C_Item.IsItemDataCachedByID and not C_Item.IsItemDataCachedByID(details.itemID) then
        return nil -- not loaded yet, Baganator asks again
    end
    local v = verdictOf(link)
    if not v then return false end
    paintMark(m, v)
    return true
end

local function hookBaganator()
    if baganatorHooked then return true end
    local api = _G.Baganator and _G.Baganator.API
    if not (api and api.RegisterCornerWidget) then return false end
    local ok = pcall(api.RegisterCornerWidget, "Forever Gear", BAGANATOR_ID, baganatorCorner, function(button)
        local m = newMark(button)
        m:SetSize(16, 16)
        return m
    end, { corner = "top_right", priority = 1 })
    if api.RegisterUpgradePlugin then
        pcall(api.RegisterUpgradePlugin, "Forever Gear", BAGANATOR_ID, function(link)
            if not (ns.db and ns.db.arrows) or type(link) ~= "string" then return false end
            local fine, up = pcall(ns.IsUpgrade, link)
            if not fine then return false end
            return up -- nil = not loaded yet, Baganator asks again
        end)
    end
    baganatorHooked = ok
    return ok
end

local function refreshBaganator()
    local api = baganatorHooked and _G.Baganator and _G.Baganator.API
    if api and api.RequestItemButtonsRefresh then pcall(api.RequestItemButtonsRefresh) end
end

ns.RefreshBags = function()
    refreshBagnon()
    refreshBaganator()
end

local function hookBagnon()
    local B = _G.Bagnon or _G.BagBrother
    local Item = B and B.Item
    if not Item or Item.foreverGearHooked then return Item ~= nil end
    local original = Item.IsUpgrade
    Item.IsUpgrade = function(self)
        local r = original and original(self)
        if r then return r end
        if not (ns.db and ns.db.arrows) then return false end
        local link = self.info and self.info.hyperlink
        if type(link) ~= "string" then return false end
        local ok, up = pcall(ns.IsUpgrade, link)
        if not ok then return false end
        return up -- nil = not loaded yet, Bagnon asks again shortly
    end
    Item.foreverGearHooked = true
    -- Bagnon's arrow says "better"; the other marks (worse, same, can't use) are ours
    if Item.UpdateUpgradeIcon then
        pcall(hooksecurefunc, Item, "UpdateUpgradeIcon", function(self)
            local link = self.info and self.info.hyperlink
            if type(link) ~= "string" then markOn(self, nil) return end
            markOn(self, verdictOf(link), true)
        end)
    end
    -- subclasses (bag/bank buttons) normally inherit it; set it on them too in case they copied methods
    for _, name in ipairs({ "ContainerItem", "BankItem", "InventoryItem" }) do
        local cls = B[name]
        if type(cls) == "table" and cls ~= Item and rawget(cls, "IsUpgrade") == original then
            cls.IsUpgrade = Item.IsUpgrade
        end
    end
    return true
end

local function markButton(button, bag, slot)
    if not button then return end
    markOn(button, verdictOf(C_Container.GetContainerItemLink(bag, slot)))
end

-- a green frame around a roll button: the one to press
local function frameOn(button, show)
    if not button then return end
    local h = button.foreverGearFrame
    if show and not h then
        h = CreateFrame("Frame", nil, button, "BackdropTemplate")
        h:SetAllPoints() -- the button's own size
        h:SetFrameLevel(button:GetFrameLevel() + 5)
        h:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
        h:SetBackdropBorderColor(0.2, 1, 0.3, 1)
        button.foreverGearFrame = h
    end
    if h then h:SetShown(show and true or false) end
end

-- a recipe: "up" for a profession you have and not learned yet, "same" when you know it, "no"
-- for a profession you don't have; nil when it is no recipe (or a book of no profession)
local RECIPE_CLASS = Enum.ItemClass and Enum.ItemClass.Recipe or 9
local function recipeVerdict(link)
    if not (ns.db and ns.db.arrows) or type(link) ~= "string" then return nil end
    local _, _, prof, _, _, classID, subID = C_Item.GetItemInfoInstant(link) -- prof: "Leatherworking"...
    if classID ~= RECIPE_CLASS or not subID or subID == 0 or not prof then return nil end
    local mine = { GetProfessions() } -- prof1, prof2, first aid, fishing, cooking (nil when none)
    local has = false
    for i = 1, 5 do
        if mine[i] and GetProfessionInfo(mine[i]) == prof then has = true end
    end
    if not has then return "no" end
    local data = C_TooltipInfo and C_TooltipInfo.GetHyperlink(link)
    for _, line in ipairs(data and data.lines or {}) do
        if line.leftText == ITEM_SPELL_KNOWN then return "same" end
    end
    return "up"
end

-- group loot: the mark on the roll frame's icon and a green frame around the button to press:
-- Need on something better (now or once you reach its level: what drops is usually bound) or a
-- recipe you can learn, Greed on anything else the addon can
-- judge (to sell or disenchant), either only when the game allows it. Plain items (bags...)
-- get nothing
local function markRollFrame(f)
    if not (f and f.rollID and f:IsShown()) then return end
    local ok, link = pcall(GetLootRollItemLink, f.rollID)
    local v = ok and (recipeVerdict(link) or verdictOf(link)) or nil
    markOn(f.IconFrame or f, v)
    local c = f.LootButtonContainer or f
    local need, greed = c.NeedButton, c.GreedButton
    local pick
    if (v == "up" or v == "later") and need and need:IsShown() and need:IsEnabled() then
        pick = need
    elseif v and greed and greed:IsShown() and greed:IsEnabled() then
        pick = greed
    end
    frameOn(need, pick == need)
    frameOn(greed, pick == greed)
end

local function markRollFrames()
    for i = 1, NUM_GROUP_LOOT_FRAMES or 4 do
        pcall(markRollFrame, _G["GroupLootFrame" .. i])
    end
end

---------------------------------------------------------------------------
-- The arrow everywhere else an item shows before it is yours: the loot window, the "You
-- received" toast, quest rewards (giver, quest log, map) and the merchant (Blizzard's frames;
-- read from the forever branch of the UI source, 12/2026)
---------------------------------------------------------------------------
local function markLink(button, link)
    if button then markOn(button, verdictOf(link)) end
end

-- loot window: one row per slot, Init fills the icon (also on LOOT_SLOT_CHANGED)
local function markLootRow(row)
    if not (row and row.Item and row.GetSlotIndex) then return end
    local ok, slot = pcall(row.GetSlotIndex, row)
    local okLink, link = pcall(GetLootSlotLink, ok and slot or 0)
    markLink(row.Item, okLink and link or nil)
end

local function markLootRows()
    local box = LootFrame and LootFrame.ScrollBox
    if not (box and box.ForEachFrame and LootFrame:IsShown()) then return end
    pcall(box.ForEachFrame, box, markLootRow)
end

-- the toast: the item sits in frame.lootItem (LootItemExtended), the link in frame.hyperlink
local function markToast(frame, link)
    if not frame then return end
    local item = frame.lootItem or frame
    markLink(item, frame.hyperlink or link)
end

-- quest rewards: the buttons of the rewards frame in use (giver, quest log popup or the map)
local function markQuestRewards()
    local rewards = QuestInfoFrame and QuestInfoFrame.rewardsFrame
    if not (rewards and rewards.RewardButtons and rewards:IsShown()) then return end
    local fromLog = QuestInfoFrame.questLog
    for _, button in ipairs(rewards.RewardButtons) do
        if button:IsShown() and button.objectType == "item" and button.type then
            local get = fromLog and GetQuestLogItemLink or GetQuestItemLink
            local ok, link = pcall(get, button.type, button:GetID())
            markLink(button, ok and link or nil)
        else
            markOn(button, nil)
        end
    end
end

-- merchant: the page's buttons (the buyback tab reuses them)
local function markMerchant()
    if not (MerchantFrame and MerchantFrame:IsShown()) then return end
    local buyback = MerchantFrame.selectedTab ~= 1
    for i = 1, 12 do
        local button = _G["MerchantItem" .. i .. "ItemButton"]
        if button then
            local link
            if button:IsShown() then
                local get = buyback and GetBuybackItemLink or GetMerchantItemLink
                local ok, l = pcall(get, button:GetID()); link = ok and l or nil
            end
            markLink(button, link)
        end
    end
    local bb = MerchantBuyBackItemItemButton
    if bb and bb:IsShown() then
        local ok, link = pcall(GetBuybackItemLink, GetNumBuybackItems and GetNumBuybackItems() or 0)
        markLink(bb, ok and link or nil)
    end
end

-- every place at once (items that loaded late, a change of what you wear)
local function markElsewhere()
    pcall(markLootRows); pcall(markQuestRewards); pcall(markMerchant); markRollFrames()
end

local function hookElsewhere()
    -- the roll frame, right after the game fills it (the timers below catch late items)
    if GroupLootFrame_SetupItemDisplay then pcall(hooksecurefunc, "GroupLootFrame_SetupItemDisplay", markRollFrame) end
    if LootFrameElementMixin and LootFrameElementMixin.Init then
        pcall(hooksecurefunc, LootFrameElementMixin, "Init", markLootRow)
    end
    -- the alert queue keeps the set-up function by value: the hook goes on the field
    if LootAlertSystem and LootAlertSystem.setUpFunction then
        pcall(hooksecurefunc, LootAlertSystem, "setUpFunction", markToast)
    end
    if LootUpgradeAlertSystem and LootUpgradeAlertSystem.setUpFunction then
        pcall(hooksecurefunc, LootUpgradeAlertSystem, "setUpFunction", markToast)
    end
    if LootWonAlertFrame_SetUp then pcall(hooksecurefunc, "LootWonAlertFrame_SetUp", markToast) end
    -- the quest templates keep QuestInfo_ShowRewards by value, so a hook on it never runs;
    -- QuestInfo_Display is called by name whenever a quest's details or rewards are shown
    if QuestInfo_Display then
        pcall(hooksecurefunc, "QuestInfo_Display", function()
            markQuestRewards()
            C_Timer.After(0.3, markQuestRewards) -- the items load after the frame
        end)
    end
    if MerchantFrame_UpdateMerchantInfo then pcall(hooksecurefunc, "MerchantFrame_UpdateMerchantInfo", markMerchant) end
    if MerchantFrame_UpdateBuybackInfo then pcall(hooksecurefunc, "MerchantFrame_UpdateBuybackInfo", markMerchant) end
end

local function eachShownButton(frame)
    if not (frame and frame:IsShown() and frame.EnumerateValidItems) then return end
    for _, button in frame:EnumerateValidItems() do
        local bag = button.GetBagID and button:GetBagID()
        local slot = button.GetID and button:GetID()
        if bag and slot then markButton(button, bag, slot) end
    end
end

local function updateDefaultBags()
    for i = 1, (NUM_CONTAINER_FRAMES or 13) do
        eachShownButton(_G["ContainerFrame" .. i])
    end
    eachShownButton(ContainerFrameCombinedBags)
end

---------------------------------------------------------------------------
local frame = CreateFrame("Frame")
local usingBagnon = false

-- one redraw a moment later, however many events asked for it
local scheduled = false
local function refreshSoon(delay)
    if scheduled then return end
    scheduled = true
    C_Timer.After(delay or 0.3, function()
        scheduled = false
        if usingBagnon then refreshBagnon() else updateDefaultBags() end
        refreshBaganator()
        markElsewhere()
    end)
end

frame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 == ADDON then
            ForeverGearDB = ForeverGearDB or {}
            for k, v in pairs(ns.DEFAULTS) do
                if ForeverGearDB[k] == nil then ForeverGearDB[k] = v end
            end
            ForeverGearDB.margin, ForeverGearDB.marginPct = nil, nil -- 0.3.1: minGainPct, any gain by default
            ns.db = ForeverGearDB
            ForeverGearCharDB = ForeverGearCharDB or {}
            ns.cdb = ForeverGearCharDB -- the spec picked for this character
            ns.ResetWeights()
        end
        if not usingBagnon then usingBagnon = hookBagnon() end
        hookBaganator()
    elseif event == "PLAYER_LOGIN" then
        if not usingBagnon then usingBagnon = hookBagnon() end
        hookBaganator()
        if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType then
            TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
                pcall(addScoreLine, tt, data)
            end)
        end
        ns.ResetWeights() -- talents are known by now
        if ns.InitOptions then ns.InitOptions() end
        hookElsewhere()
    elseif event == "LOOT_OPENED" or event == "QUEST_ITEM_UPDATE" then
        C_Timer.After(0, markElsewhere)
    elseif event == "PLAYER_LEVEL_UP" or event == "SKILL_LINES_CHANGED" then
        ns.ClearCache()
        refreshSoon(0.1)
    elseif event == "CHARACTER_POINTS_CHANGED" or event == "PLAYER_TALENT_UPDATE"
        or event == "ACTIVE_TALENT_GROUP_CHANGED" or event == "PLAYER_SPECIALIZATION_CHANGED" then
        ns.ResetWeights() -- the tree with the most points may be another now
        refreshSoon(0.1)
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        refreshSoon(0.3) -- items that were not loaded yet
    elseif event == "PLAYER_EQUIPMENT_CHANGED" then
        refreshSoon(0.1) -- what counts as "equipped" changed: every arrow may flip
    elseif event == "BAG_UPDATE_DELAYED" then
        if not usingBagnon then updateDefaultBags() end
    elseif event == "START_LOOT_ROLL" then
        -- the roll frame is filled by the game's own handler: look right after it
        C_Timer.After(0, markRollFrames)
        C_Timer.After(0.5, markRollFrames) -- the item may load late
    end
end)

for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED",
                     "GET_ITEM_INFO_RECEIVED", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "START_LOOT_ROLL",
                     "LOOT_OPENED", "QUEST_ITEM_UPDATE", "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE",
                     "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_SPECIALIZATION_CHANGED" }) do
    pcall(frame.RegisterEvent, frame, e)
end

-- default bag frames redraw when opened
if ContainerFrame_OnShow then
    pcall(hooksecurefunc, "ContainerFrame_OnShow", function() if not usingBagnon then refreshSoon(0.05) end end)
end
for i = 1, (NUM_CONTAINER_FRAMES or 13) do
    local f = _G["ContainerFrame" .. i]
    if f then f:HookScript("OnShow", function() if not usingBagnon then refreshSoon(0.05) end end) end
end
if ContainerFrameCombinedBags then
    ContainerFrameCombinedBags:HookScript("OnShow", function() if not usingBagnon then refreshSoon(0.05) end end)
end
