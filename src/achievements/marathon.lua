-- Marathon: a long Rally, by the Rally length shown on the Court, so both players' Returns count.

local LENGTH = 50

local function is_long(_, play) return play.session.rally.length >= LENGTH end

return {
  id = "marathon", name = "Marathon", how = ("Reach a Rally length of %d"):format(LENGTH),
  on = { ["return"] = is_long, side_touch = is_long },
}
