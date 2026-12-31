-------------------------------------------------------------------------------
--  PopLoot Forever: interface
--  Settings window, item-list drop boxes, loot pop summary, minimap button.
-------------------------------------------------------------------------------

local _, ns = ...

local GOLD     = ns.GOLD
local WHITE8   = "Interface\\Buttons\\WHITE8X8"
local BAG_ICON = "Interface\\Icons\\INV_Misc_Bag_10"
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

local BG        = { 0.034, 0.032, 0.029, 1 }
local CARD      = { 0.060, 0.056, 0.049, 1 }
local CARD_HEAD = { 0.088, 0.082, 0.070, 1 }
local BOX_BG    = { 0.046, 0.043, 0.037, 1 }
local FIELD     = { 0.108, 0.100, 0.086, 1 }
local EDGE      = { 0.205, 0.180, 0.135, 1 }
local GOLD_DIM  = { 0.42, 0.335, 0.12, 1 }
local TEXT      = { 0.88, 0.855, 0.79 }
local MUTED     = { 0.55, 0.52, 0.455 }
local FAINT     = { 0.42, 0.395, 0.35 }
local RED       = { 0.84, 0.35, 0.30 }
local GREEN     = { 0.56, 0.80, 0.47 }

local WIN_W       = 600
local CONTENT_W   = 558
local CARD_INNER  = CONTENT_W - 32
local HEADER_H    = 62
local FOOTER_H    = 40
local CELL, CELL_GAP = 28, 2
local QUALITY     = { [0] = "Poor", "Common", "Uncommon", "Rare", "Epic" }
local MAX_QUALITY = 4

local win, winScroll, winContent
local refreshers = {}

-------------------------------------------------------------------------------
--  Small helpers
-------------------------------------------------------------------------------
local function IsFinite(value)
    return type(value) == "number" and value == value
        and value ~= math.huge and value ~= -math.huge
end

local function Skin(f, bg, edge)
    f:SetBackdrop({ bgFile = WHITE8, edgeFile = WHITE8, edgeSize = 1 })
    f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
    f:SetBackdropBorderColor(edge[1], edge[2], edge[3], edge[4] or 1)
end

local function Text(parent, template, color, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlight")
    fs:SetJustifyH("LEFT")
    if color then fs:SetTextColor(color[1], color[2], color[3]) end
    if text then fs:SetText(text) end
    return fs
end

local function Tooltip(owner, title, body)
    owner:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title, GOLD[1], GOLD[2], GOLD[3])
        if body then GameTooltip:AddLine(body, nil, nil, nil, true) end
        GameTooltip:Show()
    end)
    owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Hairline(parent, alpha)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetTexture(WHITE8)
    t:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], alpha or 0.22)
    t:SetHeight(1)
    return t
end

local function ScrollBy(scrollFrame, content, delta, step)
    local maxV = math.max(0, (content:GetHeight() or 0) - (scrollFrame:GetHeight() or 0))
    local v = (scrollFrame:GetVerticalScroll() or 0) - (delta or 0) * (step or 36)
    if v < 0 then v = 0 elseif v > maxV then v = maxV end
    scrollFrame:SetVerticalScroll(v)
end

local function WheelTo(frame, scrollFrame, content, step)
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(_, delta)
        ScrollBy(scrollFrame, content, delta, step)
    end)
end

local function ScrollWheel(frame)
    if not winScroll or not winContent then return end
    WheelTo(frame, winScroll, winContent, 44)
end

-------------------------------------------------------------------------------
--  Widgets
-------------------------------------------------------------------------------
local function Button(parent, label, width, height, primary)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, height)
    local bg = primary and { 0.165, 0.138, 0.075, 1 } or FIELD
    local edge = primary and { GOLD[1], GOLD[2], GOLD[3], 0.75 } or EDGE
    Skin(b, bg, edge)
    local fs = Text(b, primary and "GameFontNormal" or "GameFontHighlight",
        primary and GOLD or TEXT, label)
    fs:SetPoint("CENTER")
    b.label = fs
    b:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 1)
        if primary then
            self:SetBackdropColor(0.20, 0.170, 0.092, 1)
        else
            self:SetBackdropColor(0.135, 0.125, 0.108, 1)
        end
    end)
    b:SetScript("OnLeave", function(self)
        self:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
        self:SetBackdropBorderColor(edge[1], edge[2], edge[3], edge[4] or 1)
    end)
    ScrollWheel(b)
    return b
end

local function Switch(parent)
    local sw = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    sw:SetSize(36, 18)
    Skin(sw, { 0.090, 0.084, 0.072, 1 }, EDGE)
    sw.fill = sw:CreateTexture(nil, "ARTWORK")
    sw.fill:SetTexture(WHITE8)
    sw.fill:SetPoint("TOPLEFT", 1, -1)
    sw.fill:SetPoint("BOTTOMRIGHT", -1, 1)
    sw.fill:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.22)
    sw.knob = sw:CreateTexture(nil, "OVERLAY")
    sw.knob:SetTexture(WHITE8)
    sw.knob:SetSize(14, 14)
    function sw:Apply(on)
        self.fill:SetShown(on)
        self.knob:ClearAllPoints()
        self.knob:SetPoint(on and "RIGHT" or "LEFT", on and -2 or 2, 0)
        if on then
            self.knob:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
            self:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 0.6)
        else
            self.knob:SetVertexColor(0.47, 0.45, 0.40, 1)
            self:SetBackdropBorderColor(EDGE[1], EDGE[2], EDGE[3], 1)
        end
    end
    return sw
end

