-- The Disenchanting window.
return function(T)
    local start, eq, test, SWORD, CLOAK = T.start, T.eq, T.test, T.SWORD, T.CLOAK

    local function enchanter(more)
        return start(function(W)
            W.enchanter = true
            W.Give(4, 1, T.HERB)
            if more then more(W) end
        end)
    end

    test("only gear picked up is listed", function()
        local ns, W = enchanter(function(W) W.Give(0, 1, SWORD) end)
        W.Give(0, 2, CLOAK)
        W.Fire("BAG_UPDATE_DELAYED")
        local items = ns.DE:GetList()
        eq(#items, 1, "listed")
        eq(items[1].itemID, CLOAK, "item")
    end)

    test("Add from Bags asks first, and a no adds nothing", function()
        local ns, W = enchanter(function(W) W.Give(0, 1, SWORD) W.Give(0, 2, CLOAK) end)
        ns.DE:OpenWindow()
        ns.DEFrame.addButton:Click()
        eq(#ns.DE:GetList(), 0, "listed before the answer")
        eq(W.popup.text:find("Add 2 ", 1, true) ~= nil, true, "names how many")
        W.Answer(2)
        eq(#ns.DE:GetList(), 0, "listed after no")
        ns.DEFrame.addButton:Click()
        W.Answer(1)
        eq(#ns.DE:GetList(), 2, "listed after yes")
        eq(select(3, ns.DE:GetList()), 0, "left to add")
        ns.DEFrame.addButton:Click()
        eq(W.popup, nil, "a question about nothing")
    end)

    test("Add from Bags: only what you were asked about and still have", function()
        local ns, W = enchanter(function(W)
            for slot = 1, 4 do W.Give(0, slot, slot == 3 and CLOAK or SWORD) end
        end)
        ns.DE:OpenWindow()
        ns.DEFrame.addButton:Click()
        W.bags[0][1] = nil -- sold
        W.bags[0][5], W.bags[0][2] = W.bags[0][2], nil -- moved
        ns.db.excluded[CLOAK] = true -- kept
        W.Fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 8)
        W.Give(0, 6, SWORD) -- from the bank
        W.Fire("BAG_UPDATE_DELAYED")
        W.Answer(1)
        local items = ns.DE:GetList()
        eq(#items, 2, "listed")
        eq(items[1].slot, 4, "first")
        eq(items[2].slot, 5, "second")
    end)

    test("Add from Bags: yes after the window was switched off adds nothing", function()
        local ns, W = enchanter(function(W) W.Give(0, 1, SWORD) end)
        ns.DE:AskAddFromBags()
        ns.db.disenchant.enabled = false
        W.Answer(1)
        eq(next(ns.charDB.recorded), nil, "recorded")
    end)

    test("the button does nothing when another item is in the slot", function()
        local ns, W = enchanter()
        W.Give(0, 2, CLOAK)
        W.Fire("BAG_UPDATE_DELAYED")
        ns.DE:OpenWindow()
        local button = W.G.DEMailerDisenchantButton
        eq(button.attributes["target-slot"], 2, "slot")
        W.Give(0, 2, SWORD) -- no bag event yet
        button:Click()
        eq(button.attributes.type, nil, "action")
        eq(ns.DE.pending, nil, "cast")
    end)

    test("gear from the bank isn't listed when the bank is reopened quickly", function()
        local ns, W = enchanter()
        W.Fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 8)
        W.Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 8)
        W.Fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 8)
        W.Run(1)
        W.Give(0, 1, SWORD)
        W.Fire("BAG_UPDATE_DELAYED")
        eq(#ns.DE:GetList(), 0, "listed")
        W.Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 8)
        W.Run(1)
        W.Give(0, 2, CLOAK)
        W.Fire("BAG_UPDATE_DELAYED")
        eq(#ns.DE:GetList(), 1, "listed after the bank")
    end)

    test("bags that load late: your own gear isn't listed as new", function()
        local ns, W = enchanter()
        local again, W2 = start(function(w)
            w.enchanter, w.slowBags = true, true
        end)
        W2.Run(2)
        W2.Fire("SPELLS_CHANGED")
        W2.Give(0, 1, SWORD)
        W2.Fire("BAG_UPDATE_DELAYED")
        eq(#again.DE:GetList(), 0, "listed")
        W2.Give(0, 2, CLOAK)
        W2.Fire("BAG_UPDATE_DELAYED")
        eq(#again.DE:GetList(), 1, "listed later")
    end)

    test("hidden loot values don't cause an error", function()
        local ns, W = enchanter()
        local hidden = {}
        W.secret[hidden] = true
        W.G.GetNumLootItems = function() return 1 end
        W.G.GetLootSlotLink = function() return "item:10940" end
        W.G.GetLootSlotInfo = function() return 1, hidden, 2, nil, 1 end
        W.Fire("UNIT_SPELLCAST_START", "player", "cast", 13262)
        W.Fire("LOOT_READY")
        eq(#ns.DE.session.order, 0, "materials")
    end)
end
