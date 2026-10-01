# Kits

> **Placeholders.** GAME.md sets the shape of every kit — a race gives one Action at 1 Power, an archetype one at 2 and a passive, a class its Attack and a passive, and each character has their own three at 1, 2 and 3 (CHARACTERS.md) — but not, for most of them, what they do. These are the kits the game plays today, on the rework's mechanics (Power, empowered forms, element bursts, Break), so every system has something to run; Roberto is remaking them, and this document goes when his arrive. Every number is a placeholder, and every deed is one `.tres` under `actions/library/`. The text of every deed below is what its card reads in the game (`Ability.summary()`), written out by a probe.

## How the numbers read

- **Damage** is a base plus a share of the attribute that drives the deed. The target's Guard takes its share off, Miasma on the striker takes from it, a Broken target takes half again, a Warded one half.
- **Power** pays for every deed and refills at the start of every turn; **Essence** pays for a deed's empowered form and comes back only on a Rest.
- **Stacks** do nothing until they burst: three at most of an element, and a fourth bursts every stack of it into a blow of the triangular number of the stacks times half the burster's attribute for that element, and the element's Condition at a level of that many (GAME.md, Elements).
- **Stand-ins** are three placeholder Actions per class that every character plays until CHARACTERS.md gives them their own.

## Classes

| Class | Attributes | Drives | Passive |
| --- | --- | --- | --- |
| Warrior | STR 2  DEX 2  INT 0  PSY 0 | Strength | **Bolster**: Attacks deal 1 more damage. |
| Rogue | STR 0  DEX 2  INT 2  PSY 0 | Dexterity | **Precision**: A tenth more chance of a critical hit on every strike. |
| Wizard | STR 0  DEX 0  INT 2  PSY 2 | Intellect | **Attunement**: Every element you apply lands with one more stack. |
| Cleric | STR 2  DEX 0  INT 0  PSY 2 | Psyche | **Grace**: Every healing you give restores 2 more Life. |

### Warrior

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Attack | 1 Power | One enemy | Deals 1 damage plus a quarter of Strength. | — |
| Warrior Deed I | 1 Power | One enemy | Deals 6 damage plus half Strength. Lays 1 Earth. | 1 Essence: Deals 10 damage plus half Strength. Lays 2 Earth. |
| Warrior Deed II | 2 Power | One enemy | Deals 8 damage plus half Strength. Lays 2 Earth. | 2 Essence: Deals 12 damage plus half Strength. Lays 3 Earth. |
| Warrior Deed III | 3 Power | Every enemy | Deals 6 damage plus half Strength. Lays 1 Earth and 1 Fire. | 2 Essence: Deals 10 damage plus half Strength. Lays 2 Earth and 2 Fire. |

### Rogue

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Attack | 1 Power | One enemy | Deals 1 damage plus a quarter of Dexterity. | — |
| Rogue Deed I | 1 Power | One enemy | Deals 5 damage plus half Dexterity. Lays 1 Poison. | 1 Essence: Deals 9 damage plus half Dexterity. Lays 2 Poison. |
| Rogue Deed II | 2 Power | One enemy | Deals 6 damage plus half Dexterity. Deals 50% more for every Poison stack on the target, spending them all. | 2 Essence: Deals 10 damage plus half Dexterity. Deals 50% more for every Poison stack on the target, spending them all. |
| Rogue Deed III | 3 Power | Every enemy | Deals 5 damage plus half Dexterity. Lays 1 Poison and 1 Blood. | 2 Essence: Deals 9 damage plus half Dexterity. Lays 2 Poison and 2 Blood. |

### Wizard

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Attack | 1 Power | One enemy | Deals 1 damage plus a quarter of Intellect. | — |
| Wizard Deed I | 1 Power | One enemy | Deals 5 damage plus half Intellect. Lays 1 Fire. | 1 Essence: Deals 9 damage plus half Intellect. Lays 2 Fire. |
| Wizard Deed II | 2 Power | One enemy | Deals 6 damage plus half Intellect. Lays 2 Water. | 2 Essence: Deals 10 damage plus half Intellect. Lays 3 Water. |
| Wizard Deed III | 3 Power | Every enemy | Deals 5 damage plus half Intellect. Lays 1 Fire and 1 Bolt. | 2 Essence: Deals 9 damage plus half Intellect. Lays 2 Fire and 2 Bolt. |

