--[[
    main.lua

    Loader for the NameIt mod: loads rmlib, the mod modules and, in dev checkouts,
    the test runner.

    Author: Ritter
]]

local modDirectory = g_currentModDirectory

-- =============================================================================
-- INFRASTRUCTURE
-- =============================================================================

source(modDirectory .. "scripts/rmlib/RmLogging.lua")
local Log = RmLogging.getLogger("NameIt")

source(modDirectory .. "scripts/rmlib/RmVersion.lua")
local Ver = RmVersion.forMod(g_currentModName, Log)
Log:info("Build: %s", Ver:describe())
-- DEBUG unless this is a released stable version (>= 1.0.0.0 with no -dev suffix), so a
-- new mod at 0.0.x.x logs verbosely without anyone remembering to switch it on. Version
-- tiers, NOT the build helper's --release-type flag.
Ver:applyBuildLogLevel()
-- Log:setLevel(RmLogging.LOG_LEVEL.DEBUG) -- Manual override of log level

-- =============================================================================
-- CORE
-- =============================================================================

source(modDirectory .. "scripts/RmNameIt.lua")
source(modDirectory .. "scripts/events/RmVehicleNameEvent.lua")
source(modDirectory .. "scripts/gui/RmWorkshopNameButton.lua")
source(modDirectory .. "scripts/gui/RmStatisticsVehicleTitle.lua")

-- =============================================================================
-- TESTING (conditional - tests are excluded from release builds)
-- =============================================================================

local testRunnerPath = modDirectory .. "scripts/tests/RmTestRunner.lua"
if fileExists(testRunnerPath) then
    source(testRunnerPath)
end
