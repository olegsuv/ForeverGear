local _, ns = ...

-- Upgrade score: stats weighted for your class and spec (rough leveling values),
-- weapon damage per second, and "Equip:" bonuses read from the tooltip.

ns.DEFAULTS = { arrows = true, tooltip = true, minGainPct = 0 } -- better when ahead by more than this % of what you wear (0: any gain)

local W = {
    HUNTER  = { AGI = 1, RAP = 0.45, AP = 0.45, STA = 0.3, INT = 0.25, STR = 0.05, SPI = 0.05, ARMOR = 0.01,
                CRIT = 15, HIT = 12, MP5 = 1, RANGED_DPS = 12, MELEE_DPS = 1.5 },
    WARRIOR = { STR = 1, AGI = 0.7, AP = 0.5, STA = 0.45, ARMOR = 0.02, CRIT = 14, HIT = 12, MELEE_DPS = 9, RANGED_DPS = 0.5 },
    ROGUE   = { AGI = 1, STR = 0.5, AP = 0.5, STA = 0.35, ARMOR = 0.01, CRIT = 14, HIT = 12, MELEE_DPS = 9, RANGED_DPS = 0.5 },
    PALADIN = { STR = 1, INT = 0.5, STA = 0.45, AGI = 0.4, SPI = 0.2, AP = 0.5, SP = 0.6, HEAL = 0.4, ARMOR = 0.02,
                CRIT = 12, HIT = 10, MP5 = 1, MELEE_DPS = 8 },
    SHAMAN  = { INT = 1, STR = 0.5, AGI = 0.4, STA = 0.45, SPI = 0.3, AP = 0.4, SP = 0.8, HEAL = 0.5, ARMOR = 0.01,
                CRIT = 12, HIT = 10, MP5 = 1.5, MELEE_DPS = 6 },
    DRUID   = { AGI = 0.8, INT = 0.8, STR = 0.6, STA = 0.45, SPI = 0.3, AP = 0.4, SP = 0.7, HEAL = 0.5, ARMOR = 0.01,
                CRIT = 12, HIT = 10, MP5 = 1.5, MELEE_DPS = 3 },
    MAGE    = { INT = 1, SPI = 0.5, STA = 0.45, SP = 1, CRIT = 12, HIT = 12, MP5 = 1.5, ARMOR = 0.005, RANGED_DPS = 4, MELEE_DPS = 0.3 },
    WARLOCK = { INT = 0.9, STA = 0.7, SPI = 0.4, SP = 1, CRIT = 10, HIT = 12, MP5 = 1, ARMOR = 0.005, RANGED_DPS = 4, MELEE_DPS = 0.3 },
    PRIEST  = { INT = 1, SPI = 0.8, STA = 0.45, SP = 0.9, HEAL = 0.6, CRIT = 10, HIT = 10, MP5 = 1.5, ARMOR = 0.005, RANGED_DPS = 4, MELEE_DPS = 0.3 },
}

