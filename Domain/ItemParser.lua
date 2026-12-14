local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate or _G
setfenv(1, ns)

Domain = Domain or {}

local function finiteNumber(value)
	if type(value) ~= "string" and type(value) ~= "number" then return nil end
	local number = tonumber(value)
	if not number or number ~= number or number == math.huge or number == -math.huge then return nil end
	return number
end

local function safeFind(text, pattern, failureCode)
	if type(text) ~= "string" then return false, "parser-input-not-text" end
	if type(pattern) ~= "string" then return false, "parser-pattern-not-text" end
	local ok, start, finish, first, second, third, fourth, fifth = pcall(string.find, text, pattern)
	if not ok then return false, failureCode or "parser-pattern-invalid" end
	return true, nil, start, finish, first, second, third, fourth, fifth
end

local function safeGsub(text, pattern, replacement)
	local ok, result = pcall(string.gsub, text, pattern, replacement)
	if not ok then return nil, "effect-pattern-invalid" end
	return result
end

function Domain.BuildPatternTables(categories, multipleLines, singleLines)
	local patterns = {}
	for _, category in ipairs(categories) do patterns[category] = { MultipleStat = {}, SingleStat = {} } end
	local function add(lines, field)
		for _, entry in ipairs(lines or {}) do
			local pattern, parser, targets = unpack(entry)
			for _, category in ipairs(targets or {}) do
				if patterns[category] then
					patterns[category][field][#patterns[category][field] + 1] = { pattern, parser }
				end
			end
		end
	end
	add(multipleLines, "MultipleStat")
	add(singleLines, "SingleStat")
	return patterns
end

function Domain.HandleEffectLine(text, rules, handler, section)
	if type(text) ~= "string" then return nil, "effect-line-not-text" end
	if type(rules) ~= "table" then return nil, "effect-rules-missing" end
	for _, key in ipairs({ "matchLines", "ignoreLines", "unweightedLines", "preprocessLines", "affixLines" }) do
		if rules[key] ~= nil and type(rules[key]) ~= "table" then return nil, "effect-rules-invalid" end
	end
	local function matchesAny(value, patterns)
		for _, pattern in ipairs(patterns or {}) do
			local valid, reason, start = safeFind(value, pattern, "effect-pattern-invalid")
			if not valid then return nil, reason end
			if start then return true, nil, pattern end
		end
		return false
	end
	local matches, matchReason = matchesAny(text, rules.matchLines)
	if matches == nil then return nil, matchReason end
	if not matches then return false end
	local original = text
	local ignored, ignoreReason, ignoredPattern = matchesAny(text, rules.ignoreLines)
	if ignored == nil then return nil, ignoreReason end
	if ignored then return true, nil, { kind = "ignored-pattern", text = text, pattern = ignoredPattern } end
	local unweighted, unweightedReason, unweightedPattern = matchesAny(text, rules.unweightedLines)
	if unweighted == nil then return nil, unweightedReason end
	if unweighted then return true, nil, { kind = "unweighted-pattern", text = text, pattern = unweightedPattern } end
	for _, entry in ipairs(rules.preprocessLines or {}) do
		if type(entry) ~= "table" then return nil, "effect-preprocess-rule-invalid" end
		local pattern, replacement = unpack(entry)
		local valid, reason, start = safeFind(text, pattern, "effect-pattern-invalid")
		if not valid then return nil, reason end
		if start then
			local changed, failure = safeGsub(text, pattern, replacement)
			if not changed then return nil, failure end
			text = changed
		end
	end
	for _, pattern in ipairs(rules.affixLines or {}) do
		local valid, reason, start = safeFind(text, pattern, "effect-pattern-invalid")
		if not valid then return nil, reason end
		if start then
			local changed, failure = safeGsub(text, pattern, "")
			if not changed then return nil, failure end
			text = changed
		end
		if text == "" then break end
	end
	if text == "" then return true, nil, { kind = "ignored-line", text = original } end
	if type(handler) ~= "function" then return nil, "effect-handler-missing" end
	local parsed, reason = handler(text, section)
	if parsed then return parsed end
	if reason then return nil, reason end
	return nil
end

function Domain.ParseStats(text, section, regexes, parseSingle)
	if type(text) ~= "string" then return nil, "stat-line-not-text" end
	local group = type(regexes) == "table" and regexes[section] or nil
	if type(group) ~= "table" then return nil, "unknown-parser-section" end
	if group.MultipleStat ~= nil and type(group.MultipleStat) ~= "table" then return nil, "stat-pattern-table-invalid" end
	for _, entry in ipairs(group.MultipleStat or {}) do
		if type(entry) ~= "table" then return nil, "stat-pattern-entry-invalid" end
		local pattern, parser = unpack(entry)
		local valid, reason, start = safeFind(text, pattern)
		if not valid then return nil, reason end
		if start then
			if type(parser) ~= "function" then return nil, "stat-parser-missing" end
			local stats, parseReason = parser(text, pattern, section)
			if stats then return { stats = stats } end
			if parseReason then return nil, parseReason end
		end
	end
	if type(parseSingle) ~= "function" then return nil, "single-stat-parser-missing" end
	return parseSingle(text, section)
end

function Domain.ParseSingleStat(text, section, regexes, parse)
	if type(text) ~= "string" then return nil, "stat-line-not-text" end
	local group = type(regexes) == "table" and regexes[section] or nil
	if type(group) ~= "table" then return nil, "unknown-parser-section" end
	if group.SingleStat ~= nil and type(group.SingleStat) ~= "table" then return nil, "stat-pattern-table-invalid" end
	for _, entry in ipairs(group.SingleStat or {}) do
		if type(entry) ~= "table" then return nil, "stat-pattern-entry-invalid" end
		local pattern, parser = unpack(entry)
		local valid, reason, start = safeFind(text, pattern)
		if not valid then return nil, reason end
		if start then
			if type(parser) ~= "function" then return nil, "stat-parser-missing" end
			local stats, parseReason = parser(text, pattern, section)
			if stats then return { stats = stats } end
			if parseReason then return nil, parseReason end
		end
	end
	return nil
end

function Domain.ParseTwoStats(text, pattern, section, parseSingle)
	if type(text) ~= "string" then return nil, "stat-line-not-text" end
	if type(pattern) ~= "string" then return nil, "stat-pattern-not-text" end
	local valid, reason, start, _, firstText, secondText = safeFind(text, pattern)
	if not valid then return nil, reason end
	if not start then return nil end
	if type(parseSingle) ~= "function" then return nil, "single-stat-parser-missing" end
	local first, firstReason = parseSingle(firstText, section)
	local second, secondReason = parseSingle(secondText, section)
	if not first or not second or type(first.stats) ~= "table" or type(second.stats) ~= "table" then
		return nil, firstReason or secondReason or "two-stat-parse-failed"
	end
	return first.stats + second.stats
end

function Domain.ParseMultipleStatsOneNumber(text, pattern, section, parseSingle)
	if type(text) ~= "string" then return nil, "stat-line-not-text" end
	if type(pattern) ~= "string" then return nil, "stat-pattern-not-text" end
	local valid, reason, start, _, value, firstName, secondName = safeFind(text, pattern)
	if not valid then return nil, reason end
	if not start then return nil end
	if not finiteNumber(value) then return nil, "stat-value-not-number" end
	if type(firstName) ~= "string" or type(secondName) ~= "string" then return nil, "stat-name-missing" end
	if type(parseSingle) ~= "function" then return nil, "single-stat-parser-missing" end
	local first, firstReason = parseSingle(value .. firstName, section)
	local second, secondReason = parseSingle(value .. secondName, section)
	if not first or not second or type(first.stats) ~= "table" or type(second.stats) ~= "table" then
		return nil, firstReason or secondReason or "multiple-stat-parse-failed"
	end
	return first.stats + second.stats
end

function Domain.ParseStatValue(text, pattern, name, makeStats)
	if type(text) ~= "string" then return nil, "stat-line-not-text" end
	if type(pattern) ~= "string" then return nil, "stat-pattern-not-text" end
	local valid, reason, start, _, value = safeFind(text, pattern)
	if not valid then return nil, reason end
	if not start then return nil end
	local number = finiteNumber(value)
	if not number then return nil, "stat-value-not-number" end
	if type(name) ~= "string" or name == "" then return nil, "stat-name-missing" end
	if type(makeStats) ~= "function" then return nil, "stat-table-builder-missing" end
	return makeStats({ [name] = number })
end

function Domain.ParseNumberThenStat(text, pattern, makeStats)
	if type(text) ~= "string" then return nil, "stat-line-not-text" end
	if type(pattern) ~= "string" then return nil, "stat-pattern-not-text" end
	local valid, reason, start, _, value, name = safeFind(text, pattern)
	if not valid then return nil, reason end
	if not start then return nil end
	local number = finiteNumber(value)
	if not number then return nil, "stat-value-not-number" end
	if type(name) ~= "string" or name == "" then return nil, "stat-name-missing" end
	if type(makeStats) ~= "function" then return nil, "stat-table-builder-missing" end
	return makeStats({ [name] = number })
end

function Domain.ParseStatThenNumber(text, pattern, makeStats)
	if type(text) ~= "string" then return nil, "stat-line-not-text" end
	if type(pattern) ~= "string" then return nil, "stat-pattern-not-text" end
	local valid, reason, start, _, name, value = safeFind(text, pattern)
	if not valid then return nil, reason end
	if not start then return nil end
	local number = finiteNumber(value)
	if not number then return nil, "stat-value-not-number" end
	if type(name) ~= "string" or name == "" then return nil, "stat-name-missing" end
	if type(makeStats) ~= "function" then return nil, "stat-table-builder-missing" end
	return makeStats({ [name] = number })
end

-- Numeric stat maps and locale-bound parser configuration stay in Domain; locale
-- manifests provide only localized regex tables and target-section metadata.
Domain.StatTableMetatable = Domain.StatTableMetatable or {
	__index = function() return 0 end,
	__add = function(left, right)
		local combined = Domain.NewStatTable()
		for key, value in pairs(left or {}) do combined[key] = value end
		for key, value in pairs(right or {}) do combined[key] = (combined[key] or 0) + value end
		return combined
	end,
}

function Domain.NewStatTable(values)
	return setmetatable(values or {}, Domain.StatTableMetatable)
end

local localizedRegexes = {}

function Domain.InitializeLocalizedParser(categories, multipleLines, singleLines)
	if type(categories) ~= "table" or type(multipleLines) ~= "table" or type(singleLines) ~= "table" then
		return false, "localized-parser-data-missing"
	end
	localizedRegexes = Domain.BuildPatternTables(categories, multipleLines, singleLines)
	return true
end

function Domain.ParseLocalizedSingleStat(text, section)
	return Domain.ParseSingleStat(text, section, localizedRegexes, function() return nil end)
end

function Domain.ParseLocalizedStats(text, section)
	return Domain.ParseStats(text, section, localizedRegexes, Domain.ParseLocalizedSingleStat)
end

function Domain.ParseLocalizedTwoStats(text, pattern, section)
	return Domain.ParseTwoStats(text, pattern, section, Domain.ParseLocalizedSingleStat)
end

function Domain.ParseLocalizedMultipleStatsOneNumber(text, pattern, section)
	return Domain.ParseMultipleStatsOneNumber(text, pattern, section, Domain.ParseLocalizedSingleStat)
end

function Domain.ParseLocalizedStatValue(text, pattern, name)
	return Domain.ParseStatValue(text, pattern, name, Domain.NewStatTable)
end

function Domain.ParseLocalizedNumberThenStat(text, pattern)
	return Domain.ParseNumberThenStat(text, pattern, Domain.NewStatTable)
end

function Domain.ParseLocalizedStatThenNumber(text, pattern)
	return Domain.ParseStatThenNumber(text, pattern, Domain.NewStatTable)
end

function Domain.ParseDamageRange(textLeft, textRight)
	if type(textLeft) ~= "string" then return nil end
	local stats
	local minimum, maximum = string.match(textLeft, "^%+?(%d+) %- (%d+) %a* ?damage$")
	if minimum and maximum then
		minimum, maximum = tonumber(minimum), tonumber(maximum)
		stats = Domain.NewStatTable({
			["average melee weapon damage"] = (minimum + maximum) / 2,
			["maximum melee weapon damage"] = maximum,
		})
	else
		local damage = string.match(textLeft, "^(%d+) damage$")
		if not damage then damage = string.match(textLeft, "^%+(%d+) frost damage$") end
		if damage then
			damage = tonumber(damage)
			stats = Domain.NewStatTable({
				["average melee weapon damage"] = damage,
				["maximum melee weapon damage"] = damage,
			})
		end
	end
	if stats and type(textRight) == "string" then
		local speed = string.match(textRight, "^speed (%d+%.?%d*)$")
		if speed then stats["melee weapon speed"] = tonumber(speed) end
	end
	return stats
end

function Domain.ConvertDurationToSeconds(duration)
	if type(duration) ~= "string" then return nil end
	local hours = string.match(duration, "^(%d+) ho?u?rs?$")
	if hours then return tonumber(hours) * 3600 end
	local minutes, seconds = string.match(duration, "^(%d+) minu?t?e?s? (%d+) seco?n?d?s?$")
	if minutes then return tonumber(minutes) * 60 + tonumber(seconds) end
	minutes = string.match(duration, "^(%d+) minu?t?e?s?$")
	if minutes then return tonumber(minutes) * 60 end
	seconds = string.match(duration, "^(%d+) seco?n?d?s?$")
	if seconds then return tonumber(seconds) end
end
