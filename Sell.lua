local ADDON, ns = ...

---------------------------------------------------------------------------
-- Auto sell at a vendor (off by default): gray items, and white / green gear you can't use or
-- that is no better than what you wear (worn or not). Gear you are too low for stays when it
-- will be an upgrade. Kept: blue and better, greens when you have Enchanting (they get
-- disenchanted), and an unbound green that sells on the auction house (Auctionator's price) for
-- at least twice the vendor price. Profession tools that are weapons too (Skinning Knife, Mining
-- Pick, Blacksmith Hammer, Arclight Spanner, fishing poles) and cosmetics (Red Winter Hat) are
-- never sold.
---------------------------------------------------------------------------
local DISENCHANT = 13262
local QUEST_CLASS = 12
local WEAPON_CLASS = 2
local TOOL_SUBCLASS = { [14] = true, [20] = true } -- Miscellaneous (the tools), Fishing Poles
local ARMOR_CLASS = 4
local COSMETIC_SUBCLASS = Enum.ItemArmorSubclass and Enum.ItemArmorSubclass.Cosmetic or 5
local AUCTION_FACTOR = 2

local function isCosmetic(link, classID, subclassID)
    if classID == ARMOR_CLASS and subclassID == COSMETIC_SUBCLASS then return true end
    if not C_Item.IsCosmeticItem then return false end
    local ok, cosmetic = pcall(C_Item.IsCosmeticItem, link)
    return ok and cosmetic == true
end

local function canDisenchant()
    return IsPlayerSpell and IsPlayerSpell(DISENCHANT) or false
end

-- Auctionator's last seen price for one item, or nil
function ns.AuctionPrice(link)
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    if not (api and api.GetAuctionPriceByItemLink) then return nil end
    local ok, price = pcall(api.GetAuctionPriceByItemLink, ADDON, link)
    if ok and type(price) == "number" and price > 0 then return price end
end

-- why this bag slot can go: "gray", "unusable", "worse"; nil to keep it
local function reason(bag, slot)
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if not info or type(info.hyperlink) ~= "string" or info.isLocked or info.hasNoValue then return nil end
    local link = info.hyperlink
    local _, _, _, equipLoc, _, classID, subclassID = C_Item.GetItemInfoInstant(link)
    if classID == QUEST_CLASS then return nil end
    if classID == WEAPON_CLASS and TOOL_SUBCLASS[subclassID] then return nil end
    if isCosmetic(link, classID, subclassID) then return nil end
    local price = select(11, C_Item.GetItemInfo(link))
    if not price or price <= 0 then return nil end
    local quality = info.quality or 0
    if quality == 0 then return "gray" end
    if not ns.SLOTS[equipLoc] then return nil end -- only gear beyond gray
    if quality >= 3 then return nil end
    if quality == 2 and canDisenchant() then return nil end
    if ns.IsEquipped(link) then return nil end
    if quality == 2 and not info.isBound then
        local ah = ns.AuctionPrice(link)
        if ah and ah >= price * AUCTION_FACTOR then return nil end -- worth posting
    end
    local score, usable, loc = ns.ItemScore(link)
    if score == nil then return nil end -- not loaded (or hidden): next visit
    if not usable then return "unusable" end
    local eq = ns.EquippedScore(loc)
    if not eq then return nil end -- can't compare (a different kind of off hand)
    if ns.Ahead(score, eq) <= 0 then return "worse" end
    return nil -- an upgrade, now or once you reach its level
end

-- for Forever Loot: what Forever Gear would sell is junk to make room with
ForeverGearAPI = { SellReason = function(bag, slot)
    local ok, why = pcall(reason, bag, slot)
    if ok then return why end
end }

local function sellAll()
    local list = {}
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local why = reason(bag, slot)
            if why then
                local info = C_Container.GetContainerItemInfo(bag, slot)
                local price = select(11, C_Item.GetItemInfo(info.hyperlink)) or 0
                list[#list + 1] = { bag = bag, slot = slot, link = info.hyperlink, why = why,
                                    value = price * (info.stackCount or 1) }
            end
        end
    end
    if #list == 0 then return end
    -- one item every 0.15 s: the vendor keeps up and the buyback list stays readable
    local i, total, gear = 0, 0, {}
    local function nextItem()
        i = i + 1
        local it = list[i]
        if not it or not MerchantFrame or not MerchantFrame:IsShown() then
            if #gear > 0 then
                print("|cff66ccffForever Gear|r: sold " .. table.concat(gear, ", "))
            end
            if total > 0 then
                print(("|cff66ccffForever Gear|r: sold %d items for %s"):format(i - 1,
                    C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString and C_CurrencyInfo.GetCoinTextureString(total)
                    or GetCoinTextureString and GetCoinTextureString(total) or (total .. "c")))
            end
            return
        end
        C_Container.UseContainerItem(it.bag, it.slot)
        total = total + it.value
        if it.why ~= "gray" then gear[#gear + 1] = it.link .. " (" .. (it.why == "worse" and "no better than yours" or "can't use") .. ")" end
        C_Timer.After(0.15, nextItem)
    end
    nextItem()
end

local f = CreateFrame("Frame")
f:RegisterEvent("MERCHANT_SHOW")
f:SetScript("OnEvent", function()
    if ns.db and ns.db.autoSell then C_Timer.After(0.2, sellAll) end
end)
