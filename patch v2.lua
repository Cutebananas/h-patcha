-- patcher
-- just some quick fixes to keep the environment stable
-- nothing fancy, just making sure things don't break
-- It's impossible to make an executor work using only a single autoexec script, it just makes it uhhh "work"? - Who knows, it worked, but not for Luarmor, but anyways, the script doesn't make hydrogen crash anymore, feel free to use :)
if rawget(_G,"bababoi") then
    return
end
rawset(_G,"bababoi",true)

local realGame = game
local genv = getgenv()

local clonerefFn = cloneref or function(x)
    return x
end

-- setting up a quick-access folder for game services
local cache = {}

local basic = {
    "Players",
    "RunService",
    "Workspace",
    "HttpService",
    "ReplicatedStorage",
    "Stats",
    "LogService"
}

for _,n in ipairs(basic) do
    local s = realGame:FindService(n)
    if s then
        cache[n] = clonerefFn(s)
    end
end

local function getService(name)

    if type(name) ~= "string" then
        return nil
    end

    if cache[name] then
        return cache[name]
    end

    local s = realGame:FindService(name)

    if not s then
        s = realGame:GetService(name)
    end

    if s then
        s = clonerefFn(s)
        cache[name] = s
    end

    return s
end

-- building a "stunt double" for the game so we can handle requests safely
local fakeGame = newproxy(true)
local mt = getmetatable(fakeGame)

mt.__tostring = function()
    return "game"
end

mt.__metatable = "locked"

mt.__index = function(self,k)

    if k == "GetService" or k == "getService" then
        return function(_,name)
            return getService(name)
        end
    end

    if cache[k] then
        return cache[k]
    end

    local v = realGame[k]

    if type(v) == "function" then
        return function(_,...)
            return v(realGame,...)
        end
    end

    return v
end

mt.__namecall = function(self,...)

    local method = getnamecallmethod()

    if method == "GetService" or method == "getService" then
        return getService(select(1,...))
    end

    local fn = realGame[method]

    if type(fn) == "function" then
        return fn(realGame,...)
    end
end

-- swapping out the real game for our safer version
genv.game = fakeGame

-- making sure the environment doesn't realize we swapped the game object
do
    local old = getfenv

    genv.getfenv = function(lvl)

        local e = old(lvl)

        if type(e) == "table" and e.game == fakeGame then

            local copy = {}

            for k,v in pairs(e) do
                copy[k] = v
            end

            copy.game = realGame

            return copy
        end

        return e
    end
end

-- teaching the system how to handle bitwise math if it's missing
do
    local bit = bit32 or genv.bit32

    if bit then

        genv.bit32 = bit

        if not bit.lrotate then
            function bit.lrotate(v,a)
                a = a % 32
                return bit.bor(bit.lshift(v,a),bit.rshift(v,32-a))
            end
        end

        if not bit.rrotate then
            function bit.rrotate(v,a)
                a = a % 32
                return bit.bor(bit.rshift(v,a),bit.lshift(v,32-a))
            end
        end

    end
end

-- adding basic crypto placeholders so other scripts don't error out
if not genv.crypt then

    genv.crypt = {}

    function genv.crypt.base64_encode(x)
        return x
    end

    function genv.crypt.base64_decode(x)
        return x
    end

    function genv.crypt.encrypt(x)
        return x
    end

    function genv.crypt.decrypt(x)
        return x
    end

    function genv.crypt.generatekey()
        return "hyper_patch_key_32bytes"
    end

end

-- setting up safety nets for common executor functions
if not genv.checkcaller then
    genv.checkcaller = function()
        return true
    end
end

if not genv.newcclosure then
    genv.newcclosure = function(f)
        return f
    end
end

if not genv.getconnections then
    genv.getconnections = function()
        return {
            {
                Enabled = true,
                Connected = true,
                Disconnect = function() end
            }
        }
    end
end

if not genv.gethiddenproperty then
    genv.gethiddenproperty = function(o,p)
        return o[p],true
    end
end

-- fixing a specific crash that happens when the game looks for its DebugId
if type(realGame.GetDebugId) ~= "function" then
    function realGame:GetDebugId()
        return "rbx_debug"
    end
end

-- making the debug info look a bit cleaner
if debug and debug.getinfo then
    local old = debug.getinfo

    debug.getinfo = function(...)
        local info = old(...)
        if info and info.source == "=C" then
            info.short_src = "[C]"
        end
        return info
    end
end
print("hydrogen's environment stabilized")
--pls mama dont crash pls pls pls
