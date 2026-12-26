local _, ns = ...

local ICON = "Interface\\Icons\\INV_Chest_Chain_05"
local win, mini

local function build()
    local db = ns.db
    win = ns.UI.Window("ForeverGearOptions", "Forever Gear", 320)
    win:AddCheck("Marks on items: green arrow = better than yours, yellow arrow = better once you reach its level, red arrow = worse, = the same, red X = can't use (bags, loot, rolls, quest rewards, merchant)", function() return db.arrows end,
        function(v) db.arrows = v; ns.RefreshBags() end)
    win:AddCheck("Upgrade score in item tooltips", function() return db.tooltip end,
        function(v) db.tooltip = v end)
    local specs = ns.Specs()
    if specs then
        local list = { { "auto", function()
            local spec, byTalents = ns.ActiveSpec()
            return (byTalents and spec) and ("Auto: " .. spec.name) or "Auto"
        end } }
        for _, s in ipairs(specs) do list[#list + 1] = { s.key, s.name } end
        win:AddChoice("Weigh stats for (Auto: the talent tree with the most points; this character only)", list,
            function()
                local spec, byTalents = ns.ActiveSpec()
                return (spec and not byTalents) and spec.key or "auto"
            end,
            function(v)
                ns.cdb.spec = v ~= "auto" and v or nil
                ns.ResetWeights()
                ns.RefreshBags()
            end)
    end
    win:AddSlider("Count as better when ahead by", 0, 30, 1, function() return db.minGainPct end,
        function(v) db.minGainPct = v; ns.RefreshBags() end, function(v) return v == 0 and "any gain" or ("%d%%"):format(v) end)
    win:AddCheck("Sell at vendors: gray items, and white / green gear you can't use or that is no better than yours (greens kept with Enchanting or when worth 2x on the auction house; blue and better and cosmetics never)",
        function() return db.autoSell end, function(v) db.autoSell = v or nil end)
    win:AddCheck("Minimap button", function() return not db.minimapHide end,
        function(v) db.minimapHide = not v; mini:UpdateShown() end)
    win:Finish()
end

function ns.ToggleOptions()
    if not win then build() end
    win:Toggle()
end

function ns.InitOptions()
    if not win then build() end -- the page in Options > AddOns
    mini = ns.UI.MinimapButton({
        name = "ForeverGearMinimapButton",
        icon = ICON,
        db = ns.db,
        angle = 195,
        title = "Forever Gear",
        lines = function() return { "Left-click: settings", "Right-click: arrows in bags on/off", "Drag: move around the minimap" } end,
        onLeft = ns.ToggleOptions,
        onRight = function()
            ns.db.arrows = not ns.db.arrows
            ns.RefreshBags()
            print("|cff66ccffForever Gear|r: arrows " .. (ns.db.arrows and "on" or "off"))
        end,
    })
end

SLASH_FOREVERGEAR1 = "/fgear"
SlashCmdList.FOREVERGEAR = function(msg)
    if msg and msg:lower():match("^%s*spec") then
        -- what the addon reads from the client, to check the talent detection
        for _, line in ipairs(ns.SpecReport()) do print("|cff66ccffForever Gear|r: " .. line) end
        return
    end
    ns.ToggleOptions()
end

function ForeverGear_OnAddonCompartmentClick()
    ns.ToggleOptions()
end
