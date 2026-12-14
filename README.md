# WeightsWatcher for WoW 3.3.5a

An experimental version of WeightsWatcher with whole-set comparisons and gear recommendations.

## Install

Extract the ZIP and place the `WeightsWatcher` folder in `World of Warcraft/Interface/AddOns/`. Restart the game or type `/reload`.

## Get started

1. Left-click the minimap button to open the unified **Gear Advisor**. Its tabs keep **Configuration**, **Weights & Targets**, and **Recommended Set** in the same window.
2. In **Weights & Targets**, enable the templates you want, select a template, and set rating targets in the editor. Targets are saved per character and template; `0` disables a target. Enter the rating needed from gear after accounting for talents and buffs. Enable only one hit target at a time. Existing stat-family headings and scrolling remain in the editor.
3. Right-click the minimap button and turn on **Set comparison**. Tooltips show `item score (item difference | whole-set difference)`. Rings and trinkets show both slots. The standard line excludes enchants; a separate total includes recognised enchants when relevant.
4. Choose **Recommended Set** or **Recommend set** from the minimap menu to calculate a set for each enabled template. Bank contents are cached whenever the bank is opened, so a later recommendation can use the last cached contents with the bank closed; open it and recalculate to refresh.

The **Recommended Set** tab lists Slot, Item name, Enchant, Gems and Location. Item names use rarity colours; enchant and gem recommendations show green when already applied and red when missing. Location is green for equipped items, yellow for bags (or an open bank), and red for bank items while the bank is closed. Select a template or hover an item for details, and use the inline **Equip** action when available. The sticky bottom strip keeps score/target summaries and Recalculate/Cancel controls visible while scrolling. Scores treat every candidate as an idealized item: the addon's best gem choice and highest-weight listed enchant are applied regardless of what is currently installed. Profession-only options are included only when that profession is detected. The enchant column includes selected enchant stats; hovering also shows the enchant recipe name and chosen gems. Northrend enchants require item level 60 or higher and are never recommended on heirlooms. Proc enchants use explicit expected-average assumptions (for example, estimated uptime), not their full peak proc value. A belt buckle is modeled as an extra gem socket; Blacksmithing sockets are included only for Blacksmiths. Bank items can only be equipped while the bank is open, and equipment cannot be changed in combat. Recalculate after changing gear or moving items. Reopen the last results through **View last sets** or `/ww sets`; they are cleared on reload.

## Useful commands

- `/ww weights` — open weight templates and targets.
- `/ww setcompare on` or `/ww setcompare off` — toggle whole-set tooltip comparisons.
- `/ww bestset` — calculate recommendations.
- `/ww sets` — reopen the last results.
- `/ww diagnose` — capture search inputs for troubleshooting; bank data comes from the open bank or its last session cache. Open the bank to refresh it, then `/reload` to save. The file is in your character’s `WTF/Account/<account>/<realm>/<character>/SavedVariables/WeightsWatcher.lua`.

## Important limitations

Click **Recalculate** to start a search. The window shows SEARCH IN PROGRESS and a search-step counter; completed templates appear as they finish. The search safely rules out some inferior items and branches before finding the highest-scoring set among the items it successfully scans, using the addon’s scoring model. It can take time; changing your inventory or bank during a search cancels it. Scores are estimates: check item requirements, unique-equipped restrictions and set bonuses yourself. The enchant catalogue is a stat-based subset of Wrath 3.3.5a enchants; non-stat effects and some specialized recipes may be absent. Proc uptime and gem/socket interactions are estimates. Profession detection uses the legacy skill/spell APIs and still needs live-client verification. The user-facing table intentionally shows concise locations rather than bag, slot or cache details; search diagnostics retain scan counts for troubleshooting. If items are skipped or uncached, inspect them in game and recalculate. This implementation has not been tested in a live WoW client.
