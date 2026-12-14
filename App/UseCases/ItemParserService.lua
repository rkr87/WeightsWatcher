local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

local categories = {
	"elixir", "enchant", "equipEffect", "fishing", "food", "generic",
	"socketBonus", "useEffect", "cooldownUseEffect", "stackingEquipEffect",
}

function ww_initializeParser()
	return Domain.InitializeLocalizedParser(categories, ww_MultipleStatLines, ww_SingleStatLines)
end

function WeightsWatcher.handleEffects(text, matchLines, ignoreLines, unweightedLines, preprocessLines, affixLines, handler, section)
	local result, reason, diagnostic = Domain.HandleEffectLine(text, {
		matchLines = matchLines, ignoreLines = ignoreLines, unweightedLines = unweightedLines,
		preprocessLines = preprocessLines, affixLines = affixLines,
	}, handler, section)
	if diagnostic then
		if diagnostic.kind == "ignored-pattern" then ww_ignored_lines[diagnostic.text][diagnostic.pattern] = true end
		if diagnostic.kind == "unweighted-pattern" then ww_unweighted_lines[diagnostic.text][diagnostic.pattern] = true end
		if diagnostic.kind == "ignored-line" then ww_ignored_lines[diagnostic.text] = true end
	end
	return result, reason
end

function WeightsWatcher.parseStats(text, section)
	return Domain.ParseLocalizedStats(text, section)
end

function WeightsWatcher.singleStat(text, section)
	return Domain.ParseLocalizedSingleStat(text, section)
end

function WeightsWatcher.twoStats(text, pattern, section)
	return Domain.ParseLocalizedTwoStats(text, pattern, section)
end

function WeightsWatcher.multipleStatsOneNumber(text, pattern, section)
	return Domain.ParseLocalizedMultipleStatsOneNumber(text, pattern, section)
end

function WeightsWatcher.singleStatValueOnly(text, pattern, name)
	return Domain.ParseLocalizedStatValue(text, pattern, name)
end

function WeightsWatcher.statNumFirst(text, pattern)
	return Domain.ParseLocalizedNumberThenStat(text, pattern)
end

function WeightsWatcher.statNameFirst(text, pattern)
	return Domain.ParseLocalizedStatThenNumber(text, pattern)
end

function WeightsWatcher.newStatTable(values)
	return Domain.NewStatTable(values)
end

function WeightsWatcher.damageRange(textLeft, textRight)
	return Domain.ParseDamageRange(textLeft, textRight)
end

function WeightsWatcher.convertToSeconds(duration)
	return Domain.ConvertDurationToSeconds(duration)
end
