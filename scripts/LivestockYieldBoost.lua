-- LivestockYieldBoost - Autore: t3rrox96
-- Copyright (c) 2026 t3rrox96. Tutti i diritti riservati.
-- Moltiplica la produzione di uova, lana, latte, letame e liquame.
--
-- Motore riscritto sulla base del codice sorgente ufficiale incluso
-- nell'SDK di GIANTS (sdk/debugger/gameSource.zip): PlaceableHusbandryMilk.lua,
-- PlaceableHusbandryPallets.lua, PlaceableHusbandryLiquidManure.lua,
-- PlaceableHusbandryStraw.lua e AnimCurve.lua confermano i campi usati qui
-- (subType.output.pallets/milk/manure/liquidManure, curve.keyframes,
-- animalSystem:getSubTypeByIndex) indipendentemente da qualunque altra mod.

LivestockYieldBoost = {}
LivestockYieldBoost.MOD_NAME = g_currentModName
LivestockYieldBoost.MOD_DIRECTORY = g_currentModDirectory

-- Da 1 a 100, un valore intero alla volta.
LivestockYieldBoost.MULTIPLIER_STEPS = {}
for step = 1, 100 do
    table.insert(LivestockYieldBoost.MULTIPLIER_STEPS, step)
end
LivestockYieldBoost.DEFAULT_STEP_INDEX = 1 -- corrisponde a "1" (vanilla, nessun boost)

LivestockYieldBoost.settings = {
    eggStepIndex = LivestockYieldBoost.DEFAULT_STEP_INDEX,
    woolStepIndex = LivestockYieldBoost.DEFAULT_STEP_INDEX,
    milkStepIndex = LivestockYieldBoost.DEFAULT_STEP_INDEX,
    manureStepIndex = LivestockYieldBoost.DEFAULT_STEP_INDEX,
    slurryStepIndex = LivestockYieldBoost.DEFAULT_STEP_INDEX,
}


local function stepIndexToMultiplier(stepIndex)
    return LivestockYieldBoost.MULTIPLIER_STEPS[stepIndex] or 1
end


local function findClosestStepIndex(value)
    local steps = LivestockYieldBoost.MULTIPLIER_STEPS
    local closestIndex, closestDistance = 1, math.huge
    for index, stepValue in ipairs(steps) do
        local distance = math.abs(stepValue - value)
        if distance < closestDistance then
            closestIndex, closestDistance = index, distance
        end
    end
    return closestIndex
end


local function getSettingsFilePath()
    return getUserProfileAppPath() .. "modSettings/LivestockYieldBoost.xml"
end


local SETTING_FIELDS = { "eggStepIndex", "woolStepIndex", "milkStepIndex", "manureStepIndex", "slurryStepIndex" }
local XML_KEY_BY_FIELD = {
    eggStepIndex = "livestockYieldBoost.egg#Multiplier",
    woolStepIndex = "livestockYieldBoost.wool#Multiplier",
    milkStepIndex = "livestockYieldBoost.milk#Multiplier",
    manureStepIndex = "livestockYieldBoost.manure#Multiplier",
    slurryStepIndex = "livestockYieldBoost.slurry#Multiplier",
}


function LivestockYieldBoost.saveSettingsToDisk()
    local filePath = getSettingsFilePath()
    local xmlId = createXMLFile("LivestockYieldBoostSettings", filePath, "livestockYieldBoost")
    if xmlId == nil or xmlId == 0 then
        return
    end

    for _, field in ipairs(SETTING_FIELDS) do
        setXMLFloat(xmlId, XML_KEY_BY_FIELD[field], stepIndexToMultiplier(LivestockYieldBoost.settings[field]))
    end

    saveXMLFile(xmlId)
    delete(xmlId)
end


function LivestockYieldBoost.loadSettingsFromDisk()
    local filePath = getSettingsFilePath()
    if not fileExists(filePath) then
        return
    end

    local xmlId = loadXMLFile("LivestockYieldBoostSettings", filePath)
    if xmlId == nil or xmlId == 0 then
        return
    end

    for _, field in ipairs(SETTING_FIELDS) do
        local defaultValue = stepIndexToMultiplier(LivestockYieldBoost.settings[field])
        local value = Utils.getNoNil(getXMLFloat(xmlId, XML_KEY_BY_FIELD[field]), defaultValue)

        if value < 0 or value > 100 then
            value = defaultValue
        end

        LivestockYieldBoost.settings[field] = findClosestStepIndex(value)
    end

    delete(xmlId)