-- classes whose talent trees want different stats, in talent tab order; the class table above
-- scores until the first talent point (or when the client tells nothing)
local HEALER = { INT = 1, SPI = 0.6, STA = 0.4, HEAL = 1, SP = 0.9, MP5 = 2, CRIT = 8, ARMOR = 0.005, MELEE_DPS = 0.3, RANGED_DPS = 0.5 }
local SPECS = {
    DRUID = {
        { key = "BALANCE", name = "Balance", w = { INT = 1, SPI = 0.4, STA = 0.45, SP = 1, HEAL = 0.2, CRIT = 12, HIT = 12, MP5 = 1.5, ARMOR = 0.005, MELEE_DPS = 0.3 } },
        -- forms hit with attack power, not with the weapon
        { key = "FERAL", name = "Feral", w = { AGI = 1, STR = 0.9, AP = 0.45, STA = 0.5, INT = 0.15, ARMOR = 0.02, CRIT = 14, HIT = 12, MELEE_DPS = 0.5 } },
        { key = "RESTORATION", name = "Restoration", w = HEALER },
    },
    PALADIN = {
        { key = "HOLY", name = "Holy", w = { INT = 1, SPI = 0.5, STA = 0.4, STR = 0.1, HEAL = 1, SP = 0.9, MP5 = 2, CRIT = 10, ARMOR = 0.01, MELEE_DPS = 0.5 } },
        { key = "PROTECTION", name = "Protection", w = { STA = 1, STR = 0.7, AGI = 0.5, INT = 0.3, AP = 0.3, SP = 0.5, ARMOR = 0.04, HIT = 10, CRIT = 6, MELEE_DPS = 3 } },
        { key = "RETRIBUTION", name = "Retribution", w = W.PALADIN },
    },
    SHAMAN = {
        { key = "ELEMENTAL", name = "Elemental", w = { INT = 1, SPI = 0.3, STA = 0.45, SP = 1, HEAL = 0.2, CRIT = 12, HIT = 12, MP5 = 1.5, ARMOR = 0.01, MELEE_DPS = 0.5 } },
        { key = "ENHANCEMENT", name = "Enhancement", w = { STR = 1, AGI = 0.7, AP = 0.5, STA = 0.45, INT = 0.3, ARMOR = 0.01, CRIT = 14, HIT = 12, MELEE_DPS = 9 } },
        { key = "RESTORATION", name = "Restoration", w = HEALER },
    },
    PRIEST = {
        { key = "DISCIPLINE", name = "Discipline", w = W.PRIEST },
        { key = "HOLY", name = "Holy", w = HEALER },
        { key = "SHADOW", name = "Shadow", w = { INT = 0.9, SPI = 0.6, STA = 0.5, SP = 1, CRIT = 10, HIT = 12, MP5 = 1, ARMOR = 0.005, RANGED_DPS = 4, MELEE_DPS = 0.3 } },
    },
    WARRIOR = {
        { key = "ARMS", name = "Arms", w = W.WARRIOR },
        { key = "FURY", name = "Fury", w = W.WARRIOR },
        { key = "PROTECTION", name = "Protection", w = { STA = 1, STR = 0.7, AGI = 0.6, AP = 0.35, ARMOR = 0.04, HIT = 10, CRIT = 6, MELEE_DPS = 4, RANGED_DPS = 0.3 } },
    },
}

local STAT_KEYS = {
    ITEM_MOD_AGILITY_SHORT = "AGI", ITEM_MOD_STRENGTH_SHORT = "STR", ITEM_MOD_STAMINA_SHORT = "STA",
    ITEM_MOD_INTELLECT_SHORT = "INT", ITEM_MOD_SPIRIT_SHORT = "SPI",
    ITEM_MOD_ATTACK_POWER_SHORT = "AP", ITEM_MOD_RANGED_ATTACK_POWER_SHORT = "RAP",
    ITEM_MOD_SPELL_POWER_SHORT = "SP", ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = "SP", ITEM_MOD_SPELL_HEALING_DONE_SHORT = "HEAL",
    ITEM_MOD_MANA_REGENERATION_SHORT = "MP5", ITEM_MOD_POWER_REGEN0_SHORT = "MP5",
    ITEM_MOD_CRIT_RATING_SHORT = "CRIT_R", ITEM_MOD_HIT_RATING_SHORT = "HIT_R",
    RESISTANCE0_NAME = "ARMOR",
}

-- "Equip:" lines that are not in the stat table (enUS client text)
local EQUIP = {
    { "^equip: %+(%d+) ranged attack power", "RAP" },
    { "^equip: %+(%d+) attack power%.?$", "AP" },
    { "^equip: improves your chance to get a critical strike by (%d+)%%", "CRIT" },
    { "^equip: improves your chance to get a critical strike with missile weapons by (%d+)%%", "CRIT" },
    { "^equip: improves your chance to hit by (%d+)%%", "HIT" },
    { "^equip: increases damage and healing done by magical spells and effects by up to (%d+)", "SP" },
    { "^equip: increases damage done by %a+ spells and effects by up to (%d+)", "SP" },
    { "^equip: increases healing done by spells and effects by up to (%d+)", "HEAL" },
    { "^equip: restores (%d+) mana per 5 sec", "MP5" },
}

