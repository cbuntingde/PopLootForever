-------------------------------------------------------------------------------
--  PopLoot Forever
--  When a loot window opens, take only what is wanted, then close it.
--
--  Always: money and currencies, quest items, bags and keys, the always list.
--  By settings: quality threshold, profession materials, mage scrolls,
--  vendor price per unit, and top-ups of partial stacks already in the bags.
--  Shift while looting takes everything; Ctrl opens the window untouched.
--
--  /poploot: settings   |   Esc -> Options -> AddOns -> PopLoot Forever
-------------------------------------------------------------------------------

local ADDON, ns = ...

ns.VERSION = "1.2.1"
ns.PREFIX  = "|cffd4af37PopLoot|r"
ns.GOLD    = { 0.831, 0.686, 0.216 }
ns.ICON    = "Interface\\AddOns\\PopLootForever\\Media\\PopLootForever"

local TOGGLE_DEFAULTS = {
    enabled     = true,
    useValue    = true,   -- take low-quality items that sell well
    mats        = true,   -- trade goods, recipes, gems, reagents
    mageScrolls = true,
    stack       = true,   -- fill partial stacks instead of wasting a slot
    close       = true,   -- close the window once the wanted loot is taken
    report      = true,   -- chat line listing what was left
    toast       = true,   -- on-screen pop summarising the pass
}

-- Everything in CHAR_DEFAULTS and TOGGLE_DEFAULTS is stored per character.
local CHAR_DEFAULTS = {
    minQuality   = 2,      -- 0 poor, 1 common, 2 uncommon, 3 rare, 4 epic
    unitPrice    = 1000,   -- copper per unit: 1000 = 10 silver
    minimapAngle = 220,
    toastPos     = { x = 0, y = 140 },
}

local DEFAULTS = {
    chars = {},            -- [character] = { always = {id=link}, never = {id=link} }
}

local function IsFinite(value)
    return type(value) == "number" and value == value
        and value ~= math.huge and value ~= -math.huge
end

local function CopyDefaults(source, target)
    for key, value in pairs(source) do
        if type(value) == "table" then
            if type(target[key]) ~= "table" then target[key] = {} end
            CopyDefaults(value, target[key])
        elseif target[key] == nil then
            target[key] = value
        end
    end
end

ns.db = nil

function ns:Print(message)
    DEFAULT_CHAT_FRAME:AddMessage(self.PREFIX .. " " .. tostring(message))
end

-------------------------------------------------------------------------------
--  Item lists, kept per character.
-------------------------------------------------------------------------------
function ns:CharKey()
    local name = UnitName("player") or "Player"
    local realm = (GetRealmName and GetRealmName()) or "Realm"
    return name .. "-" .. realm
end

function ns:Lists()
    local db = self.db
    if not db then return { always = {}, never = {} } end
    db.chars = db.chars or {}
    local key = self:CharKey()
    local lists = db.chars[key]
    if type(lists) ~= "table" then
        lists = {}
        db.chars[key] = lists
    end
    if type(lists.always) ~= "table" then lists.always = {} end
    if type(lists.never) ~= "table" then lists.never = {} end
    return lists
end

function ns:AddListItem(id, link, kind)
    if not id then return end
    kind = kind == "never" and "never" or "always"
    if type(link) ~= "string" or link == "" then link = "item:" .. id end
    local lists = self:Lists()
    lists.always[id], lists.never[id] = nil, nil
    lists[kind][id] = link
end

function ns:RemoveListItem(id, kind)
    if not id then return end
    kind = kind == "never" and "never" or "always"
    self:Lists()[kind][id] = nil
end

function ns:Who()
    return UnitName("player") or "this character"
end

local function MigrateLists()
    local db = ns.db
    local lists = ns:Lists()
    if lists.legacyImported then return end
    if type(db.always) == "table" then
        for id, link in pairs(db.always) do
            if lists.always[id] == nil and lists.never[id] == nil then
                lists.always[id] = link
            end
        end
    end
    if type(db.never) == "table" then
        for id, link in pairs(db.never) do
            if lists.always[id] == nil and lists.never[id] == nil then
                lists.never[id] = link
            end
        end
    end
    lists.legacyImported = true
end

