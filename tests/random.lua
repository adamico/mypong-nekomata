-- That the random numbers are the Omarchy version's.

local Random = require("src.random")
local T = require("tests.support")

local tests = {}

-- What the Omarchy version's own `random()` gave for these seeds: its first four numbers and its
-- thousandth.
local RECORDED = {
  [1] = { 0.6270739405881613, 0.002735721180215478, 0.5274470399599522, 0.9810509674716741, 0.12366653862409294 },
  [0] = { 0.26642920868471265, 0.0003297457005828619, 0.2232720274478197, 0.1462021479383111, 0.3279780091252178 },
  [20261227] = { 0.4306050806771964, 0.31953107891604304, 0.6437786836177111, 0.9700862760655582, 0.521619999082759 },
  [4294967295] = { 0.8964226141106337, 0.189478256739676, 0.7156526781618595, 0.9440599093213677, 0.39633008907549083 },
}

tests["a seed gives the same numbers as in the Omarchy version"] = function()
  for seed, expected in pairs(RECORDED) do
    local random, got = Random.new(seed), {}
    for i = 1, 1000 do got[i] = random() end
    T.same_list({ got[1], got[2], got[3], got[4], got[1000] }, expected, "seed " .. seed)
  end
end

return tests
