-- Offline logic tests for PopLoot Forever (Lua 5.1, no game client).
-- Usage: lua5.1 tests/core.lua

local root = (arg and arg[0] and arg[0]:match("^(.*)[/\\]tests[/\\][^/\\]+$")) or "."
local ADDON = "PopLootForever"

local passed, failed = 0, 0
local function check(cond, label)
    if cond then
        passed = passed + 1
    else
        failed = failed + 1
        io.write("FAIL: " .. label .. "\n")
    end
    return cond
end

local function eq(actual, expected, label)
    if actual ~= expected then
        return check(false, label .. " (expected " .. tostring(expected)
            .. ", got " .. tostring(actual) .. ")")
    end
    return check(true, label)
end

local function near(actual, expected, label)
    if type(actual) ~= "number" or math.abs(actual - expected) > 1e-6 then
        return check(false, label .. " (expected " .. tostring(expected)
            .. ", got " .. tostring(actual) .. ")")
    end
    return check(true, label)
end

local function hasMessage(d, needle)
    for i = 1, #d.messages do
        if d.messages[i]:find(needle, 1, true) then return true end
    end
    return false
end

local function hasEntry(entries, id)
    for i = 1, #entries do
        if entries[i].id == id then return entries[i] end
    end
    return nil
end

local function NewDriver()
    return {
        items = {}, bags = {}, slots = {}, looted = {}, messages = {},
        closed = 0, cvar = true, cvarWrites = 0, shift = false, ctrl = false,
        unitClass = "WARRIOR", sync = true, slash = {}, loadedAddons = {},
        frame = {},
    }
end

local function addItem(d, id, def)
    def = def or {}
    d.items[id] = {
        name = def.name or ("Item " .. id),
        quality = def.quality,
        classID = def.classID or 15,
        stack = def.stack or 1,
        sellPrice = def.sellPrice or 0,
        icon = def.icon or 134400,
        uncached = def.uncached,
        noInstant = def.noInstant,
    }
end

local function MakeLink(d, id)
    local it = d.items[id]
    local name = (it and it.name) or ("Item " .. id)
    return "|cff1fffff|Hitem:" .. id .. ":0:0:0|h[" .. name .. "]|h|r"
end

