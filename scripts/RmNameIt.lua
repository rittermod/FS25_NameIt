--[[
    RmNameIt.lua

    Main module for the NameIt mod. Registers the vehicle and placeable specializations, adds
    them to the matching types once the type registries are validated, and holds the shared
    name helpers.

    Author: Ritter
]]

RmNameIt = {}
RmNameIt.modDirectory = g_currentModDirectory
RmNameIt.modName = g_currentModName

local Log = RmLogging.getLogger("NameIt")

-- ============================================================================
-- Name helpers
-- ============================================================================

---Trim a raw name and treat a blank one as no name
---@param value any Raw value, normally a string read from a savegame
---@return string|nil name The trimmed name, or nil when absent or blank
function RmNameIt.normalizeName(value)
    if type(value) ~= "string" then
        return nil
    end

    local trimmed = value:match("^%s*(.-)%s*$")
    if trimmed == "" then
        return nil
    end

    return trimmed
end

---Combine a custom name with the name it replaces
---@param customName string The player's name
---@param originalName string The game's name
---@return string name "<custom name> (<original name>)"
function RmNameIt.formatWithOriginal(customName, originalName)
    return string.format("%s (%s)", customName, originalName)
end

-- ============================================================================
-- Specialization injection
-- ============================================================================

---Add the custom-name specialization to every vehicle type
---@param typeManager table The vehicle type manager
local function injectVehicleSpecialization(typeManager)
    local specName = RmVehicleCustomName.SPEC_NAME
    local numInserted = 0
    for typeName, _ in pairs(typeManager:getTypes()) do
        if typeManager:addSpecialization(typeName, specName) then
            numInserted = numInserted + 1
            Log:trace("injectVehicleSpecialization: added to type '%s'", typeName)
        else
            Log:warning("Could not add specialization '%s' to vehicle type '%s'", specName, tostring(typeName))
        end
    end
    Log:info("Added custom-name specialization to %d vehicle types", numInserted)
end

---Add the renameable specialization to every building placeable type
---@param typeManager table The placeable type manager
local function injectPlaceableSpecialization(typeManager)
    local specName = RmPlaceableRenameable.SPEC_NAME
    local numInserted = 0
    for typeName, typeEntry in pairs(typeManager:getTypes()) do
        if not RmPlaceableRenameable.prerequisitesPresent(typeEntry.specializations) then
            Log:trace("injectPlaceableSpecialization: skip type '%s' (not a building)", typeName)
        elseif typeManager:addSpecialization(typeName, specName) then
            numInserted = numInserted + 1
            Log:trace("injectPlaceableSpecialization: added to type '%s'", typeName)
        else
            Log:warning("Could not add specialization '%s' to placeable type '%s'", specName, tostring(typeName))
        end
    end
    Log:info("Added renameable specialization to %d placeable types", numInserted)
end

---Route a validated type registry to its injector
---@param typeManager table The type manager being validated
function RmNameIt.injectSpecializations(typeManager)
    if typeManager.typeName == "vehicle" then
        injectVehicleSpecialization(typeManager)
    elseif typeManager.typeName == "placeable" then
        injectPlaceableSpecialization(typeManager)
    else
        Log:trace("injectSpecializations: skip type manager '%s'", tostring(typeManager.typeName))
    end
end

-- ============================================================================
-- Game hooks
-- ============================================================================

-- Each call sources its specialization file now, so the spec class exists from here on
g_specializationManager:addSpecialization("customName", "RmVehicleCustomName",
    Utils.getFilename("scripts/vehicles/RmVehicleCustomName.lua", RmNameIt.modDirectory), nil)
g_placeableSpecializationManager:addSpecialization("renameable", "RmPlaceableRenameable",
    Utils.getFilename("scripts/placeables/RmPlaceableRenameable.lua", RmNameIt.modDirectory), nil)

-- Append, never prepend: injection order is onLoad order across mods
TypeManager.validateTypes = Utils.appendedFunction(TypeManager.validateTypes, RmNameIt.injectSpecializations)

Log:info("NameIt loaded (v%s)", g_modManager:getModByName(RmNameIt.modName).version)