local function secret(v)
    return issecretvalue ~= nil and issecretvalue(v) or false
end

local RANGED = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true }
local SKIP = { INVTYPE_BAG = true, INVTYPE_QUIVER = true, INVTYPE_AMMO = true, INVTYPE_BODY = true, INVTYPE_TABARD = true, [""] = true }

-- equipLoc -> inventory slots to compare against
local SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
    INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
    INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
    INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_SHIELD = { 17 },
    INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}
ns.SLOTS = SLOTS

local _, CLASS = UnitClass("player")

local function plain(v)
    v = tonumber(v)
    if v == nil or secret(v) then return nil end
    return v
end

local function text(v)
    return type(v) == "string" and not secret(v) and v or ""
end

-- talent trees in tab order, { name, points } each; nil when the client has no such API.
-- Classic Era: GetTalentTabInfo answers name, icon, points, ...; later clients id, name, description, icon, points, ...
local function legacyTrees()
    if not (GetNumTalentTabs and GetTalentTabInfo) then return nil end
    local ok, n = pcall(GetNumTalentTabs)
    n = ok and plain(n)
    if not n or n < 1 then return nil end
    local trees = {}
    for tab = 1, n do
        local okTab, first, second, third, _, fifth = pcall(GetTalentTabInfo, tab)
        if not okTab then return nil end
        local old = type(first) == "string"
        trees[tab] = { name = text(old and first or second), points = plain(old and third or fifth) or 0 }
    end
    return trees
end

