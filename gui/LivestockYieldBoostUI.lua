-- LivestockYieldBoostUI - Autore: t3rrox96
-- Copyright (c) 2026 t3rrox96. Tutti i diritti riservati.
-- Aggiunge le righe del moltiplicatore al menù impostazioni di gioco.

LivestockYieldBoostUI = {}
LivestockYieldBoostUI.rowControlByProduct = {}

local ROW_DEFINITIONS = {
    { product = "egg", settingField = "eggStepIndex", shortLabelKey = "lyb_egg_short", longLabelKey = "lyb_egg_long" },
    { product = "wool", settingField = "woolStepIndex", shortLabelKey = "lyb_wool_short", longLabelKey = "lyb_wool_long" },
    { product = "milk", settingField = "milkStepIndex", shortLabelKey = "lyb_milk_short", longLabelKey = "lyb_milk_long" },
    { product = "manure", settingField = "manureStepIndex", shortLabelKey = "lyb_manure_short", longLabelKey = "lyb_manure_long" },
    { product = "slurry", settingField = "slurryStepIndex", shortLabelKey = "lyb_slurry_short", longLabelKey = "lyb_slurry_long" },
}


local function buildStepLabels()
    local labels = {}
    for _, stepValue in ipairs(LivestockYieldBoost.MULTIPLIER_STEPS) do
        table.insert(labels, string.format("x%g", stepValue))
    end
    return labels
end


local function findRowTemplates(settingsPage)
    local sectionHeaderTemplate, multiOptionRowTemplate = nil, nil

    for _, element in pairs(settingsPage.generalSettingsLayout.elements) do
        if sectionHeaderTemplate == nil and element.name == "sectionHeader" then
            sectionHeaderTemplate = element
        end
        if multiOptionRowTemplate == nil and element.typeName == "Bitmap"
            and element.elements[1] ~= nil and element.elements[1].typeName == "MultiTextOption" then
            multiOptionRowTemplate = element
        end
        if sectionHeaderTemplate ~= nil and multiOptionRowTemplate ~= nil then
            break
        end
    end

    return sectionHeaderTemplate, multiOptionRowTemplate
end


local function reassignFocusIds(control)
    control.focusId = FocusManager:serveAutoFocusId()
    for _, child in pairs(control.elements or {}) do
        reassignFocusIds(child)
    end
end


local function buildMultiplierRow(settingsPage, rowTemplate, rowDefinition, stepLabels)
    local clonedRow = rowTemplate:clone(settingsPage.generalSettingsLayout)
    clonedRow.id = nil
    reassignFocusIds(clonedRow)

    local optionControl = clonedRow.elements[1]
    optionControl.id = "lyb_" .. rowDefinition.product

    local rowTarget = setmetatable({ settingField = rowDefinition.settingField }, { __index = LivestockYieldBoostUI })
    optionControl.target = rowTarget
    optionControl:setCallback("onClickCallback", "onMultiplierRowChanged")
    optionControl:setDisabled(false)
    optionControl:setTexts(stepLabels)

    clonedRow.elements[2]:setText(g_i18n:getText(rowDefinition.shortLabelKey))
    optionControl.elements[1]:setText(g_i18n:getText(rowDefinition.longLabelKey))

    optionControl.livestockYieldBoostField = rowDefinition.settingField

    table.insert(settingsPage.controlsList, clonedRow)
    LivestockYieldBoostUI.rowControlByProduct[rowDefinition.product] = optionControl

    return clonedRow
end


function LivestockYieldBoostUI.injectSettingsRows()
    local settingsPage = g_gui.screenControllers[InGameMenu].pageSettings
    if settingsPage == nil or settingsPage.livestockYieldBoostInjected then
        return
    end

    local sectionHeaderTemplate, rowTemplate = findRowTemplates(settingsPage)
    if sectionHeaderTemplate == nil or rowTemplate == nil then
        return
    end

    local sectionTitle = sectionHeaderTemplate:clone(settingsPage.generalSettingsLayout)
    sectionTitle:setText(g_i18n:getText("lyb_section_title"))
    sectionTitle.focusId = FocusManager:serveAutoFocusId()
    table.insert(settingsPage.controlsList, sectionTitle)

    local stepLabels = buildStepLabels()
    local newControls = { sectionTitle }
    for _, rowDefinition in ipairs(ROW_DEFINITIONS) do
        local clonedRow = buildMultiplierRow(settingsPage, rowTemplate, rowDefinition, stepLabels)
        table.insert(newControls, clonedRow)
    end

    FocusManager.setGui = Utils.appendedFunction(FocusManager.setGui, function()
        for _, control in ipairs(newControls) do
            if not FocusManager.currentFocusData.idToElementMapping[control.focusId] then
                FocusManager:loadElementFromCustomValues(control, nil, nil, false, false)
            end
        end
        settingsPage.generalSettingsLayout:invalidateLayout()
    end)
    settingsPage.generalSettingsLayout:invalidateLayout()

    settingsPage.livestockYieldBoostInjected = true
    LivestockYieldBoostUI.refreshSettingsRows()
end


function LivestockYieldBoostUI.refreshSettingsRows()
    for product, control in pairs(LivestockYieldBoostUI.rowControlByProduct) do
        local settingField = control.livestockYieldBoostField
        local currentStepIndex = LivestockYieldBoost.settings[settingField]
        if currentStepIndex ~= nil then
            control:setState(currentStepIndex)
        end
    end
end


function LivestockYieldBoostUI.onMultiplierRowChanged(self, newStateIndex)
    local settingField = self.settingField
    if settingField == nil then
        return
    end
    LivestockYieldBoost.settings[settingField] = newStateIndex
    LivestockYieldBoost.saveSettingsToDisk()
    LivestockYieldBoost.applyToAllLoadedSubTypes()
    LivestockYieldBoost.refreshHusbandryProduction()
end


InGameMenuSettingsFrame.onFrameOpen = Utils.appendedFunction(InGameMenuSettingsFrame.onFrameOpen, function()
    pcall(function()
        LivestockYieldBoostUI.injectSettingsRows()
        LivestockYieldBoostUI.refreshSettingsRows()
    end)
end)
