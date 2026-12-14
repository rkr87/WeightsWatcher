local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate or _G
setfenv(1, ns)

function ww_deepTableCopy(object)
    local lookup_table, entryCount = {}, 0
    local function _copy(value, depth)
        if type(value) ~= "table" then
            entryCount = entryCount + 1
            if entryCount > SAVED_VARIABLE_ENTRY_LIMIT then error("saved-variable-entry-limit", 0) end
            return value
        end
        if lookup_table[value] then return lookup_table[value] end
        if depth > SAVED_VARIABLE_DEPTH_LIMIT then error("saved-variable-depth-limit", 0) end
        entryCount = entryCount + 1
        if entryCount > SAVED_VARIABLE_ENTRY_LIMIT then error("saved-variable-entry-limit", 0) end
        local new_table = {}
        lookup_table[value] = new_table
        for index, child in pairs(value) do
            new_table[_copy(index, depth + 1)] = _copy(child, depth + 1)
        end
        return setmetatable(new_table, _copy(getmetatable(value), depth + 1))
    end
    return _copy(object, 0)
end

local noop_down

local function stringsToFuncs(strTable)
	if type(strTable) ~= "table" then return nil, { code = "invalid-saved-downgrade-step" } end
	local trustedSources = { [noop_down] = true }
	for name, source in pairs(ns) do
		if type(name) == "string" and string.match(name, "^downgrade") and type(source) == "string" then
			trustedSources[source] = true
		end
	end
	local funcTable, stepSourceCount = {}, 0
	for major, minorSteps in pairs(strTable) do
		stepSourceCount = stepSourceCount + 1
		if stepSourceCount > UPGRADE_STEP_LIMIT then return nil, { code = "saved-downgrade-step-limit-exceeded" } end
		if type(major) ~= "number" or major < 0 or major % 1 ~= 0 or type(minorSteps) ~= "table" then
			return nil, { code = "invalid-saved-downgrade-step" }
		end
		funcTable[major] = {}
		for minor, source in pairs(minorSteps) do
			stepSourceCount = stepSourceCount + 1
			if stepSourceCount > UPGRADE_STEP_LIMIT then return nil, { code = "saved-downgrade-step-limit-exceeded" } end
			if type(minor) ~= "number" or minor < 0 or minor % 1 ~= 0 or type(source) ~= "string" or not trustedSources[source] then
				return nil, { code = "invalid-saved-downgrade-step" }
			end
			local chunk, compileError = loadstring(source)
			if not chunk then return nil, { code = "invalid-saved-downgrade-step", detail = compileError } end
			setfenv(chunk, ns)
			local ok, downgrade = pcall(chunk)
			if not ok or type(downgrade) ~= "function" then
				return nil, { code = "invalid-saved-downgrade-step" }
			end
			funcTable[major][minor] = downgrade
		end
	end
	return funcTable
end

local function noop_up(vars)
	vars.dataMinorVersion = vars.dataMinorVersion + 1
	return vars
end

noop_down = [[
	return function(vars)
		vars.dataMinorVersion = vars.dataMinorVersion - 1
		return vars
	end
]]

local function noop_major_up(vars)
	vars.dataMajorVersion = vars.dataMajorVersion + 1
	vars.dataMinorVersion = 0

	return vars
end

local function createActiveWeights(class)
	local activeWeights = {class}

	activeWeights[class] = {}
	for i, name in ipairs(ww_vars.weightsList[class]) do
		activeWeights[class][i] = name
	end

	return activeWeights
end

-- Character-only defaults; the TOC persists ww_charVars per character.
function SavedVariableMigrations.CopyDefaultCharacterVars(varsOrClass, playerClass)
	local class = playerClass or varsOrClass
	local charVars = ww_deepTableCopy(ww_defaultCharVars)
	charVars.activeWeights = createActiveWeights(class)
	return charVars
end