### Cleric

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Attack | 1 Power | One enemy | Deals 1 damage plus a quarter of Psyche. | — |
| Cleric Deed I | 1 Power | One ally | Restores 4 Life plus half Psyche. Grants 1 Light. | 1 Essence: Restores 8 Life plus half Psyche. Grants 2 Light. |
| Cleric Deed II | 2 Power | One enemy | Deals 6 damage plus half Psyche. Lays 2 Dark. | 2 Essence: Deals 10 damage plus half Psyche. Lays 3 Dark. |
| Cleric Deed III | 3 Power | Every ally | Restores 6 Life plus half Psyche. Cleanses one stack of the last element on each ally. | 2 Essence: Restores 10 Life plus half Psyche. Cleanses 2 stacks of the last element on each ally. |

## Races

### Dreamer

*Bringer of light, an emissary of the Goddess of Darkness sent to vanquish the eternal night and rid the world of the God of Light's nightmares while He slumbers.*

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Dawn | 1 Power | One ally | Restores 2 Life plus half Psyche. Grants 1 Light. | — |

### Human

*An intelligent being of the world, inhabiting it since its origin, able to adapt to any environment.*

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Adapt | 1 Power | Yourself | Ends every harmful element and Condition. | — |

### Faerie

*A mystical being of the cosmos born out of the shine of the stars.*

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Starlight | 1 Power | One ally | Grants 1 Light. | — |

### Daemon

*A mystical being of the occult born out of the shadows of the night.*

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Siphon | 1 Power | One enemy | Deals 2 damage plus half Intellect. Lays 1 Blood. | — |

### Leshy

*A mystical being of nature born out of the desire of the land.*

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Take Root | 1 Power | Yourself | Grants 2 Light. | — |

### Drake

*A primordial being of the elements born out of the malevolence of the world.*

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Scorch | 1 Power | One enemy | Deals 2 damage plus half Strength. Lays 1 Fire. | — |

### Colossus

*A primordial being of the land born out of the benevolence of the world.*

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Quake | 1 Power | One enemy | Deals 2 damage plus half Strength. Lays 1 Earth. | — |

## Archetypes

### Warrior

**Barbarian** — STR 4  DEX 0  INT 0  PSY 0

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Fury | 2 Power | Yourself | Grants Fury. | — |

**Gladiator** — STR 3  DEX 1  INT 0  PSY 0

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Roar | 2 Power | Every enemy | Lays 1 Earth. | — |

**Knight** — STR 3  DEX 0  INT 1  PSY 0

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Impetus | 2 Power | One enemy | Deals 6 damage plus half Strength. | — |

**Paladin** — STR 3  DEX 0  INT 0  PSY 1

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Judgement | 2 Power | One enemy | Deals 4 damage plus half Strength. | — |

**Duelist** — STR 2  DEX 1  INT 1  PSY 0

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Lunge | 2 Power | One enemy | Deals 4 damage plus half Strength. Lays 1 Bolt. | — |

**Pugilist** — STR 2  DEX 1  INT 0  PSY 1

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Haymaker | 2 Power | One enemy | Deals 4 damage plus half Strength. Lays 2 Earth. | — |

### Rogue

**Thief** — STR 0  DEX 4  INT 0  PSY 0

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Pilfer | 2 Power | One enemy | Deals 4 damage plus half Dexterity. | — |

**Reaver** — STR 1  DEX 3  INT 0  PSY 0

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Rend | 2 Power | One enemy | Deals 4 damage plus half Dexterity. Lays 2 Blood. | — |

