NW = {skin = {}, lastTab = 1, lastSub = {}}
allCvars, cvs, hooks, commands, pressed = {}, {}, {}, {}, {}
FCVAR_ARCHIVED, KEY_INSERT, KEY_ESCAPE, TOP, FILL, LEFT, RIGHT, BOTTOM = 1, 45, 70, 1, 2, 3, 4, 5
NOTIFY_GENERIC = 0
function CreateConVar(name, default)
    local c = {value = default, default = default}
    function c:GetString() return self.value end
    function c:GetDefault() return self.default end
    function c:GetInt() return math.floor(tonumber(self.value) or 0) end
    function c:GetBool() return self:GetInt() ~= 0 end
    function c:SetString(v) self.value = tostring(v) end
    function c:SetInt(v) self:SetString(v) end
    function c:SetBool(v) self:SetString(v and "1" or "0") end
    cvs[name] = c
    return c
end
function GetConVar(name) return cvs[name] end
function RunConsoleCommand(name, value)
    if cvs[name] then cvs[name]:SetString(value) else lastCommand = name end
end
NW.cvarInt = function(name, default) return cvs[name] and cvs[name]:GetInt() or default or 0 end
NW.cvarFloat = function(name, default) return cvs[name] and tonumber(cvs[name]:GetString()) or default or 0 end
NW.cvarOn = function(name) return cvs[name] and cvs[name]:GetBool() or false end
function IsValid(v) return type(v) == "table" and not v.removed end
function LocalPlayer() return {IsTyping = function() return typing end} end
gui = {IsGameUIVisible = function() return gameUI end, IsConsoleVisible = function() return console end}
system = {HasFocus = function() return not unfocused end}
input = {IsButtonDown = function(key) return pressed[key] == true end, GetKeyName = function(key) return tostring(key) end}
hook = {Add = function(event, id, fn) hooks[id] = fn end}
hook.Remove = function(_, id) hooks[id]=nil end
registeredCallbacks = {}
cvars = {AddChangeCallback=function(_, fn, id) registeredCallbacks[id]=fn end}
notification = {AddLegacy = function() end}
function Color(r,g,b,a) return {r=r,g=g,b=b,a=a or 255} end
function Material() return {} end
surface = {CreateFont = function() end, SetFont = function() end, GetTextSize = function(s) return #s * 7 end}
function RealTime() return 10 end
function ScrW() return 1920 end
function ScrH() return 1080 end
math.Clamp = function(v, a, b) return math.max(a, math.min(b, v)) end
timer = {Simple = function(_, fn) fn() end}
timer.Remove=function() end
panels = {}
local panel = {}
function panel:Dock() end
function panel:DockPadding() end
function panel:DockMargin(...) self.margin = {...} end
function panel:GetDockMargin() return unpack(self.margin or {0,0,0,0}) end
function panel:SetTall(h) self.h = h end
function panel:GetTall() return self.h or 0 end
function panel:SetWide(w) self.w = w end
function panel:GetWide() return self.w or 800 end
function panel:SetSize(w,h) self.w,self.h = w,h end
function panel:SetPos(x,y) self.x,self.y = x,y end
function panel:SetVisible(v) self.visible = v end
function panel:IsVisible() return self.visible ~= false end
function panel:SetEnabled(value) self.enabled=value end
function panel:IsEnabled() return self.enabled~=false end
function panel:LocalToScreen(x,y) return x,y end
function panel:SetText(t) self.text = t end
function panel:GetValue() return self.text or "" end
function panel:GetText() return self.text or "" end
function panel:IsHovered() return false end
function panel:HasFocus() return focus==self end
function panel:DrawTextEntryText() end
function panel:SetTooltip(t) self.tooltip = t end
function panel:GetChildren() return self.children end
function panel:GetCanvas() return self.canvas or self end
function panel:GetVBar() return self.vbar end
function panel:Clear() self:GetCanvas().children = {} end
function panel:ScrollToChild(row) self.scrolled = row end
function panel:InvalidateLayout() end
function panel:KillFocus() if focus == self then focus = nil end end
function panel:RequestFocus() focus = self end
function panel:GetClassName() return self.class end
function panel:Remove() self.removed = true end
function panel:SetColor() end
function panel:SetCursor() end
function panel:SetHideButtons() end
function panel:SetFont() end
function panel:SetTextColor() end
function panel:SetPlaceholderText(t) self.placeholder = t end
function panel:SetUpdateOnType() end
function panel:SetHistoryEnabled() end
function panel:SetPalette() end
function panel:SetAlphaBar() end
function panel:SetWangs() end
function panel:SetMultiline() end
function panel:SetWrap(value) self.wrap=value end
function panel:SetAutoStretchVertical(value) self.autoStretch=value end
function panel:SetContentAlignment() end
function panel:SetTitle() end
function panel:ShowCloseButton() end
function panel:SetDraggable() end
function panel:MakePopup() end
function panel:SetAlpha() end
function panel:AlphaTo() end
function panel:Center() end
function panel:SetMouseInputEnabled() end
function panel:SetPlayer() end
function panel:SetDeleteOnClose() end
vgui = {GetKeyboardFocus = function() return focus end}
function vgui.Create(class, parent)
    local p = setmetatable({class=class, children={}}, {__index=panel})
    if parent then table.insert(parent.children, p) end
    panels[#panels+1] = p
    if class == "DScrollPanel" then
        p.canvas = vgui.Create("DPanel", p)
        p.vbar = vgui.Create("DVScrollBar", p)
        p.vbar.btnUp, p.vbar.btnDown, p.vbar.btnGrip = {}, {}, {}
    end
    return p
end
