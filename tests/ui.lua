-- Offline UI smoke tests for PopLoot Forever (Lua 5.1, no game client).
-- Uses a permissive frame mock to exercise Core.lua + UI.lua event flow.
-- Usage: lua5.1 tests/ui.lua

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
    if type(actual) ~= "number" or math.abs(actual - expected) > 1e-4 then
        return check(false, label .. " (expected " .. tostring(expected)
            .. ", got " .. tostring(actual) .. ")")
    end
    return check(true, label)
end

local messages = {}

local function hasMessage(needle)
    for i = 1, #messages do
        if messages[i]:find(needle, 1, true) then return true end
    end
    return false
end

-------------------------------------------------------------------------------
-- Frame mock
-------------------------------------------------------------------------------
local objects, framesByName = {}, {}
local methods = {}
local FrameMT = { __index = methods }

local function NewObject(kind, name, parent)
    local o = {
        kind = kind, name = name, parent = parent, children = {},
        scripts = {}, events = {}, points = {},
        shown = true, alpha = 1, width = 0, height = 0,
        frameLevel = parent and ((parent.frameLevel or 1) + 1) or 1,
        text = "", vscroll = 0,
    }
    objects[#objects + 1] = o
    if name then framesByName[name] = o end
    if parent and parent.children then parent.children[#parent.children + 1] = o end
    return setmetatable(o, FrameMT)
end

local function M(fn) return fn end

methods.SetPoint = M(function(self, ...) self.points[#self.points + 1] = { ... } end)
methods.ClearAllPoints = M(function(self) self.points = {} end)
methods.SetSize = M(function(self, w, h) self.width, self.height = w or 0, h or 0 end)
methods.GetWidth = M(function(self) return self.width end)
methods.GetHeight = M(function(self) return self.height end)
methods.SetWidth = M(function(self, w) self.width = w end)
methods.SetHeight = M(function(self, h) self.height = h end)
methods.SetAllPoints = M(function(self, other) self.allPoints = other or true end)
methods.SetAlpha = M(function(self, a) self.alpha = a end)
methods.GetAlpha = M(function(self) return self.alpha end)
methods.Show = M(function(self)
    local was = self.shown
    self.shown = true
    if not was and self.scripts.OnShow then self.scripts.OnShow(self) end
end)
methods.Hide = M(function(self)
    local was = self.shown
    self.shown = false
    if was and self.scripts.OnHide then self.scripts.OnHide(self) end
end)
methods.SetShown = M(function(self, v) if v then self:Show() else self:Hide() end end)
methods.IsShown = M(function(self) return self.shown end)
methods.SetScript = M(function(self, n, fn) self.scripts[n] = fn end)
methods.GetScript = M(function(self, n) return self.scripts[n] end)
methods.RegisterEvent = M(function(self, e) self.events[e] = true end)
methods.UnregisterEvent = M(function(self, e) self.events[e] = nil end)
methods.SetText = M(function(self, t) self.text = t or "" end)
methods.GetText = M(function(self) return self.text or "" end)
methods.SetFormattedText = M(function(self, fmt, ...) self.text = string.format(fmt, ...) end)
methods.SetTextColor = M(function(self, r, g, b, a) self.textColor = { r, g, b, a } end)
methods.SetFontObject = M(function(self, f) self.fontObject = f end)
methods.SetJustifyH = M(function(self, j) self.justifyH = j end)
methods.SetWordWrap = M(function(self, w) self.wordWrap = w end)
methods.SetTexture = M(function(self, t) self.texture = t end)
methods.SetVertexColor = M(function(self, r, g, b, a) self.vertexColor = { r, g, b, a } end)
methods.SetDesaturated = M(function(self, v) self.desaturated = v end)
methods.SetBackdrop = M(function(self, b) self.backdrop = b end)
methods.SetBackdropColor = M(function(self, r, g, b, a) self.backdropColor = { r, g, b, a } end)
methods.SetBackdropBorderColor = M(function(self, r, g, b, a) self.backdropBorderColor = { r, g, b, a } end)
methods.EnableMouse = M(function(self, v) self.mouseEnabled = v end)
methods.EnableMouseWheel = M(function(self, v) self.mouseWheel = v end)
methods.RegisterForClicks = M(function(self, ...) self.clicks = { ... } end)
methods.RegisterForDrag = M(function(self, ...) self.drags = { ... } end)
methods.SetMovable = M(function(self, v) self.movable = v end)
methods.StartMoving = M(function(self) self.moving = true end)
methods.StopMovingOrSizing = M(function(self) self.moving = false end)
methods.SetClampedToScreen = M(function(self, v) self.clamped = v end)
methods.SetToplevel = M(function(self, v) self.toplevel = v end)
methods.SetFrameStrata = M(function(self, s) self.strata = s end)
methods.SetFrameLevel = M(function(self, l) self.frameLevel = l end)
methods.GetFrameLevel = M(function(self) return self.frameLevel or 1 end)
methods.GetParent = M(function(self) return self.parent end)
methods.GetCenter = M(function(self) return self.centerX, self.centerY end)
methods.GetEffectiveScale = M(function(self) return 1 end)
methods.CreateTexture = M(function(self) return NewObject("Texture", nil, self) end)
methods.CreateFontString = M(function(self) return NewObject("FontString", nil, self) end)
methods.SetScrollChild = M(function(self, c) self.scrollChild = c end)
methods.GetVerticalScroll = M(function(self) return self.vscroll or 0 end)
methods.SetVerticalScroll = M(function(self, v) self.vscroll = v end)
methods.SetAutoFocus = M(function(self, v) self.autoFocus = v end)
methods.SetNumeric = M(function(self, v) self.numeric = v end)
methods.SetMaxLetters = M(function(self, v) self.maxLetters = v end)
methods.SetTextInsets = M(function(self, l, r, t, b) self.textInsets = { l, r, t, b } end)
methods.HighlightText = M(function(self) self.highlighted = true end)
methods.HasFocus = M(function(self) return self.focused == true end)
methods.SetFocus = M(function(self) self.focused = true end)
methods.ClearFocus = M(function(self) self.focused = false end)
methods.SetChecked = M(function(self, v) self.checked = v end)
methods.GetChecked = M(function(self) return self.checked end)
methods.SetRotation = M(function(self, r) self.rotation = r end)
methods.SetHighlightTexture = M(function(self, t, mode)
    self.highlightTexture = t
    self.highlightMode = mode
    self.highlightObject = self.highlightObject or NewObject("Texture", nil, self)
end)
methods.GetHighlightTexture = M(function(self)
    self.highlightObject = self.highlightObject or NewObject("Texture", nil, self)
    return self.highlightObject
end)
methods.SetShadowColor = M(function(self, r, g, b, a) self.shadowColor = { r, g, b, a } end)
methods.SetShadowOffset = M(function(self, x, y) self.shadowOffset = { x, y } end)
methods.SetOwner = M(function() end) -- never called on widgets

-------------------------------------------------------------------------------
-- Game mocks
-------------------------------------------------------------------------------
local function newFrame(kind, name, parent)
    return NewObject(kind or "Frame", name, parent)
end

UIParent = newFrame("Frame", "UIParent")
UIParent.width, UIParent.height = 1280, 720
UIParent.centerX, UIParent.centerY = 640, 360
UIParent.frameLevel = 1

Minimap = newFrame("Frame", "Minimap")
Minimap.width, Minimap.height = 150, 150
Minimap.centerX, Minimap.centerY = 100, 100
Minimap.frameLevel = 1

local cvar, cvarWrites = true, 0
local cursorType, cursorID, cursorLink
local mouseFocus
local cursorX, cursorY = 0, 0
local unitClass = "WARRIOR"
local items = {
    [2589] = { name = "Linen Cloth", quality = 1, classID = 7, icon = 811 },
    [2770] = { name = "Copper Ore", quality = 1, classID = 7, icon = 812 },
    [818]  = { name = "Small Lustrous Pearl", quality = 2, classID = 15, icon = 813 },
}
local loadRequests = {}
local timers = { after = {}, created = {} }
local registeredCategory
local tooltip = { lines = {}, shown = false }

function tooltip:SetOwner(owner) self.owner = owner end
function tooltip:SetText(text) self.lines = { { text = text } }; self.itemID = nil; self.hyperlink = nil end
function tooltip:AddLine(text) self.lines[#self.lines + 1] = { text = text } end
function tooltip:SetHyperlink(link) self.hyperlink = link; self.itemID = nil; self.lines = { { text = link } } end
function tooltip:SetItemByID(id) self.itemID = id; self.hyperlink = nil; self.lines = { { text = "item " .. id } } end
function tooltip:Show() self.shown = true end
function tooltip:Hide() self.shown = false end

local function resolveID(q)
    if type(q) == "number" then return q end
    if type(q) == "string" then
        local id = q:match("item:(%d+)") or q:match("^%s*(%d+)%s*$")
        return id and tonumber(id) or nil
    end
end

local function itemLink(id)
    local it = items[id]
    return "|cff1eff00|Hitem:" .. id .. ":0:0:0|h[" .. ((it and it.name) or ("Item " .. id)) .. "]|h|r"
end

-- Globals ---------------------------------------------------------------
DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) messages[#messages + 1] = msg end }
wipe = function(t) for k in pairs(t) do t[k] = nil end end
tinsert = table.insert
UISpecialFrames = {}
UnitName = function() return "Tester" end
GetRealmName = function() return "Realm" end
UnitClass = function() return unitClass, unitClass end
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
IsShiftKeyDown = function() return false end
IsControlKeyDown = function() return false end
SlashCmdList = {}
CreateFrame = function(kind, name, parent, template)
    local o = newFrame(kind or "Frame", name, parent or UIParent)
    o.template = template
    if template == "UICheckButtonTemplate" then
        o.Text = newFrame("FontString", nil, o)
    end
    return o
end
GameTooltip = tooltip
UIFrameFadeIn = function(f, _, _, to) f:SetAlpha(to) end
UIFrameFadeOut = function(f, _, _, to) f:SetAlpha(to) end
C_Timer = {
    After = function(delay, fn) timers.after[#timers.after + 1] = { delay = delay, fn = fn } end,
    NewTimer = function(delay, fn)
        local t = { delay = delay, fn = fn, cancelled = false }
        function t:Cancel() self.cancelled = true end
        timers.created[#timers.created + 1] = t
        return t
    end,
}
GetCursorInfo = function() return cursorType, cursorID, cursorLink end
ClearCursor = function() cursorType, cursorID, cursorLink = nil, nil, nil end
GetMouseFocus = function() return mouseFocus end
GetCursorPosition = function() return cursorX, cursorY end
C_Item = {
    GetItemInfo = function(q)
        local id = resolveID(q)
        local it = id and items[id]
        if not it then return nil end
        return it.name, itemLink(id), it.quality or 1, 1, 0, "Misc", "", 1, "",
            it.icon or 134400, it.sellPrice or 0, it.classID or 15
    end,
    GetItemInfoInstant = function(q)
        local id = resolveID(q)
        local it = id and items[id]
        if not it then return nil end
        return id, "Misc", "", "", it.icon or 134400, it.classID or 15, 0
    end,
    RequestLoadItemDataByID = function(id)
        loadRequests[#loadRequests + 1] = id
        return true
    end,
}
C_Container = {
    GetContainerNumSlots = function() return 0 end,
    GetContainerItemInfo = function() return nil end,
}
C_CVar = {
    GetCVarBool = function() return cvar end,
    SetCVar = function(_, value)
        cvarWrites = cvarWrites + 1
        cvar = (value == "1" or value == 1 or value == true)
    end,
}
C_AddOns = { IsAddOnLoaded = function() return false end }
Settings = {
    RegisterCanvasLayoutCategory = function(panel, name)
        local cat = { ID = 7, name = name, panel = panel }
        function cat:GetID() return self.ID end
        return cat, {}
    end,
    RegisterAddOnCategory = function(cat) registeredCategory = cat end,
}
SettingsPanel = newFrame("Frame", "SettingsPanel")
SettingsPanel:SetShown(false)
HideUIPanel = function(f) f:Hide() end
PopLootForeverDB = nil
PopLootForeverCharDB = nil
MiniMapTracking = nil

local function FireScript(obj, name, ...)
    local fn = obj and obj.scripts[name]
    if fn then return fn(obj, ...) end
end

local function FireEvent(event, ...)
    local n = #objects
    for i = 1, n do
        local o = objects[i]
        if o.events[event] then FireScript(o, "OnEvent", event, ...) end
    end
end

local function RunAfters()
    local queued = timers.after
    timers.after = {}
    for i = 1, #queued do queued[i].fn() end
end

local function FindButtonByText(text)
    for i = 1, #objects do
        local o = objects[i]
        if o.kind == "Button" and o.scripts.OnClick then
            for j = 1, #o.children do
                local c = o.children[j]
                if c.kind == "FontString" and c.text == text then return o end
            end
        end
    end
end

local function FindFontStartingWith(prefix)
    for i = 1, #objects do
        local o = objects[i]
        if o.kind == "FontString" and o.text:sub(1, #prefix) == prefix then return o end
    end
end

local function FindCells()
    local cells = {}
    for i = 1, #objects do
        local o = objects[i]
        if o.entryID ~= nil then cells[#cells + 1] = o end
    end
    return cells
end

local function FindCell(id)
    local cells = FindCells()
    for i = #cells, 1, -1 do
        if cells[i].entryID == id then return cells[i] end
    end
end

local function FindListFrame(labelText)
    for i = 1, #objects do
        local o = objects[i]
        if o.scripts.OnReceiveDrag and o.kind == "Frame" then
            for j = 1, #o.children do
                local c = o.children[j]
                if c.kind == "FontString" and c.text == labelText then return o end
            end
        end
    end
end

local function Slash(msg) SlashCmdList.POPLOOTFOREVER(msg) end

-------------------------------------------------------------------------------
-- Load Core and UI, checking for unexpected globals
-------------------------------------------------------------------------------
local beforeGlobals = {}
for k in pairs(_G) do beforeGlobals[k] = true end

local ns = {}
assert(loadfile(root .. "/Core.lua"))(ADDON, ns)
assert(loadfile(root .. "/UI.lua"))(ADDON, ns)

local addedGlobals = {}
for k in pairs(_G) do
    if not beforeGlobals[k] then addedGlobals[k] = true end
end
for _, allowed in ipairs({ "SLASH_POPLOOTFOREVER1", "SLASH_POPLOOTFOREVER2",
    "PopLootForever_OnCompartmentClick" }) do
    check(addedGlobals[allowed] == true, "expected global defined: " .. allowed)
    addedGlobals[allowed] = nil
end
local leaked = {}
for k in pairs(addedGlobals) do leaked[#leaked + 1] = k end
check(#leaked == 0, "no unexpected globals leaked by Core/UI"
    .. (#leaked > 0 and (" (" .. table.concat(leaked, ", ") .. ")") or ""))

-------------------------------------------------------------------------------
-- Login and initial UI construction
-------------------------------------------------------------------------------
PopLootForeverDB = {}
PopLootForeverCharDB = {}
FireEvent("ADDON_LOADED", ADDON)
FireEvent("PLAYER_LOGIN")

local minimapButton = framesByName["PopLootForeverMinimapButton"]
check(minimapButton ~= nil, "minimap button created at login")
check(minimapButton and minimapButton.shown, "minimap button shown")
check(ns.settingsPanel ~= nil, "settings panel built at login")
check(registeredCategory ~= nil and registeredCategory.ID == 7, "settings category registered")
eq(ns.settingsCategoryID, 7, "settings category ID stored")
check(ns.settingsMinimap ~= nil and ns.settingsMinimap.Text ~= nil, "settings checkbox has Text")
eq(ns.settingsMinimap.Text.text, "Show the minimap button", "settings checkbox label")
eq(ns.settingsMinimap.checked, true, "settings checkbox checked by default")
check(framesByName["PopLootForeverOptions"] == nil, "options window created lazily")
eq(ns.toggles.minimapAngle, 220, "default minimap angle")
if minimapButton then
    local p = minimapButton.points[#minimapButton.points]
    local radius = 150 * 0.55 + 4
    near(p[4], math.cos(math.rad(220)) * radius, "minimap button x position")
    near(p[5], math.sin(math.rad(220)) * radius, "minimap button y position")
end

-------------------------------------------------------------------------------
-- Settings window
-------------------------------------------------------------------------------
Slash("")
local win = framesByName["PopLootForeverOptions"]
check(win ~= nil, "slash opens the settings window")
check(win and win.shown, "settings window shown")
check(UISpecialFrames[1] == "PopLootForeverOptions", "window registered in UISpecialFrames")
check(ns.toggles.enabled, "filter enabled by default")

local listLine = FindFontStartingWith("Lists for ")
check(listLine ~= nil, "list character line built")
if listLine then
    check(listLine.text:find("saved per character", 1, true) ~= nil, "list character line text")
    check(listLine.text:find("\194\183", 1, true) ~= nil, "list line uses UTF-8 middle dot")
    check(listLine.text:find("Â", 1, true) == nil, "list line has no mojibake")
end
local footLine = FindFontStartingWith("Shift-loot takes all")
check(footLine ~= nil, "footer line built")
if footLine then
    check(footLine.text:find("\194\183", 1, true) ~= nil, "footer uses UTF-8 middle dot")
    check(footLine.text:find("Â", 1, true) == nil, "footer has no mojibake")
end

-- Quality button click
local rare = FindButtonByText("Rare")
check(rare ~= nil, "quality Rare button exists")
if rare then
    FireScript(rare, "OnClick")
    eq(ns.toggles.minQuality, 3, "clicking Rare sets minQuality 3")
end

-- Toggle row click
local stackRow = FindButtonByText("Top up partial stacks")
check(stackRow ~= nil, "stack toggle row exists")
if stackRow then
    FireScript(stackRow, "OnClick")
    eq(ns.toggles.stack, false, "toggle row switches stack off")
    FireScript(stackRow, "OnClick")
    eq(ns.toggles.stack, true, "toggle row switches stack on")
end

-- Price boxes
local edits = {}
for i = 1, #objects do
    if objects[i].kind == "EditBox" then edits[#edits + 1] = objects[i] end
end
eq(#edits, 3, "three price boxes created")
if #edits == 3 then
    eq(edits[1]:GetText(), "0", "price gold text initial")
    eq(edits[2]:GetText(), "10", "price silver text initial")
    eq(edits[3]:GetText(), "0", "price copper text initial")
    edits[1]:SetText("1")
    edits[2]:SetText("50")
    edits[3]:SetText("0")
    FireScript(edits[1], "OnEditFocusLost")
    eq(ns.toggles.unitPrice, 15000, "price commit computes 1g 50s")
    eq(edits[2]:GetText(), "50", "price commit refreshes boxes")
    edits[1].originalText = "7"
    edits[1]:SetText("9")
    edits[1].focused = true
    FireScript(edits[1], "OnEscapePressed")
    eq(edits[1]:GetText(), "7", "escape restores original price text")
    eq(edits[1].focused, false, "escape clears focus")
end

-- Hero toggle click
local hero = FindButtonByText("Filter my loot")
check(hero ~= nil, "hero filter button exists")
if hero then
    FireScript(hero, "OnClick")
    eq(ns.toggles.enabled, false, "hero click disables filter")
    eq(cvar, true, "hero click restores Auto Loot")
    FireScript(hero, "OnClick")
    eq(ns.toggles.enabled, true, "hero click re-enables filter")
    eq(cvar, false, "hero click disables Auto Loot")
end

-------------------------------------------------------------------------------
-- Item lists
-------------------------------------------------------------------------------
Slash("add 2589")
eq(ns:Lists().always[2589], itemLink(2589), "slash add stores the item link")
local cell = FindCell(2589)
check(cell ~= nil, "always list cell created")
if cell then
    eq(cell.icon.texture, 811, "cell shows item icon")
    check(cell.shown, "cell shown")
    FireScript(cell, "OnClick", "RightButton")
    check(ns:Lists().always[2589] == nil, "right-click removes the item")
    check(not cell.shown, "removed cell hidden")
end

-- Corrupt list link must not crash and should still show a tooltip fallback.
ns:Lists().never[3000] = {}
ns:RefreshUI()
local badCell = FindCell(3000)
check(badCell ~= nil, "corrupt-link cell created")
if badCell then
    eq(badCell.entryLink, "item:3000", "corrupt link normalised")
    FireScript(badCell, "OnEnter")
    eq(tooltip.itemID, 3000, "tooltip falls back to SetItemByID")
end

-- Drag and drop from bags
cursorType, cursorID, cursorLink = "item", 2589, itemLink(2589)
local alwaysBox = FindListFrame("ALWAYS TAKE")
check(alwaysBox ~= nil, "always list box frame found")
if alwaysBox then
    FireScript(alwaysBox, "OnReceiveDrag")
    check(ns:Lists().always[2589] ~= nil, "drop adds item to always list")
    check(cursorType == nil, "drop clears the cursor")
    check(hasMessage("always take for Tester:"), "drop prints a chat line")
end

local clearBtn
for i = 1, #objects do
    local o = objects[i]
    if not clearBtn and o.kind == "Button" and o.scripts.OnClick then
        for j = 1, #o.children do
            local c = o.children[j]
            if c.kind == "FontString" and c.text == "CLEAR" then clearBtn = o end
        end
    end
end
check(clearBtn ~= nil, "clear button found")
if clearBtn then
    FireScript(clearBtn, "OnClick")
    check(next(ns:Lists().always) == nil, "clear button empties the list")
end

-- Multiple items, pooling and ordering
for i = 1, 8 do ns:AddListItem(5000 + i, nil, "always") end
ns:RefreshUI()
local visibleCells = 0
for i = 1, #objects do
    local o = objects[i]
    if o.entryID and (o.entryID > 5000 and o.entryID <= 5008) and o.shown then
        visibleCells = visibleCells + 1
    end
end
eq(visibleCells, 8, "eight list cells shown")
Slash("forget 5001")
Slash("forget 5002")
Slash("forget 5003")
Slash("forget 5004")
Slash("forget 5005")
Slash("forget 5006")
Slash("forget 5007")
Slash("forget 5008")
check(next(ns:Lists().always) == nil, "forget clears added items")

-------------------------------------------------------------------------------
-- Preview pop
-------------------------------------------------------------------------------
Slash("preview")
local pop = framesByName["PopLootForeverPop"]
check(pop ~= nil, "preview creates the pop frame")
check(pop and pop.shown, "preview pop shown")
if pop then
    eq(pop.alpha, 1, "preview pop faded in")
    check(pop.summary.text:find("took 3", 1, true) ~= nil, "pop summary taken count")
    check(pop.summary.text:find("left 2", 1, true) ~= nil, "pop summary left count")
    check(pop.summary.text:find("\194\183", 1, true) ~= nil, "pop summary uses UTF-8 middle dot")
    check(pop.summary.text:find("Â", 1, true) == nil, "pop summary has no mojibake")
    eq(#pop.icons, 5, "preview pop creates five icon buttons")
    eq(pop.takenLabel.text, "TAKEN", "taken section label")
    eq(pop.leftLabel.text, "LEFT", "left section label")
    check(pop.takenLabel.shown == true and pop.leftLabel.shown == true, "both sections shown")
    local p = pop.points[1]
    check(p ~= nil and p[4] == 0 and p[5] == 140, "pop positioned at default toast position")

    local icon1 = pop.icons[1]
    eq(icon1.entry.id, 2589, "first preview icon is Linen Cloth")
    eq(icon1.icon.texture, 811, "preview icon texture resolved")
    check(icon1.count.text == "x5", "preview count text")
    FireScript(icon1, "OnEnter")
    eq(tooltip.itemID, 2589, "icon tooltip uses item ID fallback")
    check(tooltip.lines[#tooltip.lines].text == "Count: 5", "icon tooltip shows stack count")
    eq(tooltip.shown, true, "icon tooltip shown")
    local timerBefore = #timers.created
    FireScript(icon1, "OnLeave")
    check(#timers.created == timerBefore + 1, "leaving icon schedules hide timer")
    local hideTimer = timers.created[#timers.created]
    eq(hideTimer.delay, 2.5, "hide timer delay after hover")
    hideTimer.fn()
    eq(pop.alpha, 0, "hide timer fades the pop out")
    RunAfters()
    check(not pop.shown, "pop hidden after fade")
end

check(ns:ShowPop({}, {}) == false, "empty non-preview pop returns false")
check(not pop.shown, "empty non-preview pop stays hidden")

-- Corrupt toastPos is guarded in UI as well as Core.
ns.toggles.toastPos = { x = 0 / 0, y = 10 }
check(ns:ShowPop({ { kind = "item", id = 2589, link = "item:2589", quality = 1, count = 1 } }, {}) == true,
    "single-item pop shown")
local p2 = pop.points[#pop.points]
check(p2 and p2[4] == 0 and p2[5] == 140, "non-finite toastPos falls back to default")

-- Drag the pop to save its position.
pop.centerX, pop.centerY = 700, 500
local popHeader
for i = 1, #pop.children do
    local c = pop.children[i]
    if c.scripts.OnDragStop then popHeader = c end
end
check(popHeader ~= nil, "pop header found")
if popHeader then
    FireScript(popHeader, "OnDragStop")
    eq(ns.toggles.toastPos.x, 60, "drag saves toastPos x relative to UIParent")
    eq(ns.toggles.toastPos.y, 140, "drag saves toastPos y relative to UIParent")
    pop.centerX, pop.centerY = nil, nil
    FireScript(popHeader, "OnDragStop")
    eq(ns.toggles.toastPos.x, 60, "drag with missing center keeps old x")
end

-------------------------------------------------------------------------------
-- Minimap button, compartment and settings entry
-------------------------------------------------------------------------------
check(minimapButton ~= nil, "minimap button available")
if minimapButton then
    FireScript(minimapButton, "OnMouseUp", "RightButton")
    eq(ns.toggles.enabled, false, "minimap right-click disables filter")
    eq(cvar, true, "minimap right-click restores Auto Loot")
    FireScript(minimapButton, "OnMouseUp", "RightButton")
    eq(ns.toggles.enabled, true, "minimap right-click re-enables filter")
    eq(cvar, false, "minimap right-click disables Auto Loot")

    -- Left click without drag opens settings.
    win:Hide()
    cursorX, cursorY = 120, 130
    FireScript(minimapButton, "OnMouseDown", "LeftButton")
    FireScript(minimapButton, "OnMouseUp", "LeftButton")
    check(win.shown, "minimap left-click opens settings")

    -- Drag changes the angle without opening settings.
    win:Hide()
    cursorX, cursorY = 100, 100
    FireScript(minimapButton, "OnMouseDown", "LeftButton")
    cursorX, cursorY = 110, 110
    FireScript(minimapButton, "OnUpdate")
    near(ns.toggles.minimapAngle, 45, "minimap drag computes 45 degrees")
    FireScript(minimapButton, "OnMouseUp", "LeftButton")
    check(not win.shown, "minimap drag does not open settings")
    local p = minimapButton.points[#minimapButton.points]
    local radius = 150 * 0.55 + 4
    near(p[4], math.cos(math.rad(45)) * radius, "minimap button moved to new angle x")
    near(p[5], math.sin(math.rad(45)) * radius, "minimap button moved to new angle y")

    -- Oversized stored angle is wrapped for positioning.
    ns.toggles.minimapAngle = 400
    ns:UpdateMinimapButtonPosition()
    p = minimapButton.points[#minimapButton.points]
    near(p[4], math.cos(math.rad(40)) * radius, "minimap angle wraps modulo 360")
end

-- Compartment clicks
check(PopLootForever_OnCompartmentClick ~= nil, "compartment handler exported")
check(ns.toggles.enabled, "filter enabled before compartment test")
PopLootForever_OnCompartmentClick(ADDON, "RightButton")
eq(ns.toggles.enabled, false, "compartment right-click disables filter")
PopLootForever_OnCompartmentClick(ADDON, "RightButton")
eq(ns.toggles.enabled, true, "compartment right-click re-enables filter")
win:Hide()
PopLootForever_OnCompartmentClick(ADDON, "LeftButton")
check(win.shown, "compartment left-click opens settings")

-- Settings panel checkbox and Open button
local chk = ns.settingsMinimap
chk:SetChecked(false)
FireScript(chk, "OnClick")
eq(ns.toggles.hideMinimap, true, "unchecking hides the minimap button")
check(minimapButton and not minimapButton.shown, "minimap button hidden")
chk:SetChecked(true)
FireScript(chk, "OnClick")
eq(ns.toggles.hideMinimap, false, "checking shows the minimap button")
check(minimapButton and minimapButton.shown, "minimap button shown again")

ns.toggles.hideMinimap = true
chk.checked = true
ns.settingsPanel:Hide()
ns.settingsPanel:Show()
eq(chk.checked, false, "settings panel OnShow refreshes the checkbox")

local openBtn = FindButtonByText("Open PopLoot settings")
check(openBtn ~= nil, "settings panel open button exists")
if openBtn then
    SettingsPanel:Show()
    win:Hide()
    FireScript(openBtn, "OnClick")
    check(not SettingsPanel.shown, "open button hides Blizzard settings")
    RunAfters()
    check(win.shown, "open button opens the addon window")
end

-- Close button
local closeBtn
for i = 1, #win.children do
    local c = win.children[i]
    if c.kind == "Button" and c.points[1] and c.points[1][1] == "TOPRIGHT"
        and c.points[1][2] == -10 and c.points[1][3] == -10 then
        closeBtn = c
    end
end
check(closeBtn ~= nil, "close button found")
if closeBtn then
    win:Show()
    tooltip.shown = true
    FireScript(closeBtn, "OnClick")
    check(not win.shown, "close button hides window")
    check(not tooltip.shown, "close button hides tooltip")
end

-------------------------------------------------------------------------------
-- Item icon lazy loading and GET_ITEM_INFO_RECEIVED throttle
-------------------------------------------------------------------------------
win:Show()
timers.after = {}
ns:AddListItem(4000, nil, "always")
ns:RefreshUI()
ns:RefreshUI()
local reqCount = 0
for i = 1, #loadRequests do
    if loadRequests[i] == 4000 then reqCount = reqCount + 1 end
end
eq(reqCount, 1, "unknown list icon requests item data once")
local newCell = FindCell(4000)
check(newCell ~= nil and newCell.icon.texture == "Interface\\Icons\\INV_Misc_QuestionMark",
    "unknown icon uses question mark fallback")

items[4000] = { name = "Loaded Later", quality = 1, classID = 15, icon = 777 }
FireEvent("GET_ITEM_INFO_RECEIVED", 4000, true)
FireEvent("GET_ITEM_INFO_RECEIVED", 4000, true)
eq(#timers.after, 1, "info events are coalesced into one refresh")
RunAfters()
eq(newCell.icon.texture, 777, "icon updates after item info arrives")

FireEvent("GET_ITEM_INFO_RECEIVED", 4000, true)
eq(#timers.after, 1, "a later info event schedules a new refresh")
RunAfters()
win:Hide()
timers.after = {}
FireEvent("GET_ITEM_INFO_RECEIVED", 4000, true)
eq(#timers.after, 0, "hidden window ignores item info events")

io.write(("ui tests: %d passed, %d failed\n"):format(passed, failed))
if failed > 0 then os.exit(1) end
