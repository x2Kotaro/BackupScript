local calls,callbacks={},{}
local function signal() return {Connect=function() return {} end} end
local function instance(class)
    table.insert(calls,class)
    local o={AbsoluteSize={X=768,Y=400},GetPropertyChangedSignal=function() return signal() end}
    return o
end
local function ui()
    local obj={items={button=instance('button'),elements=instance('elements'),outline=instance('outline'),column=instance('column'),scrolling=instance('scrolling')}}
    return setmetatable(obj,{__index=function(_,method)
        return function(_,options)
            table.insert(calls,method)
            if type(options)=='table' then
                if string.lower(method)=='slider' then
                    local minimum=options.min or options.Min or 0
                    local maximum=options.max or options.Max or 100
                    assert(type(minimum)=='number' and type(maximum)=='number','slider bounds must be numbers')
                    assert(maximum>minimum,'slider bounds must have a positive range')
                end
                assert(options.Callback==nil or type(options.Callback)=='function')
                if options.Callback then table.insert(callbacks,options.Callback) end
                if options.callback then table.insert(callbacks,options.callback) end
            end
            return ui()
        end
    end})
end
local function vector(x,y) return {X=x or 0,Y=y or 0} end
local function dimension(a,b,c,d) return {X={Scale=a or 0,Offset=b or 0},Y={Scale=c or 0,Offset=d or 0}} end
local enum=setmetatable({},{__index=function(t,k) local v=setmetatable({},{__index=function(_,k2)return k2 end});rawset(t,k,v);return v end})
Enum=enum
UDim={new=function(a,b) return {Scale=a,Offset=b} end}
UDim2={new=dimension,fromOffset=function(a,b)return dimension(0,a,0,b)end,fromScale=function(a,b)return dimension(a,0,b,0)end}
Vector2={new=vector}
Color3={new=function()return{}end,fromRGB=function()return{}end}
Font={new=function()return{}end,fromEnum=function()return{}end}
Instance={new=instance}
task={defer=function()end}
library=ui()
local player={UserId=123,Name='Player',DisplayName='Player'}
game={PlaceId=114574503491412}
function game:GetService(name)
    if name=='Players' then return {LocalPlayer=player} end
    if name=='CoreGui' then return {} end
    if name=='UserInputService' then return {} end
    error('Unexpected service: '..name)
end
function game:HttpGet(url)
    assert(url=='https://www.valkyriehub.net/api/raw/milenium-lib'
        or url=='https://www.valkyriehub.net/api/raw/ui-lib'
        or url=='https://raw.githubusercontent.com/x2Kotaro/API/main/test.lua', 'Unexpected HTTP: '..url)
    return 'return library'
end
