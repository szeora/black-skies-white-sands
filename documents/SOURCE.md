# Source

The game's fountain of truth for its systems.

## Entities
The units of the game.

### Characters
A roster of entities that can be recruited by the player character in order to form a party of allies. Characters have their own progression layer in the RPG format, being able to level up, increase their capacities, and unlock new potentials. The player creates one for themselves at the start of a game, being the Dreamer, a special character tied to the story of the game. There may be enemy characters as well, having the whole system but being hostile to the player.

The characters that may encounter the player and be recruited by them are contained within the Identities part of the Progression section of this document.

None begin the game at the Dreamer's side, who should start alone and gradually form new connections in the world. Thus, the game should have easier battles at the starting point close to the Tower as to not make the player suffer in lone combat.

Each playable character of the player's party should have their own Quest. The only questlines of the game, besides the main ones that are tied exclusively to the Dreamer, should be party characters' quests. Each of them should have two distinct possible conclusions, one being considered the good ending for their character arcs, and the other being the bad ending. Regardless, each conclusion should give a different power up to the character. The Dreamer, though, should be able to attain up to 3 power ups along their journey.

### NPCs
Characters that aren't playable, strewn about in the world and able to engage in dialogue and give progress to the player's main questline. They give life to the world, and have set purposes on the game's story.

Some of them may be merchants, smiths, or healers.

### Nightmares
The monsters of the game, being the main enemies of the player. They don't conform to the same system as the characters in the progression sense; they have set values for their attributes and stats, having specific Actions they can do that are independent of the classes and archetypes of the characters. Each of them have Elements they are weak to and Elements they resist (see Elements and Break), and Conditions they are immune to.

## Combat
Currently W.I.P., but should generally follow what's already implemented in the game.

## Progression
Responsible to set the overall power level of a character, and how well they can deal with any situation they encounter.

- **Level:** the current power level, capped at 20.
- **Experience:** the amount of points needed to increase a level.

Level Ups should always be synchronized, being something shared by the whole party. The actual level up should work a little differently than regular RPGs, though: a character will stay at its level until the player interacts with them in the Party screen, where they can activate a Level Up of any particular eligible character 

A character can rise up to Level 20, and their own progression is divided into 5 fronts, each taking up to 4 levels:
- **Attribute:** Enhancements of +1 of value to a specific Attribute per level.
- **Identity:** Passives and Actions exclusive to that specific Character. In the game, besides the player character, the only Dreamer, there should be 24 others, being 4 for each of the other Races, which have passives of their own.
- **Class:** Passives and Actions of the particular Class of a Character.
- **Archetype 1:** Passives and Actions and Skills of the first Archetype of that Character.
- **Archetype 2:** Passives and Actions and Skills of the second Archetype of that Character.

Each of the first 4 fronts have progression Trait trees that the player can choose and select. For example, attaining the first level on a character allows for the player to increase a level on any of the available fronts, and, besides the Attribute enhancements which have four set options each time, all of the fronts have specific Passives or Actions that the player can choose for that particular level; these are progression trees: 4 options to each of the 4 levels of each of the four first fronts described.

As the levels rise, so do the Action costs and the strength of their effects. Elements should be rarer in general, but still a very poignant system of combat.

Each Identity, each Class, and each Archetype should have their own respective systems, implemented through their Actions. The levels on each front should be like this: 2 Actions with the same Power cost and Essence empowerment cost equal to the level value, and 2 Passives, which don't have costs associated with them since they are not active resources.

Classes and Archetypes give starter Attributes to a character, while their Identities, associated with their own stories and questlines, bring their starter cognomens, rings, classes and archetypes. Race is the only thing that cannot be changed through Tonics of Rebirth, which allow a character to go back to Level 0 and do all level ups that the party level allows, essentially reseting their builds. Those should be very expensive items.

Identities, Classes and Archetypes should have their own base Passives that the characters should start with.

Characters start at level 0, and can choose a second Archetype when they reach level 10.

The only Actions that a character at level 0 may have are:
1. **Attack (1 Power):** Attacks one enemy. *Empowered (1 Essence): Lays 1 stack of a random Element that the character has affinity to.*
2. **Block (2 Power):** Gains 1 Guard. *Empowered (2 Essence): Gains 1 more.*
3. **Spell (3 Power):** Lays 2 stacks of a random Element that the character has affinity to. *Empowered (3 Essence): Lays 2 more.*

### Races
Responsible in giving the character their story and culture. This doesn't have any impact on combat gameplay, but it has some hidden passives that can be felt by exploring the overworld.

**Dreamer**
Bringer of light, an emissary of the Twin Moons sent to vanquish the Nightmares and rid the world of Arcane Dregs. A race reserved to the player character.