local function ToggleRow(parent, label, key, y, opts)
    opts = opts or {}
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(24)
    row:SetPoint("TOPLEFT", 16, y)
    row:SetPoint("RIGHT", -16, 0)
    ScrollWheel(row)

    local sw = Switch(row)
    sw:SetPoint("RIGHT", 0, 0)

    local fs = Text(row, "GameFontHighlight", TEXT, label)
    fs:SetPoint("LEFT", 0, 0)

    local hover = row:CreateTexture(nil, "HIGHLIGHT")
    hover:SetTexture(WHITE8)
    hover:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.04)
    hover:SetAllPoints(row)

    row:SetScript("OnClick", function()
        local toggles = ns.toggles
        toggles[key] = not toggles[key]
        if opts.onChange then opts.onChange() end
        ns:RefreshUI()
    end)
    if opts.tip then Tooltip(row, label, opts.tip) end

    refreshers[#refreshers + 1] = function()
        sw:Apply(ns.toggles[key] and true or false)
        row:SetAlpha(opts.alpha and opts.alpha() or 1)
        fs:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
    end
    return row
end

local function QualityRow(parent, y)
    local gap = 4
    local w = math.floor((CARD_INNER - gap * MAX_QUALITY) / (MAX_QUALITY + 1))
    local items = {}

    local function Style(q, hover)
        local it = items[q]
        if not it then return end
        local min = ns.toggles.minQuality or 0
        local r, g, b = it.r, it.g, it.b
        it.font:SetTextColor(r, g, b)
        if q == min then
            it.frame:SetBackdropColor(0.05 + r * 0.18, 0.046 + g * 0.18, 0.040 + b * 0.18, 1)
            it.frame:SetBackdropBorderColor(r, g, b, 1)
            it.accent:Show()
            it.font:SetAlpha(1)
        elseif hover then
            it.frame:SetBackdropColor(FIELD[1] + 0.03, FIELD[2] + 0.03, FIELD[3] + 0.03, 1)
            it.frame:SetBackdropBorderColor(r * 0.75, g * 0.75, b * 0.75, 0.9)
            it.accent:Hide()
            it.font:SetAlpha(0.8)
        else
            it.frame:SetBackdropColor(FIELD[1], FIELD[2], FIELD[3], 1)
            it.frame:SetBackdropBorderColor(EDGE[1], EDGE[2], EDGE[3], 1)
            it.accent:Hide()
            it.font:SetAlpha(q > min and 0.6 or 0.32)
        end
    end

    for q = 0, MAX_QUALITY do
        local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
        b:SetSize(w, 32)
        b:SetPoint("TOPLEFT", 16 + q * (w + gap), y)
        Skin(b, FIELD, EDGE)
        ScrollWheel(b)
        local r, g, bl = ns.QualityRGB(q)
        local fs = Text(b, "GameFontNormal", nil, QUALITY[q])
        fs:SetPoint("CENTER")
        local accent = b:CreateTexture(nil, "ARTWORK")
        accent:SetTexture(WHITE8)
        accent:SetPoint("BOTTOMLEFT", 1, 1)
        accent:SetPoint("BOTTOMRIGHT", -1, 1)
        accent:SetHeight(2)
        accent:SetVertexColor(r, g, bl, 1)
        items[q] = { frame = b, accent = accent, font = fs, r = r, g = g, b = bl }
        b:SetScript("OnClick", function()
            ns.toggles.minQuality = q
            ns:RefreshUI()
        end)
        b:SetScript("OnEnter", function(self)
            Style(q, true)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(QUALITY[q], GOLD[1], GOLD[2], GOLD[3])
            GameTooltip:AddLine("Take " .. QUALITY[q]:lower() .. " items and above.",
                nil, nil, nil, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function()
            Style(q, false)
            GameTooltip:Hide()
        end)
    end

    refreshers[#refreshers + 1] = function()
        for q = 0, MAX_QUALITY do Style(q, false) end
    end
end

local priceBoxes = {}

local function CommitPrice()
    local g = tonumber(priceBoxes[1]:GetText()) or 0
    local s = math.min(tonumber(priceBoxes[2]:GetText()) or 0, 99)
    local c = math.min(tonumber(priceBoxes[3]:GetText()) or 0, 99)
    ns.toggles.unitPrice = g * 10000 + s * 100 + c
    ns:RefreshUI()
end

local function PriceRow(parent, y)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(CARD_INNER, 22)
    row:SetPoint("TOPLEFT", 16, y)
    ScrollWheel(row)

    local icons  = { "Interface\\MoneyFrame\\UI-GoldIcon", "Interface\\MoneyFrame\\UI-SilverIcon",
                     "Interface\\MoneyFrame\\UI-CopperIcon" }
    local widths = { 68, 48, 48 }
    local limits = { 5, 2, 2 }
    local x = 0

    for i = 1, 3 do
        local e = CreateFrame("EditBox", nil, row, "BackdropTemplate")
        e:SetSize(widths[i], 22)
        e:SetPoint("LEFT", x, 0)
        e:SetAutoFocus(false)
        e:SetNumeric(true)
        e:SetMaxLetters(limits[i])
        e:SetFontObject("GameFontHighlight")
        e:SetJustifyH("RIGHT")
        e:SetTextInsets(4, 20, 0, 0)
        Skin(e, FIELD, EDGE)
        ScrollWheel(e)
        e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
        e:SetScript("OnEscapePressed", function(self)
            self:SetText(self.originalText)
            self:ClearFocus()
        end)
        e:SetScript("OnEditFocusGained", function(self)
            self.originalText = self:GetText()
            self:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 1)
            self:HighlightText()
        end)
        e:SetScript("OnEditFocusLost", function(self)
            self:SetBackdropBorderColor(EDGE[1], EDGE[2], EDGE[3], 1)
            self:HighlightText(0, 0)
            CommitPrice()
        end)
        e:SetScript("OnTabPressed", function()
            priceBoxes[i % 3 + 1]:SetFocus()
        end)
        priceBoxes[i] = e

        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetTexture(icons[i])
        icon:SetSize(12, 12)
        icon:SetPoint("RIGHT", e, "RIGHT", -5, 0)

        x = x + widths[i] + 8
    end

    local tail = Text(row, "GameFontHighlightSmall", MUTED, "per unit")
    tail:SetPoint("LEFT", x + 6, 0)

    refreshers[#refreshers + 1] = function()
        local p = ns.toggles.unitPrice or 0
        local vals = { math.floor(p / 10000), math.floor(p / 100) % 100, p % 100 }
        for i = 1, 3 do
            if not priceBoxes[i]:HasFocus() then priceBoxes[i]:SetText(tostring(vals[i])) end
            priceBoxes[i]:EnableMouse(ns.toggles.useValue and true or false)
        end
        row:SetAlpha(ns.toggles.useValue and 1 or 0.45)
    end
end

-------------------------------------------------------------------------------
--  Item list boxes: drop items straight from the bags
-------------------------------------------------------------------------------
local listBoxes = {}
local listCharLine
local infoPending
local iconRequested = {}

local function ItemIcon(id)
    local icon = select(5, ns.ItemInstant(id))
    if not icon and not iconRequested[id] then
        local request = C_Item and C_Item.RequestLoadItemDataByID
        if request then
            iconRequested[id] = true
            if not pcall(request, id) then iconRequested[id] = nil end
        end
    end
    return icon or QUESTION
end

local function CursorItem()
    local kind, id, link = GetCursorInfo()
    if kind ~= "item" then return nil end
    if not id and link then id = select(1, ns.ItemInstant(link)) end
    if not id then return nil end
    return id, link
end

local function MouseOver(frame)
    local f = GetMouseFocus()
    while f do
        if f == frame then return true end
        f = f:GetParent()
    end
    return false
end

local function DropItem(box)
    local id, link = CursorItem()
    if not id then return end
    ClearCursor()
    ns:AddListItem(id, link, box.kind)
    ns:Print((box.kind == "never" and "never take for " or "always take for ")
        .. ns:Who() .. ": " .. (link or ("item:" .. id)))
    ns:RefreshUI()
end

local function UpdateBoxLook(box)
    local hot = GetCursorInfo() == "item" and MouseOver(box.frame)
    if hot == box.hot then return end
    box.hot = hot
    local a = box.accent
    if hot then
        box.frame:SetBackdropColor(a[1] * 0.12 + 0.038, a[2] * 0.12 + 0.034,
            a[3] * 0.12 + 0.030, 1)
        box.frame:SetBackdropBorderColor(a[1], a[2], a[3], 0.95)
        box.hint:SetText("Release to add")
        box.hint:SetTextColor(a[1], a[2], a[3])
        box.hint:Show()
    else
        box.frame:SetBackdropColor(BOX_BG[1], BOX_BG[2], BOX_BG[3], 1)
        box.frame:SetBackdropBorderColor(EDGE[1], EDGE[2], EDGE[3], 1)
        if (box.total or 0) > 0 then
            box.hint:SetText("Right-click a slot to remove")
            box.hint:SetTextColor(FAINT[1], FAINT[2], FAINT[3])
            box.hint:Show()
        else
            box.hint:Hide()
        end
    end
end

local function BoxCell(box, i)
    local cell = box.cells[i]
    if cell then return cell end
    cell = CreateFrame("Button", nil, box.content, "BackdropTemplate")
    cell:SetSize(CELL, CELL)
    Skin(cell, FIELD, EDGE)
    cell.icon = cell:CreateTexture(nil, "ARTWORK")
    cell.icon:SetPoint("TOPLEFT", 1, -1)
    cell.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    cell:SetScript("OnEnter", function(self)
        if not self.entryID then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local link = self.entryLink
        if type(link) == "string" and link:find("|Hitem:") then
            GameTooltip:SetHyperlink(link)
        elseif GameTooltip.SetItemByID then
            GameTooltip:SetItemByID(self.entryID)
        else
            GameTooltip:SetText("Item " .. self.entryID, 1, 1, 1)
        end
        GameTooltip:AddLine(" ", 1, 1, 1)
        GameTooltip:AddLine("Right-click to remove from this list.", 0.72, 0.70, 0.62)
        GameTooltip:Show()
    end)
    cell:SetScript("OnLeave", function() GameTooltip:Hide() end)
    cell:SetScript("OnClick", function(self, button)
        if button ~= "RightButton" or not self.entryID then return end
        ns:RemoveListItem(self.entryID, box.kind)
        GameTooltip:Hide()
        ns:RefreshUI()
    end)
    cell:SetScript("OnReceiveDrag", function() DropItem(box) end)
    cell:EnableMouseWheel(true)
    cell:SetScript("OnMouseWheel", function(_, delta)
        ScrollBy(box.scroll, box.content, delta, 30)
    end)
    box.cells[i] = cell
    return cell
end

local function ListBox(card, kind)
    local accent = kind == "always" and GOLD or RED
    local box = { kind = kind, accent = accent, cells = {}, perRow = 7, total = 0 }
    listBoxes[#listBoxes + 1] = box

    local frame = CreateFrame("Frame", nil, card, "BackdropTemplate")
    Skin(frame, BOX_BG, EDGE)
    frame:EnableMouse(true)
    frame:SetScript("OnReceiveDrag", function() DropItem(box) end)
    frame:SetScript("OnUpdate", function(_, elapsed)
        box.poll = (box.poll or 0) + (elapsed or 0)
        if box.poll < 0.1 then return end
        box.poll = 0
        UpdateBoxLook(box)
    end)
    box.frame = frame

    local title = Text(frame, "GameFontNormalSmall", accent,
        kind == "always" and "ALWAYS TAKE" or "NEVER TAKE")
    title:SetPoint("TOPLEFT", 10, -8)

    box.count = Text(frame, "GameFontHighlightSmall", accent, "0")
    box.count:SetPoint("RIGHT", -54, -9)

    local clear = CreateFrame("Button", nil, frame)
    clear:SetSize(44, 18)
    clear:SetPoint("TOPRIGHT", -4, -4)
    box.clearLabel = Text(clear, "GameFontNormalSmall", FAINT, "CLEAR")
    box.clearLabel:SetPoint("CENTER")
    clear:SetScript("OnReceiveDrag", function() DropItem(box) end)
    clear:SetScript("OnClick", function()
        wipe(ns:Lists()[kind])
        ns:RefreshUI()
    end)
    clear:SetScript("OnEnter", function()
        box.clearLabel:SetTextColor(RED[1], RED[2], RED[3])
        GameTooltip:SetOwner(clear, "ANCHOR_RIGHT")
        GameTooltip:SetText("Clear " .. (kind == "always" and "always take" or "never take"),
            GOLD[1], GOLD[2], GOLD[3])
        GameTooltip:AddLine("Removes every item from this list for this character.",
            0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    clear:SetScript("OnLeave", function()
        box.clearLabel:SetTextColor(FAINT[1], FAINT[2], FAINT[3])
        GameTooltip:Hide()
    end)
    box.clearLabelRef = clear

    local line = Hairline(frame, 0.16)
    line:SetPoint("TOPLEFT", 1, -24)
    line:SetPoint("TOPRIGHT", -1, -24)

    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -28)
    scroll:SetPoint("BOTTOMRIGHT", -6, -22)
    scroll:EnableMouse(true)
    local content = CreateFrame("Frame", nil, scroll)
    content:EnableMouse(true)
    content:SetSize(box.perRow * (CELL + CELL_GAP) - CELL_GAP, CELL)
    scroll:SetScrollChild(content)
    box.scroll, box.content = scroll, content
    WheelTo(scroll, scroll, content, 30)
    WheelTo(content, scroll, content, 30)
    scroll:SetScript("OnReceiveDrag", function() DropItem(box) end)
    content:SetScript("OnReceiveDrag", function() DropItem(box) end)

    local empty = CreateFrame("Frame", nil, frame)
    empty:SetPoint("TOPLEFT", 8, -28)
    empty:SetPoint("BOTTOMRIGHT", -6, -22)
    empty:EnableMouse(true)
    empty:SetScript("OnReceiveDrag", function() DropItem(box) end)
    local bag = empty:CreateTexture(nil, "ARTWORK")
    bag:SetTexture(BAG_ICON)
    bag:SetSize(38, 38)
    bag:SetPoint("CENTER", 0, 10)
    bag:SetAlpha(0.10)
    local emptyText = Text(empty, "GameFontHighlightSmall", FAINT, "Drag items here from your bags")
    emptyText:SetPoint("TOP", bag, "BOTTOM", 0, -6)
    emptyText:SetWidth(180)
    emptyText:SetJustifyH("CENTER")
    box.empty = empty

    box.hint = Text(frame, "GameFontHighlightSmall", FAINT, "")
    box.hint:SetPoint("BOTTOM", 0, 5)
    box.hint:SetWidth(200)
    box.hint:SetJustifyH("CENTER")

    return box
end

local function RebuildLists()
    if not win or not ns.db then return end
    local lists = ns:Lists()
    for _, box in ipairs(listBoxes) do
        local tbl = lists[box.kind]
        local ids = {}
        for id in pairs(tbl) do ids[#ids + 1] = id end
        table.sort(ids)

        local used = 0
        for i = 1, #ids do
            local id = ids[i]
            used = used + 1
            local cell = BoxCell(box, used)
            cell.entryID = id
            local link = tbl[id]
            if type(link) ~= "string" then link = "item:" .. id end
            cell.entryLink = link
            cell.icon:SetTexture(ItemIcon(id))
            local _, _, q = ns.ItemInfo(id)
            local r, g, b = ns.QualityRGB(q or 1)
            cell:SetBackdropBorderColor(r, g, b, 0.9)
            local col = (i - 1) % box.perRow
            local row = math.floor((i - 1) / box.perRow)
            cell:ClearAllPoints()
            cell:SetPoint("TOPLEFT", col * (CELL + CELL_GAP), -row * (CELL + CELL_GAP))
            cell:Show()
        end
        for i = used + 1, #box.cells do box.cells[i]:Hide() end

        local rows = math.max(1, math.ceil(used / box.perRow))
        box.content:SetSize(box.perRow * (CELL + CELL_GAP) - CELL_GAP,
            math.max(CELL, rows * (CELL + CELL_GAP) - CELL_GAP))
        if box.lastCount ~= used then
            box.scroll:SetVerticalScroll(0)
            box.lastCount = used
        end

        box.total = used
        box.count:SetText(tostring(used))
        box.empty:SetShown(used == 0)
        box.clearLabelRef:SetAlpha(used > 0 and 1 or 0.35)
        if not box.hot then
            if used > 0 then
                box.hint:SetText("Right-click a slot to remove")
                box.hint:SetTextColor(FAINT[1], FAINT[2], FAINT[3])
                box.hint:Show()
            else
                box.hint:Hide()
            end
        end
    end
    if listCharLine then
        listCharLine:SetFormattedText("Lists for |cffd4af37%s|r  ·  saved per character",
            ns:Who())
    end
end

local function BuildLists(card, y)
    listCharLine = Text(card, "GameFontHighlightSmall", MUTED, "")
    listCharLine:SetPoint("TOPLEFT", 16, y)

    local boxW = math.floor((CARD_INNER - 12) / 2)
    local always = ListBox(card, "always")
    always.frame:SetSize(boxW, 172)
    always.frame:SetPoint("TOPLEFT", 16, y - 18)

    local never = ListBox(card, "never")
    never.frame:SetSize(boxW, 172)
    never.frame:SetPoint("TOPLEFT", 16 + boxW + 12, y - 18)
end

-------------------------------------------------------------------------------
--  Cards and the settings window
-------------------------------------------------------------------------------
local function Card(parent, title, height, accent)
    local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    card:SetSize(CONTENT_W, height)
    Skin(card, CARD, EDGE)
    card:EnableMouse(true)
    ScrollWheel(card)

    local head = card:CreateTexture(nil, "BACKGROUND")
    head:SetTexture(WHITE8)
    head:SetVertexColor(CARD_HEAD[1], CARD_HEAD[2], CARD_HEAD[3], 1)
    head:SetPoint("TOPLEFT", 1, -1)
    head:SetPoint("TOPRIGHT", -1, -1)
    head:SetHeight(30)

    local a = accent or GOLD
    local bar = card:CreateTexture(nil, "ARTWORK")
    bar:SetTexture(WHITE8)
    bar:SetVertexColor(a[1], a[2], a[3], 0.9)
    bar:SetSize(2, 30)
    bar:SetPoint("TOPLEFT", 1, -1)

    local fs = Text(card, "GameFontNormalSmall", a, title)
    fs:SetPoint("TOPLEFT", 14, -9)

    local line = Hairline(card, 0.18)
    line:SetPoint("TOPLEFT", 1, -30)
    line:SetPoint("TOPRIGHT", -1, -30)
    return card
end

local function BuildWindow()
    win = CreateFrame("Frame", "PopLootForeverOptions", UIParent, "BackdropTemplate")
    local maxH = UIParent:GetHeight() or 768
    win:SetSize(WIN_W, math.min(720, maxH - 60))
    win:SetPoint("CENTER")
    win:SetFrameStrata("DIALOG")
    win:SetToplevel(true)
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    Skin(win, BG, GOLD_DIM)
    tinsert(UISpecialFrames, "PopLootForeverOptions")

    local grad = win:CreateTexture(nil, "BACKGROUND")
    grad:SetTexture(WHITE8)
    grad:SetAllPoints(win)
    if grad.SetGradientAlpha then
        local ok = pcall(grad.SetGradientAlpha, grad, "VERTICAL",
            0.085, 0.079, 0.068, 1, 0.030, 0.028, 0.025, 1)
        if not ok then grad:SetVertexColor(0.055, 0.051, 0.045, 1) end
    else
        grad:SetVertexColor(0.055, 0.051, 0.045, 1)
    end

    -- header --------------------------------------------------------------
    local header = CreateFrame("Frame", nil, win)
    header:SetPoint("TOPLEFT", 0, 0)
    header:SetPoint("TOPRIGHT", 0, 0)
    header:SetHeight(HEADER_H)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() win:StartMoving() end)
    header:SetScript("OnDragStop", function() win:StopMovingOrSizing() end)
    ScrollWheel(header)

    local band = header:CreateTexture(nil, "BACKGROUND")
    band:SetTexture(WHITE8)
    band:SetVertexColor(0.105, 0.096, 0.080, 1)
    band:SetPoint("TOPLEFT", 1, -1)
    band:SetPoint("TOPRIGHT", -1, -1)
    band:SetHeight(HEADER_H - 2)

    local hline = Hairline(win, 0.30)
    hline:SetPoint("TOPLEFT", 1, -HEADER_H)
    hline:SetPoint("TOPRIGHT", -1, -HEADER_H)

    local logoBox = CreateFrame("Frame", nil, win, "BackdropTemplate")
    logoBox:SetSize(42, 42)
    logoBox:SetPoint("TOPLEFT", 20, -10)
    Skin(logoBox, FIELD, GOLD_DIM)
    local logo = logoBox:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(ns.ICON)
    logo:SetPoint("TOPLEFT", 2, -2)
    logo:SetPoint("BOTTOMRIGHT", -2, 2)

    local title = Text(win, "GameFontNormalLarge", GOLD, "PopLoot")
    title:SetPoint("LEFT", logoBox, "RIGHT", 12, 8)
    local subtitle = Text(win, "GameFontNormalSmall", FAINT, "FOREVER LOOT FILTER")
    subtitle:SetPoint("LEFT", logoBox, "RIGHT", 12, -9)

    local pill = CreateFrame("Button", nil, win, "BackdropTemplate")
    pill:SetSize(104, 22)
    pill:SetPoint("TOPRIGHT", -48, -20)
    Skin(pill, FIELD, EDGE)
    pill.dot = pill:CreateTexture(nil, "ARTWORK")
    pill.dot:SetTexture(WHITE8)
    pill.dot:SetSize(7, 7)
    pill.dot:SetPoint("LEFT", 9, 0)
    pill.label = Text(pill, "GameFontNormalSmall", GREEN, "FILTER ON")
    pill.label:SetPoint("LEFT", pill.dot, "RIGHT", 6, 0)
    pill:SetScript("OnClick", function()
        ns:SetEnabled(not ns.toggles.enabled)
    end)
    pill:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 1)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("Loot filter", GOLD[1], GOLD[2], GOLD[3])
        GameTooltip:AddLine(ns.toggles.enabled and "On. Click to turn it off."
            or "Off. Click to turn it on.", 0.85, 0.82, 0.74)
        GameTooltip:Show()
    end)
    pill:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(EDGE[1], EDGE[2], EDGE[3], 1)
        GameTooltip:Hide()
    end)
    refreshers[#refreshers + 1] = function()
        if ns.toggles.enabled then
            pill.label:SetText("FILTER ON")
            pill.label:SetTextColor(GREEN[1], GREEN[2], GREEN[3])
            pill.dot:SetVertexColor(GREEN[1], GREEN[2], GREEN[3], 1)
        else
            pill.label:SetText("FILTER OFF")
            pill.label:SetTextColor(RED[1], RED[2], RED[3])
            pill.dot:SetVertexColor(RED[1], RED[2], RED[3], 1)
        end
    end

    local close = CreateFrame("Button", nil, win, "BackdropTemplate")
    close:SetSize(26, 26)
    close:SetPoint("TOPRIGHT", -10, -10)
    close:SetFrameLevel(win:GetFrameLevel() + 30)
    close:RegisterForClicks("LeftButtonUp")
    Skin(close, FIELD, EDGE)

    local x1 = close:CreateTexture(nil, "ARTWORK")
    x1:SetTexture(WHITE8)
    x1:SetSize(14, 2)
    x1:SetPoint("CENTER")
    x1:SetVertexColor(MUTED[1], MUTED[2], MUTED[3], 1)
    local x2 = close:CreateTexture(nil, "ARTWORK")
    x2:SetTexture(WHITE8)
    x2:SetSize(14, 2)
    x2:SetPoint("CENTER")
    x2:SetVertexColor(MUTED[1], MUTED[2], MUTED[3], 1)

    local glyph
    if x1.SetRotation then
        x1:SetRotation(math.rad(45))
        x2:SetRotation(math.rad(-45))
    else
        x1:Hide()
        x2:Hide()
        glyph = Text(close, "GameFontNormalLarge", MUTED, "X")
        glyph:SetPoint("CENTER")
    end

    close:SetScript("OnEnter", function(self)
        self:SetBackdropColor(0.16, 0.075, 0.062, 1)
        self:SetBackdropBorderColor(RED[1], RED[2], RED[3], 1)
        x1:SetVertexColor(1, 1, 1, 1)
        x2:SetVertexColor(1, 1, 1, 1)
        if glyph then glyph:SetTextColor(1, 1, 1) end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("Close", GOLD[1], GOLD[2], GOLD[3])
        GameTooltip:AddLine("Esc works too.", 0.72, 0.70, 0.62)
        GameTooltip:Show()
    end)
    close:SetScript("OnLeave", function(self)
        self:SetBackdropColor(FIELD[1], FIELD[2], FIELD[3], 1)
        self:SetBackdropBorderColor(EDGE[1], EDGE[2], EDGE[3], 1)
        x1:SetVertexColor(MUTED[1], MUTED[2], MUTED[3], 1)
        x2:SetVertexColor(MUTED[1], MUTED[2], MUTED[3], 1)
        if glyph then glyph:SetTextColor(MUTED[1], MUTED[2], MUTED[3]) end
        GameTooltip:Hide()
    end)
    close:SetScript("OnClick", function()
        GameTooltip:Hide()
        win:Hide()
    end)

    -- body ----------------------------------------------------------------
    winScroll = CreateFrame("ScrollFrame", nil, win, "UIPanelScrollFrameTemplate")
    winScroll:SetPoint("TOPLEFT", 10, -HEADER_H)
    winScroll:SetPoint("BOTTOMRIGHT", -10, FOOTER_H)
    winContent = CreateFrame("Frame", nil, winScroll)
    winContent:EnableMouse(true)
    winContent:SetSize(CONTENT_W, 700)
    winScroll:SetScrollChild(winContent)
    WheelTo(winScroll, winScroll, winContent, 44)
    WheelTo(winContent, winScroll, winContent, 44)
    WheelTo(win, winScroll, winContent, 44)

    local y = -6

    local filterCard = Card(winContent, "FILTERING", 300)
    filterCard:SetPoint("TOPLEFT", 0, y)
    y = y - 312

    local hero = CreateFrame("Button", nil, filterCard, "BackdropTemplate")
    hero:SetPoint("TOPLEFT", 12, -38)
    hero:SetPoint("TOPRIGHT", -12, -38)
    hero:SetHeight(34)
    Skin(hero, FIELD, EDGE)
    ScrollWheel(hero)
    local heroText = Text(hero, "GameFontNormal", TEXT, "Filter my loot")
    heroText:SetPoint("LEFT", 12, 0)
    local heroSub = Text(hero, "GameFontHighlightSmall", FAINT, "")
    heroSub:SetPoint("LEFT", heroText, "RIGHT", 10, 0)
    local heroSwitch = Switch(hero)
    heroSwitch:SetPoint("RIGHT", -10, 0)
    hero:SetScript("OnClick", function() ns:SetEnabled(not ns.toggles.enabled) end)
    hero:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 0.55)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Filter my loot", GOLD[1], GOLD[2], GOLD[3])
        GameTooltip:AddLine("When off, the game's normal auto loot takes over.", nil, nil, nil, true)
        GameTooltip:Show()
    end)
    hero:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(EDGE[1], EDGE[2], EDGE[3], 1)
        GameTooltip:Hide()
    end)
    refreshers[#refreshers + 1] = function()
        local on = ns.toggles.enabled and true or false
        heroSwitch:Apply(on)
        heroSub:SetText(on and "money, quest items and the rules below"
            or "off: the game's auto loot takes over")
        hero:SetAlpha(on and 1 or 0.85)
    end

    local qlabel = Text(filterCard, "GameFontNormalSmall", MUTED, "MINIMUM QUALITY")
    qlabel:SetPoint("TOPLEFT", 16, -84)
    local qhint = Text(filterCard, "GameFontHighlightSmall", FAINT, "this quality and above")
    qhint:SetPoint("LEFT", qlabel, "RIGHT", 10, 0)

    QualityRow(filterCard, -99)

    ToggleRow(filterCard, "Take cheap items that sell well", "useValue", -142, {
        tip = "Low-quality items above the per-unit vendor price are still taken.",
    })
    PriceRow(filterCard, -167)

    local div = Hairline(filterCard, 0.14)
    div:SetPoint("TOPLEFT", 16, -203)
    div:SetPoint("TOPRIGHT", -16, -203)

    ToggleRow(filterCard, "Profession materials, gems, recipes", "mats", -213, {
        tip = "Ore, herbs, cloth, leather, meat, gems and recipes are always taken.",
    })
    ToggleRow(filterCard, "Mage scrolls", "mageScrolls", -238, {
        tip = "Unidentified scrolls a mage can decipher. Only mages get these.",
        alpha = function() return ns.IsMage() and 1 or 0.45 end,
    })
    ToggleRow(filterCard, "Top up partial stacks", "stack", -263, {
        tip = "If the item already has a partial stack in your bags, take it: no new slot is used.",
    })

    local popCard = Card(winContent, "LOOT WINDOW & POP", 156)
    popCard:SetPoint("TOPLEFT", 0, y)
    y = y - 168

    ToggleRow(popCard, "Pop a summary after each pass", "toast", -40, {
        tip = "A small fading panel shows what was taken and what was left.",
    })
    ToggleRow(popCard, "Close the window when the wanted loot is taken", "close", -65, {
        tip = "The rest stays on the corpse: Shift while looting takes everything.",
    })
    ToggleRow(popCard, "Report what was left in chat", "report", -90, {
        tip = "One gold-tagged chat line lists the items left behind.",
    })

    local preview = Button(popCard, "Preview the pop", 140, 24, true)
    preview:SetPoint("TOPLEFT", 16, -118)
    preview:SetScript("OnClick", function() ns:ShowPop() end)
    local prevEnter, prevLeave = preview:GetScript("OnEnter"), preview:GetScript("OnLeave")
    preview:SetScript("OnEnter", function(self)
        prevEnter(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Preview", GOLD[1], GOLD[2], GOLD[3])
        GameTooltip:AddLine("Shows the pop with sample loot.", nil, nil, nil, true)
        GameTooltip:Show()
    end)
    preview:SetScript("OnLeave", function(self)
        prevLeave(self)
        GameTooltip:Hide()
    end)

    local listsCard = Card(winContent, "ITEM LISTS", 246)
    listsCard:SetPoint("TOPLEFT", 0, y)
    y = y - 258
    BuildLists(listsCard, -40)

    winContent:SetHeight(math.max(-y + 12, 420))

    -- footer ---------------------------------------------------------------
    local fline = Hairline(win, 0.22)
    fline:SetPoint("BOTTOMLEFT", 1, FOOTER_H)
    fline:SetPoint("BOTTOMRIGHT", -1, FOOTER_H)

    local foot = Text(win, "GameFontHighlightSmall", FAINT,
        "Shift-loot takes all  ·  Ctrl opens the loot window as-is  ·  /poploot for commands")
    foot:SetPoint("BOTTOMLEFT", 20, 14)
    local ver = Text(win, "GameFontHighlightSmall", FAINT, "v" .. ns.VERSION)
    ver:SetPoint("BOTTOMRIGHT", -20, 14)

    win:SetScript("OnShow", function() ns:RefreshUI() end)
end

function ns:RefreshUI()
    if not win then return end
    if not ns.db then return end
    for i = 1, #refreshers do refreshers[i]() end
    RebuildLists()
end

function ns:OpenSettings()
    if not win then BuildWindow() end
    win:Show()
    ns:RefreshUI()
end

local infoFrame = CreateFrame("Frame")
pcall(infoFrame.RegisterEvent, infoFrame, "GET_ITEM_INFO_RECEIVED")
infoFrame:SetScript("OnEvent", function()
    if not win or not win:IsShown() then return end
    if infoPending then return end
    infoPending = true
    C_Timer.After(0.5, function()
        infoPending = false
        if win and win:IsShown() then RebuildLists() end
    end)
end)

-------------------------------------------------------------------------------
--  Loot pop
-------------------------------------------------------------------------------
local pop
local POP_W = 320

local function FadePop(f)
    UIFrameFadeOut(f, 0.35, f:GetAlpha(), 0)
    C_Timer.After(0.4, function()
        if f:GetAlpha() < 0.05 then f:Hide() end
    end)
end

local function SchedulePopHide(f, delay)
    if f.closeTimer then f.closeTimer:Cancel() end
    f.closeTimer = C_Timer.NewTimer(delay or 6.5, function() FadePop(f) end)
end

local function PopIcon(f, i)
    local b = f.icons[i]
    if b then return b end
    b = CreateFrame("Button", nil, f, "BackdropTemplate")
    b:SetSize(22, 22)
    Skin(b, FIELD, EDGE)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetPoint("TOPLEFT", 1, -1)
    b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    b.count = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    b.count:SetPoint("BOTTOMRIGHT", 0, -1)
    b.count:SetTextColor(1, 1, 1)
    b.count:SetShadowColor(0, 0, 0, 1)
    b.count:SetShadowOffset(1, -1)
    b:SetScript("OnEnter", function(self)
        if pop then
            if pop.closeTimer then pop.closeTimer:Cancel() end
            pop:SetAlpha(1)
        end
        if not self.entry then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        local e = self.entry
        if type(e.link) == "string" and e.link:find("|Hitem:") then
            GameTooltip:SetHyperlink(e.link)
        elseif e.id and GameTooltip.SetItemByID then
            GameTooltip:SetItemByID(e.id)
        else
            GameTooltip:SetText(e.name or "Item", 1, 1, 1)
        end
        if e.count and e.count > 1 then
            GameTooltip:AddLine("Count: " .. e.count, 0.8, 0.8, 0.8)
        end
        if self.entrySkipped then
            GameTooltip:AddLine("Left on the corpse", RED[1], RED[2], RED[3])
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function()
        GameTooltip:Hide()
        if pop then SchedulePopHide(pop, 2.5) end
    end)
    f.icons[i] = b
    return b
end

local function EnsurePop()
    if pop then return pop end
    local f = CreateFrame("Frame", "PopLootForeverPop", UIParent, "BackdropTemplate")
    f:SetSize(POP_W, 120)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:SetAlpha(0)
    Skin(f, { 0.050, 0.047, 0.041, 0.97 }, GOLD_DIM)

    local header = CreateFrame("Frame", nil, f)
    header:SetPoint("TOPLEFT", 0, 0)
    header:SetPoint("TOPRIGHT", 0, 0)
    header:SetHeight(26)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() f:StartMoving() end)
    header:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        local cx, cy = f:GetCenter()
        local ux, uy = UIParent:GetCenter()
        if IsFinite(cx) and IsFinite(cy) and IsFinite(ux) and IsFinite(uy) then
            ns.toggles.toastPos = { x = cx - ux, y = cy - uy }
        end
    end)

    local icon = header:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ns.ICON)
    icon:SetSize(16, 16)
    icon:SetPoint("LEFT", 8, 0)

    local title = Text(header, "GameFontNormalSmall", GOLD)
    title:SetPoint("LEFT", icon, "RIGHT", 6, 0)
    title:SetText("POPLOOT")

    local summary = Text(header, "GameFontHighlightSmall", MUTED)
    summary:SetPoint("RIGHT", -8, 0)
    f.summary = summary

    local line = Hairline(f, 0.25)
    line:SetPoint("TOPLEFT", 1, -26)
    line:SetPoint("TOPRIGHT", -1, -26)

    f.takenLabel = Text(f, "GameFontNormalSmall", GOLD)
    f.leftLabel = Text(f, "GameFontNormalSmall", RED)
    f.icons = {}
    f:Hide()
    pop = f
    return f
