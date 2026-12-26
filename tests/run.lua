-- Runs all tests:  lua5.1 tests/run.lua   (from the repository folder)
-- Against another copy of the addon:  lua5.1 tests/run.lua <folder>/

package.path = "tests/?.lua;" .. package.path
local Wow = require("wow")
local ROOT = arg[1] or ""

local function read(path)
    local file = assert(io.open(ROOT .. path, "rb"))
    local text = file:read("*a")
    file:close()
    return text
end

local HERB, ORE, SWORD, CLOAK = 765, 2770, 5000, 5001

-- A fresh game with the addon loaded and logged in. setup(W) can prepare it (bags, saved data).
local function start(setup)
    local W = Wow.New()
    W.items[HERB] = { quality = 1 }
    W.items[ORE] = { quality = 1 }
    W.items[SWORD] = { quality = 2, class = 2, slot = "INVTYPE_WEAPON" }
    W.items[CLOAK] = { quality = 2, class = 4, slot = "INVTYPE_CLOAK" }
    if setup then setup(W) end
    local ns = {}
    for line in read("DEMailer.toc"):gmatch("[^\r\n]+") do
        if line:find("%.lua$") then
            local chunk = assert(loadstring(read(line), "@" .. line))
            setfenv(chunk, W.G)
            chunk("DEMailer", ns)
        end
    end
    W.Fire("ADDON_LOADED", "DEMailer")
    W.Fire("PLAYER_LOGIN")
    W.Fire("PLAYER_ENTERING_WORLD")
    if not W.slowBags then W.Run(2) end
    return ns, W
end

local function eq(got, want, what)
    if got ~= want then
        error(("%s: %s, expected %s"):format(what or "value", tostring(got), tostring(want)), 2)
    end
end

local passed, failed = 0, 0
local function test(name, fn)
    local ok, err = pcall(fn)
    if ok then
        passed = passed + 1
    else
        failed = failed + 1
        print("FAILED  " .. name .. "\n        " .. tostring(err))
    end
end

local env = { start = start, eq = eq, test = test, HERB = HERB, ORE = ORE, SWORD = SWORD, CLOAK = CLOAK }
for _, name in ipairs({ "test_mail", "test_groups", "test_data", "test_disenchant" }) do
    require(name)(env)
end
print(("%d passed, %d failed"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
