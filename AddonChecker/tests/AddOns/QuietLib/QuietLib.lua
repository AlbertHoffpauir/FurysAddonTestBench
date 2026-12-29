local NAME = "QuietLib"
local lib = setmetatable({}, { __call = function() return {} end })
_G[NAME] = lib

-- A library's long-named function at the left edge is its public door: quiet.
function QuietLibraryAddMenuEntry(text)
    return lib, text
end

-- A short everyday name is still a leak, in a library too.
function Helper() end
