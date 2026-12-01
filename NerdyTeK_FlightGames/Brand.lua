-- NerdyTeK - Brand
-- THE SAME FILE IS IN EVERY NERDYTEK ADDON. Do not edit one copy: edit the master and rebuild, or the
-- addons stop agreeing with each other.
--
-- What it is for: every NerdyTeK addon should look like the same set. When you change the theme in one of
-- them, the others change too, right away, with no reload. It works through one small shared table that
-- whichever addon loads first creates, so:
--   * there is NO extra folder to install and nothing to go missing
--   * an addon on its own works exactly the same, it just has nobody to talk to
--   * a new NerdyTeK addon joins in by calling Brand:Register, and that is all
--
-- Each addon hands over four small functions and Brand does the rest.

local ADDON, NS = ...

NerdyTeKShared = NerdyTeKShared or { version = 1, theme = nil, listeners = {} }
local S = NerdyTeKShared

local B = { shared = S }
NS.Brand = B

-- hooks = { name = "NerdyTeK Alerts",
--           get = function() return "<the theme I am showing>" end,
--           set = function(theme) ... end,
--           enabled = function() return <is sharing turned on?> end }
function B:Register(hooks)
  self.hooks = hooks
  S.listeners[hooks.name] = function(theme, from)
    if from == hooks.name or not hooks.enabled() then return end
    B.applying = true
    local ok, err = pcall(hooks.set, theme)
    B.applying = false
    if not ok and NS.Caught then NS:Caught("shared theme", err) end
  end
end

-- tell the others what I am showing now
function B:Push()
  local h = self.hooks
  if not h or self.applying or not h.enabled() then return end
  local theme = h.get()
  if not theme or theme == S.theme then return end
  S.theme = theme
  for name, fn in pairs(S.listeners) do
    if name ~= h.name then pcall(fn, theme, h.name) end
  end
end

-- at login: take the theme another NerdyTeK addon has already set, or set it myself if I am first
function B:Adopt()
  local h = self.hooks
  -- a brand-new install settles its first look (yours, or your faction's) before it says anything
  if NS.Kit and NS.Kit.FirstTheme then pcall(NS.Kit.FirstTheme, NS) end
  if not h or not h.enabled() then return false end
  if S.theme and S.theme ~= h.get() then
    self.applying = true
    pcall(h.set, S.theme)
    self.applying = false
    return true
  end
  self:Push()
  return false
end

-- the other NerdyTeK addons that are loaded right now
function B:Others()
  local out = {}
  for name in pairs(S.listeners) do
    if not (self.hooks and name == self.hooks.name) then out[#out + 1] = name end
  end
  table.sort(out)
  return out
end
