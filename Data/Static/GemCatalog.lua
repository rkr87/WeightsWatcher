local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate or _G
setfenv(1, ns)

GemCatalog = GemCatalog or {}
local gemQualities = {}

function GemCatalog.Build(localizedStats)
	local L = localizedStats or {}

-- Keys are source → type → quality → item ID; leaves contain socket color and stats.
-- Enum values distinguish acquisition, equip restrictions, and expansion-era quality tiers.
ww_gems = {
	["Vendor"] = {
		["Normal"] = {
			[1] = {
				[2956] = {
					"red",
					{[L["strength"]] = 4},
				},
				[2957] = {
					"red",
					{[L["agility"]] = 4},
				},
				[2958] = {
					"red",
					{[L["spell power"]] = 5},
				},
				[2959] = {
					"red",
					{[L["spell power"]] = 5},
				},
				[2960] = {
					"red",
					{[L["attack power"]] = 8},
				},
				[2961] = {
					"blue",
					{[L["stamina"]] = 6},
				},
				[2962] = {
					"blue",
					{[L["spirit"]] = 4},
				},
				[2963] = {
					"blue",
					{[L["mp5"]] = 2},
				},
				[2964] = {
					"yellow",
					{[L["intellect"]] = 4},
				},
				[2965] = {
					"yellow",
					{[L["critical strike rating"]] = 4},
				},
				[2966] = {
					"yellow",
					{[L["hit rating"]] = 4},
				},
				[2967] = {
					"yellow",
					{[L["critical strike rating"]] = 4},
				},
				[2968] = {
					"yellow",
					{[L["defense rating"]] = 4},
				},
			},
		},
	},
	["Crafted"] = {
		["Normal"] = {
			[2] = {
				[2690] = {
					"red",
					{[L["spell power"]] = 7},
				},
				[2691] = {
					"red",
					{[L["strength"]] = 6},
				},
				[2692] = {
					"red",
					{[L["spell power"]] = 7},
				},
				[2693] = {
					"red",
					{[L["agility"]] = 6},
				},
				[2694] = {
					"yellow",
					{[L["intellect"]] = 6},
				},
				[2695] = {
					"yellow",
					{[L["critical strike rating"]] = 6},
				},
				[2696] = {
					"yellow",
					{[L["defense rating"]] = 6},
				},
				[2697] = {
					"yellow",
					{[L["hit rating"]] = 6},
				},
				[2698] = {
					"blue",
					{[L["stamina"]] = 9},
				},
				[2699] = {
					"blue",
					{[L["spirit"]] = 6},
				},
				[2700] = {
					"blue",
					{[L["spell penetration"]] = 8},
				},
				[2701] = {
					"blue",
					{[L["mp5"]] = 3},
				},
				[2705] = {
					"orange",
					{[L["spell power"]] = 4, [L["intellect"]] = 3},
				},
				[2706] = {
					"green",
					{[L["defense rating"]] = 3, [L["stamina"]] = 4},
				},
				[2707] = {
					"green",
					{[L["intellect"]] = 3, [L["mp5"]] = 2},
				},
				[2708] = {
					"purple",
					{[L["spell power"]] = 4, [L["stamina"]] = 4},
				},
				[2709] = {
					"purple",
					{[L["spell power"]] = 4, [L["mp5"]] = 2},
				},
				[2710] = {
					"purple",
					{[L["agility"]] = 3, [L["stamina"]] = 4},
				},
				[2711] = {
					"purple",
					{[L["strength"]] = 3, [L["stamina"]] = 4},
				},
				[2752] = {
					"orange",
					{[L["critical strike rating"]] = 3, [L["strength"]] = 3},
				},
				[2755] = {
					"orange",
					{[L["hit rating"]] = 3, [L["agility"]] = 3},
				},
				[2757] = {
					"green",
					{[L["critical strike rating"]] = 3, [L["stamina"]] = 4},
				},
				[2760] = {
					"orange",
					{[L["critical strike rating"]] = 3, [L["spell power"]] = 4},
				},
				[2762] = {
					"green",
					{[L["critical strike rating"]] = 3, [L["spell penetration"]] = 4},
				},
				[2942] = {
					"yellow",
					{[L["critical strike rating"]] = 6},
				},
				[2971] = {
					"red",
					{[L["attack power"]] = 12},
				},
				[3104] = {
					"yellow",
					{[L["hit rating"]] = 6},
				},
				[3106] = {
					"purple",
					{[L["attack power"]] = 6, [L["stamina"]] = 4},
				},
				[3108] = {
					"purple",
					{[L["attack power"]] = 6, [L["mp5"]] = 1},
				},
				[3110] = {
					"orange",
					{[L["hit rating"]] = 3, [L["spell power"]] = 4},
				},
				[3113] = {
					"orange",
					{[L["critical strike rating"]] = 3, [L["attack power"]] = 6},
				},
				[3201] = {
					"purple",
					{[L["spell power"]] = 4, [L["spirit"]] = 3},
				},
			},
			[3] = {
				[2725] = {
					"red",
					{[L["strength"]] = 8},
				},
				[2726] = {
					"red",
					{[L["agility"]] = 8},
				},
				[2727] = {
					"red",
					{[L["spell power"]] = 9},
				},
				[2728] = {
					"red",
					{[L["spell power"]] = 9},
				},
				[2729] = {
					"red",
					{[L["attack power"]] = 16},
				},
				[2730] = {
					"red",
					{[L["dodge rating"]] = 8},
				},
				[2731] = {
					"blue",
					{[L["stamina"]] = 12},
				},
				[2732] = {
					"blue",
					{[L["spirit"]] = 8},
				},
				[2733] = {
					"blue",
					{[L["mp5"]] = 4},
				},
				[2734] = {
					"yellow",
					{[L["intellect"]] = 8},
				},
				[2735] = {
					"yellow",
					{[L["critical strike rating"]] = 8},
				},
				[2736] = {
					"yellow",
					{[L["critical strike rating"]] = 8},
				},
				[2737] = {
					"yellow",
					{[L["defense rating"]] = 8},
				},
				[2738] = {
					"purple",
					{[L["strength"]] = 4, [L["stamina"]] = 6},
				},
				[2739] = {
					"purple",
					{[L["agility"]] = 4, [L["stamina"]] = 6},
				},
				[2740] = {
					"purple",
					{[L["spell power"]] = 5, [L["stamina"]] = 6},
				},
				[2741] = {
					"purple",
					{[L["spell power"]] = 5, [L["mp5"]] = 2},
				},
				[2742] = {
					"orange",
					{[L["spell power"]] = 5, [L["intellect"]] = 4},
				},
				[2743] = {
					"green",
					{[L["defense rating"]] = 4, [L["stamina"]] = 6},
				},
				[2744] = {
					"green",
					{[L["intellect"]] = 4, [L["mp5"]] = 2},
				},
				[2753] = {
					"orange",
					{[L["critical strike rating"]] = 4, [L["strength"]] = 4},
				},
				[2754] = {
					"red",
					{[L["parry rating"]] = 8},
				},
				[2756] = {
					"orange",
					{[L["hit rating"]] = 4, [L["agility"]] = 4},
				},
				[2758] = {
					"green",
					{[L["critical strike rating"]] = 4, [L["stamina"]] = 6},
				},
				[2759] = {
					"yellow",
					{[L["resilience rating"]] = 8},
				},
				[2761] = {
					"orange",
					{[L["critical strike rating"]] = 4, [L["spell power"]] = 5},
				},
				[2763] = {
					"green",
					{[L["critical strike rating"]] = 4, [L["spell penetration"]] = 5},
				},
				[2764] = {
					"yellow",
					{[L["hit rating"]] = 8},
				},
				[2765] = {
					"blue",
					{[L["spell penetration"]] = 10},
				},
				[2827] = {
					"meta",
					{[L["critical strike rating"]] = 14, [L["spell reflect (percent)"]] = 1},
				},
				[2828] = {
					"meta",
					{[L["chance to increase spell haste"]] = 1},
				},
				[2829] = {
					"meta",
					{[L["attack power"]] = 24, [L["minor run speed"]] = 1},
				},
				[2830] = {
					"meta",
					{[L["critical strike rating"]] = 12, [L["snare/root duration reduction (percent)"]] = 10},
				},
				[2831] = {
					"meta",
					{[L["stamina"]] = 18, [L["stun duration reduction (percent)"]] = 15},
				},
				[2832] = {
					"meta",
					{[L["spell power"]] = 14, [L["threat reduction (percent)"]] = 2},
				},
				[2833] = {
					"meta",
					{[L["defense rating"]] = 12, [L["chance to restore health on hit"]] = 1},
				},
				[2834] = {
					"meta",
					{[L["average melee weapon damage"]] = 3, [L["maximum melee weapon damage"]] = 3, [L["chance to stun target"]] = 1},
				},
				[2835] = {
					"meta",
					{[L["intellect"]] = 12, [L["chance to restore mana on spellcast"]] = 1},
				},
				[2947] = {
					"prismatic",
					{[L["all resistances"]] = 3},
				},
				[3105] = {
					"yellow",
					{[L["hit rating"]] = 8},
				},
				[3107] = {
					"purple",
					{[L["attack power"]] = 8, [L["stamina"]] = 6},
				},
				[3109] = {
					"purple",
					{[L["attack power"]] = 8, [L["mp5"]] = 2},
				},
				[3111] = {
					"orange",
					{[L["hit rating"]] = 4, [L["spell power"]] = 5},
				},
				[3112] = {
					"orange",
					{[L["critical strike rating"]] = 4, [L["attack power"]] = 8},
				},
				[3154] = {
					"meta",
					{[L["agility"]] = 12, [L["critical damage (percent)"]] = 3},
				},
				[3155] = {
					"meta",
					{[L["chance to increase physical haste"]] = 1},
				},
				[3202] = {
					"purple",
					{[L["spell power"]] = 5, [L["spirit"]] = 4},
				},
				[3226] = {
					"green",
					{[L["resilience rating"]] = 4, [L["stamina"]] = 6},
				},
				[3261] = {
					"meta",
					{[L["critical strike rating"]] = 12, [L["critical damage (percent)"]] = 3},
				},
				[3270] = {
					"yellow",
					{[L["haste rating"]] = 8},
				},
				[3271] = {
					"orange",
					{[L["haste rating"]] = 4, [L["spell power"]] = 5},
				},
				[3272] = {
					"green",
					{[L["haste rating"]] = 4, [L["stamina"]] = 6},
				},
				[3274] = {
					"meta",
					{[L["defense rating"]] = 12, [L["block value (percent)"]] = 5},
				},
				[3275] = {
					"meta",
					{[L["spell power"]] = 14, [L["intellect (percent)"]] = 2},
				},
				[3280] = {
					"purple",
					{[L["dodge rating"]] = 4, [L["stamina"]] = 6},
				},
			},
			[4] = {
				[2948] = {
					"prismatic",
					{[L["all resistances"]] = 4},
				},
				[3115] = {
					"red",
					{[L["strength"]] = 10},
				},
				[3116] = {
					"red",
					{[L["agility"]] = 10},
				},
				[3117] = {
					"red",
					{[L["spell power"]] = 12},
				},
				[3118] = {
					"red",
					{[L["spell power"]] = 12},
				},
				[3119] = {
					"red",
					{[L["attack power"]] = 20},
				},
				[3120] = {
					"red",
					{[L["dodge rating"]] = 10},
				},
				[3121] = {
					"red",
					{[L["parry rating"]] = 10},
				},
				[3122] = {
					"blue",
					{[L["stamina"]] = 15},
				},
				[3123] = {
					"blue",
					{[L["spirit"]] = 10},
				},
				[3124] = {
					"blue",
					{[L["mp5"]] = 5},
				},
				[3125] = {
					"blue",
					{[L["spell penetration"]] = 13},
				},
				[3126] = {
					"yellow",
					{[L["intellect"]] = 10},
				},
				[3127] = {
					"yellow",
					{[L["critical strike rating"]] = 10},
				},
				[3128] = {
					"yellow",
					{[L["hit rating"]] = 10},
				},
				[3129] = {
					"yellow",
					{[L["critical strike rating"]] = 10},
				},
				[3130] = {
					"yellow",
					{[L["defense rating"]] = 10},
				},
				[3131] = {
					"yellow",
					{[L["resilience rating"]] = 10},
				},
				[3132] = {
					"yellow",
					{[L["hit rating"]] = 10},
				},
				[3133] = {
					"purple",
					{[L["strength"]] = 5, [L["stamina"]] = 7},
				},
				[3134] = {
					"purple",
					{[L["agility"]] = 5, [L["stamina"]] = 7},
				},
				[3135] = {
					"purple",
					{[L["attack power"]] = 10, [L["stamina"]] = 7},
				},
				[3136] = {
					"purple",
					{[L["attack power"]] = 10, [L["mp5"]] = 3},
				},
				[3137] = {
					"purple",
					{[L["spell power"]] = 6, [L["stamina"]] = 7},
				},
				[3138] = {
					"purple",
					{[L["spell power"]] = 6, [L["mp5"]] = 3},
				},
				[3139] = {
					"orange",
					{[L["critical strike rating"]] = 5, [L["strength"]] = 5},
				},
				[3140] = {
					"orange",
					{[L["critical strike rating"]] = 5, [L["spell power"]] = 6},
				},
				[3141] = {
					"orange",
					{[L["spell power"]] = 6, [L["intellect"]] = 5},
				},
				[3142] = {
					"orange",
					{[L["hit rating"]] = 5, [L["agility"]] = 5},
				},
				[3143] = {
					"orange",
					{[L["hit rating"]] = 5, [L["spell power"]] = 6},
				},
				[3144] = {
					"orange",
					{[L["critical strike rating"]] = 5, [L["attack power"]] = 10},
				},
				[3145] = {
					"green",
					{[L["defense rating"]] = 5, [L["stamina"]] = 7},
				},
				[3146] = {
					"green",
					{[L["critical strike rating"]] = 5, [L["spell penetration"]] = 6},
				},
				[3147] = {
					"green",
					{[L["intellect"]] = 5, [L["mp5"]] = 3},
				},
				[3148] = {
					"green",
					{[L["critical strike rating"]] = 5, [L["stamina"]] = 7},
				},
				[3284] = {
					"green",
					{[L["resilience rating"]] = 5, [L["stamina"]] = 7},
				},
				[3285] = {
					"green",
					{[L["haste rating"]] = 5, [L["stamina"]] = 7},
				},
				[3286] = {
					"orange",
					{[L["haste rating"]] = 5, [L["spell power"]] = 6},
				},
				[3287] = {
					"yellow",
					{[L["haste rating"]] = 10},
				},
				[3318] = {
					"purple",
					{[L["spell power"]] = 6, [L["spirit"]] = 5},
				},
			},
			[5] = {
				[3371] = {
					"red",
					{[L["strength"]] = 12},
				},
				[3374] = {
					"red",
					{[L["agility"]] = 12},
				},
				[3375] = {
					"red",
					{[L["attack power"]] = 24},
				},
				[3376] = {
					"red",
					{[L["dodge rating"]] = 12},
				},
				[3377] = {
					"red",
					{[L["parry rating"]] = 12},
				},
				[3378] = {
					"red",
					{[L["armor penetration rating"]] = 12},
				},
				[3379] = {
					"red",
					{[L["expertise rating"]] = 12},
				},
				[3380] = {
					"red",
					{[L["spell power"]] = 14},
				},
				[3381] = {
					"yellow",
					{[L["intellect"]] = 12},
				},
				[3382] = {
					"yellow",
					{[L["critical strike rating"]] = 12},
				},
				[3383] = {
					"yellow",
					{[L["hit rating"]] = 12},
				},
				[3384] = {
					"yellow",
					{[L["defense rating"]] = 12},
				},
				[3385] = {
					"yellow",
					{[L["resilience rating"]] = 12},
				},
				[3386] = {
					"yellow",
					{[L["haste rating"]] = 12},
				},
				[3387] = {
					"blue",
					{[L["stamina"]] = 18},
				},
				[3388] = {
					"blue",
					{[L["spirit"]] = 12},
				},
				[3389] = {
					"blue",
					{[L["mp5"]] = 6},
				},
				[3390] = {
					"blue",
					{[L["spell penetration"]] = 15},
				},
				[3391] = {
					"purple",
					{[L["armor penetration rating"]] = 6, [L["stamina"]] = 9},
				},
				[3392] = {
					"purple",
					{[L["strength"]] = 6, [L["stamina"]] = 9},
				},
				[3393] = {
					"purple",
					{[L["agility"]] = 6, [L["stamina"]] = 9},
				},
				[3394] = {
					"purple",
					{[L["spell power"]] = 7, [L["stamina"]] = 9},
				},
				[3395] = {
					"purple",
					{[L["attack power"]] = 12, [L["stamina"]] = 9},
				},
				[3396] = {
					"purple",
					{[L["dodge rating"]] = 6, [L["stamina"]] = 9},
				},
				[3397] = {
					"purple",
					{[L["parry rating"]] = 6, [L["stamina"]] = 9},
				},
				[3398] = {
					"purple",
					{[L["expertise rating"]] = 6, [L["stamina"]] = 9},
				},
				[3399] = {
					"purple",
					{[L["spell power"]] = 7, [L["spirit"]] = 6},
				},
				[3400] = {
					"purple",
					{[L["agility"]] = 6, [L["mp5"]] = 3},
				},
				[3401] = {
					"purple",
					{[L["spell power"]] = 7, [L["mp5"]] = 3},
				},
				[3402] = {
					"purple",
					{[L["attack power"]] = 12, [L["mp5"]] = 3},
				},
				[3403] = {
					"purple",
					{[L["spell power"]] = 7, [L["spell penetration"]] = 8},
				},
				[3404] = {
					"orange",
					{[L["spell power"]] = 7, [L["intellect"]] = 6},
				},
				[3405] = {
					"orange",
					{[L["strength"]] = 6, [L["critical strike rating"]] = 6},
				},
				[3406] = {
					"orange",
					{[L["agility"]] = 6, [L["hit rating"]] = 6},
				},
				[3407] = {
					"orange",
					{[L["strength"]] = 6, [L["defense rating"]] = 6},
				},
				[3408] = {
					"orange",
					{[L["strength"]] = 6, [L["resilience rating"]] = 6},
				},
				[3409] = {
					"orange",
					{[L["strength"]] = 6, [L["haste rating"]] = 6},
				},
				[3410] = {
					"orange",
					{[L["agility"]] = 6, [L["critical strike rating"]] = 6},
				},
				[3411] = {
					"orange",
					{[L["strength"]] = 6, [L["hit rating"]] = 6},
				},
				[3412] = {
					"orange",
					{[L["agility"]] = 6, [L["resilience rating"]] = 6},
				},
				[3413] = {
					"orange",
					{[L["agility"]] = 6, [L["haste rating"]] = 6},
				},
				[3414] = {
					"orange",
					{[L["spell power"]] = 7, [L["critical strike rating"]] = 6},
				},
				[3415] = {
					"orange",
					{[L["spell power"]] = 7, [L["hit rating"]] = 6},
				},
				[3416] = {
					"orange",
					{[L["spell power"]] = 7, [L["resilience rating"]] = 6},
				},
				[3417] = {
					"orange",
					{[L["spell power"]] = 7, [L["haste rating"]] = 6},
				},
				[3418] = {
					"orange",
					{[L["dodge rating"]] = 6, [L["defense rating"]] = 6},
				},
				[3419] = {
					"orange",
					{[L["parry rating"]] = 6, [L["defense rating"]] = 6},
				},
				[3420] = {
					"orange",
					{[L["expertise rating"]] = 6, [L["hit rating"]] = 6},
				},
				[3421] = {
					"orange",
					{[L["expertise rating"]] = 6, [L["defense rating"]] = 6},
				},
				[3422] = {
					"orange",
					{[L["attack power"]] = 12, [L["critical strike rating"]] = 6},
				},
				[3423] = {
					"orange",
					{[L["attack power"]] = 12, [L["hit rating"]] = 6},
				},
				[3424] = {
					"orange",
					{[L["attack power"]] = 12, [L["resilience rating"]] = 6},
				},
				[3426] = {
					"orange",
					{[L["attack power"]] = 12, [L["haste rating"]] = 6},
				},
				[3427] = {
					"green",
					{[L["intellect"]] = 6, [L["stamina"]] = 9},
				},
				[3428] = {
					"green",
					{[L["critical strike rating"]] = 6, [L["stamina"]] = 9},
				},
				[3429] = {
					"green",
					{[L["hit rating"]] = 6, [L["stamina"]] = 9},
				},
				[3430] = {
					"green",
					{[L["defense rating"]] = 6, [L["stamina"]] = 9},
				},
				[3431] = {
					"green",
					{[L["resilience rating"]] = 6, [L["stamina"]] = 9},
				},
				[3432] = {
					"green",
					{[L["haste rating"]] = 6, [L["stamina"]] = 9},
				},
				[3433] = {
					"green",
					{[L["intellect"]] = 6, [L["spirit"]] = 6},
				},
				[3434] = {
					"green",
					{[L["critical strike rating"]] = 6, [L["spirit"]] = 6},
				},
				[3435] = {
					"green",
					{[L["hit rating"]] = 6, [L["spirit"]] = 6},
				},
				[3436] = {
					"green",
					{[L["resilience rating"]] = 6, [L["spirit"]] = 6},
				},
				[3437] = {
					"green",
					{[L["haste rating"]] = 6, [L["spirit"]] = 6},
				},
				[3438] = {
					"green",
					{[L["intellect"]] = 6, [L["mp5"]] = 3},
				},
				[3439] = {
					"green",
					{[L["critical strike rating"]] = 6, [L["mp5"]] = 3},
				},
				[3440] = {
					"green",
					{[L["hit rating"]] = 6, [L["mp5"]] = 3},
				},
				[3441] = {
					"green",
					{[L["resilience rating"]] = 6, [L["mp5"]] = 3},
				},
				[3442] = {
					"green",
					{[L["haste rating"]] = 6, [L["mp5"]] = 3},
				},
				[3443] = {
					"green",
					{[L["critical strike rating"]] = 6, [L["spell penetration"]] = 8},
				},
				[3444] = {
					"green",
					{[L["hit rating"]] = 6, [L["spell penetration"]] = 8},
				},
				[3445] = {
					"green",
					{[L["haste rating"]] = 6, [L["spell penetration"]] = 8},
				},
			},
			[6] = {
				[3446] = {
					"red",
					{[L["strength"]] = 16},
				},
				[3447] = {
					"red",
					{[L["agility"]] = 16},
				},
				[3448] = {
					"red",
					{[L["spell power"]] = 19},
				},
				[3449] = {
					"red",
					{[L["attack power"]] = 32},
				},
				[3450] = {
					"red",
					{[L["dodge rating"]] = 16},
				},
				[3451] = {
					"red",
					{[L["parry rating"]] = 16},
				},
				[3452] = {
					"red",
					{[L["armor penetration rating"]] = 16},
				},
				[3453] = {
					"red",
					{[L["expertise rating"]] = 16},
				},
				[3454] = {
					"blue",
					{[L["stamina"]] = 24},
				},
				[3455] = {
					"blue",
					{[L["spirit"]] = 16},
				},
				[3456] = {
					"blue",
					{[L["mp5"]] = 8},
				},
				[3457] = {
					"blue",
					{[L["spell penetration"]] = 20},
				},
				[3458] = {
					"yellow",
					{[L["intellect"]] = 16},
				},
				[3459] = {
					"yellow",
					{[L["critical strike rating"]] = 16},
				},
				[3460] = {
					"yellow",
					{[L["hit rating"]] = 16},
				},
				[3461] = {
					"yellow",
					{[L["defense rating"]] = 16},
				},
				[3462] = {
					"yellow",
					{[L["resilience rating"]] = 16},
				},
				[3463] = {
					"yellow",
					{[L["haste rating"]] = 16},
				},
				[3464] = {
					"purple",
					{[L["strength"]] = 8, [L["stamina"]] = 12},
				},
				[3465] = {
					"purple",
					{[L["agility"]] = 8, [L["stamina"]] = 12},
				},
				[3466] = {
					"purple",
					{[L["spell power"]] = 9, [L["stamina"]] = 12},
				},
				[3467] = {
					"purple",
					{[L["attack power"]] = 16, [L["stamina"]] = 12},
				},
				[3468] = {
					"purple",
					{[L["dodge rating"]] = 8, [L["stamina"]] = 12},
				},
				[3469] = {
					"purple",
					{[L["parry rating"]] = 8, [L["stamina"]] = 12},
				},
				[3470] = {
					"purple",
					{[L["armor penetration rating"]] = 8, [L["stamina"]] = 12},
				},
				[3471] = {
					"purple",
					{[L["expertise rating"]] = 8, [L["stamina"]] = 12},
				},
				[3472] = {
					"purple",
					{[L["spell power"]] = 9, [L["spirit"]] = 8},
				},
				[3473] = {
					"purple",
					{[L["spell power"]] = 9, [L["mp5"]] = 4},
				},
				[3474] = {
					"purple",
					{[L["agility"]] = 8, [L["mp5"]] = 4},
				},
				[3475] = {
					"purple",
					{[L["attack power"]] = 16, [L["mp5"]] = 4},
				},
				[3476] = {
					"purple",
					{[L["spell power"]] = 9, [L["spell penetration"]] = 10},
				},
				[3477] = {
					"orange",
					{[L["strength"]] = 8, [L["critical strike rating"]] = 8},
				},
				[3478] = {
					"orange",
					{[L["strength"]] = 8, [L["hit rating"]] = 8},
				},
				[3479] = {
					"orange",
					{[L["strength"]] = 8, [L["defense rating"]] = 8},
				},
				[3480] = {
					"orange",
					{[L["strength"]] = 8, [L["resilience rating"]] = 8},
				},
				[3481] = {
					"orange",
					{[L["strength"]] = 8, [L["haste rating"]] = 8},
				},
				[3482] = {
					"orange",
					{[L["agility"]] = 8, [L["critical strike rating"]] = 8},
				},
				[3483] = {
					"orange",
					{[L["agility"]] = 8, [L["hit rating"]] = 8},
				},
				[3484] = {
					"orange",
					{[L["agility"]] = 8, [L["resilience rating"]] = 8},
				},
				[3485] = {
					"orange",
					{[L["agility"]] = 8, [L["haste rating"]] = 8},
				},
				[3486] = {
					"orange",
					{[L["spell power"]] = 9, [L["intellect"]] = 8},
				},
				[3487] = {
					"orange",
					{[L["spell power"]] = 9, [L["critical strike rating"]] = 8},
				},
				[3488] = {
					"orange",
					{[L["spell power"]] = 9, [L["hit rating"]] = 8},
				},
				[3489] = {
					"orange",
					{[L["spell power"]] = 9, [L["resilience rating"]] = 8},
				},
				[3490] = {
					"orange",
					{[L["spell power"]] = 9, [L["haste rating"]] = 8},
				},
				[3491] = {
					"orange",
					{[L["attack power"]] = 16, [L["critical strike rating"]] = 8},
				},
				[3492] = {
					"orange",
					{[L["attack power"]] = 16, [L["hit rating"]] = 8},
				},
				[3493] = {
					"orange",
					{[L["attack power"]] = 16, [L["resilience rating"]] = 8},
				},
				[3494] = {
					"orange",
					{[L["attack power"]] = 16, [L["haste rating"]] = 8},
				},
				[3495] = {
					"orange",
					{[L["dodge rating"]] = 8, [L["defense rating"]] = 8},
				},
				[3496] = {
					"orange",
					{[L["parry rating"]] = 8, [L["defense rating"]] = 8},
				},
				[3497] = {
					"orange",
					{[L["expertise rating"]] = 8, [L["hit rating"]] = 8},
				},
				[3498] = {
					"orange",
					{[L["expertise rating"]] = 8, [L["defense rating"]] = 8},
				},
				[3499] = {
					"green",
					{[L["intellect"]] = 8, [L["stamina"]] = 12},
				},
				[3500] = {
					"green",
					{[L["critical strike rating"]] = 8, [L["stamina"]] = 12},
				},
				[3501] = {
					"green",
					{[L["hit rating"]] = 8, [L["stamina"]] = 12},
				},
				[3502] = {
					"green",
					{[L["defense rating"]] = 8, [L["stamina"]] = 12},
				},
				[3503] = {
					"green",
					{[L["resilience rating"]] = 8, [L["stamina"]] = 12},
				},
				[3504] = {
					"green",
					{[L["haste rating"]] = 8, [L["stamina"]] = 12},
				},
				[3505] = {
					"green",
					{[L["intellect"]] = 8, [L["spirit"]] = 8},
				},
				[3506] = {
					"green",
					{[L["critical strike rating"]] = 8, [L["spirit"]] = 8},
				},
				[3507] = {
					"green",
					{[L["hit rating"]] = 8, [L["spirit"]] = 8},
				},
				[3508] = {
					"green",
					{[L["resilience rating"]] = 8, [L["spirit"]] = 8},
				},
				[3509] = {
					"green",
					{[L["haste rating"]] = 8, [L["spirit"]] = 8},
				},
				[3510] = {
					"green",
					{[L["intellect"]] = 8, [L["mp5"]] = 4},
				},
				[3511] = {
					"green",
					{[L["critical strike rating"]] = 8, [L["mp5"]] = 4},
				},
				[3512] = {
					"green",
					{[L["hit rating"]] = 8, [L["mp5"]] = 4},
				},
				[3513] = {
					"green",
					{[L["resilience rating"]] = 8, [L["mp5"]] = 4},
				},
				[3514] = {
					"green",
					{[L["haste rating"]] = 8, [L["mp5"]] = 4},
				},
				[3515] = {
					"green",
					{[L["critical strike rating"]] = 8, [L["spell penetration"]] = 10},
				},
				[3516] = {
					"green",
					{[L["hit rating"]] = 8, [L["spell penetration"]] = 10},
				},
				[3517] = {
					"green",
					{[L["haste rating"]] = 8, [L["spell penetration"]] = 10},
				},
				[3621] = {
					"meta",
					{[L["critical strike rating"]] = 21, [L["critical damage (percent)"]] = 3},
				},
				[3622] = {
					"meta",
					{[L["critical strike rating"]] = 25, [L["spell reflect (percent)"]] = 1},
				},
				[3623] = {
					"meta",
					{[L["spell power"]] = 25, [L["intellect (percent)"]] = 2},
				},
				[3624] = {
					"meta",
					{[L["critical strike rating"]] = 21, [L["snare/root duration reduction (percent)"]] = 10},
				},
				[3625] = {
					"meta",
					{[L["attack power"]] = 42, [L["minor run speed"]] = 1},
				},
				[3626] = {
					"meta",
					{[L["spell power"]] = 25, [L["threat reduction (percent)"]] = 2},
				},
				[3627] = {
					"meta",
					{[L["intellect"]] = 21, [L["chance to restore mana on spellcast"]] = 1},
				},
				[3628] = {
					"meta",
					{[L["agility"]] = 21, [L["critical damage (percent)"]] = 3},
				},
				[3631] = {
					"meta",
					{[L["defense rating"]] = 21, [L["block value (percent)"]] = 5},
				},
				[3632] = {
					"meta",
					{[L["spell power"]] = 25, [L["minor run speed"]] = 1},
				},
				[3633] = {
					"meta",
					{[L["mp5"]] = 11, [L["critical healing (percent)"]] = 3},
				},
				[3634] = {
					"meta",
					{[L["stamina"]] = 32, [L["spell damage taken reduction (percent)"]] = 2},
				},
				[3635] = {
					"meta",
					{[L["spell power"]] = 25, [L["silence duration reduction (percent)"]] = 10},
				},
				[3636] = {
					"meta",
					{[L["critical strike rating"]] = 21, [L["fear duration reduction (percent)"]] = 10},
				},
				[3637] = {
					"meta",
					{[L["stamina"]] = 32, [L["armor from items (percent)"]] = 2},
				},
				[3638] = {
					"meta",
					{[L["attack power"]] = 42, [L["stun duration reduction (percent)"]] = 10},
				},
				[3639] = {
					"meta",
					{[L["spell power"]] = 25, [L["stun duration reduction (percent)"]] = 10},
				},
				[3640] = {
					"meta",
					{[L["attack power"]] = 42, [L["sometimes heal on your crits"]] = 1},
				},
				[3641] = {
					"meta",
					{[L["critical strike rating"]] = 21, [L["mana (percent)"]] = 2},
				},
				[3642] = {
					"meta",
					{[L["stamina"]] = 32, [L["stun duration reduction (percent)"]] = 10},
				},
				[3643] = {
					"meta",
					{[L["chance to increase physical haste"]] = 1},
				},
			},
			[7] = {
				[3518] = {
					"red",
					{[L["strength"]] = 20},
				},
				[3519] = {
					"red",
					{[L["agility"]] = 20},
				},
				[3520] = {
					"red",
					{[L["spell power"]] = 23},
				},
				[3521] = {
					"red",
					{[L["attack power"]] = 40},
				},
				[3522] = {
					"red",
					{[L["dodge rating"]] = 20},
				},
				[3523] = {
					"red",
					{[L["parry rating"]] = 20},
				},
				[3524] = {
					"red",
					{[L["expertise rating"]] = 20},
				},
				[3525] = {
					"red",
					{[L["armor penetration rating"]] = 20},
				},
				[3526] = {
					"yellow",
					{[L["intellect"]] = 20},
				},
				[3527] = {
					"yellow",
					{[L["critical strike rating"]] = 20},
				},
				[3528] = {
					"yellow",
					{[L["hit rating"]] = 20},
				},
				[3529] = {
					"yellow",
					{[L["defense rating"]] = 20},
				},
				[3530] = {
					"yellow",
					{[L["resilience rating"]] = 20},
				},
				[3531] = {
					"yellow",
					{[L["haste rating"]] = 20},
				},
				[3532] = {
					"blue",
					{[L["stamina"]] = 30},
				},
				[3533] = {
					"blue",
					{[L["spirit"]] = 20},
				},
				[3534] = {
					"blue",
					{[L["mp5"]] = 10},
				},
				[3535] = {
					"blue",
					{[L["spell penetration"]] = 25},
				},
				[3536] = {
					"purple",
					{[L["strength"]] = 10, [L["stamina"]] = 15},
				},
				[3537] = {
					"purple",
					{[L["agility"]] = 10, [L["stamina"]] = 15},
				},
				[3538] = {
					"purple",
					{[L["spell power"]] = 12, [L["stamina"]] = 15},
				},
				[3539] = {
					"purple",
					{[L["attack power"]] = 20, [L["stamina"]] = 15},
				},
				[3540] = {
					"purple",
					{[L["dodge rating"]] = 10, [L["stamina"]] = 15},
				},
				[3541] = {
					"purple",
					{[L["parry rating"]] = 10, [L["stamina"]] = 15},
				},
				[3542] = {
					"purple",
					{[L["expertise rating"]] = 10, [L["stamina"]] = 15},
				},
				[3543] = {
					"purple",
					{[L["armor penetration rating"]] = 10, [L["stamina"]] = 15},
				},
				[3544] = {
					"purple",
					{[L["agility"]] = 10, [L["mp5"]] = 5},
				},
				[3545] = {
					"purple",
					{[L["spell power"]] = 12, [L["spirit"]] = 10},
				},
				[3546] = {
					"purple",
					{[L["spell power"]] = 12, [L["mp5"]] = 5},
				},
				[3547] = {
					"purple",
					{[L["attack power"]] = 20, [L["mp5"]] = 5},
				},
				[3548] = {
					"purple",
					{[L["spell power"]] = 12, [L["spell penetration"]] = 13},
				},
				[3549] = {
					"orange",
					{[L["strength"]] = 10, [L["critical strike rating"]] = 10},
				},
				[3550] = {
					"orange",
					{[L["strength"]] = 10, [L["hit rating"]] = 10},
				},
				[3551] = {
					"orange",
					{[L["strength"]] = 10, [L["defense rating"]] = 10},
				},
				[3552] = {
					"orange",
					{[L["strength"]] = 10, [L["resilience rating"]] = 10},
				},
				[3553] = {
					"orange",
					{[L["strength"]] = 10, [L["haste rating"]] = 10},
				},
				[3554] = {
					"orange",
					{[L["agility"]] = 10, [L["critical strike rating"]] = 10},
				},
				[3555] = {
					"orange",
					{[L["agility"]] = 10, [L["hit rating"]] = 10},
				},
				[3556] = {
					"orange",
					{[L["agility"]] = 10, [L["resilience rating"]] = 10},
				},
				[3557] = {
					"orange",
					{[L["agility"]] = 10, [L["haste rating"]] = 10},
				},
				[3558] = {
					"orange",
					{[L["spell power"]] = 12, [L["intellect"]] = 10},
				},
				[3559] = {
					"orange",
					{[L["spell power"]] = 12, [L["critical strike rating"]] = 10},
				},
				[3560] = {
					"orange",
					{[L["spell power"]] = 12, [L["hit rating"]] = 10},
				},
				[3561] = {
					"orange",
					{[L["spell power"]] = 12, [L["resilience rating"]] = 10},
				},
				[3563] = {
					"orange",
					{[L["spell power"]] = 12, [L["haste rating"]] = 10},
				},
				[3564] = {
					"orange",
					{[L["attack power"]] = 20, [L["critical strike rating"]] = 10},
				},
				[3565] = {
					"orange",
					{[L["attack power"]] = 20, [L["hit rating"]] = 10},
				},
				[3566] = {
					"orange",
					{[L["attack power"]] = 20, [L["resilience rating"]] = 10},
				},
				[3567] = {
					"orange",
					{[L["attack power"]] = 20, [L["haste rating"]] = 10},
				},
				[3568] = {
					"orange",
					{[L["dodge rating"]] = 10, [L["defense rating"]] = 10},
				},
				[3569] = {
					"orange",
					{[L["parry rating"]] = 10, [L["defense rating"]] = 10},
				},
				[3570] = {
					"orange",
					{[L["expertise rating"]] = 10, [L["hit rating"]] = 10},
				},
				[3571] = {
					"orange",
					{[L["expertise rating"]] = 10, [L["defense rating"]] = 10},
				},
				[3572] = {
					"green",
					{[L["intellect"]] = 10, [L["stamina"]] = 15},
				},
				[3573] = {
					"green",
					{[L["critical strike rating"]] = 10, [L["stamina"]] = 15},
				},
				[3574] = {
					"green",
					{[L["hit rating"]] = 10, [L["stamina"]] = 15},
				},
				[3575] = {
					"green",
					{[L["defense rating"]] = 10, [L["stamina"]] = 15},
				},
				[3576] = {
					"green",
					{[L["resilience rating"]] = 10, [L["stamina"]] = 15},
				},
				[3577] = {
					"green",
					{[L["haste rating"]] = 10, [L["stamina"]] = 15},
				},
				[3578] = {
					"green",
					{[L["intellect"]] = 10, [L["spirit"]] = 10},
				},
				[3579] = {
					"green",
					{[L["critical strike rating"]] = 10, [L["spirit"]] = 10},
				},
				[3580] = {
					"green",
					{[L["hit rating"]] = 10, [L["spirit"]] = 10},
				},
				[3581] = {
					"green",
					{[L["resilience rating"]] = 10, [L["spirit"]] = 10},
				},
				[3582] = {
					"green",
					{[L["haste rating"]] = 10, [L["spirit"]] = 10},
				},
				[3583] = {
					"green",
					{[L["intellect"]] = 10, [L["mp5"]] = 5},
				},
				[3584] = {
					"green",
					{[L["critical strike rating"]] = 10, [L["mp5"]] = 5},
				},
				[3585] = {
					"green",
					{[L["hit rating"]] = 10, [L["mp5"]] = 5},
				},
				[3586] = {
					"green",
					{[L["resilience rating"]] = 10, [L["mp5"]] = 5},
				},
				[3587] = {
					"green",
					{[L["haste rating"]] = 10, [L["mp5"]] = 5},
				},
				[3588] = {
					"green",
					{[L["critical strike rating"]] = 10, [L["spell penetration"]] = 13},
				},
				[3589] = {
					"green",
					{[L["hit rating"]] = 10, [L["spell penetration"]] = 13},
				},
				[3590] = {
					"green",
					{[L["haste rating"]] = 10, [L["spell penetration"]] = 13},
				},
			},
		},
		["Unique-Equipped"] = {
			[5] = {
				[3749] = {
					"prismatic",
					{[L["all stats"]] = 4},
				},
			},
			[6] = {
				[3750] = {
					"prismatic",
					{[L["all stats"]] = 6},
				},
			},
			[7] = {
				[3879] = {
					"prismatic",
					{[L["all stats"]] = 10},
				},
			},
		},
		["Jewelcrafter-Only"] = {
			[4] = {
				[3208] = {
					"red",
					{[L["attack power"]] = 24},
				},
				[3210] = {
					"red",
					{[L["spell power"]] = 14},
				},
				[3211] = {
					"red",
					{[L["spell power"]] = 14},
				},
				[3212] = {
					"blue",
					{[L["stamina"]] = 18},
				},
				[3217] = {
					"yellow",
					{[L["critical strike rating"]] = 12},
				},
				[3220] = {
					"yellow",
					{[L["critical strike rating"]] = 12},
				},
				[3221] = {
					"yellow",
					{[L["defense rating"]] = 12},
				},
			},
			[7] = {
				[3292] = {
					"red",
					{[L["attack power"]] = 68},
				},
				[3293] = {
					"blue",
					{[L["stamina"]] = 51},
				},
				[3732] = {
					"red",
					{[L["strength"]] = 34},
				},
				[3733] = {
					"red",
					{[L["agility"]] = 34},
				},
				[3734] = {
					"red",
					{[L["spell power"]] = 39},
				},
				[3735] = {
					"blue",
					{[L["spirit"]] = 34},
				},
				[3736] = {
					"blue",
					{[L["mp5"]] = 17},
				},
				[3737] = {
					"yellow",
					{[L["intellect"]] = 34},
				},
				[3738] = {
					"yellow",
					{[L["critical strike rating"]] = 34},
				},
				[3739] = {
					"yellow",
					{[L["haste rating"]] = 34},
				},
				[3740] = {
					"red",
					{[L["dodge rating"]] = 34},
				},
				[3741] = {
					"red",
					{[L["parry rating"]] = 34},
				},
				[3742] = {
					"yellow",
					{[L["hit rating"]] = 34},
				},
				[3743] = {
					"yellow",
					{[L["defense rating"]] = 34},
				},
				[3744] = {
					"yellow",
					{[L["resilience rating"]] = 34},
				},
				[3745] = {
					"red",
					{[L["armor penetration rating"]] = 34},
				},
				[3746] = {
					"red",
					{[L["expertise rating"]] = 34},
				},
				[3747] = {
					"blue",
					{[L["spell penetration"]] = 43},
				},
			},
		},
	},
	["Procced"] = {
		["Normal"] = {
			[5] = {
				[3644] = {
					"red",
					{[L["agility"]] = 14},
				},
				[3646] = {
					"red",
					{[L["dodge rating"]] = 14},
				},
				[3647] = {
					"red",
					{[L["expertise rating"]] = 14},
				},
				[3648] = {
					"red",
					{[L["parry rating"]] = 14},
				},
				[3649] = {
					"red",
					{[L["strength"]] = 14},
				},
				[3650] = {
					"red",
					{[L["spell power"]] = 16},
				},
				[3651] = {
					"red",
					{[L["attack power"]] = 28},
				},
				[3652] = {
					"red",
					{[L["armor penetration rating"]] = 14},
				},
				[3653] = {
					"blue",
					{[L["spirit"]] = 14},
				},
				[3654] = {
					"blue",
					{[L["mp5"]] = 7},
				},
				[3655] = {
					"blue",
					{[L["stamina"]] = 21},
				},
				[3656] = {
					"blue",
					{[L["spell penetration"]] = 18},
				},
				[3657] = {
					"yellow",
					{[L["critical strike rating"]] = 14},
				},
				[3658] = {
					"yellow",
					{[L["defense rating"]] = 14},
				},
				[3659] = {
					"yellow",
					{[L["haste rating"]] = 14},
				},
				[3660] = {
					"yellow",
					{[L["hit rating"]] = 14},
				},
				[3661] = {
					"yellow",
					{[L["intellect"]] = 14},
				},
				[3662] = {
					"yellow",
					{[L["resilience rating"]] = 14},
				},
				[3663] = {
					"purple",
					{[L["attack power"]] = 14, [L["mp5"]] = 4},
				},
				[3664] = {
					"purple",
					{[L["attack power"]] = 14, [L["stamina"]] = 11},
				},
				[3665] = {
					"purple",
					{[L["armor penetration rating"]] = 7, [L["stamina"]] = 11},
				},
				[3666] = {
					"purple",
					{[L["agility"]] = 7, [L["mp5"]] = 4},
				},
				[3667] = {
					"purple",
					{[L["agility"]] = 7, [L["stamina"]] = 11},
				},
				[3668] = {
					"purple",
					{[L["dodge rating"]] = 7, [L["stamina"]] = 11},
				},
				[3669] = {
					"purple",
					{[L["expertise rating"]] = 7, [L["stamina"]] = 11},
				},
				[3670] = {
					"purple",
					{[L["parry rating"]] = 7, [L["stamina"]] = 11},
				},
				[3671] = {
					"purple",
					{[L["strength"]] = 7, [L["stamina"]] = 11},
				},
				[3672] = {
					"purple",
					{[L["spell power"]] = 8, [L["mp5"]] = 4},
				},
				[3673] = {
					"purple",
					{[L["spell power"]] = 8, [L["spirit"]] = 7},
				},
				[3674] = {
					"purple",
					{[L["spell power"]] = 8, [L["spell penetration"]] = 9},
				},
				[3675] = {
					"purple",
					{[L["spell power"]] = 8, [L["stamina"]] = 11},
				},
				[3677] = {
					"orange",
					{[L["agility"]] = 7, [L["haste rating"]] = 7},
				},
				[3678] = {
					"orange",
					{[L["attack power"]] = 14, [L["haste rating"]] = 7},
				},
				[3679] = {
					"orange",
					{[L["attack power"]] = 14, [L["hit rating"]] = 7},
				},
				[3680] = {
					"orange",
					{[L["attack power"]] = 14, [L["resilience rating"]] = 7},
				},
				[3681] = {
					"orange",
					{[L["strength"]] = 7, [L["critical strike rating"]] = 7},
				},
				[3682] = {
					"orange",
					{[L["strength"]] = 7, [L["hit rating"]] = 7},
				},
				[3683] = {
					"orange",
					{[L["strength"]] = 7, [L["defense rating"]] = 7},
				},
				[3684] = {
					"orange",
					{[L["strength"]] = 7, [L["resilience rating"]] = 7},
				},
				[3685] = {
					"orange",
					{[L["strength"]] = 7, [L["haste rating"]] = 7},
				},
				[3686] = {
					"orange",
					{[L["agility"]] = 7, [L["critical strike rating"]] = 7},
				},
				[3687] = {
					"orange",
					{[L["agility"]] = 7, [L["hit rating"]] = 7},
				},
				[3688] = {
					"orange",
					{[L["agility"]] = 7, [L["resilience rating"]] = 7},
				},
				[3689] = {
					"orange",
					{[L["spell power"]] = 8, [L["intellect"]] = 7},
				},
				[3690] = {
					"orange",
					{[L["spell power"]] = 8, [L["critical strike rating"]] = 7},
				},
				[3691] = {
					"orange",
					{[L["spell power"]] = 8, [L["hit rating"]] = 7},
				},
				[3692] = {
					"orange",
					{[L["spell power"]] = 8, [L["resilience rating"]] = 7},
				},
				[3693] = {
					"orange",
					{[L["spell power"]] = 8, [L["haste rating"]] = 7},
				},
				[3694] = {
					"orange",
					{[L["dodge rating"]] = 7, [L["defense rating"]] = 7},
				},
				[3695] = {
					"orange",
					{[L["parry rating"]] = 7, [L["defense rating"]] = 7},
				},
				[3696] = {
					"orange",
					{[L["expertise rating"]] = 7, [L["hit rating"]] = 7},
				},
				[3697] = {
					"orange",
					{[L["expertise rating"]] = 7, [L["defense rating"]] = 7},
				},
				[3698] = {
					"green",
					{[L["critical strike rating"]] = 7, [L["spirit"]] = 7},
				},
				[3699] = {
					"green",
					{[L["critical strike rating"]] = 7, [L["stamina"]] = 11},
				},
				[3700] = {
					"green",
					{[L["defense rating"]] = 7, [L["stamina"]] = 11},
				},
				[3701] = {
					"green",
					{[L["haste rating"]] = 7, [L["spirit"]] = 7},
				},
				[3702] = {
					"green",
					{[L["haste rating"]] = 7, [L["stamina"]] = 11},
				},
				[3703] = {
					"green",
					{[L["hit rating"]] = 7, [L["spirit"]] = 7},
				},
				[3704] = {
					"green",
					{[L["hit rating"]] = 7, [L["stamina"]] = 11},
				},
				[3705] = {
					"green",
					{[L["intellect"]] = 7, [L["spirit"]] = 7},
				},
				[3706] = {
					"green",
					{[L["intellect"]] = 7, [L["stamina"]] = 11},
				},
				[3707] = {
					"green",
					{[L["resilience rating"]] = 7, [L["spirit"]] = 7},
				},
				[3708] = {
					"green",
					{[L["resilience rating"]] = 7, [L["stamina"]] = 11},
				},
				[3709] = {
					"green",
					{[L["critical strike rating"]] = 7, [L["spell penetration"]] = 9},
				},
				[3710] = {
					"green",
					{[L["critical strike rating"]] = 7, [L["mp5"]] = 4},
				},
				[3711] = {
					"green",
					{[L["intellect"]] = 7, [L["mp5"]] = 4},
				},
				[3712] = {
					"green",
					{[L["hit rating"]] = 7, [L["mp5"]] = 4},
				},
				[3713] = {
					"green",
					{[L["resilience rating"]] = 7, [L["mp5"]] = 4},
				},
				[3714] = {
					"green",
					{[L["haste rating"]] = 7, [L["mp5"]] = 4},
				},
				[3715] = {
					"green",
					{[L["hit rating"]] = 7, [L["spell penetration"]] = 9},
				},
				[3716] = {
					"green",
					{[L["haste rating"]] = 7, [L["spell penetration"]] = 9},
				},
				[3767] = {
					"orange",
					{[L["attack power"]] = 14, [L["critical strike rating"]] = 7},
				},
			},
		},
	},
	["PVP-Vendor"] = {
		["Normal"] = {
			[4] = {
				[2912] = {
					"red",
					{[L["spell power"]] = 12},
				},
				[2913] = {
					"yellow",
					{[L["critical strike rating"]] = 10},
				},
				[2914] = {
					"yellow",
					{[L["critical strike rating"]] = 10},
				},
				[2916] = {
					"orange",
					{[L["critical strike rating"]] = 5, [L["spell power"]] = 6},
				},
				[2945] = {
					"red",
					{[L["attack power"]] = 20},
				},
				[2946] = {
					"orange",
					{[L["attack power"]] = 10, [L["critical strike rating"]] = 5},
				},
				[2949] = {
					"red",
					{[L["attack power"]] = 20},
				},
				[3335] = {
					"red",
					{[L["attack power"]] = 20},
				},
				[3336] = {
					"yellow",
					{[L["critical strike rating"]] = 10},
				},
				[3337] = {
					"orange",
					{[L["attack power"]] = 10, [L["critical strike rating"]] = 5},
				},
				[3338] = {
					"orange",
					{[L["spell power"]] = 6, [L["critical strike rating"]] = 5},
				},
				[3339] = {
					"red",
					{[L["spell power"]] = 12},
				},
				[3340] = {
					"yellow",
					{[L["critical strike rating"]] = 10},
				},
			},
			[6] = {
				[3798] = {
					"meta",
					{[L["attack power"]] = 34, [L["minor run speed"]] = 1},
				},
				[3799] = {
					"meta",
					{[L["spell power"]] = 20, [L["minor run speed"]] = 1},
				},
				[3800] = {
					"meta",
					{[L["critical strike rating"]] = 17, [L["fear duration reduction (percent)"]] = 10},
				},
				[3801] = {
					"meta",
					{[L["critical strike rating"]] = 17, [L["snare/root duration reduction (percent)"]] = 10},
				},
				[3802] = {
					"meta",
					{[L["spell power"]] = 20, [L["silence duration reduction (percent)"]] = 10},
				},
				[3803] = {
					"meta",
					{[L["attack power"]] = 34, [L["stun duration reduction (percent)"]] = 10},
				},
				[3804] = {
					"meta",
					{[L["stamina"]] = 26, [L["stun duration reduction (percent)"]] = 10},
				},
				[3805] = {
					"meta",
					{[L["spell power"]] = 20, [L["stun duration reduction (percent)"]] = 10},
				},
			},
		},
		["Unique-Equipped"] = {
			[3] = {
				[2896] = {
					"red",
					{[L["spell power"]] = 8},
				},
				[2898] = {
					"green",
					{[L["stamina"]] = 3, [L["critical strike rating"]] = 4},
				},
				[2899] = {
					"green",
					{[L["stamina"]] = 3, [L["critical strike rating"]] = 4},
				},
				[2921] = {
					"green",
					{[L["stamina"]] = 3, [L["critical strike rating"]] = 4},
				},
				[2923] = {
					"green",
					{[L["stamina"]] = 3, [L["critical strike rating"]] = 4},
				},
				[2924] = {
					"red",
					{[L["spell power"]] = 8},
				},
				[2943] = {
					"red",
					{[L["attack power"]] = 14},
				},
				[2944] = {
					"red",
					{[L["attack power"]] = 14},
				},
				[2969] = {
					"meta",
					{[L["attack power"]] = 20, [L["minor run speed"]] = 1},
				},
				[2970] = {
					"meta",
					{[L["spell power"]] = 12, [L["minor run speed"]] = 1},
				},
				[3065] = {
					"red",
					{[L["strength"]] = 8},
				},
				[3103] = {
					"red",
					{[L["strength"]] = 8},
				},
			},
			[4] = {
				[2891] = {
					"yellow",
					{[L["resilience rating"]] = 10},
				},
			},
			[7] = {
				[3792] = {
					"yellow",
					{[L["resilience rating"]] = 20},
				},
			},
		},
	},
	["Drop"] = {
		["Normal"] = {
			[4] = {
				[3045] = {
					"purple",
					{[L["strength"]] = 5, [L["stamina"]] = 6},
				},
				[3046] = {
					"orange",
					{[L["spell power"]] = 6, [L["intellect"]] = 4},
				},
				[3047] = {
					"green",
					{[L["stamina"]] = 6, [L["critical strike rating"]] = 5},
				},
				[3048] = {
					"purple",
					{[L["agility"]] = 5, [L["stamina"]] = 6},
				},
				[3049] = {
					"green",
					{[L["critical strike rating"]] = 5, [L["mp5"]] = 2},
				},
				[3050] = {
					"orange",
					{[L["spell power"]] = 6, [L["intellect"]] = 4},
				},
				[3051] = {
					"purple",
					{[L["spell power"]] = 6, [L["stamina"]] = 6},
				},
				[3052] = {
					"orange",
					{[L["attack power"]] = 10, [L["hit rating"]] = 4},
				},
				[3053] = {
					"orange",
					{[L["defense rating"]] = 5, [L["dodge rating"]] = 4},
				},
				[3054] = {
					"purple",
					{[L["spell power"]] = 6, [L["stamina"]] = 6},
				},
				[3055] = {
					"orange",
					{[L["agility"]] = 5, [L["hit rating"]] = 4},
				},
				[3056] = {
					"orange",
					{[L["parry rating"]] = 5, [L["defense rating"]] = 4},
				},
				[3057] = {
					"orange",
					{[L["strength"]] = 5, [L["hit rating"]] = 4},
				},
				[3058] = {
					"green",
					{[L["critical strike rating"]] = 5, [L["mp5"]] = 2},
				},
				[3060] = {
					"purple",
					{[L["dodge rating"]] = 5, [L["stamina"]] = 6},
				},
				[3061] = {
					"orange",
					{[L["hit rating"]] = 5, [L["spell power"]] = 6},
				},
				[3062] = {
					"orange",
					{[L["critical strike rating"]] = 6, [L["dodge rating"]] = 5},
				},
				[3063] = {
					"purple",
					{[L["parry rating"]] = 5, [L["stamina"]] = 6},
				},
				[3064] = {
					"purple",
					{[L["spirit"]] = 5, [L["spell power"]] = 5},
				},
				[3066] = {
					"orange",
					{[L["spell power"]] = 6, [L["spell penetration"]] = 5},
				},
				[3067] = {
					"purple",
					{[L["attack power"]] = 10, [L["stamina"]] = 6},
				},
				[3068] = {
					"orange",
					{[L["dodge rating"]] = 5, [L["hit rating"]] = 4},
				},
				[3069] = {
					"orange",
					{[L["spell power"]] = 6, [L["resilience rating"]] = 4},
				},
				[3070] = {
					"orange",
					{[L["attack power"]] = 8, [L["critical strike rating"]] = 5},
				},
				[3071] = {
					"green",
					{[L["intellect"]] = 5, [L["stamina"]] = 6},
				},
				[3072] = {
					"orange",
					{[L["strength"]] = 5, [L["critical strike rating"]] = 4},
				},
				[3073] = {
					"orange",
					{[L["agility"]] = 4, [L["defense rating"]] = 5},
				},
				[3074] = {
					"green",
					{[L["intellect"]] = 4, [L["spirit"]] = 5},
				},
				[3075] = {
					"orange",
					{[L["strength"]] = 5, [L["defense rating"]] = 4},
				},
				[3076] = {
					"orange",
					{[L["critical strike rating"]] = 4, [L["spell power"]] = 6},
				},
				[3077] = {
					"green",
					{[L["intellect"]] = 5, [L["mp5"]] = 2},
				},
				[3078] = {
					"green",
					{[L["stamina"]] = 6, [L["defense rating"]] = 5},
				},
				[3079] = {
					"orange",
					{[L["attack power"]] = 8, [L["resilience rating"]] = 5},
				},
				[3080] = {
					"green",
					{[L["stamina"]] = 6, [L["resilience rating"]] = 5},
				},
				[3081] = {
					"orange",
					{[L["spell power"]] = 6, [L["critical strike rating"]] = 4},
				},
				[3082] = {
					"green",
					{[L["defense rating"]] = 5, [L["mp5"]] = 2},
				},
				[3083] = {
					"purple",
					{[L["spell power"]] = 6, [L["spirit"]] = 4},
				},
				[3084] = {
					"orange",
					{[L["dodge rating"]] = 5, [L["resilience rating"]] = 4},
				},
				[3085] = {
					"green",
					{[L["stamina"]] = 6, [L["critical strike rating"]] = 5},
				},
				[3086] = {
					"purple",
					{[L["spell power"]] = 6, [L["mp5"]] = 2},
				},
				[3087] = {
					"orange",
					{[L["strength"]] = 5, [L["resilience rating"]] = 4},
				},
				[3088] = {
					"green",
					{[L["hit rating"]] = 5, [L["stamina"]] = 6},
				},
				[3089] = {
					"green",
					{[L["hit rating"]] = 5, [L["mp5"]] = 2},
				},
				[3090] = {
					"orange",
					{[L["parry rating"]] = 5, [L["resilience rating"]] = 4},
				},
				[3091] = {
					"green",
					{[L["critical strike rating"]] = 5, [L["spell penetration"]] = 5},
				},
			},
			[7] = {
				[3861] = {
					"red",
					{[L["strength"]] = 20},
				},
				[3862] = {
					"red",
					{[L["agility"]] = 20},
				},
				[3863] = {
					"blue",
					{[L["stamina"]] = 30},
				},
				[3864] = {
					"blue",
					{[L["spirit"]] = 20},
				},
				[3865] = {
					"yellow",
					{[L["intellect"]] = 20},
				},
				[3866] = {
					"red",
					{[L["spell power"]] = 23},
				},
				[3867] = {
					"yellow",
					{[L["hit rating"]] = 20},
				},
			},
		},
		["Unique-Equipped"] = {
			[3] = {
				[3268] = {
					"blue",
					{[L["stamina"]] = 15},
				},
			}
		},
	},
	["Quest"] = {
		["Normal"] = {
			[3] = {
				[3162] = {
					"meta",
					{[L["attack power"]] = 24, [L["stun resist chance (percent)"]] = 5},
				},
				[3163] = {
					"meta",
					{[L["spell power"]] = 14, [L["stun resist chance (percent)"]] = 5},
				},
			},
			[4] = {
				[3099] = {
					"purple",
					{[L["spell power"]] = 6, [L["stamina"]] = 6},
				},
				[3100] = {
					"purple",
					{[L["spell power"]] = 6, [L["stamina"]] = 6},
				},
				[3101] = {
					"purple",
					{[L["attack power"]] = 10, [L["stamina"]] = 6},
				},
				[3276] = {
					"red",
					{[L["attack power"]] = 20},
				},
				[3277] = {
					"red",
					{[L["spell power"]] = 12},
				},
				[3278] = {
					"red",
					{[L["spell power"]] = 12},
				},
				[3281] = {
					"red",
					{[L["attack power"]] = 20},
				},
				[3282] = {
					"red",
					{[L["spell power"]] = 12},
				},
				[3283] = {
					"red",
					{[L["spell power"]] = 12},
				},
			},
		},
		["Unique-Equipped"] = {
			[3] = {
				[3156] = {
					"purple",
					{[L["attack power"]] = 8, [L["stamina"]] = 6},
				},
				[3157] = {
					"green",
					{[L["intellect"]] = 4, [L["stamina"]] = 6},
				},
				[3158] = {
					"blue",
					{[L["spell power"]] = 5, [L["spirit"]] = 4},
				},
				[3159] = {
					"orange",
					{[L["attack power"]] = 8, [L["critical strike rating"]] = 4},
				},
				[3160] = {
					"orange",
					{[L["spell power"]] = 5, [L["intellect"]] = 4},
				},
				[3161] = {
					"green",
					{[L["stamina"]] = 4, [L["critical strike rating"]] = 4},
				},
			},
			[4] = {
				[3262] = {
					"blue",
					{[L["stamina"]] = 15},
				},
			},
		},
	},
}

gemQualities = {}

for gemSource, gems in pairs(ww_gems) do
	for gemType, gems in pairs(gems) do
		for gemQuality, gems in pairs(gems) do
			for gemId, gemInfo in pairs(gems) do
				gemQualities[gemId] = {
					id = tonumber(gemId) or gemId,
					source = gemSource,
					type = gemType,
					quality = gemQuality,
					info = { gemInfo[1], gemInfo[2], tonumber(gemId) or gemId },
				}
			end
		end
	end
end

end

function GemCatalog.GetCatalog()
	return ww_gems
end

function GemCatalog.GetInfo(gemId)
	if type(gemId) == "string" then gemId = tonumber(gemId) end
	return gemQualities[gemId]
end

function GemCatalog.GetMaximumTier()
	local maximum = 0
	for _, gem in pairs(gemQualities) do
		if type(gem.quality) == "number" and gem.quality > maximum then maximum = gem.quality end
	end
	return maximum
end
