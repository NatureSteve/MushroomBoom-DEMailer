-- The Disenchant tab: gear to the enchanter.
return function(T)
    local start, eq, test, SWORD = T.start, T.eq, T.test, T.SWORD

    local function swords(count, more)
        return function(W)
            for i = 1, count do W.Give(0, i, SWORD) end
            if more then more(W) end
        end
    end

    test("sends all gear, 12 to a letter, without money", function()
        local ns, W = start(swords(16))
        ns:SetRecipient("Ann Oak")
        W.OpenMail()
        ns:Start("click", true)
        W.Run(10)
        eq(#W.sent, 2, "letters")
        eq(W.Got("Ann Oak", SWORD), 16, "swords")
        eq(ns.run, nil, "run")
    end)

    test("bound, locked and kept gear stays", function()
        local ns, W = start(function(W)
            W.Give(0, 1, SWORD, 1, { bound = true })
            W.Give(0, 2, SWORD, 1, { locked = true })
            W.Give(0, 3, T.CLOAK)
        end)
        ns:SetRecipient("Ann Oak")
        ns:ToggleExcluded(T.CLOAK)
        W.OpenMail()
        eq(ns:Start("click", true), false, "starts")
    end)

    test("gear marked to keep in Mushroom Boomer and gear of an equipment set stays", function()
        local ns, W = start(function(W)
            W.Give(0, 1, SWORD)
            W.Give(0, 2, T.CLOAK)
            W.Give(0, 3, T.CLOAK)
            W.G.MushroomBoomer = { IsKept = function(_, id) return id == SWORD end }
            W.G.C_Container.GetContainerItemEquipmentSetInfo = function(_, slot) return slot == 2, "Raid" end
        end)
        ns:SetRecipient("Ann Oak")
        W.OpenMail()
        ns:Start("click", true)
        W.Run(10)
        eq(W.Got("Ann Oak", SWORD), 0, "kept sword")
        eq(W.Got("Ann Oak", T.CLOAK), 1, "the cloak that is in no set")
    end)

    test("an older Mushroom Boomer without IsKept changes nothing", function()
        local ns, W = start(function(W) W.Give(0, 1, SWORD) W.G.MushroomBoomer = { API_VERSION = 1 } end)
        ns:SetRecipient("Ann Oak")
        W.OpenMail()
        ns:Start("click", true)
        W.Run(10)
        eq(W.Got("Ann Oak", SWORD), 1, "sword")
    end)

    test("your own name with the surname is you", function()
        local ns, W = start(swords(1))
        eq(ns:IsSelf("Botlead Tester"), true, "full name")
        eq(ns:IsSelf("botlead tester-Test Realm"), true, "with the realm")
        eq(ns:IsSelf("Botlead"), true, "first name only: could be you")
        eq(ns:IsSelf("Botlead Oak"), false, "somebody with your first name")
        eq(ns:IsSelf("Botlead Tester-Elsewhere"), false, "another realm")
        W.name = { "Botlead" }
        eq(ns:IsSelf("Botlead"), true, "no surname")
        W.name = { "Botlead", "" }
        eq(ns:IsSelf("Botlead"), true, "empty surname")
        W.name = { "Bot" }
        eq(ns:IsSelf("Botlead Tester"), false, "somebody else")
    end)

    test("another name typed while letters go out: the next one doesn't go to the old name", function()
        local ns, W = start(swords(16))
        ns:SetRecipient("Ann Oak")
        W.OpenMail()
        ns:Start("click", true)
        W.Run(0.5)
        ns:SetRecipient("Bob Elm")
        W.Run(10)
        eq(W.Got("Ann Oak", SWORD), 12, "to the old name")
        eq(W.Got("Bob Elm", SWORD), 0, "to the new name, not asked for yet")
    end)

    test("money or an item put on the letter while it is being filled: not sent", function()
        for _, what in ipairs({ "money", "cod", "item" }) do
            local ns, W = start(swords(2, function(W)
                W.slowSlot = 2
                W.Give(1, 1, T.HERB, 20)
            end))
            ns:SetRecipient("Ann Oak")
            W.OpenMail()
            ns:Start("click", true)
            W.Run(0.2)
            if what == "item" then
                W.attached[5] = W.bags[1][1]
            else
                W[what] = 500
            end
            W.Run(5)
            eq(#W.sent, 0, "letters with " .. what)
            eq(ns.run, nil, "run")
        end
    end)

    test("a refund question ends the run and leaves nothing else in the letter", function()
        local ns, W = start(swords(4))
        ns:SetRecipient("Ann Oak")
        W.OpenMail()
        W.onAttach = function(i) if i == 2 then W.Fire("MAIL_LOCK_SEND_ITEMS", 2, "item:5000") end end
        ns:Start("click", true)
        W.Run(5)
        eq(W.clicks, 2, "items offered to the mailbox")
        eq(#W.sent, 0, "letters")
        eq(W.attached[1], nil, "the item before it")
        eq(W.held, nil, "on the cursor")
    end)

    test("Stop leaves a letter of your own alone", function()
        local ns, W = start(swords(16, function(W) W.Give(1, 1, T.HERB, 20) end))
        ns:SetRecipient("Ann Oak")
        W.OpenMail()
        ns.needsClick = true
        ns:Start("click", true)
        W.Run(3)
        eq(ns.run.state, "paused", "state")
        W.attached[1] = W.bags[1][1]
        ns:Stop()
        eq(W.attached[1], W.bags[1][1], "your item")
    end)

    test("Shift while reopening the mailbox skips automatic sending", function()
        local ns, W = start(swords(2))
        ns:SetRecipient("Ann Oak")
        ns:SetAutoSend(true)
        W.OpenMail()
        W.Run(0.3)
        W.CloseMail()
        W.shift = true
        W.OpenMail()
        W.Run(5)
        eq(#W.sent, 0, "letters")
    end)

    test("the mailbox closes in the middle", function()
        local ns, W = start(swords(16))
        ns:SetRecipient("Ann Oak")
        W.OpenMail()
        ns:Start("click", true)
        W.Run(0.5)
        W.CloseMail()
        W.Run(30)
        eq(#W.sent, 1, "letters")
        eq(ns.run, nil, "run")
    end)

    test("a slow answer to the game's question still sends the full letter", function()
        local ns, W = start(swords(16))
        ns:SetRecipient("Ann Oak")
        W.OpenMail()
        W.asks, W.answer = true, 60
        ns:Start("click", true)
        W.Run(50)
        eq(#W.sent, 0, "letters so far")
        eq(ns.run.state, "sending", "still waiting")
        W.Run(15)
        eq(#W.sent, 1, "letters")
    end)

    test("closing the mailbox ends the run, though the game sends no MAIL_CLOSED", function()
        local ns, W = start(swords(2))
        ns:SetRecipient("Ann Lee")
        W.OpenMail()
        W.answer = false
        ns:Start("click", true)
        W.Run(1)
        eq(ns.run ~= nil, true, "sending")
        W.Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 5)
        eq(ns.run ~= nil, true, "a vendor's window is not the mailbox")
        W.attached = {}
        W.G.MailFrame:Hide()
        W.Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 17)
        eq(ns.run, nil, "run")
        eq(ns:IsMailOpen(), false, "open")
    end)

    test("a first name alone: says what the game wants, not that it wants clicks", function()
        local ns, W = start(swords(2))
        ERR_FULL_NAME_REQUIRED = "Please enter a full character name."
        ns:SetRecipient("Ann")
        W.OpenMail()
        W.answer = false
        ns:Start("click", true)
        W.Run(1)
        W.Fire("UI_ERROR_MESSAGE", 457, ERR_FULL_NAME_REQUIRED)
        W.Run(1)
        eq(ns.run, nil, "run")
        eq(ns.needsClick or false, false, "clicks")
        eq(next(W.attached), nil, "items in the letter")
        eq(ns.message:find("full character name", 1, true) ~= nil, true, "message")
    end)

    test("Stop after saying no to the game's question gives the items back", function()
        local ns, W = start(swords(2))
        ns:SetRecipient("Ann Oak")
        W.OpenMail()
        W.asks, W.answer = true, false
        ns:Start("click", true)
        W.Run(30)
        ns:Stop()
        eq(ns.run, nil, "run")
        eq(next(W.attached), nil, "items in the letter")
    end)

    test("our questions do not stay open through a loading screen", function()
        local _, W = start()
        local asked = 0
        for which in pairs(W.G.StaticPopupDialogs) do
            asked = asked + 1
            W.G.StaticPopup_Show(which, 1)
            W.Fire("PLAYER_LEAVING_WORLD")
            eq(W.popup, nil, which)
        end
        eq(asked, 3, "questions")
    end)
end
