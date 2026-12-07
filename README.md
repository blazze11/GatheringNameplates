# Gathering Nameplates

Gathering Nameplates adds a label above the herb or ore deposit selected by WoW Forever's **Interact Key** when the game exposes a nameplate for it. The node's name sits above a tapered underline and glow colored from the harvested item's icon.

## In game

| Mountain Silversage in range | Mountain Silversage out of range |
| --- | --- |
| ![Bright Mountain Silversage name and price](.previews/herb-in-range.png) | ![Dimmed Mountain Silversage name and price](.previews/herb-out-of-range.png) |

![Rich Thorium Vein with a red name when Mining skill is too low](.previews/ore-insufficient-skill.png)

## Settings

Open **WoW Settings → AddOns → Gathering Nameplates**. Turn on **Show herb nameplates** or **Show ore nameplates** independently.

- **Show required skill** adds the requirement after the name, as in **Dreamfoil (270)**. It is enabled by default.
- **Lower text** offers **Price** and **Skill**. Price is the default and shows Auctionator's last recorded price for one herb or one ore, when available. Skill displays the base rank and current training cap, such as `125/225`, or **Not learned**. Herbs use Herbalism and ore uses Mining.
- **Color by difficulty** uses red when you lack the profession or required skill. Gatherable nodes are white at your current training cap. Below the cap, orange, yellow, and green indicate decreasing skill-up chances, and gray means the node is trivial.
- **Node name text size** and **Lower text size** default to 14 and 11. Both range from 8 to 24.
- **Out-of-range text opacity** defaults to 55% and ranges from 20–100%.

Veins that yield the same ore share its color and price. For example, Rich Thorium Vein shows the cached price of one Thorium Ore. Ore pricing covers Copper through Heavy Thorium. Marefoil and Demonsage use their own prices.

## Installation and import

Extract the `GatheringNameplates/` folder into `World of Warcraft/_forever_/Interface/AddOns/`, then restart the client. Auctionator supplies prices when it is loaded and has a cached entry. The addon uses the game's current Interact settings.

In WowUp, choose the Forever client and use **Install from URL** with the [Gathering Nameplates repository](https://github.com/blazze11/GatheringNameplates).

If you are moving from Forever Readout, update it to 1.38.0 and leave both addons enabled for the first login. Gathering Nameplates copies your previous gathering preferences when it has no saved settings of its own. Your changes are then saved under `GatheringNameplatesDB`. Gathering Nameplates runs independently after the import.

See [Forever herb objects](https://db.icy-veins.com/wow-forever/objects/herb/), [herbalism skill thresholds](https://warcraft.wiki.gg/wiki/Forever_herbalism_techniques), [Forever mining objects](https://db.icy-veins.com/wow-forever/objects/mining-node/), and [mining skill thresholds](https://www.method.gg/wow-forever/mining-in-wow-forever-leveling-guide-mining-items-enchants-trainers) for the node data.