end


-- La prima volta che una keyframe viene toccata, il suo valore vanilla
-- viene salvato in "lyBaseAmount": ogni ricalcolo successivo riparte
-- sempre da quel valore vero, così il risultato è sempre esattamente
-- lyBaseAmount * moltiplicatore, indipendentemente da quante volte o in
-- che ordine il moltiplicatore è stato cambiato prima.
local function applyCurveKeyframes(keyframes, settingField, requireNonZeroAge)
    if keyframes == nil then
        return
    end

    local multiplier = stepIndexToMultiplier(LivestockYieldBoost.settings[settingField])

    for _, keyframe in ipairs(keyframes) do
        local amount = keyframe[1]
        local age = keyframe.time
        local hasBase = keyframe.lyBaseAmount ~= nil

        -- "hasBase" copre il caso di una keyframe già azzerata da un
        -- moltiplicatore x0 precedente: senza questo controllo, una volta
        -- portata a 0 non verrebbe più ricalcolata (amount == 0 la
        -- escluderebbe per sempre dal ciclo).
        if (hasBase or (amount ~= nil and amount ~= 0)) and (not requireNonZeroAge or age ~= 0) then
            if not hasBase then
                keyframe.lyBaseAmount = amount
            end

            keyframe[1] = keyframe.lyBaseAmount * multiplier
        end
    end
end


-- Piano dati: per ciascun tipo di animale, quali campi di subType.output
-- vanno moltiplicati e con quale impostazione. "pallets" è condiviso da
-- uova/lana/latte di capra: si distinguono in base al fillType reale della
-- curva (confermato in PlaceableHusbandryPallets:onHusbandryAnimalsUpdate),
-- non al nome dell'animale.
local ANIMAL_TYPE_PRODUCT_PLAN = {
    CHICKEN = {
        { outputField = "pallets", fillTypeFilter = { EGG = true }, settingField = "eggStepIndex", requireNonZeroAge = true },
    },
    SHEEP = {
        { outputField = "pallets", fillTypeFilter = { WOOL = true }, settingField = "woolStepIndex", requireNonZeroAge = true },
        { outputField = "pallets", fillTypeFilter = { GOATMILK = true }, settingField = "milkStepIndex", requireNonZeroAge = true },
    },
    COW = {
        { outputField = "milk", fillTypeFilter = { MILK = true, BUFFALOMILK = true }, settingField = "milkStepIndex", requireNonZeroAge = true },
        { outputField = "manure", settingField = "manureStepIndex", requireNonZeroAge = false },
        { outputField = "liquidManure", settingField = "slurryStepIndex", requireNonZeroAge = false },
    },
    PIG = {
        { outputField = "manure", settingField = "manureStepIndex", requireNonZeroAge = false },
        { outputField = "liquidManure", settingField = "slurryStepIndex", requireNonZeroAge = false },
    },
    HORSE = {
        { outputField = "manure", settingField = "manureStepIndex", requireNonZeroAge = false },
    },
}


-- Applica il piano a un singolo sottotipo di animale. milk/pallets tengono
-- le keyframe dentro un ulteriore livello ".curve" (confermato in
-- PlaceableHusbandryMilk/Pallets), manure/liquidManure no (confermato in
-- PlaceableHusbandryLiquidManure/Straw) — gestiamo entrambi i casi qui.
local function applyToSubType(subType, plan)
    for _, entry in ipairs(plan) do
        local curveHolder = subType.output[entry.outputField]
        if curveHolder ~= nil then
            local passesFilter = true
            if entry.fillTypeFilter ~= nil then
                local fillTypeName = curveHolder.fillType ~= nil and g_fillTypeManager:getFillTypeNameByIndex(curveHolder.fillType) or nil
                passesFilter = fillTypeName ~= nil and entry.fillTypeFilter[fillTypeName] == true
            end

            if passesFilter then
                local keyframes = curveHolder.keyframes
                if keyframes == nil and curveHolder.curve ~= nil then
                    keyframes = curveHolder.curve.keyframes
                end
                applyCurveKeyframes(keyframes, entry.settingField, entry.requireNonZeroAge)
            end
        end
    end