-- WoW Forever: the talents are a trait tree whose groups are the three tabs
local function traitTrees()
    local T, CT, S = C_Traits, C_ClassTalents, C_SpecializationInfo
    if not (T and T.GetConfigInfo and T.GetTreeNodes and T.GetNodeInfo and T.GetGroupDisplayInfoByTreeID) then return nil end
    local configID
    if CT and CT.GetActiveConfigID then
        local ok, id = pcall(CT.GetActiveConfigID)
        configID = ok and plain(id)
    end
    if not configID and S and S.GetActiveSpecGroup and S.GetCombatConfigIDForSpecGroup then
        local ok, group = pcall(S.GetActiveSpecGroup)
        group = ok and plain(group)
        if group then
            local okId, id = pcall(S.GetCombatConfigIDForSpecGroup, group)
            configID = okId and plain(id)
        end
    end
    if not configID then return nil end
    local okC, config = pcall(T.GetConfigInfo, configID)
    local treeID = okC and type(config) == "table" and type(config.treeIDs) == "table" and plain(config.treeIDs[1])
    if not treeID then return nil end
    local okD, displays = pcall(T.GetGroupDisplayInfoByTreeID, treeID)
    if not okD or type(displays) ~= "table" then return nil end
    local trees, byGroup = {}, {}
    for _, d in ipairs(displays) do
        local id = type(d) == "table" and plain(d.groupID)
        if id then
            local t = { name = text(d.displayName), points = 0, order = plain(d.orderIndex) or #trees }
            trees[#trees + 1] = t
            byGroup[id] = t
        end
    end
    if #trees == 0 then return nil end
    table.sort(trees, function(a, b) return a.order < b.order end)
    local okN, nodes = pcall(T.GetTreeNodes, treeID)
    if not okN or type(nodes) ~= "table" then return nil end
    for _, nodeID in ipairs(nodes) do
        local okI, info = pcall(T.GetNodeInfo, configID, nodeID)
        if okI and type(info) == "table" and info.isVisible ~= false and type(info.groupIDs) == "table" then
            local rank = plain(info.ranksPurchased) or 0
            if rank <= 0 then rank = plain(info.activeRank) or 0 end
            if rank > 0 then
                for _, g in ipairs(info.groupIDs) do
                    local t = byGroup[plain(g) or 0]
                    if t then
                        t.points = t.points + rank
                        break
                    end
                end
            end
        end
    end
    return trees
end

local READERS = { { "tabs", legacyTrees }, { "traits", traitTrees } }

-- the talent tree with the most points: tab index, its name; nil before the first point.
-- report: what each reader saw, for /fgear spec
local function talentTree(report)
    for _, r in ipairs(READERS) do
        local ok, trees = pcall(r[2])
        if report then
            local parts = {}
            if not ok then parts[1] = "error"
            elseif not trees then parts[1] = "none"
            else
                for i, t in ipairs(trees) do parts[i] = ("%s %d"):format(t.name ~= "" and t.name or ("#" .. i), t.points) end
            end
            report[#report + 1] = r[1] .. ": " .. table.concat(parts, ", ")
        end
        if ok and trees then
            local best
            for i, t in ipairs(trees) do
                if t.points > 0 and (not best or t.points > trees[best].points) then best = i end
            end
            if best then return best, trees[best].name end
        end
    end
    return nil
end

-- the specs to pick from for your class (nil: one set of weights fits the whole class)
function ns.Specs() return SPECS[CLASS] end

-- the tree's own name first ("Feral Combat" is Feral), its place in the tabs when the
-- client is not in English
local function specOf(specs, index, name)
    if name and name ~= "" then
        local lower = name:lower()
        for _, s in ipairs(specs) do
            if lower:find(s.name:lower(), 1, true) then return s end
        end
    end
    return index and specs[index]
end

local function resolveSpec()
    local specs = SPECS[CLASS]
    if not specs then return nil end
    local pick = ns.cdb and ns.cdb.spec
    for _, s in ipairs(specs) do
        if s.key == pick then return s, false end
    end
    local index, name = talentTree()
    return specOf(specs, index, name), true
end

-- the spec that scores items: the one picked in the options, else your talents';
-- second value: true when the talents decided. Kept until ResetWeights (tooltips ask often)
local active
function ns.ActiveSpec()
    if not active then active = { resolveSpec() } end
    return active[1], active[2]
end

-- what the addon reads from the client and what it scores with: lines for chat
function ns.SpecReport()
    local report = {}
    local index, name = talentTree(report)
    report[#report + 1] = ("most points: %s"):format(index and (name ~= "" and name or ("tree " .. index)) or "none")
    local spec, byTalents = ns.ActiveSpec()
    report[#report + 1] = ("weights: %s"):format(spec and (spec.name .. (byTalents and " (talents)" or " (picked)"))
        or (ns.Specs() and "class (no talent points read)" or "class (one set for every spec)"))
    return report
end

local weights
local function getWeights()
    if not weights then
        local spec = ns.ActiveSpec()
        weights = (spec and spec.w) or W[CLASS] or W.WARRIOR
    end
    return weights
end

local function isRed(c)
    if type(c) ~= "table" then return false end
    local r, g, b = c.r, c.g, c.b
    if secret(r) or secret(g) or secret(b) then return false end
    return type(r) == "number" and r > 0.95 and (g or 0) < 0.25 and (b or 0) < 0.25
end

-- "Requires Level 40": the red line of an item you will wear later, not of one you can't use
local LEVEL_LINE = ITEM_MIN_LEVEL and ("^" .. ITEM_MIN_LEVEL:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%d", "%%d+") .. "$")

local function levelLine(text)
    return LEVEL_LINE ~= nil and text:find(LEVEL_LINE) ~= nil
end

local function tooltipLines(link)
    if not (C_TooltipInfo and C_TooltipInfo.GetHyperlink) then return nil end
    local ok, data = pcall(C_TooltipInfo.GetHyperlink, link)
    if ok and type(data) == "table" then return data.lines end
end

-- cache: link -> { score, usable, equipLoc } ; cleared on level up
local cache = {}
function ns.ClearCache() wipe(cache) end

-- talents or the picked spec changed: weigh the stats again
function ns.ResetWeights()
    weights, active = nil, nil
    wipe(cache)
end

-- returns score, usable, equipLoc  (nil if the item is not loaded yet)
local function itemScore(link)
    if not link then return nil end
    local c = cache[link]
    if c then return c.score, c.usable, c.loc end

    local _, _, _, _, _, _, _, _, equipLoc = C_Item.GetItemInfo(link)
    if not equipLoc then
        pcall(C_Item.RequestLoadItemDataByID, C_Item.GetItemInfoInstant(link))
        return nil
    end
    if SKIP[equipLoc] or not SLOTS[equipLoc] then
        cache[link] = { score = nil, usable = false, loc = equipLoc }
        return nil, false, equipLoc
    end

    local w = getWeights()
    local score = 0
    local stats = C_Item.GetItemStats and C_Item.GetItemStats(link) or {}
    local counted = {} -- stats the table gave; the same "Equip:" line is then not added again
    for key, value in pairs(stats) do
        if type(value) == "number" and not secret(value) then
            if key == "ITEM_MOD_DAMAGE_PER_SECOND_SHORT" then
                score = score + value * ((RANGED[equipLoc] and w.RANGED_DPS) or w.MELEE_DPS or 0)
            else
                local k = STAT_KEYS[key]
                if k then
                    counted[k] = true
                    if w[k] then score = score + value * w[k] end
                end
            end
        end
    end

    local usable = true
    local lines = tooltipLines(link)
    if lines then
        for _, line in ipairs(lines) do
            local text = line.leftText
            if type(text) == "string" and text ~= "" and not secret(text) then
                if (isRed(line.leftColor) or isRed(line.rightColor)) and not levelLine(text) then
                    -- red text in an item tooltip: wrong class or weapon / armor skill
                    usable = false
                end
                local lower = text:lower()
                if lower:find("^equip:") then
                    for _, p in ipairs(EQUIP) do
                        local n = lower:match(p[1])
                        if n and w[p[2]] and not counted[p[2]] then
                            score = score + tonumber(n) * w[p[2]]
                            break
                        end
                    end
                end
            end
        end
    else
        return nil -- tooltip not ready
    end
    -- a hunter's shots need a bow, gun or crossbow: a thrown weapon is a dead ranged slot
    if equipLoc == "INVTYPE_THROWN" and CLASS == "HUNTER" then usable = false end

    score = math.floor(score * 10 + 0.5) / 10
    cache[link] = { score = score, usable = usable, loc = equipLoc }
    return score, usable, equipLoc
end

-- one item the game hides from addons must not break the whole bag: no score, not usable
function ns.ItemScore(link)
    local ok, score, usable, loc = pcall(itemScore, link)
    if ok then return score, usable, loc end
    return nil
end

-- what sits in the off hand: a shield or a held item is a choice (tank, caster), not
-- something a weapon upgrades
local OFF_KIND = {
    INVTYPE_WEAPON = "weapon", INVTYPE_WEAPONOFFHAND = "weapon",
    INVTYPE_SHIELD = "shield", INVTYPE_HOLDABLE = "holdable",
}
local function offHandKind()
    local id = GetInventoryItemID("player", 17)
    if not id then return nil end
    local _, _, _, loc = C_Item.GetItemInfoInstant(id)
    return OFF_KIND[loc]
end

local DUAL_WIELD = 674

local function equippedScore(slot)
    local l = GetInventoryItemLink("player", slot)
    if not l then return 0 end
    return ns.ItemScore(l) -- nil: not loaded yet
end

local function wearing2H()
    local id = GetInventoryItemID("player", 16)
    if not id then return false end
    local _, _, _, loc = C_Item.GetItemInfoInstant(id)
    return loc == "INVTYPE_2HWEAPON"
end

-- score of what the item displaces: the item in its slot, the weaker of two rings / trinkets /
-- hands, and for anything that goes in the off hand while you wield a two-hander, that
-- two-hander (an empty off hand next to a 2H is not a free slot). false when it would only
-- replace a different kind of off hand (a dagger for your shield); nil when not loaded yet
function ns.EquippedScore(equipLoc)
    local slots = SLOTS[equipLoc]
    if not slots then return nil end
    local off = offHandKind()
    local twoHand = wearing2H()
    if equipLoc == "INVTYPE_2HWEAPON" then
        if off == "shield" then return false end
        local a, b = equippedScore(16), equippedScore(17)
        if a == nil or b == nil then return nil end
        return a + b, true
    end
    local best
    for _, s in ipairs(slots) do
        local skip = false
        if s == 17 then
            -- one-handers / off-hand weapons need Dual Wield for the off hand
            if (equipLoc == "INVTYPE_WEAPON" or equipLoc == "INVTYPE_WEAPONOFFHAND")
                and not (IsPlayerSpell and IsPlayerSpell(DUAL_WIELD)) then skip = true end
            -- off hand: only weapon vs weapon, shield vs shield, held item vs held item
            if off and OFF_KIND[equipLoc] and off ~= OFF_KIND[equipLoc] then skip = true end
        end
        if not skip then
            local sc
            if twoHand and (s == 16 or s == 17) then sc = equippedScore(16) -- the 2H goes
            else sc = equippedScore(s) end
            if sc == nil then return nil end
            if not best or sc < best then best = sc end
        end
    end
    if best == nil then return false end
    return best, true
end

-- your level is still below the item's requirement
function ns.LevelLocked(link)
    local minLevel = select(5, C_Item.GetItemInfo(link))
    return type(minLevel) == "number" and minLevel > (UnitLevel("player") or 0)
end

function ns.IsEquipped(link)
    for s = 1, 19 do
        if GetInventoryItemLink("player", s) == link then return true end
    end
    return false
end

-- true / false / nil (not loaded yet)
function ns.IsUpgrade(link)
    local score, usable, loc = ns.ItemScore(link)
    if score == nil then
        if usable == false then return false end
        return nil
    end
    if not usable or score <= 0 or ns.IsEquipped(link) or ns.LevelLocked(link) then return false end
    local eq = ns.EquippedScore(loc)
    if eq == false then return false end
    if eq == nil then return nil end
    return ns.Ahead(score, eq) > 0
end

-- the item next to what you wear: "up" (better), "later" (better, once you reach its level),
-- "down" (worse), "same" (the same score, or the very item you wear), "no" (you can't use it:
-- wrong class, armor or weapon skill). nil when it is not gear, not loaded yet or not
-- comparable (a dagger against your shield)
function ns.Verdict(link)
    local score, usable, loc = ns.ItemScore(link)
    if loc and (SKIP[loc] or not SLOTS[loc]) then return nil end
    if usable == false then return "no" end
    if score == nil then return nil end
    if ns.IsEquipped(link) then return "same" end
    local eq = ns.EquippedScore(loc)
    if not eq then return nil end
    local a = ns.Ahead(score, eq)
    if a > 0 then return ns.LevelLocked(link) and "later" or "up" end
    if a < 0 then return "down" end
    return "same"
end

-- 1 better, -1 worse, 0 the same: a difference counts past minGainPct % of what you wear
-- (0 by default: any gain gets the arrow; scores are small at low levels)
function ns.Ahead(score, eq)
    local need = eq * ((ns.db and ns.db.minGainPct or 0) / 100)
    if score > eq + need then return 1 end
    if score < eq - need then return -1 end
    return 0
end