**Sentinel** — STR 0  DEX 3  INT 1  PSY 0

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Pinning Shot | 2 Power | One enemy | Deals 4 damage plus half Dexterity. Lays 2 Bolt. | — |

**Hunter** — STR 0  DEX 3  INT 0  PSY 1

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Mark | 2 Power | One enemy | Deals 2 damage plus half Dexterity. Lays Marked. | — |

**Assassin** — STR 1  DEX 2  INT 1  PSY 0

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Rubric | 2 Power | One enemy | Deals 4 damage plus half Dexterity. Lays 2 Poison. | — |

**Trickster** — STR 0  DEX 2  INT 1  PSY 1

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Feint | 2 Power | One enemy | Deals 4 damage plus half Dexterity. Lays 1 Dark. | — |

### Wizard

**Mage** — STR 0  DEX 0  INT 4  PSY 0

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Arc | 2 Power | One enemy | Deals 4 damage plus half Intellect. Lays 2 Bolt. | — |

**Arcanist** — STR 1  DEX 0  INT 3  PSY 0

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Spark | 2 Power | One enemy | Deals 4 damage plus half Intellect. Lays 2 Fire. | — |

**Alchemist** — STR 0  DEX 1  INT 3  PSY 0

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Elixir | 2 Power | One ally | Restores 4 Life plus half Intellect. Grants 1 Light. | — |

**Warlock** — STR 0  DEX 0  INT 3  PSY 1

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Malice | 2 Power | One enemy | Deals 4 damage plus half Intellect. Lays 2 Dark. | — |

**Summoner** — STR 1  DEX 0  INT 2  PSY 1

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Familiar | 2 Power | One enemy | Deals 4 damage plus half Intellect. Lays 1 Earth. | — |

**Enchanter** — STR 0  DEX 1  INT 2  PSY 1

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Empower | 2 Power | One ally | Grants Fury. | — |

### Cleric

**Theurge** — STR 0  DEX 0  INT 0  PSY 4

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Mend | 2 Power | One ally | Restores 6 Life plus half Psyche. | — |

**Druid** — STR 1  DEX 0  INT 0  PSY 3

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Thornlash | 2 Power | One enemy | Deals 4 damage plus half Psyche. Lays 1 Bramble. | — |

**Monk** — STR 0  DEX 1  INT 0  PSY 3

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Palm | 2 Power | One enemy | Deals 4 damage plus half Psyche. Lays Stunned. | — |

**Oracle** — STR 0  DEX 0  INT 1  PSY 3; passive **Foresight**: The party sees how hard each enemy's declared move will land.

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Presage | 2 Power | One ally | Grants Warded. | — |

**Bard** — STR 1  DEX 1  INT 0  PSY 2

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Mockery | 2 Power | One enemy | Deals 4 damage plus half Psyche. Lays Dread. | — |

**Exorcist** — STR 1  DEX 0  INT 1  PSY 2

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Rebuke | 2 Power | One enemy | Deals 4 damage plus half Psyche. | — |

## The Humans' own

CHARACTERS.md's own three for Aeron, Elinor, Gwendolyn and Idris, by the names Roberto gave them; their numbers are placeholders. Everyone else plays their class's stand-ins until theirs are written.

### Aeron

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Toriad | 1 Power | One enemy | Deals 6 damage plus half Strength and lays 1 Air. The target's intents that name an ally name you instead. | 1 Essence: Deals 6 damage plus half Strength and lays 1 Air. The target's intents that name an ally name you instead. You gain Ether 2. |
| Gwynt | 2 Power | One enemy | Blows the last harmful stack off every ally and lays them all on the target. | 2 Essence: Blows every harmful stack off every ally and lays them all on the target. |
| Berlewyg | 3 Power | Every enemy | Deals 6 damage plus half Strength to every enemy and lays 1 Air and 1 Bolt. Deals half again more for every enemy intent that names you. | 2 Essence: Deals 6 damage plus half Strength to every enemy and lays 2 Air and 2 Bolt. Deals half again more for every enemy intent that names you. |

