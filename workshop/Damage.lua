-- A deliberately incomplete rule. See page 3 of Getting Started.
local lu = require("Test.luaunit_tts")
local TestDamage = {}

local function applyDamage(health, damage)
    return health - damage
end

function TestDamage:test_1_normal_hit()
    lu.assertEquals(3, applyDamage(5, 2))
end

function TestDamage:test_2_health_floor()
    lu.assertEquals(0, applyDamage(3, 5))
end

function TestDamage:test_3_missing_damage()
    applyDamage(3, nil) -- Intentional runtime error
end

function TestDamage:test_4_shields()
    lu.skip("The shield rule is still being designed.")
end

-- One hundred ordinary hits. Use addition to check the subtraction rule.
local function hit(health, damage)
    return function()
        local remaining = applyDamage(health, damage)
        lu.assertEquals(health, remaining + damage)
    end
end

for health = 10, 19 do
    for damage = 1, 10 do
        local name = string.format("test_hit_%02d_hp_%02d_damage", health, damage)
        TestDamage[name] = hit(health, damage)
    end
end

return TestDamage
