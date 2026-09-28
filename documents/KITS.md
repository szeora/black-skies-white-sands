# Kits

> **Placeholders.** GAME.md sets the shape of every kit — a race gives an Action, a Spell and a
> Defiance at 1 each, an archetype the same three at 2 each, a class a passive — but not what they
> do. These are the kits the game plays today, built on the new mechanics (Defiances, element
> stacks and reactions, Fracture) so every system has something to run; Roberto is remaking them,
> and this document goes when his arrive. Names marked *new* are mine; every number is a
> placeholder. Each deed is one `.tres` under `actions/library/`.

## How the numbers read

- **Damage** is a base plus a share of the attribute that drives the deed, the class's own for
  an archetype (Strength for a Warrior, Dexterity for a Rogue, Intellect for a Wizard, Psyche for
  a Cleric). Bolt on the target adds to it, Poison on the striker takes from it, a Fractured target
  takes half again, a Warded one half.
- **The Attack**, every Character's base Action, costs 1 Energy and deals 1 + a quarter of their
  class's attribute. A Character's outfit may give them their own.
- **A test** a deed forces is 10 + the caster's driving attribute; **a contest** pits the caster's
  skill against the target's, ties to the defender. Only a deed's secondary effect (its stacks,
  its Condition, a Defiance's cancel) rides on the roll; its damage always lands.
- **Stacks** wear down by one at the start of the bearer's turn, Bramble only when spent.
- **A Defiance** is readied like any deed, at any point of a turn and one at a time, leaving the
  turn going, and costs its Essence only when it is enacted against an enemy's move. It lapses
  when its holder's turn comes round.

## Classes

| Class | Attributes | Drives | Passive |
| --- | --- | --- | --- |
| Warrior | +2 Strength, +2 Dexterity | Strength | **Bolster**: Attacks deal 1 more damage. |
| Rogue | +2 Dexterity, +2 Intellect | Dexterity | **Precision *(new)***: A tenth more chance of a critical hit on every strike. |
| Wizard | +2 Intellect, +2 Psyche | Intellect | **Attunement**: Every element you apply lands with one more stack. |
| Cleric | +2 Strength, +2 Psyche | Psyche | **Grace**: Every healing you give restores 2 more Life. |

Bolster, Attunement and Grace are names from your old class passives; what they do is new.

## Races

### Dreamer

*Bringer of light, an emissary of the Goddess of Darkness sent to vanquish the eternal night and rid the world of the God of Light's nightmares while He slumbers.*

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Dawn | 1 Energy | one ally | restores 2 + half Psyche Life; 1 Light |
| Spell | Radiance | 1 Power | every enemy | 2 + half Psyche damage |
| Defiance | Daybreak *(new)* | 1 Essence | one ally | 2 Light; strikes first |

### Human

*An intelligent being of the world, inhabiting it since its origin, able to adapt to any environment.*

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Adapt | 1 Energy | self | cleanses harmful stacks and Conditions |
| Spell | Improvise | 1 Power | self | restores 2 Energy |
| Defiance | Resolve *(new)* | 1 Essence | self | Warded; strikes first (only a move aimed at you) |

### Faerie

*A mystical being of the cosmos born out of the shine of the stars.*

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Starlight *(new)* | 1 Energy | one ally | 1 Air |
| Spell | Starfall | 1 Power | one enemy | 4 + half Intellect damage; 1 Bolt |
| Defiance | Flit | 1 Essence | self | cancels the move — if Reflex beats its Perception (only a move aimed at you) |

### Daemon

*A mystical being of the occult born out of the shadows of the night.*

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Siphon | 1 Energy | one enemy | 2 + half Intellect damage; 1 Blood |
| Spell | Umbra | 1 Power | every enemy | 1 Dark |
| Defiance | Shadow Lash *(new)* | 1 Essence | one enemy | 2 Dark; strikes first |

### Leshen

*A mystical being of nature born out of the desire of the land.*

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Take Root | 1 Energy | self | 2 Light |
| Spell | Overgrowth | 1 Power | one enemy | 2 Bramble |
| Defiance | Thornguard *(new)* | 1 Essence | one enemy | 2 + half Strength damage; 1 Bramble; strikes first |

### Drake

*A primordial being of the elements born out of the malevolence of the world.*

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Scorch *(new)* | 1 Energy | one enemy | 2 + half Strength damage; 1 Fire |
| Spell | Dragon's Breath *(new)* | 1 Power | every enemy | 2 + half Intellect damage; 1 Fire |
| Defiance | Scales *(new)* | 1 Essence | self | Warded; strikes first (only a move aimed at you) |

### Colossus

*A primordial being of the land born out of the benevolence of the world.*

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Quake *(new)* | 1 Energy | one enemy | 2 + half Strength damage; 1 Earth |
| Spell | Bulwark *(new)* | 1 Power | self | Stance |
| Defiance | Shelter *(new)* | 1 Essence | self | Warded; takes the blow meant for an ally |

## Archetypes

### Warrior

**Barbarian** — +4 Strength

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Fury | 2 Energy | self | Fury |
| Spell | Frenzy | 2 Power | one enemy | 8 + half Strength damage; 2 Blood |
| Defiance | Retaliate *(new)* | 2 Essence | one enemy | 4 + half Strength damage; strikes first |

**Gladiator** — +3 Strength, +1 Dexterity

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Roar | 2 Energy | every enemy | 1 Earth — unless it passes a test of Instinct |
| Spell | Arena | 2 Power | self | Champion |
| Defiance | Tenacity | 2 Essence | self | restores 2 + half Strength Life; strikes first (only a move aimed at you) |

**Knight** — +3 Strength, +1 Intellect

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Impetus | 2 Energy | one enemy | 6 + half Strength damage (10% crit) |
| Spell | Stance | 2 Power | the whole party | Stance |
| Defiance | Valor | 2 Essence | self | Warded; takes the blow meant for an ally |

**Paladin** — +3 Strength, +1 Psyche

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Judgement | 2 Energy | one enemy | 4 + half Strength damage (10% crit) |
| Spell | Consecrate *(new)* | 2 Power | the whole party | 2 Light |
| Defiance | Aegis *(new)* | 2 Essence | one ally | Warded; strikes first |

**Duelist** — +2 Strength, +1 Dexterity, +1 Intellect

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Lunge *(new)* | 2 Energy | one enemy | 4 + half Strength damage (15% crit); 1 Bolt |
| Spell | Flourish *(new)* | 2 Power | self | Focused |
| Defiance | Riposte *(new)* | 2 Essence | one enemy | 4 + half Strength damage; cancels the move — if Reflex beats its Ferocity (only a move aimed at you) |

**Pugilist** — +2 Strength, +1 Dexterity, +1 Psyche

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Haymaker *(new)* | 2 Energy | one enemy | 4 + half Strength damage; 2 Earth |
| Spell | Iron Body *(new)* | 2 Power | self | Iron Body |
| Defiance | Counter *(new)* | 2 Essence | one enemy | 4 + half Strength damage; strikes first (only a move aimed at you) |

### Rogue

**Thief** — +4 Dexterity

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Pilfer | 2 Energy | one enemy | 4 + half Dexterity damage (30% crit) |
| Spell | Fortune | 2 Power | one ally | Focused |
| Defiance | Slip *(new)* | 2 Essence | self | cancels the move — if Finesse beats its Perception (only a move aimed at you) |

**Reaver** — +1 Strength, +3 Dexterity

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Rend *(new)* | 2 Energy | one enemy | 4 + half Dexterity damage; 2 Blood |
| Spell | Harvest *(new)* | 2 Power | every enemy | 4 + a quarter of Dexterity damage; 1 Blood |
| Defiance | Bloodlet *(new)* | 2 Essence | one enemy | 2 + half Dexterity damage; 2 Blood; strikes first |

**Sentinel** — +3 Dexterity, +1 Intellect

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Pinning Shot *(new)* | 2 Energy | one enemy | 4 + half Dexterity damage; 2 Bolt |
| Spell | Vigilance | 2 Power | the whole party | Focused |
| Defiance | Readiness | 2 Essence | one enemy | 6 + half Dexterity damage (25% crit); strikes first |

**Hunter** — +3 Dexterity, +1 Psyche

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Mark | 2 Energy | one enemy | 2 + half Dexterity damage; Marked |
| Spell | Territory | 2 Power | every enemy | 1 Bramble |
| Defiance | Snare *(new)* | 2 Essence | one enemy | 2 Bramble; strikes first |

**Assassin** — +1 Strength, +2 Dexterity, +1 Intellect

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Rubric | 2 Energy | one enemy | 4 + half Dexterity damage; 2 Poison |
| Spell | Mask | 2 Power | self | Masked |
| Defiance | Garrote *(new)* | 2 Essence | one enemy | 4 + half Dexterity damage (25% crit); 1 Poison; strikes first |

**Trickster** — +2 Dexterity, +1 Intellect, +1 Psyche

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Feint *(new)* | 2 Energy | one enemy | 4 + half Dexterity damage (15% crit); 1 Dark |
| Spell | Misdirection *(new)* | 2 Power | every enemy | 2 Dark — unless it passes a test of Wisdom |
| Defiance | Mirror Image *(new)* | 2 Essence | self | cancels the move — if Deception beats its Perception (only a move aimed at you) |

### Wizard

**Mage** — +4 Intellect

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Arc *(new)* | 2 Energy | one enemy | 4 + half Intellect damage; 2 Bolt |
| Spell | Divergence | 2 Power | every enemy | 4 + half Intellect damage; 1 Fire |
| Defiance | Convergence | 2 Essence | one enemy | cancels the move — if Logic beats its Volition (only a Spell) |

**Arcanist** — +1 Strength, +3 Intellect

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Spark | 2 Energy | one enemy | 4 + half Intellect damage; 2 Fire |
| Spell | Rift | 2 Power | one enemy | 10 + half Intellect damage |
| Defiance | Barrier | 2 Essence | one ally | Warded; strikes first |

**Alchemist** — +1 Dexterity, +3 Intellect

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Elixir | 2 Energy | one ally | restores 4 + half Intellect Life; 1 Water |
| Spell | Alteration | 2 Power | one enemy | Altered — unless it passes a test of Endurance |
| Defiance | Flashbang *(new)* | 2 Essence | one enemy | cancels the move — unless it passes a test of Reflex |

**Warlock** — +3 Intellect, +1 Psyche

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Malice | 2 Energy | one enemy | 4 + half Intellect damage; 2 Dark |
| Spell | Horror | 2 Power | every enemy | 4 + a quarter of Intellect damage; Dread — unless it passes a test of Volition |
| Defiance | Contract | 2 Essence | one enemy | 2 + half Intellect damage; 2 Blood; strikes first |

**Summoner** — +1 Strength, +2 Intellect, +1 Psyche

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Familiar *(new)* | 2 Energy | one enemy | 4 + half Intellect damage; 1 Earth |
| Spell | Swarm *(new)* | 2 Power | every enemy | 4 + a quarter of Intellect damage; 1 Poison |
| Defiance | Guardian Spirit *(new)* | 2 Essence | self | Warded; takes the blow meant for an ally |

**Enchanter** — +1 Dexterity, +2 Intellect, +1 Psyche

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Empower *(new)* | 2 Energy | one ally | Fury |
| Spell | Haste *(new)* | 2 Power | the whole party | 2 Air |
| Defiance | Glamour *(new)* | 2 Essence | one enemy | cancels the move — if Rhetoric beats its Volition |

### Cleric

**Theurge** — +4 Psyche

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Mend | 2 Energy | one ally | restores 6 + half Psyche Life |
| Spell | Sanctuary | 2 Power | the whole party | restores 4 + a quarter of Psyche Life; 1 Light |
| Defiance | Communion | 2 Essence | one ally | restores 4 + half Psyche Life; strikes first |

**Druid** — +1 Strength, +3 Psyche

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Thornlash *(new)* | 2 Energy | one enemy | 4 + half Psyche damage; 1 Bramble |
| Spell | Dominion | 2 Power | every enemy | 2 + a quarter of Psyche damage; 1 Bramble |
| Defiance | Regrowth *(new)* | 2 Essence | one ally | restores 2 + a quarter of Psyche Life; 2 Light; strikes first |

**Monk** — +1 Dexterity, +3 Psyche

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Palm | 2 Energy | one enemy | 4 + half Psyche damage; Stunned — unless it passes a test of Endurance |
| Spell | Balance | 2 Power | the whole party | 1 Water, cleanses harmful stacks and Conditions |
| Defiance | Karma | 2 Essence | one enemy | 4 + half Psyche damage; strikes first (only a move aimed at you) |

**Oracle** — +1 Intellect, +3 Psyche

*Passive — Foresight:* The party sees how hard each enemy's declared move will land.

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Presage | 2 Energy | one ally | Warded |
| Spell | Reversal | 2 Power | one enemy | Stunned — if Volition beats its Logic |
| Defiance | Foretold *(new)* | 2 Essence | one enemy | cancels the move — if Wisdom beats its Deception |

**Bard** — +1 Strength, +1 Dexterity, +2 Psyche

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Mockery *(new)* | 2 Energy | one enemy | 4 + half Psyche damage; Dread — unless it passes a test of Volition |
| Spell | Anthem *(new)* | 2 Power | the whole party | Inspired |
| Defiance | Countersong *(new)* | 2 Essence | one enemy | cancels the move — if Performance beats its Volition (only a Spell) |

**Exorcist** — +1 Strength, +1 Intellect, +2 Psyche

| | Name | Cost | Aim | What it does |
| --- | --- | --- | --- | --- |
| Action | Rebuke *(new)* | 2 Energy | one enemy | 4 + half Psyche damage (10% crit) |
| Spell | Exorcism *(new)* | 2 Power | every enemy | 4 + a quarter of Psyche damage |
| Defiance | Abjure *(new)* | 2 Essence | one enemy | cancels the move — unless it passes a test of Volition |

## Conditions the kits lay

| Condition | Lasts | Does |
| --- | --- | --- |
| Fractured | 1 turn | Loses its next turn, and takes half again the damage of every hit until then. |
| Warded | until struck, 2 turns at most | The next blow lands at half. |
| Stance | 2 turns | Every blow lands at three quarters. |
| Fury | 3 turns | Attacks deal 3 more damage. |
| Champion | 3 turns | Blows land at three quarters, and Attacks deal 2 more. |
| Iron Body | 2 turns | Every blow lands at half. |
| Focused | 2 turns | A quarter more chance of a critical hit. |
| Masked | 2 turns | Every strike is a critical hit. |
| Marked | 3 turns | Takes a quarter more from every blow. |
| Dread | 2 turns | Every attribute 1 lower. |
| Inspired | 3 turns | Every attribute 1 higher. |
| Stunned | 1 turn | Loses its next turn. |
| Altered | 2 turns | Turned into something harmless: loses its next two turns. |

## Placeholder Nightmares

| Nightmare | Life | Energy / Power / Essence | Poise | Weak to | Resists | Deeds |
| --- | --- | --- | --- | --- | --- | --- |
| Wisp | 24 | 2 / 0 / 0 | 1 | light | — | Flicker |
| Husk | 48 | 3 / 0 / 2 | 2 | fire | poison | Bleeding Crunch, Ravage, Snap |
| Wraith | 36 | 3 / 6 / 4 | 3 | light | dark | Chill, Hex, Veil |
| Behemoth | 120 | 4 / 0 / 0 | 5 | bolt | — | Crush, Tremor |
| Leviathan | 480 | 4 / 0 / 0 | 8 | — | — | Bite, Undertow |
| Golem | 56 | 4 / 0 / 0 | 4 | water | earth | Stone Fist, Rockslide |

*Bleeding Crunch* and *Ravage* are the names from your combat mockup.
