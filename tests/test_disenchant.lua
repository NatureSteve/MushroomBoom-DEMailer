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
