--[[
    RmVehicleCustomName.lua

    Vehicle specialization holding an optional custom name. While set, getName returns it and
    getFullName returns "<custom name> (<brand> <original name>)". Persists in the vehicle's
    savegame entry; sent to joining clients.

    Author: Ritter
]]

RmVehicleCustomName = {}

RmVehicleCustomName.MOD_NAME = g_currentModName
RmVehicleCustomName.SPEC_NAME = RmVehicleCustomName.MOD_NAME .. ".customName"
RmVehicleCustomName.SPEC_TABLE_NAME = "spec_" .. RmVehicleCustomName.SPEC_NAME

local Log = RmLogging.getLogger("NameIt")

-- ============================================================================
-- Helpers
-- ============================================================================

---Describe a vehicle for log lines
---@param vehicle table|nil The vehicle
---@return string label "uniqueId (xml file)", or "nil" without a vehicle
function RmVehicleCustomName.describeVehicle(vehicle)
    if vehicle == nil then
        return "nil"
    end
    return string.format("%s (%s)", tostring(vehicle.uniqueId), tostring(vehicle.configFileName))
end

local describeVehicle = RmVehicleCustomName.describeVehicle

---Whether a player may rename a vehicle; gates the button, the dialog and the server alike
---@param vehicle table|nil The vehicle
---@param connection table|nil The requester's connection on the server; nil for the local player
---@return boolean canRename True when every clause holds
---@return string|nil clause Name of the first clause that failed
function RmVehicleCustomName.getCanRename(vehicle, connection)
    Log:trace(">>> getCanRename(%s, connection %s)", describeVehicle(vehicle), tostring(connection ~= nil))
    local clause = nil
    if vehicle == nil or vehicle.isDeleted or vehicle.markedForDeletion
        or vehicle[RmVehicleCustomName.SPEC_TABLE_NAME] == nil then
        clause = "vehicle"
    elseif vehicle:getPropertyState() == VehiclePropertyState.MISSION then
        clause = "mission"
    else
        -- Farm 0 can sit on both sides of the compare, so the owner must be a real farm first
        local ownerFarmId = vehicle:getOwnerFarmId()
        if type(ownerFarmId) ~= "number" or ownerFarmId < 1 or ownerFarmId > FarmManager.MAX_NUM_FARMS then
            clause = "owner farm"
        elseif g_currentMission:getFarmId(connection) ~= ownerFarmId then
            clause = "requester farm"
        elseif not g_currentMission:getHasPlayerPermission(Farm.PERMISSION.BUY_VEHICLE, connection, ownerFarmId) then
            clause = "permission"
        end
    end

    if clause ~= nil then
        Log:trace("<<< getCanRename(%s) = false, clause '%s'", describeVehicle(vehicle), clause)
        return false, clause
    end

    Log:trace("<<< getCanRename(%s) = true", describeVehicle(vehicle))
    return true, nil
end

-- ============================================================================
-- Specialization registration
-- ============================================================================

---Any vehicle type can carry a custom name
---@param _specializations table The type's specializations
---@return boolean present Always true
function RmVehicleCustomName.prerequisitesPresent(_specializations)
    return true
end

---Register the savegame path for the custom name
function RmVehicleCustomName.initSpecialization()
    local key = "vehicles.vehicle(?)." .. RmVehicleCustomName.SPEC_NAME .. "#name"
    Vehicle.xmlSchemaSavegame:register(XMLValueType.STRING, key, "Custom vehicle name")
    Log:debug("initSpecialization: savegame path registered at %s", key)
end

---Add the rename functions; the ni prefix keeps them clear of other mods' vehicle functions
---@param vehicleType table The vehicle type being built
function RmVehicleCustomName.registerFunctions(vehicleType)
    SpecializationUtil.registerFunction(vehicleType, "niSetCustomName", RmVehicleCustomName.niSetCustomName)
    SpecializationUtil.registerFunction(vehicleType, "niGetCustomName", RmVehicleCustomName.niGetCustomName)
end

---Override getName and getFullName so a custom name replaces the store name
---@param vehicleType table The vehicle type being built
function RmVehicleCustomName.registerOverwrittenFunctions(vehicleType)
    SpecializationUtil.registerOverwrittenFunction(vehicleType, "getName", RmVehicleCustomName.getName)
    SpecializationUtil.registerOverwrittenFunction(vehicleType, "getFullName", RmVehicleCustomName.getFullName)
end

---Listen for load and network stream events
---@param vehicleType table The vehicle type being built
function RmVehicleCustomName.registerEventListeners(vehicleType)
    SpecializationUtil.registerEventListener(vehicleType, "onLoad", RmVehicleCustomName)
    SpecializationUtil.registerEventListener(vehicleType, "onReadStream", RmVehicleCustomName)
    SpecializationUtil.registerEventListener(vehicleType, "onWriteStream", RmVehicleCustomName)
end

-- ============================================================================
-- Vehicle functions
-- ============================================================================

---Return the custom name
---@return string|nil name The custom name, or nil when the vehicle has none
function RmVehicleCustomName:niGetCustomName()
    return self[RmVehicleCustomName.SPEC_TABLE_NAME].customName
end