local function LoadCore(d, opts)
    opts = opts or {}

    local function resolveID(q)
        if type(q) == "number" then return q end
        if type(q) == "string" then
            local id = q:match("item:(%d+)") or q:match("^%s*(%d+)%s*$")
            return id and tonumber(id) or nil
        end
    end

    local function itemInfo(query)
        local id = resolveID(query)
        local it = id and d.items[id]
        if not it or it.uncached then return nil end
        local name = it.name
        local link = MakeLink(d, id)
        local q = it.quality == nil and 1 or it.quality
        local stack = it.stack or 1
        local icon = it.icon or 134400
        local sell = it.sellPrice or 0
        local classID = it.classID or 15
        if d.itemInfoTableShape then
            return {
                itemName = name, itemLink = link, itemQuality = q, itemLevel = 1,
                itemMinLevel = 0, itemType = "Misc", itemSubType = "",
                itemStackCount = stack, itemEquipLoc = "", itemTexture = icon,
                sellPrice = sell, classID = classID,
            }
        end
        return name, link, q, 1, 0, "Misc", "", stack, "", icon, sell, classID
    end

    local function itemInstant(query)
        local id = resolveID(query)
        local it = id and d.items[id]
        if not it or it.noInstant then return nil end
        return id, "Misc", "", "", it.icon or 134400, it.classID or 15, 0
    end

    DEFAULT_CHAT_FRAME = {
        AddMessage = function(_, msg) d.messages[#d.messages + 1] = msg end,
    }
    wipe = function(t) for k in pairs(t) do t[k] = nil end end
    tinsert = table.insert
    UnitName = function() return "Tester" end
    GetRealmName = function() return "Realm" end
    UnitClass = function() return d.unitClass, d.unitClass end
    GetCoinTextureString = function(copper) return tostring(copper) .. "c" end
    ITEM_QUALITY_COLORS = {
        [0] = { r = 0.62, g = 0.62, b = 0.62, hex = "|cff9d9d9d" },
        [1] = { r = 1.00, g = 1.00, b = 1.00, hex = "|cffffffff" },
        [2] = { r = 0.12, g = 1.00, b = 0.00, hex = "|cff1eff00" },
        [3] = { r = 0.00, g = 0.44, b = 0.87, hex = "|cff0070dd" },
        [4] = { r = 0.64, g = 0.21, b = 0.93, hex = "|cffa335ee" },
    }
    Enum = {
        LootSlotType = { None = 0, Item = 1, Money = 2, Currency = 3 },
        ItemClass = {
            Consumable = 0, Container = 1, Weapon = 2, Gem = 3, Armor = 4,
            Reagent = 5, Projectile = 6, Tradegoods = 7, ItemEnhancement = 8,
            Recipe = 9, Money = 10, Quiver = 11, Questitem = 12, Key = 13, Misc = 14,
        },
    }
    IsShiftKeyDown = function() return d.shift end
    IsControlKeyDown = function() return d.ctrl end
    SlashCmdList = d.slash
    GetCursorInfo = function() return nil end
    C_Item = nil
    GetItemInfo = nil
    GetItemInfoInstant = nil
    if opts.legacyItems then
        GetItemInfo = itemInfo
        GetItemInfoInstant = itemInstant
    else
        C_Item = {
            GetItemInfo = itemInfo,
            GetItemInfoInstant = itemInstant,
            RequestLoadItemDataByID = function()
                d.requestLoads = (d.requestLoads or 0) + 1
                return true
            end,
        }
    end

    if opts.cvar ~= nil then d.cvar = opts.cvar end
    C_CVar = {
        GetCVarBool = function() return d.cvar end,
        SetCVar = function(_, value)
            d.cvarWrites = d.cvarWrites + 1
            d.cvar = (value == "1" or value == 1 or value == true)
        end,
    }

    d.frame = {}
    d.onEvent = nil
    function d.frame:RegisterEvent() end
    function d.frame:SetScript(_, fn) d.onEvent = fn end
    CreateFrame = function() return d.frame end

    function d:fire(event, ...)
        if self.onEvent then self.onEvent(self.frame, event, ...) end
    end

    LootSlot = function(slot)
        d.looted[#d.looted + 1] = slot
        if d.sync then d:fire("LOOT_SLOT_CLEARED", slot) end
    end
    CloseLoot = function() d.closed = d.closed + 1 end
    GetNumLootItems = function() return #d.slots end
    GetLootSlotType = function(slot)
        local s = d.slots[slot]
        return s and s.type or 1
    end
    GetLootSlotLink = function(slot)
        local s = d.slots[slot]
        if not s or not s.id then return nil end
        return s.link or MakeLink(d, s.id)
    end
    GetLootSlotInfo = function(slot)
        local s = d.slots[slot] or {}
        local it = s.id and d.items[s.id]
        local name = s.name or (it and it.name) or ("Item " .. tostring(s.id))
        local quality = s.quality
        if quality == nil and it then quality = it.quality end
        return s.icon or (it and it.icon) or 134400, name, s.count or 1, nil,
            quality, s.locked, s.isQuestItem, s.questID, s.isActive, s.isCoin
    end

    if opts.legacyBags then
        C_Container = nil
        NUM_TOTAL_EQUIPPED_BAG_SLOTS = 1
        NUM_BAG_SLOTS = nil
        GetContainerNumSlots = function(bag)
            local b = d.bags[bag]
            return b and #b or 0
        end
        GetContainerItemInfo = function(bag, slot)
            local b = d.bags[bag]
            local it = b and b[slot]
            if not it then return nil end
            -- Legacy shape: 2nd return is stack count, 10th is item ID.
            return 134400, it.stackCount, false, 1, false, false, nil, false, false, it.itemID, false
        end
    else
        NUM_TOTAL_EQUIPPED_BAG_SLOTS = nil
        NUM_BAG_SLOTS = nil
        GetContainerNumSlots = nil
        GetContainerItemInfo = nil
        C_Container = {
            GetContainerNumSlots = function(bag)
                local b = d.bags[bag]
                return b and #b or 0
            end,
            GetContainerItemInfo = function(bag, slot)
                local b = d.bags[bag]
                return b and b[slot] or nil
            end,
        }
    end

    C_AddOns = {
        IsAddOnLoaded = function(name) return d.loadedAddons[name] == true end,
    }
    IsAddOnLoaded = nil
    EllesmereUIDB = nil

    d.ns = {}
    local chunk = assert(loadfile(root .. "/Core.lua"))
    chunk(ADDON, d.ns)
    local ns = d.ns
    ns.ShowPop = function(self, taken, skipped)
        d.pop = { taken = taken, skipped = skipped }
        return true
    end
    ns.RefreshUI = function() d.refreshCount = (d.refreshCount or 0) + 1 end
    ns.UpdateMinimapButton = function() d.minimapUpdates = (d.minimapUpdates or 0) + 1 end
    ns.OpenSettings = function() d.settingsOpened = (d.settingsOpened or 0) + 1 end
    return ns
end

local function Login(d, accountDB, charDB)
    PopLootForeverDB = accountDB or {}
    PopLootForeverCharDB = charDB or {}
    d:fire("ADDON_LOADED", ADDON)
    d:fire("PLAYER_LOGIN")
    return d.ns
end

local function ResetPass(d, slots)
    d.slots = slots
    d.looted = {}
    d.closed = 0
    d.pop = nil
end

local function Slash(d, msg)
    d.slash.POPLOOTFOREVER(msg)
end

-------------------------------------------------------------------------------
-- 1. Core rules, report, pop arguments, close
-------------------------------------------------------------------------------
local function TestBasicPass()
    local d = NewDriver()
    addItem(d, 100, { name = "Cheap Gray", quality = 0, classID = 15, sellPrice = 500 })
    addItem(d, 200, { name = "Green Armor", quality = 2, classID = 4 })
    addItem(d, 300, { name = "Quest Letter", quality = 0, classID = 12 })
    addItem(d, 400, { name = "Copper Ore", quality = 0, classID = 7, sellPrice = 50 })
    addItem(d, 500, { name = "Valuable Gray", quality = 0, classID = 15, sellPrice = 1500 })
    addItem(d, 600, { name = "Epic Never", quality = 4, classID = 4 })
    addItem(d, 700, { name = "Always Junk", quality = 0, classID = 15 })
    addItem(d, 800, { name = "Locked Green", quality = 2, classID = 4 })
    addItem(d, 900, { name = "Partial Cloth", quality = 0, classID = 15, stack = 10 })
    addItem(d, 950, { name = "Full Cloth", quality = 0, classID = 15, stack = 10 })
    d.bags = {
        [0] = {
            { itemID = 900, stackCount = 8 },
            { itemID = 950, stackCount = 10 },
        },
    }
    local ns = LoadCore(d)
    Login(d, {}, {})
    ns:AddListItem(600, nil, "never")
    ns:AddListItem(700, "|cffa335ee|Hitem:700:0:0:0|h[Always Junk]|h|r", "always")

    ResetPass(d, {
        { type = 2 },                        -- 1 money
        { id = 100 },                        -- 2 cheap gray: left
        { id = 200 },                        -- 3 green: taken
        { id = 300 },                        -- 4 quest item: taken
        { id = 400 },                        -- 5 ore: taken (mats)
        { id = 500 },                        -- 6 valuable gray: taken (price)
        { id = 600 },                        -- 7 epic on never list: left
        { id = 700 },                        -- 8 junk on always list: taken
        { id = 800, locked = true },         -- 9 locked: silent
        { id = 900, count = 2 },             -- 10 partial stack top-up: taken
        { id = 950, count = 1 },             -- 11 full stack: left
        { type = 3 },                        -- 12 currency: taken
    })
    d:fire("LOOT_OPENED", false)

    eq(table.concat(d.looted, ","), "12,10,8,6,5,4,3,1", "loots wanted slots in descending order")
    eq(d.closed, 1, "closes the loot window once")
    eq(ns.db.autoLootOff, true, "remembers it turned Blizzard Auto Loot off")
    check(hasMessage(d, "auto loot in the game settings is off now"), "announces Auto Loot change")
    check(d.pop ~= nil, "shows the pop")
    if d.pop then
        eq(#d.pop.taken, 8, "pop taken count")
        eq(#d.pop.skipped, 3, "pop skipped count")
        local money = d.pop.taken[1]
        eq(money.kind, "money", "money entry kind")
        eq(money.name, "Money", "money entry has a name")
        local green = hasEntry(d.pop.taken, 200)
        check(green ~= nil, "green item is in taken")
        check(hasEntry(d.pop.skipped, 100) ~= nil, "cheap gray is in skipped")
        check(hasEntry(d.pop.skipped, 600) ~= nil, "never-list epic is in skipped")
        check(hasEntry(d.pop.skipped, 950) ~= nil, "full-stack item is in skipped")
        check(hasEntry(d.pop.skipped, 800) == nil, "locked item is not in skipped")
        local quest = hasEntry(d.pop.taken, 300)
        check(quest ~= nil and quest.quality == 0, "quest item entry keeps its quality")
    end
    local report
    for i = 1, #d.messages do
        if d.messages[i]:find("left on the corpse:", 1, true) then report = d.messages[i] end
    end
    check(report ~= nil, "chat report line is printed")
    if report then
        check(report:find("Cheap Gray", 1, true) ~= nil, "report lists cheap gray")
        check(report:find("Epic Never", 1, true) ~= nil, "report lists never-list item")
        check(report:find("Full Cloth", 1, true) ~= nil, "report lists full-stack item")
        check(report:find("Locked Green", 1, true) == nil, "report omits locked item")
        check(report:find("Money", 1, true) == nil, "report omits money")
    end
    d:fire("LOOT_CLOSED")
end

-------------------------------------------------------------------------------
-- 2. Asynchronous slot clearing and repeated passes
-------------------------------------------------------------------------------
local function TestAsyncClear()
    local d = NewDriver()
    addItem(d, 200, { name = "Green Armor", quality = 2, classID = 4 })
    addItem(d, 100, { name = "Cheap Gray", quality = 0, classID = 15 })
    d.sync = false
    LoadCore(d)
    Login(d, {}, {})

    ResetPass(d, { { id = 100 }, { id = 200 } })
    d:fire("LOOT_OPENED", false)
    eq(table.concat(d.looted, ","), "2", "only the wanted slot is looted")
    eq(d.closed, 0, "does not close before slots clear")
    check(d.pop ~= nil, "pop available after pass")
    if d.pop then eq(#d.pop.taken, 0, "taken is empty until slots clear") end

    d:fire("LOOT_SLOT_CLEARED", 2)
    eq(d.closed, 1, "closes after the last wanted slot clears")
    eq(#d.pop.taken, 1, "popped entry appears when its slot clears")
    eq(d.pop.taken[1].id, 200, "cleared slot recorded as taken")
    d:fire("LOOT_SLOT_CLEARED", 2)
    eq(#d.pop.taken, 1, "duplicate clear does not double count")
    d:fire("LOOT_CLOSED")

    d.sync = true
    ResetPass(d, { { id = 200 } })
    d:fire("LOOT_OPENED", false)
    eq(table.concat(d.looted, ","), "1", "a second pass loots again after LOOT_CLOSED")
    eq(d.closed, 1, "second pass closes again")
    d:fire("LOOT_CLOSED")
end

-------------------------------------------------------------------------------
-- 3. Bypasses and toggles
-------------------------------------------------------------------------------
local function TestBypasses()
    local d = NewDriver()
    addItem(d, 200, { name = "Green Armor", quality = 2, classID = 4 })
    local ns = LoadCore(d)
    Login(d, {}, {})

    d.shift = true
    ResetPass(d, { { id = 200 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 0, "Shift leaves everything")
    eq(d.closed, 0, "Shift does not close")
    d:fire("LOOT_CLOSED")

    d.shift = false
    d.ctrl = true
    ResetPass(d, { { id = 200 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 0, "Ctrl opens the window untouched")
    eq(d.closed, 0, "Ctrl does not close")
    d:fire("LOOT_CLOSED")

    d.ctrl = false
    ResetPass(d, { { id = 200 } })
    d:fire("LOOT_READY", true)
    eq(#d.looted, 0, "auto-looted LOOT_READY is skipped")
    d:fire("LOOT_CLOSED")

    ns:SetEnabled(false)
    eq(ns.toggles.enabled, false, "SetEnabled(false) updates toggle")
    eq(d.cvar, true, "disabling restores Blizzard Auto Loot when claimed")
    eq(ns.db.autoLootOff, nil, "claim is cleared after restore")
    ResetPass(d, { { id = 200 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 0, "disabled filter does not loot")
    d:fire("LOOT_CLOSED")

    ns:SetEnabled(true)
    eq(d.cvar, false, "enabling turns Blizzard Auto Loot off again")
    eq(ns.db.autoLootOff, true, "claim recorded on account DB")

    ResetPass(d, { { id = 200 } })
    d:fire("LOOT_READY", false)
    eq(table.concat(d.looted, ","), "1", "LOOT_READY(false) still loots")
    eq(d.closed, 1, "LOOT_READY(false) can close when LOOT_OPENED is absent")
    d:fire("LOOT_OPENED", false)
    eq(d.closed, 1, "later LOOT_OPENED does not close twice")
    eq(#d.looted, 1, "later LOOT_OPENED does not loot twice")
    d:fire("LOOT_CLOSED")

    ResetPass(d, { { id = 200 } })
    d:fire("LOOT_OPENED", false)
    eq(d.closed, 1, "normal LOOT_OPENED still works")
    d:fire("LOOT_READY", false)
    eq(d.closed, 1, "LOOT_READY after LOOT_OPENED does not close twice")
    eq(#d.looted, 1, "LOOT_READY after LOOT_OPENED does not loot twice")
    d:fire("LOOT_CLOSED")

    ns.toggles.close = false
    ResetPass(d, { { id = 200 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 1, "loots with close disabled")
    eq(d.closed, 0, "close disabled leaves the window open")
    d:fire("LOOT_CLOSED")
    ns.toggles.close = true
end

-------------------------------------------------------------------------------
-- 4. Rule toggles and edge cases
-------------------------------------------------------------------------------
local function TestRules()
    local d = NewDriver()
    addItem(d, 100, { name = "Cheap Gray", quality = 0, classID = 15, sellPrice = 500 })
    addItem(d, 200, { name = "Green Armor", quality = 2, classID = 4 })
    addItem(d, 400, { name = "Copper Ore", quality = 0, classID = 7 })
    addItem(d, 500, { name = "Valuable Gray", quality = 0, classID = 15, sellPrice = 1500 })
    addItem(d, 900, { name = "Partial Cloth", quality = 0, classID = 15, stack = 10 })
    addItem(d, 1100, { name = "Rare Blade", quality = 3, classID = 2 })
    addItem(d, 1200, { name = "Mystery Relic", quality = 0, classID = 15 })
    addItem(d, 1300, { name = "Uncached Valuable", quality = 0, classID = 15, sellPrice = 5000, uncached = true })
    addItem(d, 211780, { name = "Scroll of Comprehension", quality = 0, classID = 0 })
    d.bags = { [0] = { { itemID = 900, stackCount = 8 } } }
    local ns = LoadCore(d)
    Login(d, {}, {})

    ns.toggles.mats = false
    ResetPass(d, { { id = 400 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 0, "mats off leaves trade goods")
    d:fire("LOOT_CLOSED")

    ns.toggles.mats = true
    ns.toggles.useValue = false
    ResetPass(d, { { id = 500 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 0, "useValue off leaves valuable gray")
    d:fire("LOOT_CLOSED")

    ns.toggles.useValue = true
    ns.toggles.stack = false
    ResetPass(d, { { id = 900, count = 1 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 0, "stack off leaves partial-stack fills")
    d:fire("LOOT_CLOSED")
    ns.toggles.stack = true

    ns.toggles.minQuality = 3
    ResetPass(d, { { id = 200 }, { id = 1100 } })
    d:fire("LOOT_OPENED", false)
    eq(table.concat(d.looted, ","), "2", "minQuality 3 takes rare but not green (slot 2)")
    d:fire("LOOT_CLOSED")

    ns.toggles.minQuality = 0
    ResetPass(d, { { id = 1050 } }) -- unknown item: GetLootSlotInfo quality is nil
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 1, "missing quality normalised to common passes minQuality 0")
    d:fire("LOOT_CLOSED")

    ns.toggles.minQuality = 2
    ResetPass(d, { { id = 1050 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 0, "missing quality normalised to common fails minQuality 2")
    check(d.pop and #d.pop.skipped == 1 and d.pop.skipped[1].quality == 1,
        "missing quality is normalised to common for the pop")
    d:fire("LOOT_CLOSED")

    ns.toggles.mageScrolls = true
    d.unitClass = "WARRIOR"
    ResetPass(d, { { id = 211780 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 0, "non-mage leaves comprehension scrolls")
    d:fire("LOOT_CLOSED")

    d.unitClass = "MAGE"
    ResetPass(d, { { id = 211780 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 1, "mage takes comprehension scrolls")
    d:fire("LOOT_CLOSED")

    ns.toggles.mageScrolls = false
    ResetPass(d, { { id = 211780 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 0, "mageScrolls off leaves scrolls")
    d:fire("LOOT_CLOSED")
    ns.toggles.mageScrolls = true
    d.unitClass = "WARRIOR"

    -- Item unknown to ItemInstant: ID must still come from the loot link.
    ns:AddListItem(1200, nil, "always")
    ResetPass(d, { { id = 1200 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 1, "always list matches an item unknown to GetItemInfoInstant")
    d:fire("LOOT_CLOSED")

    -- Vendor price needs cached item info; uncached items are left for now.
    ResetPass(d, { { id = 1300 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 0, "uncached item cannot be valued yet")
    d:fire("LOOT_CLOSED")

    -- Table-shaped C_Item.GetItemInfo.
    d.itemInfoTableShape = true
    ResetPass(d, { { id = 500 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 1, "table-shaped GetItemInfo value rule works")
    d:fire("LOOT_CLOSED")
    d.itemInfoTableShape = false

    -- Legacy raw item APIs and legacy container returns.
    local d2 = NewDriver()
    addItem(d2, 500, { name = "Valuable Gray", quality = 0, classID = 15, sellPrice = 1500 })
    addItem(d2, 900, { name = "Partial Cloth", quality = 0, classID = 15, stack = 10 })
    d2.bags = { [0] = { { itemID = 900, stackCount = 8 } } }
    LoadCore(d2, { legacyItems = true, legacyBags = true })
    Login(d2, {}, {})
    ResetPass(d2, { { id = 500 }, { id = 900, count = 2 } })
    d2:fire("LOOT_OPENED", false)
    eq(table.concat(d2.looted, ","), "2,1", "legacy item and container APIs work")
    d2:fire("LOOT_CLOSED")
end

-------------------------------------------------------------------------------
-- 5. Lists
-------------------------------------------------------------------------------
local function TestLists()
    local d = NewDriver()
    addItem(d, 100, { name = "Cheap Gray", quality = 4, classID = 15 })
    local ns = LoadCore(d)
    Login(d, {}, {})

    ns:AddListItem(100, nil, "always")
    eq(ns:Lists().always[100], "item:100", "add always list stores fallback link")
    ns:AddListItem(100, "|cff1eff00|Hitem:100:0:0:0|h[Cheap Gray]|h|r", "never")
    check(ns:Lists().always[100] == nil, "moving to never clears always")
    eq(ns:Lists().never[100], "|cff1eff00|Hitem:100:0:0:0|h[Cheap Gray]|h|r", "never stores link")

    ResetPass(d, { { id = 100 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 0, "never list beats epic quality")
    d:fire("LOOT_CLOSED")

    ns:AddListItem(100, nil, "always")
    ResetPass(d, { { id = 100 } })
    d:fire("LOOT_OPENED", false)
    eq(#d.looted, 1, "always list takes item")
    d:fire("LOOT_CLOSED")

    ns:AddListItem(100, {}, "never") -- corrupt link argument
    eq(type(ns:Lists().never[100]), "string", "non-string link is normalised")
end

-------------------------------------------------------------------------------
-- 6. Slash commands
-------------------------------------------------------------------------------
local function TestCommands()
    local d = NewDriver()
    addItem(d, 2589, { name = "Linen Cloth", quality = 1, classID = 7 })
    local ns = LoadCore(d)
    Login(d, {}, {})

    Slash(d, "quality 3")
    eq(ns.toggles.minQuality, 3, "/poploot quality 3")
    Slash(d, "quality 9")
    eq(ns.toggles.minQuality, 3, "invalid quality ignored")
    check(hasMessage(d, "need a number from 0 to 4"), "invalid quality message")

    Slash(d, "value 1.5")
    eq(ns.toggles.unitPrice, 150, "/poploot value 1.5 = 150 copper")
    Slash(d, "value 0,05")
    eq(ns.toggles.unitPrice, 5, "/poploot value accepts comma decimal")
    Slash(d, "value -2")
    eq(ns.toggles.unitPrice, 5, "negative value ignored")

    Slash(d, "add 12345")
    eq(ns:Lists().always[12345], "item:12345", "/poploot add by ID")
    local link = "|cffffffff|Hitem:2589:0:0:0|h[Linen Cloth]|h|r"
    Slash(d, "add " .. link)
    eq(ns:Lists().always[2589], link, "/poploot add by link keeps link")
    Slash(d, "ignore 2589")
    eq(ns:Lists().never[2589], "|cff1fffff|Hitem:2589:0:0:0|h[Linen Cloth]|h|r",
        "/poploot ignore moves item to never list with its link")
    check(ns:Lists().always[2589] == nil, "ignore removes from always list")
    Slash(d, "list")
    check(hasMessage(d, "always take: item:12345"), "list shows always items")
    check(hasMessage(d, "never take:") and hasMessage(d, "Linen Cloth"), "list shows never items")
    Slash(d, "forget 2589")
    check(ns:Lists().never[2589] == nil, "forget clears never list")
    Slash(d, "add")
    check(hasMessage(d, "paste an item link"), "add without argument explains usage")

    Slash(d, "off")
    eq(ns.toggles.enabled, false, "/poploot off")
    eq(d.cvar, true, "off restores Auto Loot")
    Slash(d, "on")
    eq(ns.toggles.enabled, true, "/poploot on")
    eq(d.cvar, false, "on disables Auto Loot again")
    Slash(d, "restoreautoloot")
    eq(ns.toggles.enabled, false, "restoreautoloot disables the filter")
    eq(d.cvar, true, "restoreautoloot turns Auto Loot on")
    eq(ns.db.autoLootOff, nil, "restoreautoloot clears claim")

    Slash(d, "preview")
    check(d.pop ~= nil and hasMessage(d, "popped a preview"), "/poploot preview shows pop")
    Slash(d, "")
    eq(d.settingsOpened, 1, "/poploot opens settings")
    Slash(d, "help")
    check(hasMessage(d, "/poploot restoreautoloot"), "help lists restoreautoloot")
    check((d.refreshCount or 0) > 0, "commands refresh the UI")
end

-------------------------------------------------------------------------------
-- 7. Account-level Auto Loot claim and migrations
-------------------------------------------------------------------------------
local function TestAutoLootOwnership()
    -- Character A enables the filter and turns the account CVar off.
    local dA = NewDriver()
    LoadCore(dA)
    local accountDB, charA = {}, {}
    Login(dA, accountDB, charA)
    eq(dA.cvar, false, "first login turns Auto Loot off")
    eq(accountDB.autoLootOff, true, "claim stored on account DB")
    eq(charA.turnedOffAutoLoot, nil, "no per-character claim flag written")

    -- Character B logs in with the filter disabled: it must restore the CVar.
    local dB = NewDriver()
    LoadCore(dB, { cvar = false })
    local charB = { enabled = false }
    dB.cvarWrites = 0
    Login(dB, accountDB, charB)
    eq(dB.cvar, true, "second character with filter off restores account Auto Loot")
    eq(accountDB.autoLootOff, nil, "claim cleared after restore")
    eq(dB.cvarWrites, 1, "restore wrote the CVar once")

    -- Version 1.2.0 stored the claim per character.
    local dOld = NewDriver()
    LoadCore(dOld, { cvar = false })
    local oldAccount, oldChar = {}, { enabled = false, turnedOffAutoLoot = true }
    Login(dOld, oldAccount, oldChar)
    eq(oldChar.turnedOffAutoLoot, nil, "old per-character claim is removed")
    eq(oldAccount.autoLootOff, nil, "old claim restored then cleared")
    eq(dOld.cvar, true, "old per-character claim still restores account CVar")
    eq(oldAccount.autoLootClaimMigrated, true, "migration marker stored")

    -- Legacy account flag: notice once, claim migrated once.
    local dLegacy = NewDriver()
    LoadCore(dLegacy, { cvar = false })
    local legacyAccount = { turnedOffAutoLoot = true }
    local legacyChar = { enabled = false }
    Login(dLegacy, legacyAccount, legacyChar)
    check(hasMessage(dLegacy, "older PopLoot version"), "legacy notice printed")
    eq(legacyAccount.legacyAutoLootNotice, true, "legacy notice marked as shown")
    eq(legacyAccount.autoLootOff, nil, "legacy claim restored then cleared")
    eq(dLegacy.cvar, true, "legacy claim restored CVar")

    -- Next login: no repeated notice, no repeated CVar write.
    local dAgain = NewDriver()
    LoadCore(dAgain, { cvar = true })
    local charAgain = { enabled = false }
    Login(dAgain, legacyAccount, charAgain)
    check(not hasMessage(dAgain, "older PopLoot version"), "legacy notice is one-time")
    eq(dAgain.cvarWrites, 0, "stale legacy flag does not re-claim on later logins")

    -- Fresh install with the filter disabled leaves Auto Loot untouched.
    local dOff = NewDriver()
    LoadCore(dOff, { cvar = true })
    Login(dOff, {}, { enabled = false })
    eq(dOff.cvar, true, "fresh disabled install leaves Auto Loot alone")
    eq(dOff.cvarWrites, 0, "fresh disabled install writes no CVar")
end

-------------------------------------------------------------------------------
-- 8. Corrupt SavedVariables are normalised
-------------------------------------------------------------------------------
local function TestSavedVariables()
    local d = NewDriver()
    local ns = LoadCore(d)
    local account = {
        chars = "bad", minQuality = "x", unitPrice = -5,
        minimap = { hide = true, angle = "x" },
        toastPos = { x = "no", y = 5 },
    }
    local char = {
        enabled = "yes", minQuality = 99, unitPrice = 1 / 0, minimapAngle = 0 / 0,
        toastPos = { x = 0 / 0, y = 1 },
    }
    Login(d, account, char)
    eq(ns.toggles.enabled, true, "non-boolean toggle falls back to default")
    eq(ns.toggles.minQuality, 2, "out-of-range quality falls back")
    eq(ns.toggles.unitPrice, 1000, "infinite price falls back")
    eq(ns.toggles.minimapAngle, 220, "NaN minimap angle falls back")
    eq(ns.toggles.hideMinimap, true, "legacy minimap hide migrated")
    eq(type(ns.toggles.toastPos), "table", "bad toastPos replaced")
    eq(ns.toggles.toastPos.x, 0, "bad toastPos x replaced")
    eq(ns.toggles.toastPos.y, 140, "bad toastPos y replaced")
    local lists = ns:Lists()
    check(type(lists.always) == "table" and type(lists.never) == "table",
        "lists repaired for the character")

    -- Non-default valid values survive; angle is wrapped to 0..360.
    local d2 = NewDriver()
    local ns2 = LoadCore(d2)
    Login(d2, {}, { minimapAngle = 400, toastPos = { x = 12, y = -30 }, unitPrice = 12.9, minQuality = 3.7 })
    near(ns2.toggles.minimapAngle, 40, "minimap angle wrapped modulo 360")
    eq(ns2.toggles.toastPos.x, 12, "valid toastPos x kept")
    eq(ns2.toggles.toastPos.y, -30, "valid toastPos y kept")
    eq(ns2.toggles.unitPrice, 12, "unitPrice floored")
    eq(ns2.toggles.minQuality, 3, "minQuality floored")
end

-------------------------------------------------------------------------------
-- 9. Legacy item-list migration and conflict warning
-------------------------------------------------------------------------------
local function TestLegacyMigrationAndConflicts()
    local d = NewDriver()
    addItem(d, 700, { name = "Legacy Always", quality = 0, classID = 15 })
    local ns = LoadCore(d)
    d.loadedAddons.LootFilterForever = true
    local account = {
        always = { [700] = "|cffffffff|Hitem:700:0:0:0|h[Legacy Always]|h|r" },
        never = { [800] = "|cffffffff|Hitem:800:0:0:0|h[Legacy Never]|h|r" },
    }
    Login(d, account, {})
    local lists = ns:Lists()
    eq(lists.always[700], "|cffffffff|Hitem:700:0:0:0|h[Legacy Always]|h|r", "legacy always list migrated")
    eq(lists.never[800], "|cffffffff|Hitem:800:0:0:0|h[Legacy Never]|h|r", "legacy never list migrated")
    check(hasMessage(d, "another loot filter is loaded (LootFilter Forever)"), "rival filter warning")
    check(hasMessage(d, "EllesmereUI") == false, "no EllesmereUI warning without its DB")
end

TestBasicPass()
TestAsyncClear()
TestBypasses()
TestRules()
TestLists()
TestCommands()
TestAutoLootOwnership()
TestSavedVariables()
TestLegacyMigrationAndConflicts()

io.write(("core tests: %d passed, %d failed\n"):format(passed, failed))
if failed > 0 then os.exit(1) end
