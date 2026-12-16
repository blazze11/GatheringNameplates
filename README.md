# Gathering Nameplates

Gathering Nameplates shows a label above the herb, ore deposit or fishing bobber selected by WoW Forever's **Interact Key**. You can see the skill you need, check the price of an herb or ore, and follow your cast without looking away from the node.

## In game

| Mountain Silversage in range | Mountain Silversage out of range |
| --- | --- |
| ![Bright Mountain Silversage name and price](.previews/herb-in-range.png) | ![Dimmed Mountain Silversage name and price](.previews/herb-out-of-range.png) |

| Rich Thorium Vein | Black Lotus |
| --- | --- |
| ![Rich Thorium Vein with a red name when Mining skill is too low](.previews/ore-insufficient-skill.png) | ![Black Lotus nameplate showing required Herbalism skill 300 and a price of 14 gold each](.previews/black-lotus.png) |

## WoW setup

1. In **Options → Gameplay → Controls**, turn on **Enable Interact Key** (`SoftTargetInteract=3`).
2. In **Options → Accessibility → General**, set **Interact Key Icons** to **Show All**. This includes world-object Interact icons (`SoftTargetIconGameObject=1`).

Face a nearby herb or ore deposit. When WoW selects it for Interact and supplies a nameplate, the label appears with a glow colored from the harvested item's icon.

For fishing, turn on **Show fishing bobber nameplate** in the addon settings and cast your line. The label follows the selected bobber. The countdown shows how long your Fishing channel has left. A fish can bite before it reaches zero.

## Settings

Open the **AddOn Compartment** beside the minimap and click **Gathering Nameplates** to go straight to its settings. You can also use **WoW Settings → AddOns → Gathering Nameplates**.

Herbs and ore start enabled. Fishing starts disabled. Updating from 1.0.1 keeps your saved choices. To try the new automatic lower row, choose **Lower text → Smart Text**.

### Fishing and cast displays

**Show fishing skill** is on by default when you enable the bobber. In **Fishing Bobber (111 +78)**, 111 is your Fishing rank and +78 is the bonus shown in WoW's Skills panel. With no bonus, you see just the rank. If the rank is unavailable, you see the plain name.

![Fishing Bobber showing Fishing rank 111, a +78 bonus and 18.0 seconds left on the channel](.previews/fishing-bobber.png)

Choose a cast display separately for herbs, ore and fishing. Enable each nameplate to change its dropdown.

| Cast display | Underline | Lower row during the cast |
| --- | --- | --- |
| **Both** (default) | Blue progress bar with a white tip | Seconds remaining |
| **Bar only** | Blue progress bar with a white tip | Usual herb or ore text, empty for fishing |
| **Timer only** | Normal glow | Seconds remaining |
| **Off** | Normal glow | Usual herb or ore text, empty for fishing |

When a cast ends or is interrupted, the usual text returns if the node is still selected. Fishing skill stays beside the bobber name in all four modes.

### Herbs and ore

- **Show required skill** adds the requirement after the name, as in **Dreamfoil (270)**. It is enabled by default.
- **Lower text** has three options for herbs and ore. **Smart Text** is the default on fresh installs.
  - **Price** shows the last recorded price per item from your selected source. The row stays hidden when there is no price.
  - **Skill** shows your base rank and training cap, such as `125/225`, or **Not learned**.
  - **Smart Text** names a missing profession or shows how many skill points you need, including equipment bonuses. For example, with 260 Herbalism and a +5 bonus, Dreamfoil (270) shows **5 skill needed**. Once you can gather it, you see the price per item. If no price is available, you see your base rank and training cap.
- **Price source** applies to **Price** and **Smart Text**. **Auto** checks Auctionator first for each item, then TradeSkillMaster (TSM) if Auctionator has no price. Select **Auctionator** or **TradeSkillMaster** to use only that addon.
  - Unavailable addons are grayed out. Install and enable an addon to select it. A missing price for one item won't gray out the addon.
  - **Auto** is always available. If your saved source becomes unavailable, it stays selected until you change it. Choose **Auto** to use another available source.
- **Color by difficulty** is on by default. Names are red when you lack the profession or required skill. Gatherable nodes are white at your current training cap. Below the cap, orange, yellow, and green indicate decreasing skill-up chances, and gray means the node is trivial.

Veins that yield the same ore share its color and price. For example, Rich Thorium Vein shows the cached price of one Thorium Ore. Ore pricing covers Copper through Heavy Thorium. Marefoil and Demonsage use their own prices.

### Appearance

All three activities share **Node name text size** and **Lower text size**. They default to 14 and 11 and range from 8 to 24. **Out-of-range text opacity** defaults to 55% and ranges from 20–100%.

## Installation

Extract the `GatheringNameplates/` folder into `World of Warcraft/_forever_/Interface/AddOns/`, then restart the client. Both price addons are optional. Without either one, cast bars still work. **Smart Text** shows your skill and cap or what you need to gather. **Price** leaves the lower row empty between casts.

Auctionator uses its saved prices. TSM needs [realm price data](https://support.tradeskillmaster.com/tsm-desktop-application/how-do-i-set-up-the-tsm-desktop-application) and supplies [DBMinBuyout](https://support.tradeskillmaster.com/en_US/custom-strings/which-price-sources-can-i-use-and-what-do-they-mean), the lowest buyout in its last realm update. Gathering Nameplates reads these prices in the background. To keep Blizzard's auction window, choose [WOW UI in TSM](https://tradeskillmaster.com/news/tsm-4-15-brings-wow-forever-support-plus-new-desktop-app-1180).

In WowUp, choose the Forever client and use **Install from URL** with the [Gathering Nameplates repository](https://github.com/blazze11/GatheringNameplates).

See [Forever herb objects](https://db.icy-veins.com/wow-forever/objects/herb/), [herbalism skill thresholds](https://warcraft.wiki.gg/wiki/Forever_herbalism_techniques), [Forever mining objects](https://db.icy-veins.com/wow-forever/objects/mining-node/), and [mining skill thresholds](https://www.method.gg/wow-forever/mining-in-wow-forever-leveling-guide-mining-items-enchants-trainers) for the node data.
