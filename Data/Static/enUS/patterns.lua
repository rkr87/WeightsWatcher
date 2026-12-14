local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate or _G
setfenv(1, ns)

ww_EffectHandlers = {
	ww_equipStats,
	ww_sockets,
	ww_generic,
	ww_socketBonuses,
	ww_food,
	ww_enchants,
	ww_elixirs,
	ww_fishing,
	ww_useEffects,
	ww_cooldownUseEffects,
	ww_stackingEquipEffects,
}

ww_Preprocess = {
	{"|c[a-f0-9][a-f0-9][a-f0-9][a-f0-9][a-f0-9][a-f0-9][a-f0-9][a-f0-9]([^|]+)|r", "%1"},
	{" +$", ""},
}

ww_ignoredInvalidStats = {
	"item level",
	"requires level",
	"all stats",
	"all resistances",
}

ww_IgnoredLines = {
	"^$",
	-- Reputation and materials requirements
	"^requires ",
	"^  [^ ]",
	"^%a[%a' -]+ %(%d/%d%)$",
	"^classes: ",
	"^\n",
	"^\".+\"$",
	"^races: ",
	"^duration: ",
	"^conjured item$",
	"^use: right click to ",
	"^this item begins a quest$",
	"^already known$",
	"^major glyph$",
	"^minor glyph$",
	-- Zone names
	"^alterac valley$",
	"^black temple$",
	"^blackrock depths$",
	"^blade's edge mountains$",
	"^dire maul$",
	"^drak'tharon keep$",
	"^grizzly hills$",
	"^icecrown citadel$",
	"^isle of conquest$",
	"^karazhan$",
	"^shadowmoon valley",
	"^sholazar basin$",
	"^strand of the ancients$",
	"^tempest keep$",
	"^the battle for mount hyjal$",
	"^the black morass$",
	"^the culling of stratholme$",
	"^the escape from durnholde$",
	"^the oculus$",
	"^utgarde pinnacle$",
	"^wintergrasp$",
	"^zul'aman$",
	"^zul'drak$",
}

ww_TempIgnoredLines = {
	"^item level %d+$",
	"^use: restores %d+ to %d+ %a+",
	"^use: teaches .* %(rank %d+%)%.$",
	"^%d+ slot ",
	"^use: heals %d+ damage over %d+ sec%.$",
	-- Profession patterns
	"^use: teaches you how to make ",
	"^use: teaches you how to cut ",
	"^use: teaches you how to craft ",
	"^use: teaches you how to sew ",
	"^use: teaches you how to cook ",
	"^use: teaches you how to forge ",
	"^use: teaches you how to transmute ",
	"^use: teaches you how to create ",
	"^use: teaches you how to bake ",
	"^use: teaches you how to be ",
	"^use: teaches you how to summon ",
	"^use: teaches you how to brew ",
	"^use: teaches you how to inscribe ",
	"^use: teaches you how to ride ",
	"^use: teaches you how to burn ",
	"^use: teaches you how to deep fry ",
	"^use: teaches you how to purify ",
	"^use: teaches you how to shatter ",
	"^use: teaches you how to smelt ",
	"^use: teaches you how to turn ",
}

ww_UnweightedLines = {
	"^%(%d%) set: ",
	"^set: ", -- In-game only?
	-- Some relics that boost stats for certain abilities only
	"^equip: increases the %a[%a ]+ of your %a[%a ]+ by ",
	-- Use effects that have a cooldown
	"cooldown",
	"chance t?on? ",
	"^use: .*enchants? ",
	"^equip: you",
	"^equip: causes your ",
}

