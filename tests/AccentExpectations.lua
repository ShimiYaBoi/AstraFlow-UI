-- Regression-only, distribution-independent expected palette calculations.
-- Do not require production Theme here: standalone assertions must not use
-- the modular distribution as their implementation oracle.
local Expected = {}
local Black, White = Color3.new(0,0,0), Color3.new(1,1,1)

local function Linear(Channel)
    local X=math.clamp(Channel,0,1)
    return if X<=0.04045 then X/12.92 else ((X+0.055)/1.055)^2.4
end
local function Luminance(C)
    return 0.2126*Linear(C.R)+0.7152*Linear(C.G)+0.0722*Linear(C.B)
end
function Expected.Contrast(A,B)
    local X,Y=Luminance(A),Luminance(B)
    return (math.max(X,Y)+0.05)/(math.min(X,Y)+0.05)
end
function Expected.Foreground(Fill,Preferred)
    if Expected.Contrast(Fill,Preferred)>=4.5 then return Preferred end
    return if Expected.Contrast(Fill,Black)>=Expected.Contrast(Fill,White) then Black else White
end
function Expected.Resolve(Library,Name,Local,Inherited)
    local P=Library:GetTheme(Name or "Dark")
    local Color=Local or Inherited
    if Color~=nil then
        P.Accent=Color
        P.AccentText=Expected.Foreground(Color,P.AccentText)
    end
    return P
end
return Expected