local upgradeAccountFunctions = {
	[0] = {
		[0] = SavedVariableMigrations.CopyDefaultAccountVars,
		[1] = upgradeAccountToNormalization,
		[2] = upgradeAccountToGemQuality,
		[3] = upgradeAccountToOrderedLists,
		[4] = upgradeAccountToHandleModifierKeys,
		[5] = noop_up,
		[6] = upgradeAccountShowClassNames,
		[7] = upgradeAccountHideModKeyHints,
		[8] = upgradeAccountForceGemColors,
		[9] = upgradeAccountToConfig,
		[10] = noop_major_up,
	},
	[1] = {
		[0] = upgradeAccountToBetterMetaEffectNames,
		[1] = upgradeAccountToCorrectShowClassNames,
		[2] = upgradeAccountToShowDifferences,
		[3] = upgradeAccountToPartitionedGems,
		[4] = upgradeAccountToFixedConfigOptions,
		[5] = upgradeAccountToGemSources,
		[6] = upgradeAccountToShowAlternateGems,
		[7] = upgradeAccountToShowAlternateGemsTypoFix,
		[8] = upgradeAccountToWorkingResistances,
		[9] = upgradeAccountToWorkingMeleeDamage,
		[10] = upgradeAccountToUseEffectRatio,
		[11] = upgradeAccountToTriggers,
		[12] = upgradeAccountToDebugKey,
		[13] = upgradeAccountToFixStunResistChance,
		[14] = FixStunResistChance,
		[15] = upgradeAccountToMeleeStatsAndRangedWeaponDamage,
		[16] = upgradeAccountToAverageWeaponDamage,
		[17] = upgradeAccountToNoMeleeDamage,
		[18] = upgradeAccountToSpellHitAndCrit,
		[19] = upgradeAccountToRangedCritHasteAndHit,
		[20] = upgradeAccountToNewClassNameDisplayOptions,
	},
}

local downgradeAccountFunctions = {
	[0] = {
		[2] = noop_down,
		[3] = noop_down,
		[4] = downgradeAccountFromOrderedLists,
		[5] = noop_down,
		[6] = noop_down,
		[7] = noop_down,
		[8] = noop_down,
		[9] = noop_down,
		[10] = downgradeAccountFromConfig,
	},
	[1] = {
		[0] = downgradeAccountToDevelopment,
		[1] = downgradeAccountFromBetterMetaEffectNames,
		[2] = noop_down,
		[3] = noop_down,
		[4] = downgradeAccountFromPartitionedGems,
		[5] = downgradeAccountFromFixedConfigOptions,
		[6] = downgradeAccountFromGemSources,
		[7] = noop_down,
		[8] = noop_down,
		[9] = noop_down,
		[10] = noop_down,
		[11] = noop_down,
		[12] = downgradeAccountFromTriggers,
		[13] = noop_down,
		[14] = downgradeAccountFromFixStunResistChance,
		[15] = noop_down,
		[16] = downgradeAccountFromMeleeStatsAndRangedWeaponDamage,
		[17] = downgradeAccountFromAverageWeaponDamage,
		[18] = noop_down,
		[19] = noop_down,
		[20] = noop_down,
		[21] = downgradeAccountFromNewClassNameDisplayOptions,
	},
}

local upgradeCharFunctions = {
	[0] = {
		[0] = SavedVariableMigrations.CopyDefaultCharacterVars,
		[1] = upgradeCharToOrderedLists,
		[2] = noop_major_up,
	},
}

local downgradeCharFunctions = {
	[0] = {
		[2] = downgradeCharFromOrderedLists,
	},
	[1] = {
		[0] = downgradeCharToDevelopment,
	},
}