### Elinor

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Arogl | 1 Power | One enemy | Marks the target as Quarry 2: you follow every blow an ally deals it with a light hit of your own. | 1 Essence: Marks the target as Quarry 4: you follow every blow an ally deals it with a light hit of your own. |
| Helfa | 2 Power | One enemy | Deals 10 damage plus Dexterity. If the target falls, your next Action this turn costs no Power, and its Quarry leaps to the enemy with the least Life. | 2 Essence: Deals 10 damage plus Dexterity, twice as much to a target under half its Life. If the target falls, your next Action this turn costs no Power, and its Quarry leaps to the enemy with the least Life. |
| Neidio | 3 Power | One enemy wearing Quarry | Strikes your Quarry once for every stack it carries, at least once, for 3 damage plus a quarter of Dexterity each. | 2 Essence: Strikes your Quarry once for every stack it carries, at least once, for 3 damage plus a quarter of Dexterity each. Every strike lays 1 Blood. |

### Gwendolyn

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Llewyrch | 1 Power | One enemy | Deals 3 damage plus half Intellect and lays 1 stack of whichever element was laid last this turn. | 1 Essence: Deals 3 damage plus half Intellect and lays 2 stacks of whichever element was laid last this turn. |
| Cysgodion | 2 Power | As what it repeats | Repeats the last Action an ally took this round, aimed anew, in its plain form. | 2 Essence: Repeats the last Action an ally took this round, aimed anew, in its empowered form. |
| Drych | 3 Power | Yourself | Until your next turn, every enemy Action aimed at your side lands on the enemy that used it, at half strength. | 2 Essence: Until your next turn, every enemy Action aimed at your side lands on the enemy that used it, at full strength. |

### Idris

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Penillion | 1 Power | Every ally | Every ally is Inspired through their next turn. You gain a Stanza. | 1 Essence: Every ally is Inspired through their next turn and loses one stack of the last harmful element on them. You gain a Stanza. |
| Galar | 2 Power | Every enemy | Every enemy gains Entanglement 2 and is Burdened: its next Action costs a Power more. You gain a Stanza. | 1 Essence: Every enemy gains Entanglement 4 and is Burdened: its next Action costs a Power more. You gain a Stanza. |
| Campwaith | 3 Power | Every enemy | Deals 6 damage plus half Psyche to every enemy and restores 4 Life plus half Psyche to every ally, half again more for every Stanza you hold, which are all spent. | 2 Essence: Deals 6 damage plus half Psyche to every enemy and restores 4 Life plus half Psyche to every ally, half again more for every Stanza you hold, which you keep. |

## Conditions

| Condition | What it does |
| --- | --- |
| Altered | Turned into something harmless: loses its next two turns. |
| Blaze | Burns 2% of its Life for each level at the start of each of its turns; loses a level at the end of each. |
| Broken | Loses its next turn, and takes half again the damage of every hit until then. |
| Burdened | Its next Action costs a Power more; clears once it acts. |
| Champion | Blows land at three quarters, and Attacks deal 2 more. |
| Confluence | Its next Action costs a Power less for each level; clears once it acts. |
| Dawn | Heals 5% of its Life for each level at the start of each of its turns; loses a level at the end of each. |
| Drawn | Its intents that name an enemy name whoever drew it instead; clears when its turn ends. |
| Dread | Every attribute 1 lower. |
| Entanglement | Its Guard is 5% lower for each level; loses a level at the end of each of its turns. |
| Ether | Its Guard is 5% higher for each level; loses a level at the end of each of its turns. |
| Focused | A quarter more chance of a critical hit. |
| Fracture | Starts its next turn with a Power less for each level; clears when that turn ends. |
| Fury | Attacks deal 3 more damage. |
| Inspired | Every attribute 1 higher. |
| Iron Body | Every blow lands at half. |
| Marked | Takes a quarter more from every blow. |
| Masked | Every strike is a critical hit. |
| Miasma | Deals 5% less damage for each level; loses a level at the end of each of its turns. |
| Mirrored Whole | Until its next turn, every enemy Action aimed at its side lands on the enemy that used it, at full strength. |
| Mirrored | Until its next turn, every enemy Action aimed at its side lands on the enemy that used it, at half strength. |
| Momentum | Its next Action this turn costs a Power less for each level. |
| Night | Loses an Essence for each level at the start of each of its turns; loses a level at the end of each. |
| Quarry | Whoever marked it follows every blow an enemy deals it with a light hit of their own; loses a level at the end of each of its turns. |
| Spark | Takes 1 damage for each level every time it uses an Action; loses a level at the end of each of its turns. |
| Stance | Every blow lands at three quarters. |
| Stanza | A verse sung this fight, kept until a Campwaith spends it. |
| Stunned | Loses its next turn. |
| Vampirism | Heals 5% of the damage it deals for each level; loses a level at the end of each of its turns. |
| Warded | The next blow lands at half. |