-------------------------------------------------------------------------------
--  API shims: Forever answers through C_Item, and the shape differs between
--  builds (multi-value versus table), so normalise both.
-------------------------------------------------------------------------------
local rawItemInfo   = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local rawInstant    = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local GetCVarBool   = (C_CVar and C_CVar.GetCVarBool) or GetCVarBool
local SetCVar       = (C_CVar and C_CVar.SetCVar) or SetCVar
local IsAddOnLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded

local function ItemInfo(query)
    if not rawItemInfo or not query then return nil end
    local a, b, c, d, e, f, g, h, i, j, k = rawItemInfo(query)
    if type(a) == "table" then
        local t = a
        return t.itemName or t.name,
               t.itemLink or t.link,
               t.itemQuality or t.quality,
               t.itemLevel,
               t.itemMinLevel,
               t.itemType,
               t.itemSubType,
               t.itemStackCount or t.stackCount,
               t.itemEquipLoc,
               t.itemTexture or t.icon or t.itemIcon,
               t.sellPrice or t.vendorPrice
    end
    return a, b, c, d, e, f, g, h, i, j, k
end
ns.ItemInfo = ItemInfo

local function ItemInstant(query)
    if not rawInstant or not query then return nil end
    local a, b, c, d, e, f = rawInstant(query)
    if type(a) == "table" then
        local t = a
        return t.id or t.itemID, t.itemType or t.type, t.itemSubType or t.subType,
               t.itemEquipLoc or t.equipLoc, t.itemTexture or t.icon, t.classID or t.itemClassID
    end
    return a, b, c, d, e, f
end
ns.ItemInstant = ItemInstant

local ContainerNumSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
local ContainerItemInfo = (C_Container and C_Container.GetContainerItemInfo) or GetContainerItemInfo

local NUM_LEGACY_BAGS = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4

local LT = (Enum and Enum.LootSlotType) or {}
local SLOT_ITEM     = LT.Item or 1
local SLOT_MONEY    = LT.Money or 2
local SLOT_CURRENCY = LT.Currency or 3

local IC = (Enum and Enum.ItemClass) or {}
local ALWAYS_CLASS = {
    [IC.Questitem or 12] = true,
    [IC.Container or 1]  = true,
    [IC.Key or 13]       = true,
}
local MATS_CLASS = {
    [IC.Tradegoods or 7] = true,
    [IC.Recipe or 9]     = true,
    [IC.Gem or 3]        = true,
    [IC.Reagent or 5]    = true,
}

local MAGE_SCROLLS = {
    [211780] = true, [211784] = true, [211785] = true, [211786] = true,
    [211787] = true, [211853] = true, [211854] = true, [211855] = true,
    [213543] = true, [213544] = true, [213545] = true, [213546] = true,
    [213547] = true, [281015] = true, [281016] = true, [281017] = true,
    [281018] = true,
}

local QUALITY_NAMES = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic" }
local MAX_QUALITY = 4
local MAX_UNIT_PRICE = 999999999

local function IsMage()
    return select(2, UnitClass("player")) == "MAGE"
end
ns.IsMage = IsMage

local function Money(copper)
    if GetCoinTextureString then return GetCoinTextureString(copper) end
    copper = copper or 0
    return ("%d.%02d"):format(math.floor(copper / 100), copper % 100)
end
ns.Money = Money

local function QualityRGB(q)
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c and c.r then return c.r, c.g, c.b end
    return 1, 1, 1
end
ns.QualityRGB = QualityRGB

local function QualityText(q)
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c and c.hex then return c.hex .. (QUALITY_NAMES[q] or q) .. "|r" end
    return QUALITY_NAMES[q] or tostring(q)
end

-------------------------------------------------------------------------------
--  Partial-stack room across all bags, cached per loot window.
-------------------------------------------------------------------------------
local roomCache = {}

