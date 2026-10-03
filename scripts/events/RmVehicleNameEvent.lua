--[[
    RmVehicleNameEvent.lua

    Carries a vehicle's custom name: a client's rename request to the server, and the name the
    server applied to every client. One stream shape serves both directions.
]]

RmVehicleNameEvent = {}
local RmVehicleNameEvent_mt = Class(RmVehicleNameEvent, Event)
InitEventClass(RmVehicleNameEvent, "RmVehicleNameEvent")

local Log = RmLogging.getLogger("NameIt")

---Create an empty event for the network layer to read into
---@return table event The event
function RmVehicleNameEvent.emptyNew()
    return Event.new(RmVehicleNameEvent_mt)
end

---Create an event carrying a vehicle and its name
---@param vehicle table The vehicle
---@param name string|nil The name; nil clears it
---@return table event The event
function RmVehicleNameEvent.new(vehicle, name)
    local self = RmVehicleNameEvent.emptyNew()
    self.vehicle = vehicle
    self.name = name
    return self
end

---Write the vehicle, a cleared flag, and the name unless it is cleared
---@param streamId number The network stream
---@param _connection table The connection written to
function RmVehicleNameEvent:writeStream(streamId, _connection)
    NetworkUtil.writeNodeObject(streamId, self.vehicle)
    if not streamWriteBool(streamId, self.name == nil) then
        streamWriteString(streamId, self.name)
    end
end

---Read every field, then run the event; the name stays nil when the cleared flag is set
---@param streamId number The network stream
---@param connection table The connection read from
function RmVehicleNameEvent:readStream(streamId, connection)
    self.vehicle = NetworkUtil.readNodeObject(streamId)
    if not streamReadBool(streamId) then
        self.name = streamReadString(streamId)
    end
    self:run(connection)
end

---Validate and apply a client's request on the server, or apply the server's name on a client
---@param connection table The connection the event arrived on
function RmVehicleNameEvent:run(connection)
    local vehicle = self.vehicle
    local hasSpec = vehicle ~= nil and vehicle[RmVehicleCustomName.SPEC_TABLE_NAME] ~= nil
    local label = RmVehicleCustomName.describeVehicle(vehicle)
    local objectId = vehicle ~= nil and NetworkUtil.getObjectId(vehicle) or nil

    if not connection:getIsServer() and g_server ~= nil then
        local userId = g_currentMission.userManager:getUniqueUserIdByConnection(connection)
        local farmId = g_currentMission:getFarmId(connection)

        if not hasSpec then
            Log:warning("RENAME: rejected request from user %s, farm %s: vehicle %s no longer exists",
                tostring(userId), tostring(farmId), label)
            return
        end

        local canRename, clause = RmVehicleCustomName.getCanRename(vehicle, connection)
        if not canRename then
            Log:warning("RENAME: rejected (%s) request from user %s, farm %s for %s (object %s) to '%s'",
                tostring(clause), tostring(userId), tostring(farmId), label, tostring(objectId), tostring(self.name))
            return
        end

        local isUnchanged = RmNameIt.normalizeName(self.name) == vehicle:niGetCustomName()
        Log:info("RENAME: accepted request from user %s, farm %s for %s (object %s) to '%s'%s",
            tostring(userId), tostring(farmId), label, tostring(objectId), tostring(self.name),
            isUnchanged and ", unchanged" or "")
        vehicle:niSetCustomName(self.name)
        return
    end

    if not hasSpec then
        Log:debug("RENAME: dropped name for vehicle %s (object %s), not known here", label, tostring(objectId))
        return
    end

    Log:info("RENAME: received %s (object %s) '%s'", label, tostring(objectId), tostring(self.name))
    vehicle:niSetCustomName(self.name, true)
end

---Send a name to the server from a client, or to every client from the server
---@param vehicle table The vehicle
---@param name string|nil The name; nil clears it
function RmVehicleNameEvent.sendEvent(vehicle, name)
    if g_server ~= nil then
        -- The vehicle as ghost object, with queuing on: a client still syncing it gets the name later
        g_server:broadcastEvent(RmVehicleNameEvent.new(vehicle, name), false, nil, vehicle, nil, nil, true)
        Log:trace("sendEvent: %s broadcast to every client", RmVehicleCustomName.describeVehicle(vehicle))
    else
        g_client:getServerConnection():sendEvent(RmVehicleNameEvent.new(vehicle, name))
        Log:trace("sendEvent: %s request sent to the server", RmVehicleCustomName.describeVehicle(vehicle))
    end
end
