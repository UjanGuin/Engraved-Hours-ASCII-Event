# Engraved Hours | Armoury expansion

**Design proposal for review** · Based on v7.3.5. Prices are in coins.

The player chooses one sword and one shield in the Armoury. A shield purchase unlocks a permanent ability. The small shields found in the field still cost 6 run coins each and supply charges. Changing equipment between runs is free. Players can keep the original shield without buying anything.

## The shop

Click the title-screen coin balance to open the Armoury. Put **Swords** and **Shields** next to each other under the heading. Keep the compact Back button, small coin counter, dark background, warm gold selection and existing three-column, two-row grid. The plain shield is a **Use standard shield** action outside the six shop cards.

Each card shows its animated ASCII emblem, name, and either price or ownership and rank. Selecting a card previews it without spending coins. The right panel shows one short power description, current and next values, applicable modes, and separate Buy, Equip and Upgrade buttons. The purchase button shows the exact cost. If coins are short, show the missing amount. Buying does not silently replace equipped gear. At rank III hide Upgrade. Keep the selected card in view after a purchase.

**Dynamic Shield** opens a soldier picker on Equip. Show nine illustrated choices with their in-game names. Allow one or two selections. Keep selected choices removable and disable the remaining choices at two. Save the selection with the loadout. The preview can replay a first strike, a repeat strike and a shield pickup without changing the real wallet.

## Six permanent unlocks

| Shield | Unlock | Rank I | Rank II | Rank III | Fully upgraded |
|---|---:|---|---|---|---:|
| HushGlass | 1,400 | 5 s | 7 s | 9 s | 2,080 |
| Reserve Shield | 1,900 | Base duration | +1 s | +2 s | 2,580 |
| Mirror Glass | 2,600 | 25% | 40% | 55% | 3,280 |
| Black Glass | 3,200 | 1.25 s | 1.75 s | 2.25 s | 3,880 |
| Splitglass | 3,600 | 90° | 120° | 150° | 4,280 |
| Dynamic Shield | 4,200 | 0.15 s | 0.30 s | 0.45 s | 4,880 |

Ranks II and III cost 300 and 380 respectively. The narrow Healer counter is the cheapest. Automatic protection from a surprise hit with an empty inventory is the most expensive. Test the proposed prices against the number of coins players actually bank per run before release.

### HushGlass

Blocking a Healer's sword disables that Healer's healing for the listed duration. The usual healing interval is four seconds, so even rank I can stop a full cycle. A second block refreshes the timer. Other Healers keep working. Show a muted violet lattice and a small crossed plus over the silenced Healer. No screen-wide flash.

### Reserve Shield

If the manual timer reaches zero with no successful blocks for either character, return exactly one charge. Any blocked hit spends it normally. Raising it and then quitting, dying, changing scenes or entering a cutscene never generates a refund. Rank bonuses extend the timer in both levels. A fine mint line retreats down the glass as time runs out. On refund, a single mint glyph moves into the shield counter.

### Mirror Glass

Each successful manual block sends the listed share of that hit's incoming damage to its source. A 20 HP attack returns 5, 8 or 11 HP. Keep fractional damage internally. Resolve reflected kills through the normal score and coin rules once. No sword bonus, reflected chain or recursive damage. Only blockable direct hits qualify. A short amber line retraces the incoming sword stroke from the impact point.

### Black Glass

The final hit that breaks the pane releases dark ash. Nearby ordinary soldiers within 5 m lose sight of the player for the listed time and search the last known spot. Expiry alone creates no smoke. Existing committed swings still finish. Lini stays targetable, and the Demon King is unaffected. Avoid changing the player's G cooldown. Fade the ash from the broken edges without darkening the whole screen.

### Splitglass

In Level II, right-click raises a small pane in front of each character. Both panes share **four blocks and one eight-second timer**. Each rank increases each pane's horizontal coverage. The hero's pane follows aim in Hard and Perfect and faces the nearest threat in Simple. Lini's faces the closest attacker targeting her and otherwise follows her facing. The blue and rose panes share four small edge marks. Both break together. One swing hitting both panes consumes one block. Two different attackers spend two.

In Practice and Level I, use one forward pane with the same ranked arc and the normal three-hit timer. Show this distinction before purchase. Keep Lini's pane upright while she is down. There is no dome.

### Dynamic Shield

Equipping Dynamic Shield keeps the normal right-click shield and adds automatic protection for the player. Choose Light, Medium, Heavy, Shadow Scout, Twin Blade, Iron Guard, Hunter, Fallen Knight or Healer. The Demon King, scripted lesson, fire and aura are excluded.