**Human**
An intelligent being of the world, inhabiting it since its origin and able to adapt to any environment. They are ruled by Alma, the Olrún of Change.

**Faerie**
A mystical being of the world, born out of the shine of the stars. They are ruled by Célios, the Olrún of Regression.

**Daemon**
An intelligent being of the world, born out of the shadows of the night. They are ruled by Nír, the Olrún of Equilibrium.

**Leshy**
A mystical being of the world, born out of the desire of the land. They are ruled by Mylthár, the Olrún of Creation.

**Dragon**
A primordial being of the world, born out of the malevolence of the elements. They are ruled by Lugalách, the Olrún of Domination.

**Colossus**
A primordial being of the world, born out of the benevolence of the elements. They are ruled by Helmorá, the Olrún of Revocation.

The ones above are the only ones that can be seen on playable characters of the game. There are, however, four more Races, which can be found in NPCs around the world.

**Revenant**
An eerie being of the world, born out of the souls of the damned. They are ruled by Panthos, the Olrún of Calamity.

**Wyrm**
An eerie being of the world, born out of the curiosity of the skies. They are ruled by Hálrion, the Olrún of Perpetuity.

**Triton**
A strange being of the world, born out of the unknown of the seas. They are ruled by Calathea, the Olrún of Convergence.

**E**
A strange being of the world, born out of the light of the forgotten star. They are ruled by Ouros, the Olrún of Divergence.

### Attributes
The base value for an Attribute is 1.

**Strength**
Associated with the red color, as does the Warrior Class.
- Increases the base Life (30) of a character by its value multiplied by the Level. Life can only be restored through Rest or by the usage of an Item, being the primary resource for health of a character that, when zeroed, makes the character go unconscious and receive a Scar (a -1 to a random Attribute). If the character already has 3 Scars of any nature, the next time their Life goes down to zero, they die permanently. Scars can be healed only through a Healer or by the usage of an Item, never by Rest. Also, the Scars are only applicable to allies, and enemy characters should immediately die as soon as their Life hits zero.
- Increases the effects of ferocity-associated Passives, Actions, and Rings.

**Dexterity**
Associated with the green color, as does the Rogue Class.
- Increases the base Guard (1) of a character by its value. Guard can only be restored through Rest or by the usage of an Item, being the secondary resource for health of a character, nullifying 75% of damage and spending itself when an attack reaches the character.
- Increases the effects of finesse-associated Passives, Actions, and Rings.

**Intellect**
Associated with the blue color, as does the Wizard Class.
- Increases the base Power (3) of a character by its value. Power is restored every start of Turn, being the primary resource for Actions.
- Increases the effects of magic-associated Passives, Actions, and Rings.

**Psyche**
Associated with the yellow color, as does the Cleric Class.
- Increases the base Essence (3) of a character by its value. Essence can only be restored through Rest or by the usage of an Item, being the secondary resource for Actions through Empowerment.
- Increases the effects of divinity-associated Passives, Actions, and Rings.

### Identities

