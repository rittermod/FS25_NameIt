--[[
    RmWorkshopNameButton.lua

    Change Name on the vehicle workshop screen (the dealer, the own workshop and the mobile
    workshop): the button and its N key, the rename dialog, and the custom name in the list.
]]

RmWorkshopNameButton = {}

RmWorkshopNameButton.MAX_NAME_LENGTH = 50

local Log = RmLogging.getLogger("NameIt")

-- ============================================================================
-- Helpers
-- ============================================================================

---Clone Repair into a Change Name button on the same button row
---@param screen table The workshop screen
---@return table|nil button The new button, or nil when the screen lacks what the clone needs
local function createButton(screen)
    if screen.repairButton == nil then
        if not screen.rmNameItWarnedNoRepair then
            screen.rmNameItWarnedNoRepair = true
            Log:warning("Workshop screen has no repair button; the Change Name button is not added")
        end
        Log:trace("<<< createButton = nil (no repair button)")
        return nil
    end

    -- A clone left on Repair's action would fire on the repair key
    if InputAction.RM_NAMEIT_CHANGE_NAME == nil then
        if not screen.rmNameItWarnedNoAction then
            screen.rmNameItWarnedNoAction = true
            Log:warning("Input action RM_NAMEIT_CHANGE_NAME is missing from modDesc; "
                .. "the Change Name button is not added")
        end
        Log:trace("<<< createButton = nil (no input action)")
        return nil
    end

    local savedFocusData = FocusManager.currentFocusData
    local button = screen.repairButton:clone()
    FocusManager.currentFocusData = savedFocusData

    button:setText(g_i18n:getText("button_changeName"))
    button:setInputAction(InputAction.RM_NAMEIT_CHANGE_NAME)
    -- Drop Repair's copied pad glyph; the icon keeps the colors the key glyph reads
    GuiOverlay.deleteOverlay(button.icon)
    button.onClickCallback = function()
        RmWorkshopNameButton.onClickChangeName(screen)
    end
    screen.repairButton.parent:addElement(button)

    Log:debug("BUTTON: created Change Name on the workshop screen")
    return button
end

-- ============================================================================
-- Public
-- ============================================================================

---Open the rename dialog for the selected vehicle
---@param screen table The workshop screen
function RmWorkshopNameButton.onClickChangeName(screen)
    local vehicle = screen.vehicle
    Log:trace(">>> onClickChangeName(%s)", RmVehicleCustomName.describeVehicle(vehicle))

    local canRename, clause = RmVehicleCustomName.getCanRename(vehicle, nil)
    if not canRename then
        Log:trace("<<< onClickChangeName: clause '%s' failed for %s", tostring(clause),
            RmVehicleCustomName.describeVehicle(vehicle))
        return
    end

    -- The dialog is shared; set our limit before show so a shorter one cannot cut the prefill
    local dialog = TextInputDialog.INSTANCE
    if dialog == nil then
        Log:trace("<<< onClickChangeName: no dialog instance, nothing opens for %s",
            RmVehicleCustomName.describeVehicle(vehicle))
        return
    end
    if dialog.textElement ~= nil then
        dialog.textElement.maxCharacters = RmWorkshopNameButton.MAX_NAME_LENGTH
    else
        Log:trace("onClickChangeName: dialog has no text field, show applies the limit")
    end

    -- The vehicle travels as the callback argument: closing the screen clears its selection
    TextInputDialog.show(RmWorkshopNameButton.onNameDialogClosed, RmWorkshopNameButton,
        vehicle:niGetCustomName() or "", g_i18n:getText("ui_enterName"), g_i18n:getText("ui_enterName"),
        RmWorkshopNameButton.MAX_NAME_LENGTH, g_i18n:getText("button_change"), vehicle,
        g_i18n:getText("button_changeName"), nil)
    Log:debug("DIALOG: opened for %s", RmVehicleCustomName.describeVehicle(vehicle))
end

---Apply the name the player confirmed; Back and Esc also call back, with clickOk false
---@param _target table This module
---@param text string The text in the dialog field
---@param clickOk boolean True when the player confirmed
---@param vehicle table The vehicle the dialog was opened for
function RmWorkshopNameButton.onNameDialogClosed(_target, text, clickOk, vehicle)
    Log:trace(">>> onNameDialogClosed('%s', %s, %s)", tostring(text), tostring(clickOk),
        RmVehicleCustomName.describeVehicle(vehicle))

    if not clickOk then
        Log:trace("<<< onNameDialogClosed: cancelled for %s", RmVehicleCustomName.describeVehicle(vehicle))
        return
    end

    local canRename, clause = RmVehicleCustomName.getCanRename(vehicle, nil)
    if not canRename then
        Log:trace("<<< onNameDialogClosed: clause '%s' failed for %s", tostring(clause),
            RmVehicleCustomName.describeVehicle(vehicle))
        return
    end

    -- A pasted name can carry line breaks (CRLF is one) and tabs; a name is one line
    local singleLine = string.gsub(text or "", "\r\n", " ")
    singleLine = string.gsub(singleLine, "[\r\n\t]", " ")
    Log:debug("DIALOG: confirmed '%s' for %s", tostring(singleLine), RmVehicleCustomName.describeVehicle(vehicle))
    vehicle:niSetCustomName(RmNameIt.normalizeName(singleLine))
end

