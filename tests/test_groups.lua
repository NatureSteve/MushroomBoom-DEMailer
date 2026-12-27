-- Mail groups.
return function(T)
    local start, eq, test, HERB, ORE = T.start, T.eq, T.test, T.HERB, T.ORE

    -- Stacks of 20 herbs, and a group for them.
    local function herbs(stacks, keep, cap, more)
        local ns, W = start(function(W)
            for i = 1, stacks do W.Give(1, i, HERB, 20) end
            if more then more(W) end
        end)
        local id = ns.Groups:Create("Herbs")
        ns.Groups:AddItems(id, { HERB })
        ns.Groups:SetRecipient(id, "Ann Oak")
        ns.Groups:SetKeep(id, keep)
        ns.Groups:SetCap(id, cap)
        return ns, W, id
    end

    test("keeps and sends the exact amount, splitting a stack", function()
        local ns, W = herbs(3, 15)
        W.OpenMail()
        ns:StartGroups("click", true)
        W.Run(10)
        eq(W.Got("Ann Oak", HERB), 45, "sent")
        eq(W.Count(HERB), 15, "kept")
    end)

    test("two people with the same first name get their own things", function()
        local ns, W = herbs(1, 0, nil, function(W) W.Give(0, 1, ORE, 7) end)
        local other = ns.Groups:Create("Ore")
        ns.Groups:AddItems(other, { ORE })
        ns.Groups:SetRecipient(other, "Ann Elm")
        W.OpenMail()
        ns:StartGroups("click", true)
        W.Run(10)
        eq(W.Got("Ann Oak", HERB), 20, "herbs")
        eq(W.Got("Ann Elm", ORE), 7, "ore")
        eq(#W.sent, 2, "letters")
    end)

    test("items marked to keep in Mushroom Boomer stay out of groups", function()
        local ns, W = herbs(1, 0, nil, function(W)
            W.G.MushroomBoomer = { IsKept = function(_, id) return id == HERB end }
        end)
        W.OpenMail()
        ns:StartGroups("click", true)
        W.Run(10)
        eq(W.Got("Ann Oak", HERB), 0, "herbs")
    end)

    test("a group that goes to you by your full name is skipped", function()
        local ns, W, id = herbs(1)
        ns.Groups:SetRecipient(id, "Botlead Tester")
        W.OpenMail()
        eq(ns:StartGroups("click", true), false, "starts")
    end)

    test("another recipient while letters go out: nothing more to the old one", function()
        local ns, W, id = herbs(16)
        W.OpenMail()
        ns:StartGroups("click", true)
        W.Run(0.5)
        ns.Groups:SetRecipient(id, "Bob Elm")
        W.Run(10)
        eq(W.Got("Ann Oak", HERB), 240, "to the old one")
        eq(W.Got("Bob Elm", HERB), 0, "to the new one")
    end)

    test("a recipient still being typed in the editor counts when Send is pressed", function()
        local ns, W = herbs(1)
        W.OpenMail()
        ns.GroupsEditor:Open()
        local box = W.G.DEMailerGroupRecipientBox
        box:SetFocus()
        box:SetText("Bob Elm")
        ns.GroupsTab:OnSendClicked()
        W.Run(5)
        eq(W.Got("Ann Oak", HERB), 0, "to the old name")
        eq(W.Got("Bob Elm", HERB), 20, "to the name in the box")
    end)

    test("items used up during a long send: still keeps what it should", function()
        local ns, W = herbs(16, 40)
        W.OpenMail()
        ns.needsClick = true
        ns:StartGroups("click", true)
        W.Run(3)
        eq(W.Got("Ann Oak", HERB), 240, "first letter")
        for slot, item in pairs(W.bags[1]) do -- 80 left: 40 to send, 40 to keep
            W.bags[1][slot] = nil
            if item then break end
        end
        ns:StartGroups("click", true)
        W.Run(3)
        eq(W.Count(HERB), 40, "kept")
    end)

    test("more to keep, set while the run waits for a click", function()
        local ns, W, id = herbs(16)
        W.OpenMail()
        ns.needsClick = true
        ns:StartGroups("click", true)
        W.Run(3)
        ns.Groups:SetKeep(id, 60)
        ns:StartGroups("click", true)
        W.Run(3)
        eq(W.Count(HERB), 60, "kept")
    end)

    test("a letter answered after the timeout isn't sent a second time", function()
        local ns, W = herbs(6, 0, 40)
        W.answer = 16
        W.OpenMail()
        ns:StartGroups("auto", false)
        W.Run(15.5)
        eq(ns.run.state, "paused", "state")
        W.Run(1)
        eq(W.Got("Ann Oak", HERB), 40, "sent late")
        W.answer = 0.2
        ns:StartGroups("click", true)
        W.Run(5)
        eq(W.Got("Ann Oak", HERB), 40, "sent in all")
    end)

    test("a letter that was never sent goes out with the next click", function()
        local ns, W = herbs(6, 0, 40)
        W.answer = false
        W.OpenMail()
        ns:StartGroups("auto", false)
        W.Run(15.5)
        W.answer = 0.2
        ns:StartGroups("click", true)
        W.Run(5)
        eq(W.Got("Ann Oak", HERB), 40, "sent in all")
    end)

    test("automatic sending doesn't repeat what a click already sends", function()
        local ns, W = herbs(10, 0, 40)
        ns:SetGroupsAutoSend(true)
        W.OpenMail()
        W.Run(0.9)
        ns:StartGroups("click", true)
        W.Run(20)
        eq(W.Got("Ann Oak", HERB), 40, "sent")
    end)

    test("a mailbox closed and opened again sends once", function()
        local ns, W = herbs(10, 0, 40)
        ns:SetGroupsAutoSend(true)
        W.OpenMail()
        W.Run(0.4)
        W.CloseMail()
        W.OpenMail()
        W.Run(20)
        eq(W.Got("Ann Oak", HERB), 40, "sent")
        W.CloseMail()
        W.OpenMail()
        W.Run(0.4)
        W.CloseMail()
        W.shift = true
        W.OpenMail()
        W.Run(20)
        eq(W.Got("Ann Oak", HERB), 40, "sent with Shift held")
    end)

    test("groups still go right after an automatic send of gear", function()
        local ns, W = herbs(1, 0, nil, function(W) W.Give(0, 1, T.SWORD) end)
        ns:SetRecipient("Ann Oak")
        ns:SetAutoSend(true)
        ns:SetGroupsAutoSend(true)
        W.OpenMail()
        W.Run(20)
        eq(W.Got("Ann Oak", T.SWORD), 1, "gear")
        eq(W.Got("Ann Oak", HERB), 20, "herbs")
    end)

    test("/dem groups send doesn't send the waiting letter of gear", function()
        local ns, W = herbs(1, 0, nil, function(W)
            for i = 1, 13 do W.Give(0, i, T.SWORD) end
        end)
        ns:SetRecipient("Cid Ash")
        ns.needsClick = true
        W.OpenMail()
        ns:Start("click", true)
        W.Run(3)
        eq(W.Got("Cid Ash", T.SWORD), 12, "first letter")
        W.Slash("groups send")
        W.Run(3)
        eq(W.Got("Cid Ash", T.SWORD), 12, "after /dem groups send")
    end)
end