---Set or clear the custom name; a pure client only sends the request and waits for the server
---@param name string|nil The new name; nil, blank or whitespace clears it
---@param noEventSend boolean|nil True when applying a name the server broadcast
function RmVehicleCustomName:niSetCustomName(name, noEventSend)
    local spec = self[RmVehicleCustomName.SPEC_TABLE_NAME]
    name = RmNameIt.normalizeName(name)
    Log:trace(">>> niSetCustomName(%s, %s) for %s", tostring(name), tostring(noEventSend), describeVehicle(self))

    if name == spec.customName then
        Log:trace("<<< niSetCustomName: %s unchanged", describeVehicle(self))
        return
    end

    local objectId = NetworkUtil.getObjectId(self)
    if g_server == nil and not noEventSend then
        RmVehicleNameEvent.sendEvent(self, name)
        Log:debug("REQUEST: %s (object %s) to '%s'", describeVehicle(self), tostring(objectId), tostring(name))
        return
    end

    local oldName = spec.customName
    spec.customName = name
    Log:debug("APPLY: %s (object %s) from '%s' to '%s'", describeVehicle(self), tostring(objectId),
        tostring(oldName), tostring(name))
    RmWorkshopNameButton.refreshIfListed(self)

    if g_server ~= nil and not noEventSend then
        RmVehicleNameEvent.sendEvent(self, name)
        Log:debug("BROADCAST: %s (object %s) '%s'", describeVehicle(self), tostring(objectId), tostring(name))
    end
end

-- ============================================================================
-- Overwritten functions
-- ============================================================================

---Return the custom name when one is set, otherwise the regular name
---@param superFunc function The next getName in the chain
---@return string name The vehicle name
function RmVehicleCustomName:getName(superFunc)
    local spec = self[RmVehicleCustomName.SPEC_TABLE_NAME]
    if spec ~= nil and spec.customName ~= nil and not spec.isResolvingOriginal then
        return spec.customName
    end
    return superFunc(self)
end

---Return "<custom name> (<brand> <original name>)" when a custom name is set
---@param superFunc function The next getFullName in the chain
---@return string name The full vehicle name
function RmVehicleCustomName:getFullName(superFunc)
    local spec = self[RmVehicleCustomName.SPEC_TABLE_NAME]
    if spec == nil or spec.customName == nil then
        return superFunc(self)
    end

    -- getName returns the original name while this flag is set
    spec.isResolvingOriginal = true
    local originalFullName = superFunc(self)
    local originalBaseName = Vehicle.getFullName(self)
    spec.isResolvingOriginal = false

    -- Text other specializations append, such as the AI helper, stays outside the parentheses
    local suffix = ""
    if string.startsWith(originalFullName, originalBaseName) then
        suffix = originalFullName:sub(#originalBaseName + 1)
        originalFullName = originalBaseName
    end

    return RmNameIt.formatWithOriginal(spec.customName, originalFullName) .. suffix
end

-- ============================================================================
-- Event listeners
-- ============================================================================

---Read the custom name from the vehicle's savegame entry
---@param savegame table|nil Savegame data; nil for a new vehicle and on clients
function RmVehicleCustomName:onLoad(savegame)
    local spec = self[RmVehicleCustomName.SPEC_TABLE_NAME]
    spec.customName = nil

    if savegame == nil then
        Log:trace("onLoad: %s has no savegame entry", describeVehicle(self))
        return
    end

    local key = savegame.key .. "." .. RmVehicleCustomName.SPEC_NAME .. "#name"
    local rawName = savegame.xmlFile:getValue(key)
    spec.customName = RmNameIt.normalizeName(rawName)

    if spec.customName ~= nil then
        Log:debug("LOAD: %s named '%s'", describeVehicle(self), spec.customName)
    elseif rawName ~= nil then
        Log:warning("Ignoring blank custom name for vehicle %s", describeVehicle(self))
    else
        Log:trace("onLoad: %s has no custom name", describeVehicle(self))
    end
end

---Write the custom name into the vehicle's savegame entry
---@param xmlFile table The vehicles savegame file
---@param key string This specialization's key inside the vehicle entry
---@param usedModNames table Set of mod names the savegame depends on
function RmVehicleCustomName:saveToXMLFile(xmlFile, key, usedModNames)
    local spec = self[RmVehicleCustomName.SPEC_TABLE_NAME]
    if spec.customName == nil then
        return
    end

    xmlFile:setValue(key .. "#name", spec.customName)
    usedModNames[RmVehicleCustomName.MOD_NAME] = RmVehicleCustomName.MOD_NAME
    Log:debug("SAVE: %s named '%s'", describeVehicle(self), spec.customName)
end

---Send the custom name to a joining client
---@param streamId number The network stream
---@param _connection table The client connection
function RmVehicleCustomName:onWriteStream(streamId, _connection)
    local spec = self[RmVehicleCustomName.SPEC_TABLE_NAME]
    if streamWriteBool(streamId, spec.customName ~= nil) then
        streamWriteString(streamId, spec.customName)
    end
end

---Receive the custom name from the server
---@param streamId number The network stream
---@param _connection table The server connection
function RmVehicleCustomName:onReadStream(streamId, _connection)
    local spec = self[RmVehicleCustomName.SPEC_TABLE_NAME]
    if streamReadBool(streamId) then
        spec.customName = streamReadString(streamId)
        Log:debug("SYNC: %s named '%s'", describeVehicle(self), spec.customName)
    end
end