ww_MultipleStatLines = {
	{"^([^,]+) and ([^,]+)$", Domain.ParseLocalizedTwoStats, {"cooldownUseEffect", "elixir", "enchant", "food", "generic", "useEffect"}},
	{"^([+-]?%d+ )(%a[%a ]+%a) and (%a[%a ]+%a)$", Domain.ParseLocalizedMultipleStatsOneNumber, {"elixir", "food"}},
	{"^([%a%d][%a%d ]+[%a%d]), ([%a%d][%a%d ]+[%a%d]),? and ([%a%d][%a%d ]+[%a%d])$",
		function(text, pattern, section)
			local start, _, stat1, stat2, stat3 = string.find(text, pattern)
			if start then
				stat1 = Domain.ParseLocalizedSingleStat(stat1, section)
				stat2 = Domain.ParseLocalizedSingleStat(stat2, section)
				stat3 = Domain.ParseLocalizedSingleStat(stat3, section)
				if stat1 and stat2 and stat3 then
					return stat1.stats + stat2.stats + stat3.stats
				end
			end
		end,
		{"elixir", "enchant", "food", "useEffect"},
	},
	{"^(%a+) and (%a+) spell power by (%d+)$",
		function(text, pattern)
			local start, _, stat1, stat2, value = string.find(text, pattern)
			if start then
				value = tonumber(value)
				local stats = Domain.NewStatTable()
				stats[stat1 .. " spell damage"] = value
				stats[stat2 .. " spell damage"] = value
				return stats
			end
		end,
		{"enchant"},
	},
	{"^(%a[%a ]+ rating )and (%a[%a ]+ rating )by( %d+)$",
		function(text, pattern, section)
			local start, _, stat1, stat2, value = string.find(text, pattern)
			if start then
				stat1 = Domain.ParseLocalizedSingleStat(stat1 .. "by" .. value, section)
				stat2 = Domain.ParseLocalizedSingleStat(stat2 .. "by" .. value, section)
				if stat1 and stat2 then
					return stat1.stats + stat2.stats
				else
					ww_unparsed_lines[text][pattern].parsedTo = {stat1, stat2}
				end
			end
		end,
		{"enchant"},
	},
	{"^(%a[%a ]+ )and (%a[%a ]+ )rating by( %d+)$",
		function(text, pattern, section)
			local start, _, stat1, stat2, value = string.find(text, pattern)
			if start then
				stat1 = Domain.ParseLocalizedSingleStat(stat1 .. "rating by" .. value, section)
				stat2 = Domain.ParseLocalizedSingleStat(stat2 .. "rating by" .. value, section)
				if stat1 and stat2 then
					return stat1.stats + stat2.stats
				else
					ww_unparsed_lines[text][pattern].parsedTo = {stat1, stat2}
				end
			end
		end,
		{"enchant"},
	},
	{"^([+-]?%d+) health and mana every 5 seco?n?d?s?$",
		function(text, pattern)
			local start, _, value = string.find(text, pattern)
			if start then
				value = tonumber(value)
				local stats = Domain.NewStatTable()
				stats["mp5"] = value
				stats["hp5"] = value
				return stats
			end
		end,
		{"enchant"},
	},
	{"^([+-]?%d+) mana and health every 5 seco?n?d?s?$",
		function(text, pattern)
			local start, _, value = string.find(text, pattern)
			if start then
				value = tonumber(value)
				local stats = Domain.NewStatTable()
				stats["mp5"] = value
				stats["hp5"] = value
				return stats
			end
		end,
		{"enchant"},
	},
	{"^(%a+), (%a+),? and (%a+) spell power by (%d+)$",
		function(text, pattern)
			local start, _, stat1, stat2, stat3, value = string.find(text, pattern)
			if start then
				value = tonumber(value)
				local stats = Domain.NewStatTable()
				stats[stat1 .. " spell damage"] = value
				stats[stat2 .. " spell damage"] = value
				stats[stat3 .. " spell damage"] = value
				return stats
			end
		end,
		{"elixir"},
	},
	{"^spell damage caused by (%a+), (%a+),? and (%a+) spells by up to (%d+)$",
		function(text, pattern)
			local start, _, stat1, stat2, stat3, value = string.find(text, pattern)
			if start then
				value = tonumber(value)
				local stats = Domain.NewStatTable()
				stats[stat1 .. " spell damage"] = value
				stats[stat2 .. " spell damage"] = value
				stats[stat3 .. " spell damage"] = value
				return stats
			end
		end,
		{"elixir"},
	},
	{"^resistance to (%a+), (%a+), (%a+), (%a+),? and (%a+) spells by (%d+)$",
		function(text, pattern)
			local start, _, school1, school2, school3, school4, school5, value = string.find(text, pattern)
			if start then
				value = tonumber(value)
				local stats = Domain.NewStatTable()
				stats[school1 .. " resistance"] = value
				stats[school2 .. " resistance"] = value
				stats[school3 .. " resistance"] = value
				stats[school4 .. " resistance"] = value
				stats[school5 .. " resistance"] = value
				return stats
			end
		end,
		{"cooldownUseEffect"},
	},
	{"^(%a+), (%a+), and (%a+) by (%d+)$",
		function(text, pattern)
			local start, _, stat1, stat2, stat3, value = string.find(text, pattern)
			if start then
				value = tonumber(value)
				local stats = Domain.NewStatTable()
				stats[stat1] = value
				stats[stat2] = value
				stats[stat3] = value
				return stats
			end
		end,
		{"enchant"},
	},
	{"^chance to resist (%a+) and (%a+) effects by (%d+)%%$",
		function(text, pattern)
			local start, _, effect1, effect2, value = string.find(text, pattern)
			if start then
				value = tonumber(value)
				local stats = Domain.NewStatTable()
				stats[effect1 .. " resist chance (percent)"] = value
				stats[effect2 .. " resist chance (percent)"] = value
				return stats
			end
		end,
		{"equipEffect"},
	},
}