The first committed sword swing aimed at the player by each chosen soldier gets one chance. A miss or clash uses that soldier's chance but costs nothing. A swing aimed at Lini does not consume it. A Twin Blade's follow-up is a second attack. A newly spawned soldier of the same type gets a fresh chance. Track the spawn, not a reused character model.

If a normal shield is raised, the automatic pane stays off, even for a strike from behind. When unshielded, create a small ice-blue faceted pane exactly where a qualifying blade would hit the player. Align it against the incoming blade. Block damage, omit blood and play one quiet glass tick. Hold for about 80 ms and dissolve within 220 ms. The listed rank value is the attacker's brief stagger after the block. Upgrading never increases the three-block borrowing limit.

#### Paying for automatic blocks

Keep an integer count of full charges and a separate partial count of 0, 1 or 2. On every third automatic prevention, subtract one full charge and clear the partial count. A full charge may fall to −1, never lower. While at −1, automatic protection is suspended. Manual activation requires at least one full charge. Partial use survives manual activation. The next 6-coin pickup always adds one to the balance and clears a full debt before it can supply a manual charge.

| Event from an empty inventory | Full charges | Partial use | Result |
|---|---:|---:|---|
| First eligible soldier | 0 | 1/3 | Blocked |
| Same soldier swings again | 0 | 1/3 | Normal damage |
| Second eligible soldier | 0 | 2/3 | Blocked |
| Third eligible soldier | −1 | 0/3 | Blocked, borrowing stops |
| Fourth eligible soldier | −1 | 0/3 | Normal damage |
| Buy one field shield | 0 | 0/3 | Debt repaid, automatic protection available |
| Buy another field shield | 1 | 0/3 | Manual activation available |

At zero, show one or two spent marks as borrowed blocks. At −1 show **Shield owed · 1**. Never deduct Armoury coins automatically. Save partial use and debt with the run, including Level I to II carry and checkpoint restoration. End the debt with the run. Keep stored charges nonnegative in the save file and serialize the one-charge debt separately to preserve existing checkpoint validation.

## Common combat rules

- A successful manual block pushes the attacking soldier back about two short steps, with a braced recovery. Heavy enemies move less. Use collision-aware movement, a short decelerating impulse and planted footwork. No teleport, wall clipping, camera shake or repeated recoil from one swing. The Demon King and the four scripted opening blocks keep their existing choreography.
- Practice and Level I keep three hits or seven seconds. The King still breaks a charge in two hits. Level II keeps four hits or eight seconds. Reserve extends time only. The separate 50-coin gate ward is unchanged and cannot trigger a shop power.
- Resolve a swing once. Check misses, clashes and invulnerability first, then the gate ward, then the active manual shield, then an eligible automatic block, then health damage. A final manual block cannot also consume an automatic block. Passive effects never stack with a second shield design.
- Draw all contact effects in world space with depth testing. Keep the dark ASCII aesthetic. No spirals, ripples, floating rings or lines through characters. Respect mute.

## Sword pricing

| Sword | Current unlock | Proposed unlock | Rank II | Rank III | Total |
|---|---:|---:|---:|---:|---:|
| First Steel | Free | Free | 300 | 380 | 680 |
| Frostveil | 500 | 1,000 | 300 | 380 | 1,680 |
| Duskwing | 750 | 1,250 | 300 | 380 | 1,930 |
| Jade Oath | 1,000 | 1,500 | 300 | 380 | 2,180 |
| Emberfall | 1,350 | 1,850 | 300 | 380 | 2,530 |
| Sunward | 1,800 | 2,300 | 300 | 380 | 2,980 |

First Steel stays owned at first launch so everyone has a weapon. Keep the 50 welcome coins, current sword abilities and previously purchased ranks. No retroactive charges.

## Build and acceptance plan

1. Separate permanent shield unlocks, ranks and equipped choice from field charges. Load existing profiles with the plain shield. Save purchases atomically and roll back the wallet and item state if writing fails.
2. Add the Shields tab and six cards. Check legibility, keyboard focus, prices, disabled controls, and wrapped descriptions at every supported resolution.
3. Route player and Lini hits through one block decision using attacker, swing identity, victim, hit location and incoming damage. Track first-swing eligibility separately for every spawn. Apply the six abilities and world-space effects.
4. Verify the debt sequence above, simultaneous attacks, missed attacks, Twin Blade combos, shield expiry on a hit frame, no double refunds, reflected kills, lost sight, and interrupted Healer casts. Test both directions of Splitglass, a fallen Lini, the scripted opening, gate defence and King fight.
5. Check old saves, paid checkpoint restoration, Level I to II carry, cancellation and retry after failed saves. Compare frame times in a crowd at the same resolution and zoom before and after the change. Build and publish only as a separate implementation step.
