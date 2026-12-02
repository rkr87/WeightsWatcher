# WeightsWatcher for WoW 3.3.5a

An experimental version of WeightsWatcher with whole-set comparisons and gear recommendations.

## Install

Extract the ZIP and place the `WeightsWatcher` folder in `World of Warcraft/Interface/AddOns/`. Restart the game or type `/reload`.

## Get started

1. Left-click the minimap button to open **Weights**. Enable the templates you want to use.
2. Select a template and set its **rating targets** at the top of the editor, then click **Save targets**. Targets are saved per character and template; `0` disables a target. Enter the rating needed from gear after accounting for talents and buffs. Enable only one hit target at a time.
3. Right-click the minimap button and turn on **Set comparison**. Tooltips show `item score (item difference | whole-set difference)`. Rings and trinkets show both slots. The standard line excludes enchants; a separate total includes recognised enchants when relevant.
4. Choose **Recommend set** from the minimap menu to calculate a set for each enabled template. Open the bank first if you want its items included.

In the results window, select a template, hover an item for details, or click **Equip**. Bank items can only be equipped while the bank is open, and equipment cannot be changed in combat. Recalculate after changing gear or moving items. Reopen the last results through **View last sets** or `/ww sets`; they are cleared on reload.

## Useful commands

- `/ww weights` — open weight templates and targets.
- `/ww setcompare on` or `/ww setcompare off` — toggle whole-set tooltip comparisons.
- `/ww bestset` — calculate recommendations.
- `/ww sets` — reopen the last results.

## Important limitations

Recommendations are estimates, not guaranteed best sets. Check item requirements, unique-equipped restrictions and set bonuses yourself. Some enchants, procs, gems and other effects may not be recognised. If items are skipped, inspect them in game and recalculate.
