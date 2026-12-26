## 0.3.15

- Auto sell keeps cosmetics. A Red Winter Hat scored below your helmet, so it went to the vendor as "no better than yours".

## 0.3.14

- Stats are weighed for your spec. Druids, paladins, shamans, priests and warriors get the weights of the talent tree with the most points, so a Restoration druid gets arrows on healing gear and no longer on Balance's. You can also pick the spec yourself in the settings ("Weigh stats for", per character). The tooltip line names the spec it scored for. `/fgear spec` shows what the addon reads from your talents.

## 0.3.13

- Baganator: the marks show in its bags now, in the top right corner of the icon (move it in Baganator > Customise > Icons, "Forever Gear"). Baganator draws icon marks only through its corner widgets; the upgrade plugin from 0.3.5 fed only its Upgrades category, so no arrow showed.
- Bagnon: fixed the red arrow, "=" and X on Bagnon's bag icons. They called a function defined further down the file, which was not there yet.

## 0.3.12

- Gear you are still too low for gets a mark too. A yellow arrow means it's better than yours once you reach its level, and the other marks work as before. Until now nothing showed, so two Princess Theradras drops (level 49) on a group roll had no mark and no button picked. On a group roll the yellow arrow frames Need, since dungeon drops bind when picked up.

## 0.3.11

- Auto sell keeps your profession tools. The Skinning Knife, Mining Pick, Blacksmith Hammer and Arclight Spanner are white weapons the game counts as gear, so they were sold as "no better than yours"; fishing poles too. Forever Loot's make-room panel no longer offers them either.

## 0.3.10

- Fixed a Lua error on a group loot roll of a recipe (Bags.lua:204): the game has no GetItemSubClassInfo; the recipe's profession now comes from the item itself.

## 0.3.9

- Recipes on a group loot roll get marks too. If it's for one of your professions and not learned yet, the icon gets a green arrow and Need gets the frame. If you already know it, "=" and Greed. If it's for a profession you don't have, a red X and Greed.

## 0.3.8

- Quest rewards get their marks again. The quest window keeps its reward routine by value, so the addon's hook on it never ran and the choice of rewards stayed unmarked; the addon now hooks the routine that shows the quest's details and rewards.

## 0.3.7

- Every place that showed the green arrow (bags, loot window, group loot rolls, the "You received" toast, quest rewards, merchant) now also marks the rest: a red arrow down on gear worse than yours, "=" on gear the same as yours (or the very item you wear), a red X on gear you can't use (class, armor or weapon skill). Items that are not gear, or that the addon can't compare (a dagger against your shield), stay unmarked. In Bagnon its own arrow stays for "better" and the other marks are added.
- Group loot: a green frame around the button to press. Need when the item is better than yours, Greed on any other gear the addon can judge (to sell or disenchant); only when the game allows that button. Recipes, bags and the like get no frame.

## 0.3.6

- The green arrow is on the item wherever it shows before it is yours: the loot window, the "You received" toast, quest rewards (quest giver, quest log, map) and the merchant (buyback too), not only on the group loot roll and in the bags.

## 0.3.5

- Baganator: the green upgrade arrow works there too. Forever Gear registers as a Baganator upgrade plugin and Baganator picks it when no other is chosen (else choose "Forever Gear" in Baganator > Customise > Icons > Upgrade plugin).

## 0.3.4

- Settings live in the game's Options > AddOns > Forever Gear; the minimap button, the addons menu and `/fgear` open them there.

## 0.3.3

- The "Sell at vendors" option describes what 0.3.2 sells (it still said "soulbound greens only").

## 0.3.2

- Sell at vendors: white and green gear that is no better than what you wear goes too, worn or not, bound or not. Kept: blue and better, greens when you have Enchanting, and an unbound green that sells on the auction house (Auctionator) for at least twice the vendor price.
- Gear you are too low for is no longer "can't use": the tooltip compares it with what you wear, the arrow comes once you reach its level, and it isn't sold when it will be an upgrade.
- Hunters: thrown weapons are "can't use" (hunter shots need a bow, gun or crossbow), no more "upgrade" over your gun.
- After selling, a chat line lists the gear that went and why.
- Forever Loot (1.3.3+) offers what Forever Gear would sell as junk when your bags are full.

## 0.3.1

- Green arrow on group loot rolls too (on the item's icon, before you pick need / greed / pass).
- Any gain over what you wear gets the arrow (it needed a full point, so a +0.8 cloak or a +1.0 sword got none). Settings can ask for a percentage instead.

## 0.3.0

- Optional, off by default: at a vendor, sell gray items and gear you can't use or that is worse than what you wear. Greens go only when soulbound, and not at all when you have Enchanting (disenchant them instead); blue and better is never sold. Settings: "Sell at vendors". A chat line sums up what was sold; the vendor's buyback list has the last 12.

## 0.2.2

- Fixed: with a two-hander equipped, any shield, held item or one-hander got an arrow (the empty off hand counted as a free slot). They are now compared with the two-hander they would displace.
- Fixed: a stat the game reports both in the stat table and as an "Equip:" line was counted twice.
- Off-hand weapons need Dual Wield, like one-handers.
- One item the game hides from addons no longer breaks the arrows of the whole bag.
- Bagnon arrows refresh when you change gear or an item loads late.

## 0.2.1

- Long option labels wrap inside the settings window.

## 0.2.0

- Fixed: a one-handed weapon was shown as an upgrade over your shield (a dagger for a tank). The off hand is now compared only weapon to weapon, shield to shield, held item to held item; two-handers are not compared while you wear a shield.
- Settings window: "More Forever addons" with a link to each Forever addon you don't have yet (nothing shown when you have them all).

## 0.1.1

- The settings window and the minimap button tooltip show the loaded version.

## 0.1.0

- Upgrade arrows in bags, upgrade score in tooltips.