| Element | Its burst |
| --- | --- |
| Earth | Bursts into Fracture on the target: a Power less at the start of its next turn for every stack burst. |
| Water | Bursts into Confluence on the burster: their next Action costs a Power less for every stack burst. |
| Fire | Bursts into Blaze on the target: it burns a share of its Life every turn, longer and harder for every stack burst. |
| Air | Bursts into Ether on the burster: their Guard rises for every stack burst. |
| Bolt | Bursts into Spark on the target: it takes damage every time it acts. |
| Poison | Bursts into Miasma on the target: it deals less damage for every stack burst. |
| Bramble | Bursts into Entanglement on the target: its Guard falls for every stack burst. |
| Blood | Bursts into Vampirism on the burster: they heal a share of the damage they deal. |
| Dark | Bursts into Night on the target: it loses Essence at the start of every turn. |
| Light | The one friendly element: its burst heals instead of harming, and leaves Dawn, which heals a share of Life every turn. |

## Placeholder Nightmares

### Wisp

24 Life, 2 Power, 0 Essence, poise 1; weak to Light, resists nothing

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Flicker | 1 Power | One enemy | Deals 2 damage plus half Dexterity. | — |

### Husk

48 Life, 3 Power, 2 Essence, poise 2; weak to Fire, resists Poison

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Bleeding Crunch | 1 Power | One enemy | Deals 2 damage plus half Strength. Lays 1 Blood. | — |
| Ravage | 2 Power | One enemy | Deals 6 damage plus half Strength. | — |
| Snap | 1 Power | One enemy | Deals 2 damage plus half Strength. | — |

### Wraith

36 Life, 3 Power, 4 Essence, poise 3; weak to Light, resists Dark

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Chill | 1 Power | One enemy | Deals 2 damage plus half Dexterity. Lays 1 Earth. | — |
| Hex | 2 Power | One enemy | Deals 4 damage plus half Psyche. Lays 2 Dark. | — |
| Veil | 2 Power | Yourself | It fades from a move aimed at it: Finesse against the mover's Perception. | — |

### Behemoth

120 Life, 4 Power, 0 Essence, poise 5; weak to Bolt, resists nothing

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Crush | 2 Power | One enemy | Deals 10 damage plus half Strength. | — |
| Tremor | 2 Power | Every enemy | Deals 4 damage plus half Strength. Lays 1 Earth. | — |

### Leviathan

480 Life, 4 Power, 0 Essence, poise 8; weak to nothing, resists nothing

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Bite | 2 Power | One enemy | Deals 16 damage plus half Strength. | — |
| Undertow | 3 Power | Every enemy | Deals 8 damage plus half Strength. Lays 1 Earth. | — |

### Golem

56 Life, 4 Power, 0 Essence, poise 4; weak to Water, resists Earth

| Name | Cost | Aim | What it does | Empowered |
| --- | --- | --- | --- | --- |
| Stone Fist | 2 Power | One enemy | Deals 6 damage plus half Strength. Lays 1 Earth. | — |
| Rockslide | 3 Power | Every enemy | Deals 3 damage plus a quarter of Strength. | — |