function SavedVariableMigrations.Upgrade(dataType, playerClass)
	local oldMinorVersion, oldMajorVersion, newMinorVersion, newMajorVersion, vars, funcTable, direction, downgradeFunctions

	if dataType == "account" then
		vars = ww_vars
		newMinorVersion = ww_defaultVars.dataMinorVersion
		newMajorVersion = ww_defaultVars.dataMajorVersion
		funcTable = upgradeAccountFunctions
		downgradeFunctions = downgradeAccountFunctions
	elseif dataType == "character" then
		vars = ww_charVars
		newMinorVersion = ww_defaultCharVars.dataMinorVersion
		newMajorVersion = ww_defaultCharVars.dataMajorVersion
		funcTable = upgradeCharFunctions
		downgradeFunctions = downgradeCharFunctions
	else
		return nil, { code = "invalid-data-type", dataType = dataType }
	end

	if vars ~= nil and type(vars) ~= "table" then
		return nil, { code = "invalid-saved-variable-table", dataType = dataType }
	end
	if vars then
		oldMinorVersion = vars.dataMinorVersion
		oldMajorVersion = vars.dataMajorVersion
	end
	local function validVersion(value)
		return type(value) == "number" and value == value and value ~= math.huge and value >= 0 and value % 1 == 0
	end
	if oldMinorVersion ~= nil and not validVersion(oldMinorVersion) then
		return nil, { code = "invalid-saved-variable-version", dataType = dataType }
	end
	if oldMajorVersion ~= nil and not validVersion(oldMajorVersion) then
		return nil, { code = "invalid-saved-variable-version", dataType = dataType }
	end
	if oldMinorVersion == nil then oldMinorVersion = 0 end
	if oldMajorVersion == nil then oldMajorVersion = 0 end

	if newMajorVersion == oldMajorVersion and newMinorVersion == oldMinorVersion then
		return vars
	end

	if newMajorVersion > oldMajorVersion or (newMajorVersion == oldMajorVersion and newMinorVersion > oldMinorVersion) then
		direction = "upgrade"
	else
		direction = "downgrade"
		local downgradeError
		funcTable, downgradeError = stringsToFuncs(vars.downgradeFunctions)
		if not funcTable then
			SavedVariableMigrations.LastUpgradeResult = { status = "failed", error = downgradeError }
			return nil, downgradeError
		end
	end

	if funcTable == nil then return nil, { code = "upgrade-function-table-missing", direction = direction } end

	local fromMajor, fromMinor = oldMajorVersion, oldMinorVersion
	SavedVariableMigrations.LastUpgradeResult = { status = "running", dataType = dataType, direction = direction,
		from = { major = fromMajor, minor = fromMinor }, to = { major = newMajorVersion, minor = newMinorVersion } }

	local copyOK, newVars = pcall(ww_deepTableCopy, vars)
	if not copyOK then
		local failureCode = newVars == "saved-variable-depth-limit" and newVars
			or newVars == "saved-variable-entry-limit" and newVars
			or "invalid-saved-variable-table"
		local failure = { code = failureCode, dataType = dataType }
		SavedVariableMigrations.LastUpgradeResult = { status = "failed", error = failure }
		return nil, failure
	end
	local stepCount = 0
	while oldMajorVersion ~= newMajorVersion or oldMinorVersion ~= newMinorVersion do
		stepCount = stepCount + 1
		if stepCount > UPGRADE_STEP_LIMIT then
			local failure = { code = "upgrade-step-limit-exceeded", limit = UPGRADE_STEP_LIMIT }
			SavedVariableMigrations.LastUpgradeResult = { status = "failed", error = failure }
			return nil, failure
		end
		if not funcTable[oldMajorVersion] or not funcTable[oldMajorVersion][oldMinorVersion] then
			local failure = { code = "upgrade-path-missing", dataType = dataType, major = oldMajorVersion, minor = oldMinorVersion }
			SavedVariableMigrations.LastUpgradeResult = { status = "failed", error = failure }
			return nil, failure
		end
		local stepError
		local stepOK
		stepOK, newVars, stepError = pcall(funcTable[oldMajorVersion][oldMinorVersion], newVars, playerClass)
		if not stepOK then
			local failure = { code = "upgrade-step-error", dataType = dataType, major = oldMajorVersion, minor = oldMinorVersion }
			SavedVariableMigrations.LastUpgradeResult = { status = "failed", error = failure }
			return nil, failure
		end
		if type(newVars) ~= "table" or not validVersion(newVars.dataMinorVersion)
			or (newVars.dataMajorVersion ~= nil and not validVersion(newVars.dataMajorVersion)) then
			local failure = stepError or { code = "upgrade-step-failed", dataType = dataType, major = oldMajorVersion, minor = oldMinorVersion }
			SavedVariableMigrations.LastUpgradeResult = { status = "failed", error = failure }
			return nil, failure
		elseif oldMinorVersion == newVars.dataMinorVersion and oldMajorVersion == newVars.dataMajorVersion then
			local failure = { code = "upgrade-step-did-not-advance", dataType = dataType, major = oldMajorVersion, minor = oldMinorVersion }
			SavedVariableMigrations.LastUpgradeResult = { status = "failed", error = failure }
			return nil, failure
		end
		oldMinorVersion = newVars.dataMinorVersion
		if newVars.dataMajorVersion then
			oldMajorVersion = newVars.dataMajorVersion
		else
			oldMajorVersion = 0
		end
	end

	newVars.downgradeFunctions = downgradeFunctions
	SavedVariableMigrations.LastUpgradeResult = { status = "success", dataType = dataType, direction = direction,
		from = { major = fromMajor, minor = fromMinor }, to = { major = newMajorVersion, minor = newMinorVersion } }
	return newVars
end
