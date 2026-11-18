--[[
    RmStatisticsVehicleTitle.lua

    A renamed vehicle's full name as the vehicle details title on the statistics screen's Vehicles page.
]]

RmStatisticsVehicleTitle = {}

local Log = RmLogging.getLogger("NameIt")

-- ============================================================================
-- Game hooks
-- ============================================================================

---Show a named vehicle's full name as the details title
---@param frame table The statistics frame
---@param displayItem table The selected vehicle's display item
function RmStatisticsVehicleTitle.onAssignItemAttributeData(frame, displayItem)
    local vehicle = displayItem.concreteItem
    if vehicle == nil or vehicle[RmVehicleCustomName.SPEC_TABLE_NAME] == nil or vehicle:niGetCustomName() == nil then
        Log:trace("TITLE: statistics details keep the base title for %s", RmVehicleCustomName.describeVehicle(vehicle))
        return
    end

    local fullName = vehicle:getFullName()
    frame.itemDetailsName:setText(fullName)
    Log:trace("TITLE: statistics details show '%s' for %s", fullName, RmVehicleCustomName.describeVehicle(vehicle))
end

InGameMenuStatisticsFrame.assignItemAttributeData = Utils.appendedFunction(
    InGameMenuStatisticsFrame.assignItemAttributeData,
    RmStatisticsVehicleTitle.onAssignItemAttributeData
)