local function StackRoom(itemID)
    local cached = roomCache[itemID]
    if cached then return cached end
    local room = 0
    local maxStack = select(8, ItemInfo(itemID))
    if maxStack and maxStack > 1 and ContainerNumSlots and ContainerItemInfo then
        for bag = 0, NUM_LEGACY_BAGS do
            for slot = 1, (ContainerNumSlots(bag) or 0) do
                local a, b, _, _, _, _, _, _, _, j = ContainerItemInfo(bag, slot)
                local id, count
                if type(a) == "table" then
                    id, count = a.itemID, a.stackCount
                else
                    -- Legacy GetContainerItemInfo: count is the 2nd return, item ID the 10th.
                    id, count = j, b
                end
                if id == itemID and (count or 0) < maxStack then
                    room = room + (maxStack - count)
                end
            end
        end
    end
    roomCache[itemID] = room
    return room
end

-------------------------------------------------------------------------------
--  One loot slot -> take or leave, with an entry for the pop.
--  true: take   false: leave and report   nil: leave silently (locked/roll)
-------------------------------------------------------------------------------
local function Decide(slot)
    local slotType = GetLootSlotType and GetLootSlotType(slot)
    if slotType == SLOT_MONEY or slotType == SLOT_CURRENCY then
        return true, { kind = "money", name = "Money", count = 1 }
    end
    if slotType and slotType ~= SLOT_ITEM then return nil end

    local _, name, quantity, _, quality, locked, isQuestItem, questID = GetLootSlotInfo(slot)
    if locked then return nil end
    quantity = quantity or 1
    quality = quality or 1

    local link = GetLootSlotLink(slot)
    local itemID, classID
    if link then
        itemID, _, _, _, _, classID = ItemInstant(link)
        if not itemID then itemID = tonumber(link:match("item:(%d+)")) end
    end

    local entry = {
        kind    = "item",
        link    = link,
        id      = itemID,
        name    = name,
        quality = quality,
        count   = quantity,
    }
    local lists = ns:Lists()

    if itemID then
        if lists.never[itemID] then return false, entry, true end
        if lists.always[itemID] then return true, entry end
    end
    if isQuestItem or questID or (classID and ALWAYS_CLASS[classID]) then
        return true, entry
    end
    if ns.toggles.mageScrolls and itemID and MAGE_SCROLLS[itemID] and IsMage() then
        return true, entry
    end
    if quality >= ns.toggles.minQuality then return true, entry end
    if ns.toggles.mats and classID and MATS_CLASS[classID] then return true, entry end

    if ns.toggles.useValue then
        local price = link and select(11, ItemInfo(link))
        if price and price >= ns.toggles.unitPrice then return true, entry end
    end

    return false, entry
end

-------------------------------------------------------------------------------
--  Loot pass
-------------------------------------------------------------------------------
local handled, managing, opened, closing = false, false, false, false
local pending, npending = {}, 0
local taken, skipped = {}, {}
local collecting = false

local function TryClose()
    if managing and opened and not closing and not collecting
        and ns.toggles.close and npending <= 0 then
        closing = true
        CloseLoot()
    end
end

local function Describe(entry)
    local label = entry.link or entry.name or "item"
    if entry.count and entry.count > 1 then
        return label .. "|cff808080x" .. entry.count .. "|r"
    end
    return label
end