ww_SingleStatLines = {
	{"^([+-]?%d+) (%a[%a ]+ rating)$", Domain.ParseLocalizedNumberThenStat, {"cooldownUseEffect", "elixir", "enchant", "equipEffect", "food", "generic", "socketBonus", "useEffect"}},
	{"^([+-]?%d+) (armor)$", Domain.ParseLocalizedNumberThenStat, {"cooldownUseEffect", "elixir", "enchant", "equipEffect", "generic", "useEffect"}},
	{"^([+-]?%d+) (stamina)$", Domain.ParseLocalizedNumberThenStat, {"elixir", "enchant", "food", "generic", "socketBonus", "useEffect"}},
	{"^([+-]?%d+) (intellect)$", Domain.ParseLocalizedNumberThenStat, {"elixir", "enchant", "food", "generic", "socketBonus", "useEffect"}},
	{"^([+-]?%d+) (spell power)$", Domain.ParseLocalizedNumberThenStat, {"cooldownUseEffect", "elixir", "enchant", "equipEffect", "food", "generic", "socketBonus", "stackingEquipEffect", "useEffect"}},
	{"^([+-]?%d+) (agility)$", Domain.ParseLocalizedNumberThenStat, {"cooldownUseEffect", "elixir", "enchant", "food", "generic", "socketBonus", "useEffect"}},
	{"^([+-]?%d+) (strength)$", Domain.ParseLocalizedNumberThenStat, {"cooldownUseEffect", "elixir", "enchant", "food", "generic", "socketBonus", "useEffect"}},
	{"^%(?(%d+%.?%d*) damage per second%)?$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "melee dps")
		end,
		{"generic"},
	},
	{"^([+-]?%d+) (attack power)$", Domain.ParseLocalizedNumberThenStat, {"cooldownUseEffect", "elixir", "enchant", "equipEffect", "food", "generic", "socketBonus", "stackingEquipEffect", "useEffect"}},
	{"^([+-]?%d+) (spirit)$", Domain.ParseLocalizedNumberThenStat, {"cooldownUseEffect", "elixir", "enchant", "equipEffect", "food", "generic", "socketBonus", "stackingEquipEffect", "useEffect"}},
	{"^([+-]?%d+) mana [ep]v?ery? 5 seco?n?d?s?%.?$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "mp5")
		end,
		{"cooldownUseEffect", "elixir", "enchant", "equipEffect", "food", "generic", "socketBonus", "stackingEquipEffect"},
	},
	-- druid only
	{"^increases attack power by (%d+) in cat, bear, dire bear, and moonkin forms only%.$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "feral attack power")
		end,
		{"generic"},
	},
	{"^([+-]?%d+) (%a+ resistances?)$", Domain.ParseLocalizedNumberThenStat, {"cooldownUseEffect", "elixir", "enchant", "equipEffect", "food", "generic", "useEffect"}},
	{"^([+-]?%d+) (block value)$", Domain.ParseLocalizedNumberThenStat, {"cooldownUseEffect", "enchant", "equipEffect", "generic", "socketBonus"}},
	-- random suffix enchants
	{"^([+-]?%d+) (%a+ spell damage)$", Domain.ParseLocalizedNumberThenStat, {"cooldownUseEffect", "generic"}},
	{"^([+-]?%d+) (spell penetration)$", Domain.ParseLocalizedNumberThenStat, {"enchant", "equipEffect", "generic"}},
	{"^([+-]?%d+) health [ep]v?ery? 5 seco?n?d?s?%.?$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "hp5")
		end,
		{"cooldownUseEffect", "elixir", "equipEffect", "food", "generic", "useEffect"},
	},
	{"^minor run speed increase$",
		function(text, pattern)
			return Domain.NewStatTable({["minor run speed"] = 1})
		end,
		{"enchant", "equipEffect", "generic"},
	},
	{"^([+-]?%d+) (ranged attack power)$", Domain.ParseLocalizedNumberThenStat, {"equipEffect", "generic"}},
	{"^([+-]?%d+) (health)$", Domain.ParseLocalizedNumberThenStat, {"cooldownUseEffect", "elixir", "enchant", "useEffect"}},
	{"^(fishing) by ([+-]?%d+)$", Domain.ParseLocalizedStatThenNumber, {"enchant", "fishing"}},
	{"^([+-]?%d+) (all stats)$", Domain.ParseLocalizedNumberThenStat, {"cooldownUseEffect", "elixir", "enchant", "food", "generic", "useEffect"}},
	{"^(%a+ spell )power by ([+-]?%d+)$",
		function(text, pattern)
			local start, _, name, value = string.find(text, pattern)
			if start then
				return Domain.NewStatTable({[name .. "damage"] = tonumber(value)})
			end
		end,
		{"elixir", "enchant", "equipEffect"},
	},
	{"^([+-]?%d+) (mana)$", Domain.ParseLocalizedNumberThenStat, {"enchant"}},
	{"^([+-]?%d+) ranged damage$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "average ranged weapon damage") + Domain.ParseLocalizedStatValue(text, pattern, "maximum ranged weapon damage")
		end,
		{"enchant"},
	},
	{"^effective stealth level by (%d+)$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "increased stealth")
		end,
		{"enchant", "equipEffect"},
	},
	{"^decreases? (%a[%a ]+) by (%d+)$",
		function(text, pattern, section)
			local start, _, name, value = string.find(text, pattern)
			if start then
				local stats = Domain.ParseLocalizedStats("-" .. value .. " " .. name, section)
				if stats then
					return stats.stats
				end
			end
		end,
		{"elixir", "food", "useEffect"},
	},
	{"^mount speed by ([+-]?%d+)%%$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "mount speed (percent)")
		end,
		{"enchant", "equipEffect"},
	},
	{"^(herbalism) by ([+-]?%d+)$", Domain.ParseLocalizedStatThenNumber, {"enchant", "equipEffect"}},
	{"^(mining) by ([+-]?%d+)$", Domain.ParseLocalizedStatThenNumber, {"enchant", "equipEffect"}},
	{"^(skinning) by ([+-]?%d+)$", Domain.ParseLocalizedStatThenNumber, {"enchant", "equipEffect"}},
	{"^threat caused by (%d+)%%$",
		function(text, pattern)
			local start, _, value = string.find(text, pattern)
			if start then
				return Domain.NewStatTable({["threat (percent)"] = value})
			end
		end,
		{"enchant"},
	},
	{"^prismatic socket$",
		function(text, pattern)
			return Domain.NewStatTable({[text] = 1})
		end,
		{"enchant"},
	},

	{"^chance to resist (%a+) effects by (%d+)%%$",
		function(text, pattern)
			local start, _, effect, value = string.find(text, pattern)
			if start then
				return Domain.NewStatTable({[effect .. " resist chance (percent)"] = tonumber(value)})
			end
		end,
		{"equipEffect", "generic"},
	},

	-- Tends to eat other stats if not last
	{"^(%a+ ?%a+ ?%a+ ?%a+) by ([+-]?%d+%%?)$",
		function(text, pattern, section)
			local start, _, name, value = string.find(text, pattern)
			if start then
				local stats = Domain.ParseLocalizedStats(value .. " " .. name, section)
				if stats then
					return stats.stats
				end
			end
		end,
		{"cooldownUseEffect", "elixir", "enchant", "equipEffect", "food", "useEffect"},
	},

	-- meta/enchant effects
	{"^(%d+)%% increased armor value from items$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "armor from items (percent)")
		end,
		{"generic"},
	},
	{"^([+-]?%d+)%% shield block value$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "block value (percent)")
		end,
		{"generic"},
	},
	{"^chance to increase melee/ranged attack speed$",
		function(text, pattern)
			return Domain.NewStatTable({["chance to increase physical haste"] = 1})
		end,
		{"generic"},
	},
	{"^chance to increase spell cast speed$",
		function(text, pattern)
			return Domain.NewStatTable({["chance to increase spell haste"] = 1})
		end,
		{"generic"},
	},
	{"^chance to restore health on hit$",
		function(text, pattern)
			return Domain.NewStatTable({[text] = 1})
		end,
		{"generic"},
	},
	{"^chance to restore mana on spellcast$",
		function(text, pattern)
			return Domain.NewStatTable({[text] = 1})
		end,
		{"generic"},
	},
	{"^chance to stun target$",
		function(text, pattern)
			return Domain.NewStatTable({[text] = 1})
		end,
		{"generic"},
	},
	{"^(%d+)%% increased critical damage$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "critical damage (percent)")
		end,
		{"generic"},
	},
	{"^(%d+)%% increased critical healing effect$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "critical healing (percent)")
		end,
		{"generic"},
	},
	{"^(%a+/?%a* duration )reduced by (%d+)%%$",
		function(text, pattern)
			local start, _, name, value = string.find(text, pattern)
			if start then
				return Domain.NewStatTable({[name .. "reduction (percent)"] = tonumber(value)})
			end
		end,
		{"enchant", "generic"},
	},
	{"^([+-]?%d+)%% intellect$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "intellect (percent)")
		end,
		{"generic"},
	},
	{"^([+-]?%d+)%% mana$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "mana (percent)")
		end,
		{"generic"},
	},
	{"^([+-]?%d+) melee damage$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "average melee weapon damage") + Domain.ParseLocalizedStatValue(text, pattern, "maximum melee weapon damage")
		end,
		{"enchant", "generic"},
	},
	{"^([+-]?%d+) physical damage$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "average melee weapon damage") + Domain.ParseLocalizedStatValue(text, pattern, "maximum melee weapon damage") + Domain.ParseLocalizedStatValue(text, pattern, "average ranged weapon damage") + Domain.ParseLocalizedStatValue(text, pattern, "maximum ranged weapon damage")
		end,
		{"enchant"},
	},
	{"^sometimes heal on your crits$",
		function(text, pattern)
			return Domain.NewStatTable({[text] = 1})
		end,
		{"generic"},
	},
	{"^reduce spell damage taken by (%d+)%%$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "spell damage taken reduction (percent)")
		end,
		{"generic"},
	},
	{"^(%d+)%% spell reflect$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "spell reflect (percent)")
		end,
		{"elixir", "generic"},
	},
	{"^(%d+)%% reduced threat$",
		function(text, pattern)
			return Domain.ParseLocalizedStatValue(text, pattern, "threat reduction (percent)")
		end,
		{"enchant", "generic"},
	},
}

ww_ItemInfoLines = {
	"^binds ",
	"^unique",
	"^soulbound$",
	"^heroic$",
	"^quest item$",
}

ww_DoubleSlotLines = {
	"^head$",
	"^shoulder$",
	"^chest$",
	"^wrist$",
	"^hands$",
	"^waist$",
	"^legs$",
	"^feet$",
	"^two%-hand$",
	"^one%-hand$",
	"^main hand$",
	"^off hand$",
	"^ranged$",
	"^relic$",
	"^thrown$",
	"^projectile$",
}

ww_SingleSlotLines = {
	"^finger$",
	"^back$",
	"^neck$",
	"^trinket$",
	"^held in off%-hand$",
	"^shirt$",
	"^tabard$",
}
