-- ============================================================================
-- LOADER — Calamity / Fluffy (Free Edition)
-- Fetches main_free.lua from the repository and executes it.
-- Usage: paste into executor and run. Nothing else required.
-- ============================================================================

local BRANCH  = "main"
local REPO    = "bevankeren/calamity"
local FILE    = "main_free.lua"

local URL = string.format(
	"https://raw.githubusercontent.com/%s/%s/%s",
	REPO, BRANCH, FILE
)

local bust = string.format("%d", os.time())

if _G.__CALAMITY_LOADING then
	warn("[Fluffy Calamity] already loading, aborting duplicate run")
	return
end
_G.__CALAMITY_LOADING = true

local function fail(msg)
	_G.__CALAMITY_LOADING = false
	warn("[Fluffy Calamity] load failed: " .. tostring(msg))
end

local okReq, body = pcall(function()
	return game:HttpGet(URL .. "?t=" .. bust, true)
end)

if not okReq or type(body) ~= "string" or #body < 1000 then
	return fail(okReq and ("short response (" .. tostring(body and #body) .. " bytes)") or body)
end

if not body:find("FLUFFY (CALAMITY)", 1, true) then
	return fail("response is not the Fluffy Calamity Free bundle")
end

local chunk, compileErr = loadstring(body, "@calamity/main_free.lua")
if not chunk then
	return fail("compile error: " .. tostring(compileErr))
end

local okRun, runErr = pcall(chunk)
_G.__CALAMITY_LOADING = false

if not okRun then
	return fail("runtime error: " .. tostring(runErr))
end

print(string.format("[Fluffy Calamity Free] loaded %s (%d KB, %s)", BRANCH, math.floor(#body / 1024), bust))