end

function ns:ShowPop(taken, skipped)
    if not ns.db then return false end
    local preview = false
    if not taken then
        preview = true
        taken = {
            { kind = "item", id = 2589, link = "item:2589", quality = 1, count = 5 },
            { kind = "item", id = 2770, link = "item:2770", quality = 1, count = 3 },
            { kind = "item", id = 818,   link = "item:818",  quality = 2, count = 1 },
        }
        skipped = {
            { kind = "item", id = 2592, link = "item:2592", quality = 1, count = 2 },
            { kind = "item", id = 7073, link = "item:7073", quality = 0, count = 1 },
        }
    end

    local f = EnsurePop()
    local pos = ns.toggles.toastPos
    if type(pos) ~= "table" or not IsFinite(pos.x) or not IsFinite(pos.y) then
        pos = { x = 0, y = 140 }
    end
    f:ClearAllPoints()
    f:SetPoint("CENTER", UIParent, "CENTER", pos.x, pos.y)

    f.takenLabel:Hide()
    f.leftLabel:Hide()

    local totalTaken, totalLeft = #taken, #skipped
    f.summary:SetFormattedText("took %d  ·  left %d", totalTaken, totalLeft)

    for _, b in ipairs(f.icons) do b:Hide(); b.entry = nil end
    local used = 0
    local y = -36
    local MAX_ICONS = 24

    local function Section(label, entries, accent, skippedFlag)
        if #entries == 0 then return end
        local cap = math.min(#entries, MAX_ICONS - used)
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT", 10, y)
        if #entries > cap then
            label:SetFormattedText("%s  +%d", skippedFlag and "LEFT" or "TAKEN", #entries - cap)
        else
            label:SetText(skippedFlag and "LEFT" or "TAKEN")
        end
        label:SetTextColor(accent[1], accent[2], accent[3])
        label:Show()
        y = y - 16

        local x = 10
        for i = 1, cap do
            used = used + 1
            local e = entries[i]
            local b = PopIcon(f, used)
            b.entry = e
            b.entrySkipped = skippedFlag
            b:ClearAllPoints()
            if (i - 1) % 11 == 0 and i > 1 then
                x = 10
                y = y - 26
            end
            b:SetPoint("TOPLEFT", x, y)
            local texture
            if e.kind == "money" then
                texture = e.texture or "Interface\\MoneyFrame\\UI-GoldIcon"
            else
                texture = e.texture or select(5, ns.ItemInstant(e.id or e.link))
                    or "Interface\\Icons\\INV_Misc_QuestionMark"
            end
            b.icon:SetTexture(texture)
            b.count:SetText((e.count and e.count > 1) and ("x" .. e.count) or "")
            local r, g, bl = ns.QualityRGB(e.quality or 1)
            b:SetBackdropBorderColor(r * (skippedFlag and 0.5 or 1), g * (skippedFlag and 0.5 or 1),
                bl * (skippedFlag and 0.5 or 1), 0.9)
            b:SetAlpha(skippedFlag and 0.55 or 1)
            b.icon:SetDesaturated(skippedFlag and true or false)
            b.icon:SetAlpha(skippedFlag and 0.8 or 1)
            b:Show()
            x = x + 26
        end
        y = y - 30
    end

    Section(f.takenLabel, taken, GOLD, false)
    Section(f.leftLabel, skipped, RED, true)

    if not preview and totalTaken + totalLeft == 0 then
        f:Hide()
        return false
    end

    f:SetHeight(math.max(-y + 8, 70))
    f:SetAlpha(0)
    f:Show()
    UIFrameFadeIn(f, 0.15, 0, 1)
    SchedulePopHide(f, 6.5)
    return true
end

-------------------------------------------------------------------------------
--  Minimap button
-------------------------------------------------------------------------------
local atan2 = math.atan2 or function(y, x)
    if x > 0 then return math.atan(y / x) end
    if x < 0 and y >= 0 then return math.atan(y / x) + math.pi end
    if x < 0 and y < 0 then return math.atan(y / x) - math.pi end
    if x == 0 and y > 0 then return math.pi / 2 end
    if x == 0 and y < 0 then return -math.pi / 2 end
    return 0
end

local function CursorPosition()
    local scale = UIParent:GetEffectiveScale()
    local x, y = GetCursorPosition()
    return x / scale, y / scale
end

function ns:UpdateMinimapButtonPosition()
    local button = self.minimapButton
    if not button or not self.db then return end
    local angle = math.rad((self.toggles.minimapAngle or 220) % 360)
    local radius = (Minimap:GetWidth() or 140) * 0.55 + 4
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

function ns:UpdateMinimapButton()
    local button = self.minimapButton
    if not button or not self.db then return end
    button:SetShown(not self.toggles.hideMinimap)
    self:UpdateMinimapButtonPosition()
end

function ns:CreateMinimapButton()
    if self.minimapButton then return end

    local button = CreateFrame("Button", "PopLootForeverMinimapButton", Minimap)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    button:SetClampedToScreen(true)
    button:RegisterForClicks("AnyDown", "AnyUp")

    local ring = button:CreateTexture(nil, "BACKGROUND")
    ring:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    ring:SetSize(36, 36)
    ring:SetPoint("CENTER")

    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetTexture(ns.ICON)
    button.icon:SetSize(19, 19)
    button.icon:SetPoint("CENTER")

    button:SetHighlightTexture(ns.ICON, "ADD")
    local highlight = button:GetHighlightTexture()
    highlight:SetSize(19, 19)
    highlight:ClearAllPoints()
    highlight:SetPoint("CENTER")
    highlight:SetAlpha(0.3)

    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("PopLoot Forever", GOLD[1], GOLD[2], GOLD[3])
        GameTooltip:AddLine("Left-click: settings", 0.86, 0.83, 0.74)
        GameTooltip:AddLine("Right-click: filter " ..
            (ns.toggles.enabled and "|cff66cc66on|r" or "|cffff6666off|r"), 0.86, 0.83, 0.74)
        GameTooltip:AddLine("Drag: move this button", 0.55, 0.55, 0.50)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local function DragUpdate(self)
        if not self.dragging then return end
        local cursorX, cursorY = CursorPosition()
        local minimapX, minimapY = Minimap:GetCenter()
        if not minimapX then return end
        local deltaX, deltaY = cursorX - minimapX, cursorY - minimapY
        if not self.dragMoved then
            local movedX = cursorX - (self.dragStartX or cursorX)
            local movedY = cursorY - (self.dragStartY or cursorY)
            if math.abs(movedX) + math.abs(movedY) > 4 then
                self.dragMoved = true
            end
        end
        if self.dragMoved then
            ns.toggles.minimapAngle = math.deg(atan2(deltaY, deltaX)) % 360
            ns:UpdateMinimapButtonPosition()
        end
    end

    button:SetScript("OnMouseDown", function(self, mouseButton)
        if mouseButton ~= "LeftButton" then return end
        self.dragging = true
        self.dragMoved = false
        self.dragStartX, self.dragStartY = CursorPosition()
        self:SetScript("OnUpdate", DragUpdate)
    end)

    button:SetScript("OnMouseUp", function(self, mouseButton)
        self:SetScript("OnUpdate", nil)
        if mouseButton == "RightButton" then
            self.dragging = false
            self.dragMoved = false
            ns:SetEnabled(not ns.toggles.enabled, true)
            ns:RefreshUI()
            GameTooltip:Hide()
            return
        end
        if mouseButton ~= "LeftButton" then return end
        local moved = self.dragMoved
        self.dragging = false
        self.dragMoved = false
        if not moved then
            ns:OpenSettings()
        end
    end)

    self.minimapButton = button
    self:UpdateMinimapButton()
end

-------------------------------------------------------------------------------
--  Blizzard Settings entry
-------------------------------------------------------------------------------
function ns:BuildSettingsPanel()
    if self.settingsPanel or not (Settings and Settings.RegisterCanvasLayoutCategory) then
        return
    end

    local panel = CreateFrame("Frame")
    panel.name = "PopLoot Forever"

    local title = Text(panel, "GameFontNormalLarge", TEXT, "PopLoot Forever")
    title:SetPoint("TOPLEFT", 16, -16)

    local sub = Text(panel, "GameFontHighlight", MUTED, "Loot filter · v" .. ns.VERSION)
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 1, -4)

    local open = Button(panel, "Open PopLoot settings", 200, 28, true)
    open:SetPoint("TOPLEFT", 16, -76)
    open:SetScript("OnClick", function()
        if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
        C_Timer.After(0, function() ns:OpenSettings() end)
    end)

    local minimap = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    minimap:SetSize(24, 24)
    minimap:SetPoint("TOPLEFT", 16, -116)
    minimap.Text:ClearAllPoints()
    minimap.Text:SetPoint("LEFT", minimap, "RIGHT", 2, 0)
    minimap.Text:SetText("Show the minimap button")
    minimap.Text:SetFontObject("GameFontHighlight")
    minimap:SetScript("OnClick", function(self)
        ns.toggles.hideMinimap = not self:GetChecked()
        ns:UpdateMinimapButton()
    end)
    self.settingsMinimap = minimap

    local hint = Text(panel, "GameFontHighlightSmall", MUTED)
    hint:SetPoint("TOPLEFT", 16, -156)
    hint:SetWidth(420)
    hint:SetWordWrap(true)
    hint:SetText("Loot with Shift to take everything, or Ctrl to open the window untouched. " ..
        "Commands: /poploot, /poploot help, /poploot preview.")

    local category = Settings.RegisterCanvasLayoutCategory(panel, "PopLoot Forever")
    Settings.RegisterAddOnCategory(category)
    panel:SetScript("OnShow", function() ns:RefreshSettingsPanel() end)
    self.settingsCategory = category
    self.settingsCategoryID = category.ID or category:GetID()
    self.settingsPanel = panel
    self:RefreshSettingsPanel()
end

function ns:RefreshSettingsPanel()
    if self.settingsMinimap and self.db then
        self.settingsMinimap:SetChecked(not self.toggles.hideMinimap)
    end
end

function PopLootForever_OnCompartmentClick(_, buttonName)
    if buttonName == "RightButton" then
        ns:SetEnabled(not ns.toggles.enabled, true)
        ns:RefreshUI()
    else
        ns:OpenSettings()
    end
end
