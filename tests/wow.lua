-- A pretend game, just big enough to load the whole addon and send mail in it.
-- W.New() gives a fresh one; W.G holds the globals the addon sees.

local Wow = {}

local function noop() end

function Wow.New()
    local W = { time = 100, timers = {}, frames = {}, chat = {}, sent = {}, attached = {}, bags = {}, items = {},
        name = { "Botlead", "Tester" }, money = 0, cod = 0, answer = 0.2, equipped = {}, secret = {}, clicks = 0 }
    local G = setmetatable({}, { __index = _G })
    W.G = G
    G._G = G

    -- Time
    function W.After(delay, fn)
        W.order = (W.order or 0) + 1
        table.insert(W.timers, { at = W.time + delay, order = W.order, fn = fn })
    end
    function W.Run(seconds)
        local stop = W.time + seconds
        while true do
            table.sort(W.timers, function(a, b)
                if a.at ~= b.at then return a.at < b.at end
                return a.order < b.order
            end)
            local first = W.timers[1]
            if not first or first.at > stop then break end
            table.remove(W.timers, 1)
            W.time = math.max(W.time, first.at)
            first.fn()
        end
        W.time = stop
    end
    G.GetTime = function() return W.time end
    G.C_Timer = { After = W.After }

    -- Frames: known methods work, every other method does nothing
    local methods = {}
    function methods:SetScript(name, fn) self.scripts[name] = fn end
    function methods:HookScript(name, fn)
        local old = self.scripts[name]
        self.scripts[name] = function(...)
            if old then old(...) end
            fn(...)
        end
    end
    function methods:Fire(name, ...) if self.scripts[name] then return self.scripts[name](self, ...) end end
    function methods:RegisterEvent(event) self.events[event] = true end
    methods.RegisterUnitEvent = methods.RegisterEvent
    function methods:IsShown() return self.shown end
    function methods:IsVisible()
        local at = self
        while at do
            if not at.shown then return false end
            at = at.parent
        end
        return true
    end
    function methods:Show()
        if not self.shown then self.shown = true; self:Fire("OnShow") end
    end
    function methods:Hide()
        if self.shown then self.shown = false; self:Fire("OnHide") end
    end
    function methods:SetShown(on) if on then self:Show() else self:Hide() end end
    function methods:SetText(text) self.text = text end
    function methods:GetText() return self.text or "" end
    function methods:GetParent() return self.parent end
    function methods:GetName() return self.name end
    function methods:HasFocus() return W.focus == self end
    function methods:SetFocus() W.focus = self; self:Fire("OnEditFocusGained") end
    function methods:ClearFocus()
        if W.focus == self then W.focus = nil; self:Fire("OnEditFocusLost") end
    end
    function methods:SetEnabled(on) self.enabled = on and true or false end
    function methods:Enable() self.enabled = true end
    function methods:Disable() self.enabled = false end
    function methods:SetChecked(on) self.checked = on and true or false end
    function methods:GetChecked() return self.checked or false end
    function methods:SetAttribute(key, value) self.attributes[key] = value end
    function methods:SetPoint(...)
        assert(type((...)) == "string", "SetPoint without a point")
        if select("#", ...) == 5 then
            local _, _, relative, x, y = ...
            assert(type(relative) == "string" and type(x) == "number" and type(y) == "number", "SetPoint: bad values")
        end
        self.point = { ... }
    end
    function methods:GetStringWidth() return #(self.text or "") * 6 end
    function methods:IsTruncated() return false end
    function methods:IsOwned() return false end
    function methods:GetWidth() return 140 end
    methods.GetHeight = methods.GetWidth
    function methods:AddMessage(text) table.insert(W.chat, text) end
    function methods:Click(button)
        self:Fire("PreClick", button or "LeftButton", false)
        self:Fire("OnClick", button or "LeftButton")
        self:Fire("PostClick", button or "LeftButton", false)
    end
    local meta = { __index = function(_, key)
        if key == "CloseButton" then return nil end
        return methods[key] or (type(key) == "string" and key:find("^%u%l+%u") and noop) or nil
    end }
    local function object(name, parent)
        local o = setmetatable({ name = name, parent = parent, shown = true, scripts = {}, events = {},
            attributes = {} }, meta)
        o.Text = setmetatable({ shown = true, scripts = {}, events = {}, attributes = {} }, meta)
        table.insert(W.frames, o)
        if name then G[name] = o end
        return o
    end
    for _, key in ipairs({ "CreateFontString", "CreateTexture", "CreateMaskTexture" }) do
        methods[key] = function(self) return object(nil, self) end
    end
    methods.Raise, methods.EnableMouse = noop, noop
    G.CreateFrame = function(_, name, parent) return object(name, parent) end
    function W.Fire(event, ...)
        for _, frame in ipairs(W.frames) do
            if frame.events[event] then frame:Fire("OnEvent", event, ...) end
        end
    end
    G.hooksecurefunc = function(where, name, fn)
        if type(where) == "string" then where, name, fn = G, where, name end
        local old = where[name]
        where[name] = function(...)
            old(...)
            fn(...)
        end
    end

    for _, name in ipairs({ "UIParent", "GameTooltip", "ItemRefTooltip", "DEFAULT_CHAT_FRAME", "Minimap", "MailFrame",
        "MailFrameTab1", "MailFrameTab2", "InboxFrame", "SendMailFrame", "SendMailNameEditBox" }) do
        object(name, name:find("^Mail.+%d$") and G.MailFrame or nil)
    end
    G.MailFrame.shown, G.SendMailFrame.shown = false, false
    for _, name in ipairs({ "MailFrameTab_OnClick", "PlaySound", "PanelTemplates_DeselectTab", "PanelTemplates_SelectTab",
        "PanelTemplates_TabResize", "ButtonFrameTemplate_ShowButtonBar", "ButtonFrameTemplate_HideButtonBar",
        "SetItemButtonTexture", "SetItemButtonQuality", "SetItemButtonDesaturated", "SetItemButtonCount",
        "SpellStopTargeting" }) do
        G[name] = noop
    end
    -- Questions: W.popup is the open one, W.Answer(1, 2 or 3) presses its button.
    G.StaticPopupDialogs, G.YES, G.NO, G.CANCEL = {}, "Yes", "No", "Cancel"
    G.StaticPopup_Show = function(which, text1, text2, data)
        local dialog = assert(G.StaticPopupDialogs[which], "no such question")
        W.popup = { which = which, text = dialog.text:format(text1, text2), data = data }
        return W.popup
    end
    G.StaticPopup_Hide = function(which)
        if W.popup and W.popup.which == which then W.popup = nil end
    end
    function W.Answer(button)
        local popup = assert(W.popup, "no question is open")
        local dialog = G.StaticPopupDialogs[popup.which]
        assert(dialog["button" .. button], "no such button")
        W.popup = nil
        local answer = dialog[({ "OnAccept", "OnCancel", "OnAlt" })[button]]
        if answer then answer(popup, popup.data) end
    end
    G.UISpecialFrames, G.SlashCmdList, G.ITEM_QUALITY_COLORS = {}, {}, {}
    G.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
    G.strsplit = function(sep, text, limit)
        local at = text:find(sep, 1, true)
        if not at or limit == 1 then return text end
        return text:sub(1, at - 1), text:sub(at + 1)
    end
    G.issecretvalue = function(value) return W.secret[value] or false end
    G.UnitName = function() return W.name[1], W.name[2] end
    G.UnitFactionGroup = function() return "Alliance" end
    G.GetRealmName = function() return "Test Realm" end
    G.GetNormalizedRealmName = function() return "TestRealm" end
    G.InCombatLockdown = function() return W.combat or false end
    G.IsShiftKeyDown = function() return W.shift or false end
    G.SpellIsTargeting = function() return false end
    G.Enum = { PlayerInteractionType = { Banker = 8 } }

    -- Bags. An item is { id, count, guid, locked, bound }; W.items[id] = { quality, class, sub, slot }.
    local serial = 0
    for bag = 0, 4 do W.bags[bag] = {} end
    W.slots = 16
    function W.Give(bag, slot, id, count, extra)
        serial = serial + 1
        local item = { id = id, count = count or 1, guid = "Item-" .. serial }
        for key, value in pairs(extra or {}) do item[key] = value end
        W.bags[bag][slot] = item
        return item
    end
    function W.Count(id)
        local total = 0
        for bag = 0, 4 do
            for _, item in pairs(W.bags[bag]) do
                if item.id == id then total = total + item.count end
            end
        end
        return total
    end
    local function taken(item)
        for _, one in pairs(W.attached) do if one == item then return true end end
        return W.held and W.held.item == item
    end
    G.NUM_BAG_SLOTS = 4
    G.C_Container = {
        GetContainerNumSlots = function(bag) return W.bags[bag] and W.slots or 0 end,
        GetContainerNumFreeSlots = function(bag)
            local used = 0
            for _ in pairs(W.bags[bag]) do used = used + 1 end
            return W.slots - used, 0
        end,
        GetContainerItemInfo = function(bag, slot)
            local item = W.bags[bag] and W.bags[bag][slot]
            if not item then return nil end
            return { itemID = item.id, stackCount = item.count, isBound = item.bound or false, iconFileID = 1,
                isLocked = item.locked or taken(item) or false, quality = W.items[item.id].quality,
                hyperlink = "item:" .. item.id, itemName = "Item " .. item.id }
        end,
        PickupContainerItem = function(bag, slot)
            local here = W.bags[bag][slot]
            if W.held then
                if here then return end
                local held = W.held
                W.held = nil
                if held.part then
                    held.item.locked = true
                    W.After(0.2, function()
                        held.item.locked = nil
                        held.item.count = held.item.count - held.part
                        W.Give(bag, slot, held.item.id, held.part)
                        W.Fire("BAG_UPDATE_DELAYED")
                    end)
                end
            elseif here and not here.locked and not taken(here) then
                W.held = { item = here }
            end
        end,
        SplitContainerItem = function(bag, slot, amount)
            local here = W.bags[bag][slot]
            if here and not here.locked and amount < here.count then W.held = { item = here, part = amount } end
        end,
    }
    G.CursorHasItem = function() return W.held ~= nil end
    G.GetCursorInfo = function() if W.held then return "item", W.held.item.id end end
    G.ClearCursor = function() W.held = nil end
    G.C_Item = {
        GetItemInfoInstant = function(id)
            local it = W.items[tonumber(id) or tonumber(id:match("%d+"))]
            return id, "", "", it.slot or "", 1, it.class or 7, it.sub or 0
        end,
        GetItemQualityByID = function(id)
            local it = W.items[tonumber(id) or tonumber(id:match("%d+"))]
            return it and it.quality
        end,
        GetDetailedItemLevelInfo = function() return 20 end,
        GetItemNameByID = function(id) return "Item " .. id end,
        GetItemIconByID = function() return 1 end,
        GetItemCount = function(id) return W.Count(id) end,
        DoesItemExist = function(place) return place.item() ~= nil end,
        GetItemGUID = function(place) return place.item().guid end,
    }
    G.ItemLocation = {
        CreateFromBagAndSlot = function(_, bag, slot) return { item = function() return W.bags[bag][slot] end } end,
        CreateFromEquipmentSlot = function(_, slot) return { item = function() return W.equipped[slot] end } end,
    }
    G.C_SpellBook = { ContainsAnyDisenchantSpell = function() return W.enchanter or false end }
    G.C_Spell = { GetSpellName = function(id) return id == 13262 and "Disenchant" or "Other" end }

    -- Mail. W.answer = seconds until the server answers a letter, or false for never.
    G.ATTACHMENTS_MAX_SEND = 12
    G.C_Mail = { IsCommandPending = function() return W.pending or false end }
    G.GetSendMailMoney = function() return W.money end
    G.GetSendMailCOD = function() return W.cod end
    G.SetSendMailShowing = function(on) W.showing = on end
    G.HasSendMailItem = function(i) 
        return W.attached[i] ~= nil and (i ~= W.slowSlot or W.time >= W.slowUntil)
    end
    G.ClickSendMailItemButton = function(i, back)
        if back then W.attached[i] = nil return end
        W.clicks = W.clicks + 1
        if W.onAttach then W.onAttach(i, W.held.item) end
        if not W.held or W.items[W.held.item.id].nomail then return end
        assert(not W.held.part, "part of a stack dropped straight into a letter")
        W.attached[i], W.held = W.held.item, nil
        if i == W.slowSlot then W.slowUntil = W.time + 0.5 end -- the game shows it a moment later
    end
    G.SendMail = function(to)
        local letter = {}
        for i = 1, 12 do letter[#letter + 1] = W.attached[i] end
        assert(#letter > 0, "an empty letter")
        local record = { to = to, money = W.money, cod = W.cod }
        for _, item in ipairs(letter) do record[item.id] = (record[item.id] or 0) + item.count end
        if W.asks then W.Fire("SECURE_TRANSFER_CONFIRM_SEND_MAIL") end -- the game's "someone you don't know?"
        if W.answer then
            W.After(W.answer, function()
                table.insert(W.sent, record)
                for bag = 0, 4 do
                    for slot, item in pairs(W.bags[bag]) do
                        for _, gone in ipairs(letter) do
                            if gone == item then W.bags[bag][slot] = nil end
                        end
                    end
                end
                W.attached = {}
                W.Fire("MAIL_SEND_SUCCESS")
                W.Fire("BAG_UPDATE_DELAYED")
            end)
        end
    end
    function W.OpenMail()
        G.MailFrame:Show()
        W.Fire("MAIL_SHOW")
    end
    function W.CloseMail()
        W.attached = {}
        G.MailFrame:Hide()
        W.Fire("MAIL_CLOSED")
    end
    -- Everything one person got of an item.
    function W.Got(to, id)
        local total = 0
        for _, letter in ipairs(W.sent) do
            if letter.to == to then total = total + (letter[id] or 0) end
        end
        return total
    end
    function W.Slash(text) G.SlashCmdList.DEMAILER(text) end
    return W
end

return Wow