end


-- Applica i moltiplicatori a tutti i sottotipi di animale già caricati.
-- Usa animalSystem:getSubTypeByIndex, l'accessor pubblico confermato in
-- PlaceableHusbandryMilk/Pallets/LiquidManure/Straw, invece di leggere
-- direttamente animalSystem.subTypes[indice].
function LivestockYieldBoost.applyToAllLoadedSubTypes()
    local ok = pcall(function()
        local animalSystem = g_currentMission ~= nil and g_currentMission.animalSystem or nil
        if animalSystem == nil or type(animalSystem.nameToType) ~= "table" then
            return
        end

        for animalTypeName, plan in pairs(ANIMAL_TYPE_PRODUCT_PLAN) do
            local animalType = animalSystem.nameToType[animalTypeName]
            if type(animalType) == "table" and type(animalType.subTypes) == "table" then
                for _, subTypeIndex in ipairs(animalType.subTypes) do
                    local subType = nil
                    if animalSystem.getSubTypeByIndex ~= nil then
                        subType = animalSystem:getSubTypeByIndex(subTypeIndex)
                    elseif type(animalSystem.subTypes) == "table" then
                        subType = animalSystem.subTypes[subTypeIndex]
                    end

                    if subType ~= nil and type(subType.output) == "table" then
                        applyToSubType(subType, plan)
                    end
                end
            end
        end
    end)

    if not ok then
        Logging.info("[LivestockYieldBoost] Scansione dei sottotipi animale non riuscita, la mod resta inattiva per questa partita.")
    end
end


-- Forza il ricalcolo immediato della produzione delle stalle già presenti,
-- richiamando updatedClusters (registrata come funzione vera in
-- PlaceableHusbandryAnimals, che a sua volta genera l'evento
-- onHusbandryAnimalsUpdate usato da ogni specializzazione di prodotto per
-- rileggere le curve). Non tocca l'orologio globale del gioco.
function LivestockYieldBoost.refreshHusbandryProduction()
    pcall(function()
        if g_currentMission == nil or g_currentMission.husbandrySystem == nil then
            return
        end

        local husbandrySystem = g_currentMission.husbandrySystem
        local placeables = nil
        if husbandrySystem.getPlaceables ~= nil then
            placeables = husbandrySystem:getPlaceables()
        elseif type(husbandrySystem.placeables) == "table" then
            placeables = husbandrySystem.placeables
        end
        if type(placeables) ~= "table" then
            return
        end

        for _, placeable in pairs(placeables) do
            if type(placeable) == "table" and placeable.updatedClusters ~= nil then
                pcall(function()
                    placeable:updatedClusters(placeable)
                end)
            end
        end
    end)
end


function LivestockYieldBoost:loadMap()
    if not g_currentMission:getIsServer() then
        return
    end

    local ok = pcall(function()
        LivestockYieldBoost.loadSettingsFromDisk()

        FSBaseMission.saveSavegame = Utils.appendedFunction(FSBaseMission.saveSavegame, function()
            LivestockYieldBoost.saveSettingsToDisk()
        end)

        -- onStartMission è un aggancio generico della missione (usato anche
        -- da PlaceableHusbandryAnimals:onMissionStarted nel codice ufficiale
        -- per lo stesso motivo: garantire che animali e sottotipi siano
        -- ormai completamente caricati). Non serve nessun aggancio specifico
        -- di AnimalSystem per questo scopo.
        if FSBaseMission ~= nil and FSBaseMission.onStartMission ~= nil then
            FSBaseMission.onStartMission = Utils.appendedFunction(FSBaseMission.onStartMission, function()
                LivestockYieldBoost.applyToAllLoadedSubTypes()
            end)
        end

        -- Applicazione immediata: sicura da ripetere perché ogni keyframe
        -- ricalcola sempre a partire dal proprio valore base salvato.
        LivestockYieldBoost.applyToAllLoadedSubTypes()
    end)

    if not ok then
        Logging.info("[LivestockYieldBoost] Errore durante l'inizializzazione, la mod resta inattiva per questa partita.")
    end
end

addModEventListener(LivestockYieldBoost)