**Player Character**
*Vanquisher of the Night*
Dreamer / ??? / ???
Affinity to Light and Dark
Starlight (Starter Ring)
E (Starter Passive): When vanquishing an enemy, gain 1 additional Guard and restore 1 Essence.
- **Level 1:**
	1. **Caehór (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **Thorim (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Aeron Griffiths**
*Young Gryffin*
Human / Wizard / Knight
Eagle Talisman (Starter Ring)
- **Level 1:**
	1. **Toriad (1 Power):** Strikes one enemy. If that enemy's intent names an ally, it names Aeron instead. *Empowered (1 Essence): Also lays 1 Air.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **Berlewyg (2 Power):** Strikes every enemy, dealing half again for every enemy intent that names Aeron. *Empowered (2 Essence): Also lays 1 Air.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **Gwynt (3 Power):** Every ally loses the last harmful stack laid on them. *Empowered (3 Essence): All the stacks taken are laid on one enemy.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **? (4 Power):** Every ally transfers their harmful stacks to Aeron, and all Bursts are instead redirected to the enemies, divided equally. *Empowered (4 Essence): Also lays 2 Bolt.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Elinor Llewellyn**
*Leonine Bloodhound*
Human / Warrior / Hunter
Arrowhead Sigil (Starter Ring)
- **Level 1:**
	1. **Arogl (1 Power):** Marks one enemy (Marked 1: every ally's blow on a Marked enemy is followed by a light hit from Elinor). *Empowered (1 Essence): Marked 2: two light hits.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **Helfa (2 Power):** Strikes one enemy. If that enemy falls, all other enemies get one stack of Marked. *Empowered (2 Essence): If the enemy falls, Elinor's next Action this turn costs no Power.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **Neidio (3 Power):** Strikes a Marked enemy once for every elemental stack it carries. Each hit can be a critical. *Empowered (3 Essence): Every strike lays 1 Blood.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **? (4 Power):** Lays a stack of Blood for every stack of Marked on every enemy. *Empowered (4 Essence): Also strike all enemies.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Gwendolyn Morgan**
*Mirror Maiden*
Human / Cleric / Arcanist
Beloved Nightsbane (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Idris Trevelyan**
*Traveling Minstrel*
Human / Rogue / Bard
Elk Signet (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Sharona**
*E*
Faerie / Cleric / Paladin
Healing Gem (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Illyas**
*E*
Faerie / Warrior / Trickster
Burning Hands (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Illyana**
*E*
Faerie / Wizard / Oracle
Hallowed Censer (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Belanor Rioswarn**
*E*
Faerie / Rogue / Enchanter
Célios Blessing (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Danteros Caelamir**
*E*
Daemon / Warrior / Gladiator
Nír Epitaph (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Astraros**
*E*
Daemon / Rogue / Reaver
Bloodletter (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Pandemonica**
*E*
Daemon / Cleric / Exorcist
Chaos Shimmer (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Lunarica**
*E*
Daemon / Wizard / Mage
Moon Shard (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Velyar Vallandir**
*E*
Leshy / Rogue / Duelist
Heart of Mylthár (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Amora**
*E*
Leshy / Wizard / Thief
Shiny Thing (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Vedomar**
*E*
Leshy / Cleric / Alchemist
Brewer's Mark (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Jareva**
*E*
Leshy / Warrior / Druid
Nature's Call (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Veyrath**
*E*
Dragon / Warrior / Barbarian
Claw of Lugalách (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Naeve**
*E*
Dragon / Cleric / Assassin
Witch Slayer (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Eldryn**
*Scourge of Bellásco*
Dragon / Wizard / Warlock
Black Crow (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Nyrun**
*E*
Dragon / Rogue / Monk
Fang of Lugalách (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Ur**
*E*
Colossus / Warrior / Pugilist
E (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Bren**
*E*
Colossus / Rogue / Sentinel
E (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Dorn**
*E*
Colossus / Wizard / Summoner
E (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Wyn**
*E*
Colossus / Cleric / Theurge
E (Starter Ring)
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

### Classes

**Warrior**
+2 Strength / +2 Dexterity
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **Fortress (Passive):** Guard nullifies 100% of damage instead of only 75%.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Rogue**
+2 Dexterity / +2 Intellect
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Wizard**
+2 Intellect / +2 Psyche
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **Overflow (Passive):** The first Action each turn costs 1 less Power.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Cleric**
+2 Psyche / +2 Strength
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

### Archetypes

**Barbarian**
+4 Strength
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Gladiator**
+3 Strength / +1 Dexterity
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Knight**
+3 Strength / +1 Intellect
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Paladin**
+3 Strength / +1 Psyche
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Duelist**
+2 Strength / +2 Dexterity
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Thief**
+4 Dexterity
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Assassin**
+3 Dexterity / +1 Strength
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Sentinel**
+3 Dexterity / +1 Intellect
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Hunter**
+3 Dexterity / +1 Psyche
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Trickster**
+2 Dexterity / +2 Intellect
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Mage**
+4 Intellect
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Arcanist**
+3 Intellect / +1 Strength
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Alchemist**
+3 Intellect / +1 Dexterity
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Enchanter**
+3 Intellect / +1 Psyche
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Summoner**
+2 Intellect / +2 Psyche
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Oracle**
+4 Psyche
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Warlock**
+3 Psyche / +1 Strength
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Monk**
+3 Psyche / +1 Dexterity
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Bard**
+3 Psyche / +1 Intellect
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.

**Druid**
+2 Psyche / +2 Strength
- **Level 1:**
	1. **E (1 Power):** E. *Empowered (1 Essence): E.*
	2. **E (1 Power):** E. *Empowered (1 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 2:**
	1. **E (2 Power):** E. *Empowered (2 Essence): E.*
	2. **E (2 Power):** E. *Empowered (2 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 3:**
	1. **E (3 Power):** E. *Empowered (3 Essence): E.*
	2. **E (3 Power):** E. *Empowered (3 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.
- **Level 4:**
	1. **E (4 Power):** E. *Empowered (4 Essence): E.*
	2. **E (4 Power):** E. *Empowered (4 Essence): E.*
	3. **E (Passive):** E.
	4. **E (Passive):** E.