local function ShowLootResult()
    if ns.toggles.toast and (#taken > 0 or #skipped > 0) then
        ns:ShowPop(taken, skipped)
    end
end

local function HandleLoot(autoLoot)
    if handled then return end
    handled = true
    if not ns.toggles.enabled or autoLoot or IsShiftKeyDown() or IsControlKeyDown() then
        return
    end
    managing = true

    wipe(pending)
    wipe(roomCache)
    npending = 0

    taken, skipped = {}, {}
    collecting = true
    local candidates = {}
    local function Queue(slot, entry)
        pending[slot] = entry
        npending = npending + 1
        if ns.toggles.stack and entry.id then
            roomCache[entry.id] = math.max(0, StackRoom(entry.id) - entry.count)
        end
    end

    for slot = 1, GetNumLootItems() do
        local want, entry, excluded = Decide(slot)
        if want then
            Queue(slot, entry)
        elseif excluded then
            skipped[#skipped + 1] = entry
        elseif want == false then
            candidates[#candidates + 1] = { slot = slot, entry = entry }
        end
    end
    for _, candidate in ipairs(candidates) do
        local entry = candidate.entry
        if ns.toggles.stack and entry.id and StackRoom(entry.id) >= entry.count then
            Queue(candidate.slot, entry)
        else
            skipped[#skipped + 1] = entry
        end
    end

    for slot = GetNumLootItems(), 1, -1 do
        if pending[slot] then LootSlot(slot) end
    end

    if #skipped > 0 then
        if ns.toggles.report then
            local parts = {}
            for i = 1, #skipped do parts[i] = Describe(skipped[i]) end
            ns:Print("|cff9a9a9aleft on the corpse:|r " .. table.concat(parts, ", "))
        end
    end

    collecting = false
    if managing then ShowLootResult() end
    TryClose()
end

-------------------------------------------------------------------------------
--  The game's Auto Loot takes everything by itself; keep it off while enabled.
-------------------------------------------------------------------------------
local function SyncAutoLootCVar(announce)
    local db = ns.db
    if not db or not ns.toggles then return end
    if ns.toggles.enabled then
        if SetCVar and GetCVarBool and GetCVarBool("autoLootDefault") then
            SetCVar("autoLootDefault", "0")
            -- Auto Loot is an account-wide CVar, so the claim lives on the
            -- account DB rather than the character DB.
            db.autoLootOff = true
            if announce then
                ns:Print("auto loot in the game settings is off now; the filter handles it. "
                    .. "Shift while looting takes everything, Ctrl leaves the window open.")
            end
        end
    elseif db.autoLootOff then
        if SetCVar then SetCVar("autoLootDefault", "1") end
        db.autoLootOff = nil
    end
end
ns.SyncAutoLootCVar = SyncAutoLootCVar

local function WarnConflicts()
    local rivals = {}
    if IsAddOnLoaded and IsAddOnLoaded("LootFilterForever") then
        rivals[#rivals + 1] = "LootFilter Forever"
    end
    if IsAddOnLoaded and IsAddOnLoaded("LootSieve") then
        rivals[#rivals + 1] = "LootSieve"
    end
    if #rivals > 0 then
        ns:Print("|cffff7070another loot filter is loaded (" .. table.concat(rivals, ", ")
            .. "): turn one off, or both will loot and report.|r")
    end
    if type(EllesmereUIDB) == "table" and EllesmereUIDB.quickLoot then
        ns:Print("|cffff7070EllesmereUI Quick Loot is on and takes everything; "
            .. "turn it off in /eui.|r")
    end
end

function ns:SetEnabled(enabled, announce)
    if not self.db then return end
    self.toggles.enabled = enabled and true or false
    SyncAutoLootCVar(false)
    if announce then self:Status() end
    if self.RefreshUI then self:RefreshUI() end
    if self.UpdateMinimapButton then self:UpdateMinimapButton() end
end

function ns:Status()
    if not self.toggles then return end
    local parts = { "money", "quest items", QualityText(ns.toggles.minQuality) .. " and above" }
    if ns.toggles.mats then parts[#parts + 1] = "profession materials" end
    if ns.toggles.mageScrolls and IsMage() then parts[#parts + 1] = "mage scrolls" end
    if ns.toggles.useValue then
        parts[#parts + 1] = "anything worth " .. Money(ns.toggles.unitPrice) .. " or more per unit"
    end
    if ns.toggles.stack then parts[#parts + 1] = "partial-stack top-ups" end
    local state = ns.toggles.enabled and "|cff5fd97ffilter on|r" or "|cffe06060filter off|r"
    self:Print(state .. ". Takes: " .. table.concat(parts, ", ") .. ".")
end

-------------------------------------------------------------------------------
--  Commands
-------------------------------------------------------------------------------
local function ItemArg(arg)
    local id = arg:match("item:(%d+)") or arg:match("^%s*(%d+)%s*$")
    id = id and tonumber(id)
    if not id then return nil end
    local link = arg:match("|c%x+|Hitem:.-|h%[.-%]|h|r") or select(2, ItemInfo(id))
    return id, link or ("item:" .. id)
end

local function Help()
    ns:Status()
    ns:Print("/poploot: settings window; /poploot on | off: toggle")
    ns:Print("/poploot quality 0-4: minimum quality (0 poor ... 4 epic)")
    ns:Print("/poploot value N: per-unit vendor price in silver (0.05 = 5 copper)")
    ns:Print("/poploot add [item]: always take for this character; /poploot ignore [item]: never take")
    ns:Print("/poploot forget [item]: remove from the lists; /poploot list: show them")
    ns:Print("/poploot preview: show the loot pop")
    ns:Print("/poploot restoreautoloot: turn off PopLoot and enable Blizzard Auto Loot")
end

SLASH_POPLOOTFOREVER1 = "/poploot"
SLASH_POPLOOTFOREVER2 = "/plf"
SlashCmdList.POPLOOTFOREVER = function(msg)
    if not ns.toggles then return end
    local cmd, arg = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = (cmd or ""):lower()

    if cmd == "" or cmd == "config" or cmd == "options" then
        ns:OpenSettings()
    elseif cmd == "help" then
        Help()
    elseif cmd == "on" or cmd == "off" then
        ns:SetEnabled(cmd == "on", true)
    elseif cmd == "restoreautoloot" then
        ns:SetEnabled(false)
        if ns.db then ns.db.autoLootOff = nil end
        if SetCVar then SetCVar("autoLootDefault", "1") end
        ns:Print("PopLoot is off for this character. Blizzard Auto Loot is on.")
    elseif cmd == "quality" then
        local q = tonumber(arg)
        if q and q >= 0 and q <= MAX_QUALITY then
            ns.toggles.minQuality = math.floor(q)
            ns:Print("taking " .. QualityText(ns.toggles.minQuality) .. " and above.")
        else
            ns:Print("need a number from 0 to 4, for example: /poploot quality 2")
        end
    elseif cmd == "value" then
        local s = tonumber((arg:gsub(",", ".")))
        if s and s >= 0 and s <= MAX_UNIT_PRICE / 100 then
            ns.toggles.unitPrice = math.floor(s * 100 + 0.5)
            ns:Print("taking anything worth " .. Money(ns.toggles.unitPrice) .. " or more per unit.")
        else
            ns:Print("need a price from 0 to 9999999.99 silver, for example: /poploot value 10")
        end
    elseif cmd == "add" or cmd == "ignore" or cmd == "forget" then
        local id, link = ItemArg(arg)
        if not id then
            ns:Print("paste an item link (Shift-click) or its ID.")
            return
        end
        if cmd == "add" then
            ns:AddListItem(id, link, "always")
            ns:Print("always take for " .. ns:Who() .. ": " .. link)
        elseif cmd == "ignore" then
            ns:AddListItem(id, link, "never")
            ns:Print("never take for " .. ns:Who() .. ": " .. link)
        else
            ns:RemoveListItem(id, "always")
            ns:RemoveListItem(id, "never")
            ns:Print("removed for " .. ns:Who() .. ": " .. link)
        end
    elseif cmd == "list" then
        local lists = ns:Lists()
        local a, b = {}, {}
        for _, link in pairs(lists.always) do a[#a + 1] = link end
        for _, link in pairs(lists.never) do b[#b + 1] = link end
        ns:Print("lists for " .. ns:Who() .. ":")
        ns:Print("always take: " .. (#a > 0 and table.concat(a, ", ") or "empty"))
        ns:Print("never take: " .. (#b > 0 and table.concat(b, ", ") or "empty"))
    elseif cmd == "preview" then
        if ns:ShowPop() then
            ns:Print("popped a preview.")
        end
    else
        Help()
        return
    end
    if ns.RefreshUI then ns:RefreshUI() end
end

-------------------------------------------------------------------------------
--  Events
-------------------------------------------------------------------------------
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("LOOT_READY")
events:RegisterEvent("LOOT_OPENED")
events:RegisterEvent("LOOT_SLOT_CLEARED")
events:RegisterEvent("LOOT_CLOSED")
events:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if arg1 ~= ADDON then return end
        if type(PopLootForeverDB) ~= "table" then PopLootForeverDB = {} end
        ns.db = PopLootForeverDB
        CopyDefaults(DEFAULTS, ns.db)
        if type(PopLootForeverCharDB) ~= "table" then PopLootForeverCharDB = {} end
        ns.toggles = PopLootForeverCharDB
        -- Keep the legacy account values as a migration seed for other characters.
        for key, default in pairs(TOGGLE_DEFAULTS) do
            if type(ns.toggles[key]) ~= "boolean" then
                local previous = ns.db[key]
                if type(previous) ~= "boolean" then previous = default end
                ns.toggles[key] = previous
            end
        end
        local legacyMinimap = type(ns.db.minimap) == "table" and ns.db.minimap or {}
        if type(ns.toggles.hideMinimap) ~= "boolean" then
            ns.toggles.hideMinimap = legacyMinimap.hide == true
        end
        local seeds = {
            minQuality   = ns.db.minQuality,
            unitPrice    = ns.db.unitPrice,
            minimapAngle = legacyMinimap.angle,
            toastPos     = ns.db.toastPos,
        }
        for key, default in pairs(CHAR_DEFAULTS) do
            if ns.toggles[key] == nil then
                local seed = seeds[key]
                local value = type(seed) == type(default) and seed or default
                if type(value) == "table" then
                    local copy = {}
                    for k, v in pairs(value) do copy[k] = v end
                    value = copy
                end
                ns.toggles[key] = value
            end
        end
        local quality, price = ns.toggles.minQuality, ns.toggles.unitPrice
        if not IsFinite(quality) or not (quality >= 0 and quality <= MAX_QUALITY) then
            quality = CHAR_DEFAULTS.minQuality
        end
        if not IsFinite(price) or not (price >= 0 and price <= MAX_UNIT_PRICE) then
            price = CHAR_DEFAULTS.unitPrice
        end
        ns.toggles.minQuality, ns.toggles.unitPrice = math.floor(quality), math.floor(price)
        if not IsFinite(ns.toggles.minimapAngle) then
            ns.toggles.minimapAngle = CHAR_DEFAULTS.minimapAngle
        else
            ns.toggles.minimapAngle = ns.toggles.minimapAngle % 360
        end
        local pos = ns.toggles.toastPos
        if type(pos) ~= "table" or not IsFinite(pos.x) or not IsFinite(pos.y) then
            ns.toggles.toastPos = { x = CHAR_DEFAULTS.toastPos.x, y = CHAR_DEFAULTS.toastPos.y }
        end
        -- Auto Loot is an account-wide CVar; migrate the old per-character
        -- ownership flag once so another character can still restore it.
        if not ns.db.autoLootClaimMigrated then
            ns.db.autoLootClaimMigrated = true
            if ns.toggles.turnedOffAutoLoot == true then
                ns.toggles.turnedOffAutoLoot = nil
                ns.db.autoLootOff = true
            end
            if ns.db.turnedOffAutoLoot == true then ns.db.autoLootOff = true end
        end
        if ns.toggles.legacyAutoLootNotice == true then
            ns.toggles.legacyAutoLootNotice = nil
            ns.db.legacyAutoLootNotice = true
        end
        return
    end
    if not ns.db then return end

    if event == "PLAYER_LOGIN" then
        MigrateLists()
        if ns.db.turnedOffAutoLoot == true and not ns.db.legacyAutoLootNotice then
            ns.db.legacyAutoLootNotice = true
            ns:Print("An older PopLoot version changed Blizzard Auto Loot. To turn it back on, use /poploot restoreautoloot.")
        end
        SyncAutoLootCVar(true)
        WarnConflicts()
        if ns.CreateMinimapButton then ns:CreateMinimapButton() end
        if ns.BuildSettingsPanel then ns:BuildSettingsPanel() end
        if ns.UpdateMinimapButton then ns:UpdateMinimapButton() end
    elseif event == "LOOT_READY" then
        HandleLoot(arg1)
        if managing and not opened and not closing then
            opened = true
            TryClose()
        end
    elseif event == "LOOT_OPENED" then
        HandleLoot(arg1)
        opened = true
        TryClose()
    elseif event == "LOOT_SLOT_CLEARED" then
        local entry = managing and pending[arg1]
        if entry then
            pending[arg1] = nil
            npending = npending - 1
            taken[#taken + 1] = entry
            if not collecting then
                ShowLootResult()
                TryClose()
            end
        end
    elseif event == "LOOT_CLOSED" then
        if managing and collecting then ShowLootResult() end
        handled, managing, opened, closing = false, false, false, false
        collecting = false
        wipe(pending)
        npending = 0
    end
end)
