--[[
    RmPlaceableRenameable.lua

    Placeable specialization that makes every building renameable by any farm, including ones
    whose own XML opts out. The game's rename dialog, event, save and network sync then apply.

    Author: Ritter
]]

RmPlaceableRenameable = {}

RmPlaceableRenameable.SPEC_NAME = g_currentModName .. ".renameable"

local Log = RmLogging.getLogger("NameIt")

---Buildings only: placed types except fences; trees, bushes and foliage have no placement
---@param specializations table The type's specializations
---@return boolean present True for a building type
function RmPlaceableRenameable.prerequisitesPresent(specializations)
    return SpecializationUtil.hasSpecialization(PlaceablePlacement, specializations)
        and not SpecializationUtil.hasSpecialization(PlaceableNewFence, specializations)
end

---Drop the owner check from the rename permission
---@param placeableType table The placeable type being built
function RmPlaceableRenameable.registerOverwrittenFunctions(placeableType)
    SpecializationUtil.registerOverwrittenFunction(placeableType, "getCanBeRenamedByFarm",
        RmPlaceableRenameable.getCanBeRenamedByFarm)
    -- Only pallet buying stations have openShop; on other types this registers nothing
    SpecializationUtil.registerOverwrittenFunction(placeableType, "openShop", RmPlaceableRenameable.openShop)
end

---Listen for load
---@param placeableType table The placeable type being built
function RmPlaceableRenameable.registerEventListeners(placeableType)
    SpecializationUtil.registerEventListener(placeableType, "onLoad", RmPlaceableRenameable)
end

---Any farm may rename a building, owned or not
---@param _superFunc function The game's owner-checking version
---@param _farmId number The asking farm
---@return boolean canRename True while renaming is turned on
function RmPlaceableRenameable:getCanBeRenamedByFarm(_superFunc, _farmId)
    return self.canBeRenamed == true
end

---Open the pallet shop, titled with the custom name when there is one
---@param superFunc function The game's openShop
function RmPlaceableRenameable:openShop(superFunc)
    superFunc(self)
    if self.nameCustom == nil or PalletShopDialog.INSTANCE == nil then
        Log:trace("openShop: %s keeps the store title", tostring(self.uniqueId))
        return
    end

    PalletShopDialog.INSTANCE:setTitle(self:getName())
    Log:trace("openShop: %s titled '%s'", tostring(self.uniqueId), self:getName())
end

---Turn on renaming; the game has already read the XML flag when onLoad runs
---@param _savegame table|nil Savegame data
function RmPlaceableRenameable:onLoad(_savegame)
    if self.canBeRenamed then
        Log:trace("onLoad: placeable %s already renameable", tostring(self.uniqueId))
        return
    end

    self.canBeRenamed = true
    Log:debug("UNLOCK: placeable %s (%s) is now renameable", tostring(self.uniqueId), tostring(self.configFileName))
end
