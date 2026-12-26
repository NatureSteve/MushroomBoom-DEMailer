-- Damaged saved data must not stop the addon.
return function(T)
    local start, eq, test, HERB = T.start, T.eq, T.test, T.HERB

    test("damaged saved data is repaired at login", function()
        local ns, W = start(function(W)
            W.Give(0, 1, HERB, 10)
            W.G.DEMailerDB = {
                nextGroupId = "5", autoSend = {}, recipients = { ["TestRealm-Alliance"] = 7 },
                minimap = { angle = "x" }, groupsEditorPosition = { "CENTER" },
                disenchant = { position = "gone", priceSource = 3 },
                groupRecipients = { ["TestRealm-Alliance"] = { [2] = {}, [3] = "Ann Oak" }, Other = true },
                groups = {
                    [0] = { name = "Zero", items = {} },
                    [2] = { name = "Herbs", items = { [HERB] = true }, keep = -5, cap = 2.5 },
                    [3] = { items = 3, parent = 9 },
                },
            }
        end)
        eq(ns:GetRecipient(), "", "enchanter")
        eq(ns.db.autoSend, false, "automatic")
        eq(ns.db.nextGroupId, 4, "next group")
        ns.GroupsEditor:Open()
        ns.DE:OpenWindow()
        W.OpenMail()
        ns.Groups:PrintPlan(true)
        eq(ns.Groups:Get(0), nil, "group 0")
        ns.Groups:SetRecipient(2, "Ann Oak")
        eq(ns.Groups:BuildPlan(true).items, 2, "whole items only")
    end)

    test("good saved data stays as it is", function()
        local ns = start(function(W)
            W.G.DEMailerDB = { autoSend = true, nextGroupId = 8, qualities = { [2] = false },
                recipients = { ["TestRealm-Alliance"] = "Ann Oak" }, minimap = { hide = true, angle = 12.5 },
                groupsEditorPosition = { "TOP", "TOP", 1.5, -2 },
                groups = { [2] = { name = "Herbs", items = {}, keep = 5, cap = false, enabled = false, order = 1 } },
                groupRecipients = { ["TestRealm-Alliance"] = { [2] = "Bob Elm" } } }
        end)
        eq(ns:GetRecipient(), "Ann Oak")
        eq(ns.db.autoSend, true)
        eq(ns.db.nextGroupId, 8)
        eq(ns.db.qualities[2], false)
        eq(ns.db.minimap.angle, 12.5)
        eq(ns.db.groupsEditorPosition[1], "TOP")
        eq(ns.Groups:GetOwnRecipient(2), "Bob Elm")
        eq(ns.Groups:Get(2).cap, false)
        eq(ns.Groups:Get(2).keep, 5)
    end)
end