---Reload the workshop list on its next frame when it shows this vehicle
---@param vehicle table The renamed vehicle
function RmWorkshopNameButton.refreshIfListed(vehicle)
    Log:trace(">>> refreshIfListed(%s)", RmVehicleCustomName.describeVehicle(vehicle))

    local screen = g_workshopScreen
    if screen == nil then
        Log:trace("<<< refreshIfListed: no workshop screen for %s", RmVehicleCustomName.describeVehicle(vehicle))
        return
    end

    if not table.hasElement(screen.vehicles, vehicle) then
        Log:trace("<<< refreshIfListed: %s not listed", RmVehicleCustomName.describeVehicle(vehicle))
        return
    end

    screen.needsListReload = true
    Log:debug("REFRESH: workshop list reloads for %s", RmVehicleCustomName.describeVehicle(vehicle))
end

---Create the button on first use, then show and enable it for the selected vehicle
---@param screen table The workshop screen
---@param vehicle table|nil The selected vehicle; nil when the list is empty
function RmWorkshopNameButton.onWorkshopSetVehicle(screen, vehicle)
    Log:trace(">>> onWorkshopSetVehicle(%s)", RmVehicleCustomName.describeVehicle(vehicle))

    local button = screen.rmNameItButton or createButton(screen)
    if button == nil then
        return
    end
    screen.rmNameItButton = button

    local isVisible = vehicle ~= nil and vehicle:getPropertyState() ~= VehiclePropertyState.MISSION
    local isDisabled = not RmVehicleCustomName.getCanRename(vehicle, nil)
    button:setVisible(isVisible)
    button:setDisabled(isDisabled)
    screen.buttonsBox:invalidateLayout()

    -- The screen repeats this call while a vehicle stays selected; log only a change at DEBUG
    if button.rmNameItLastVisible ~= isVisible or button.rmNameItLastDisabled ~= isDisabled then
        button.rmNameItLastVisible = isVisible
        button.rmNameItLastDisabled = isDisabled
        Log:debug("BUTTON: visible %s, disabled %s for %s", tostring(isVisible), tostring(isDisabled),
            RmVehicleCustomName.describeVehicle(vehicle))
    else
        Log:trace("BUTTON: unchanged, visible %s, disabled %s for %s", tostring(isVisible), tostring(isDisabled),
            RmVehicleCustomName.describeVehicle(vehicle))
    end
end

---Show a named vehicle's full name in its workshop list row
---@param screen table The workshop screen
---@param _list table The list
---@param _section number The list section
---@param index number The row index
---@param cell table The row cell
function RmWorkshopNameButton.onPopulateCell(screen, _list, _section, index, cell)
    local vehicle = screen.vehicles[index]
    if vehicle == nil or vehicle[RmVehicleCustomName.SPEC_TABLE_NAME] == nil or vehicle:niGetCustomName() == nil then
        Log:trace("TITLE: row %s keeps the base title for %s", tostring(index),
            RmVehicleCustomName.describeVehicle(vehicle))
        return
    end

    local fullName = vehicle:getFullName()
    cell:getAttribute("name"):setText(fullName)
    Log:trace("TITLE: row %s shows '%s' for %s", tostring(index), tostring(fullName),
        RmVehicleCustomName.describeVehicle(vehicle))
end

---Add the Change Name action to the menu actions, so N reaches the workshop button
---@param _mission table The mission
function RmWorkshopNameButton.onLoadMapFinished(_mission)
    if g_dedicatedServer ~= nil then
        Log:trace("NAV: dedicated server, menu action not added")
        return
    end

    local action = InputAction.RM_NAMEIT_CHANGE_NAME
    if action == nil or Gui.NAV_ACTIONS == nil then
        Log:warning("Cannot add RM_NAMEIT_CHANGE_NAME to the menu actions; N does nothing in the workshop")
        return
    end

    if table.hasElement(Gui.NAV_ACTIONS, action) then
        Log:trace("NAV: menu action already present")
        return
    end

    table.insert(Gui.NAV_ACTIONS, action)
    Log:debug("NAV: added RM_NAMEIT_CHANGE_NAME to the menu actions")
end

---Release the Change Name button and remove its action from the menu actions when the mission ends
---@param _mission table The mission
function RmWorkshopNameButton.onMissionDelete(_mission)
    local screen = g_workshopScreen ---@type table|nil
    if screen ~= nil and screen.rmNameItButton ~= nil then
        screen.rmNameItButton:delete()
        screen.rmNameItButton = nil
        Log:debug("BUTTON: released Change Name from the workshop screen")
    else
        Log:trace("BUTTON: no Change Name button to release")
    end

    local action = InputAction.RM_NAMEIT_CHANGE_NAME
    if action == nil or Gui.NAV_ACTIONS == nil then
        Log:trace("NAV: no menu action to remove")
        return
    end

    if table.removeElement(Gui.NAV_ACTIONS, action) then
        Log:debug("NAV: removed RM_NAMEIT_CHANGE_NAME from the menu actions")
    else
        Log:trace("NAV: menu action was not present")
    end
end

-- ============================================================================
-- Game hooks
-- ============================================================================

WorkshopScreen.setVehicle = Utils.appendedFunction(
    WorkshopScreen.setVehicle,
    RmWorkshopNameButton.onWorkshopSetVehicle
)
WorkshopScreen.populateCellForItemInSection = Utils.appendedFunction(
    WorkshopScreen.populateCellForItemInSection,
    RmWorkshopNameButton.onPopulateCell
)
BaseMission.loadMapFinished = Utils.appendedFunction(
    BaseMission.loadMapFinished,
    RmWorkshopNameButton.onLoadMapFinished
)
BaseMission.delete = Utils.appendedFunction(BaseMission.delete, RmWorkshopNameButton.onMissionDelete)
