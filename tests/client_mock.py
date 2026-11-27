"""The parts of the game client the tests need (frames, tooltip, prints, timers), in Lua."""

FRAMES = r"""
local Frame = {}
-- Methods (capitalised) do nothing unless defined; plain fields are nil, as in the game.
Frame.__index = function(t, k)
    local v = rawget(Frame, k)
    if v ~= nil then return v end
    if type(k) == "string" and k:match("^%u") then return function() return nil end end
    return nil
end
function Frame:IsShown() return self._shown or false end
function Frame:GetFrameLevel() return 1 end
function Frame:GetStringWidth() return 50 end
function Frame:GetWidth() return self._w or 100 end
function Frame:GetHeight() return self._h or 20 end
function Frame:SetSize(w, h) self._w, self._h = w, h end
function Frame:SetWidth(w) self._w = w end
function Frame:SetHeight(h) self._h = h end
function Frame:Show() self._shown = true end
function Frame:Hide() self._shown = false end
function Frame:SetShown(v) self._shown = v and true or false end
function Frame:SetText(t) self._text = t end
function Frame:GetText() return self._text end
function Frame:SetScript(k, fn) self._scripts[k] = fn end
function Frame:GetScript(k) return self._scripts[k] end
function Frame:HookScript(k, fn) self._scripts["hook" .. k] = fn end
function Frame:SetAttribute(k, v) self._attr[k] = v end
function Frame:GetParent() return self._parent end
function Frame:CreateTexture() return NewFrame() end
function Frame:CreateFontString() return NewFrame() end
function NewFrame() return setmetatable({_scripts = {}, _attr = {}}, Frame) end
CREATED = {}
function CreateFrame(kind, name, parent, template)
    local f = NewFrame(); f._template = template; f._parent = parent
    if name then _G[name] = f end
    CREATED[#CREATED + 1] = f
    return f
end
UIParent = NewFrame()
UISpecialFrames = {}
function tinsert(t, v) t[#t + 1] = v end
function UnitFactionGroup() return "Horde" end
function UnitRace() return "Orc", "Orc" end
function UnitLevel() return 12 end
GameTooltip = NewFrame()
PRINTS = {}
function print(s) PRINTS[#PRINTS + 1] = s end
StaticPopupDialogs = {}
POPUPS = {}
function StaticPopup_Show(which) POPUPS[#POPUPS + 1] = which end
C_Timer = {After = function(_, fn) fn() end}
function hooksecurefunc() end
"""
