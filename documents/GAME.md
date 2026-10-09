# Game
___

## Entities
The units of the game.
___
### Characters
A roster of entities that can be recruited by one player character in order to form a party of allies. Characters have their own progression layer in the RPG format, being able to level up, increase their capacities, and unlock new potentials. The player creates one for themselves at the start of a game, being the Dreamer, a special character tied to the story of the game. There may be enemy characters as well, having the whole system but being hostile to the player.

The characters that may encounter the player and be recruited by them are contained within CHARACTERS.md along with their respective sheets.

None begin the game at the Dreamer's side. They should start alone, and gradually form new connections in the world. Thus, the game should have easy battles around the Tower, the starting point, as to not make the player suffer in lone combat.

### NPCs
Characters that aren't playable, strewn about in the world and able to engage in dialogue and hand out quests. They give life to the world, and have set purposes on the game's story.

### Nightmares
The monsters of the game, being the main enemies of the player. They don't conform to the same system as the characters in the progression sense; they have set values for their fundamentals and attributes, having specific Actions they can do that are independent of the classes and archetypes of the characters. Each has Elements it is weak to and Elements it resists (see Elements and Break), and Conditions it is immune to.

## Combat
Turn-based combat based on classic RPG systems.
___
### Battlefield
One side represents the player party, consisting of 4 characters including the Dreamer, which cannot be excluded from it, and the opposite side represents the enemies. This is a setup similar to how Clair Obscur: Expedition 33 and Persona 5 does its combats: the camera stays at the character whose turn is the current one, with the options of what they may be able to do right there at the side of their 3D model. Each side is a lineup of combatants, one beside the other.

### Actions
What the characters can do on their turns. These come as attacks, special effects and such. Each character has their own Actions alongside the Skills they gain through their Classes and Archetypes. Every Action and every Skill has a cost of Power, a character fundamental.

Power refills at the start of every turn, and Actions and Skills cost 1 to 3 of it, so a turn is usually two or three of them. A turn only ends when the player chooses End Turn; Power left unspent is lost. There is no basic Attack. What a character brings to a fight:

- **Actions:** the character's own, up to 4 of them (CHARACTERS.md). They belong to who the character is, and stay with them whatever their class or archetype.
- **Skills:** basically an Action, but separated from the character, and so a menu of its own in combat. A Class gives 2; an Archetype gives 1, and a second archetype at level 5 brings its own: 4 in all.
- **Passives:** a Race gives 2; an Archetype gives 1 each: 4 in all.
- **Traits:** whatever a trait grants.
- **Items:** using one costs 2 Power.

A fully built character therefore has 4 Passives, 4 Actions and 4 Skills. In combat the four entries of the open menu are chosen with 1, 2, 3 and 4 on a keyboard, which are Square, Triangle, Circle and Cross on a controller; whatever one device can do the other can too.

Most Actions are aimed at one combatant, some at a whole side, some at the user. Nothing in combat is rolled except critical hits: every effect of an Action lands, bent only by the target's Guard, resistances and immunities.

### Empowering
Every Action has one empowered form, authored with it: what it does instead when Essence is spent on it, and how much Essence that costs (for example, Gwynt empowered cleanses every stack instead of one). On the Actions and Skills menus, the player turns Empower on to take an Action up in its empowered form, the menu's cards showing the empowered forms and their Essence while it is on. Once an Action is taken up only its target is chosen: nothing previews what it will do. Essence doesn't come back between turns (only on Rest or through an item), and Night drains it, so it is the reserve kept for the turn that matters. Enemies may empower their Actions the same way, and their intents say so.

### Elements
Responsible for being the engine behind combat. Each element, when applied to a target, grants a stack of itself. The same element cannot be applied more than 3 times to a single combatant. An action that gives a fourth stack of an element bursts the stacks of that element, spending the stacks, causing damage and a specific effect. However, the amount of stacks applied during the burst is infinite, scaling the damage and the effect accordingly. For example: an enemy that has 3 Fire stacks may be the target of an Action that gives 3 more Fire stacks; in that case, 6 Fire stacks burst at the same time.

Elements work both ways: enemies stack and burst elements on the party exactly as the party does on them. Stacks never wear off on their own; they stay until they burst, are spent, or are cleansed.

- **Burst damage** grows non-linearly with the stacks burst, as a triangular number: 4 stacks deal 10 units, 5 deal 15, 6 deal 21. A unit is driven by the burster's attribute tied to that element (placeholder: half of it). Light is the exception: its burst heals the burster instead of harming the target.
- **Burst Conditions** take a level equal to the stacks burst, and lose one level at the end of each of the bearer's turns, going away at zero; Fracture and Confluence instead clear as written below. A bigger burst therefore both hits harder each turn and lasts longer: Blaze from 4 stacks burns 4 + 3 + 2 + 1, from 6 stacks 21.
- **Burster and target:** elements are laid on enemies, and the Condition a burst gives goes by its nature: a positive one (Confluence, Ether, Vampirism, Dawn) goes to the burster, whoever's Action set the burst off, and a negative one (Fracture, Blaze, Spark, Miasma, Entanglement, Night) goes to the target, whoever burst. Nobody lays elements on their own party.
- **Chains:** when one Action sets off more than one burst, each burst after the first deals half again more damage than the one before (placeholder). An Action laying two elements on a target already carrying both is the way to chain.
- **Spending:** some Actions spend a target's stacks of an element instead of adding to them, for a bonus of their own (for example, half again the damage for every Fire stack spent). Spending is a choice between cashing in now and building to a burst.
- **Weaknesses and resistances:** every stack of an element a Nightmare is weak to costs it a point of poise, and bursting that element costs it as many points as the stacks burst. An element it resists lays half its stacks, rounded down.
- **Percentages:** where a Condition works by a percentage equal to its level, each level is worth 5% (placeholder); Blaze's is 2% of Life a level (placeholder).

**Burst Triggers:**
- **Earth:** gives the target the Fracture condition at a level that equals the amount of Earth stacks. *Fracture: reduces the amount of Power that the target will start their next turn with by the amount of Earth stacks. Gets cleared once that turn ends.*
- **Water:** gives the burster the Confluence condition at a level that equals the amount of Water stacks. *Confluence: decreases the Power cost of the entity's next Action with a value equal to the condition's level. Gets cleared once an Action is used.*
- **Fire:** gives the target the Blaze condition at a level that equals the amount of Fire stacks. *Blaze: deals damage per turn to an entity that is a percentage of Life equal to the condition's level.*
- **Air:** gives the burster the Ether condition at a level that equals the amount of Air stacks. *Ether: adds barriers to the entity's Guard equal to the condition's level (placeholder).*
- **Bolt:** gives the target the Spark condition at a level that equals the amount of Bolt stacks. *Spark: deals damage to the entity equal to the condition's level every time that they use an action.*
- **Poison:** gives the target the Miasma condition at a level that equals the amount of Poison stacks. *Miasma: removes a percentage of the entity's damage capability that is equal to the condition's level.*
- **Bramble:** gives the target the Entanglement condition at a level that equals the amount of Bramble stacks. *Entanglement: removes barriers from the entity's Guard equal to the condition's level (placeholder).*
- **Blood:** gives the burster the Vampirism condition at a level that equals the amount of Blood stacks. *Vampirism: heals a value of percentage of damage dealt that is equal to the condition's level.*
- **Dark:** gives the target the Night condition at a level that equals the amount of Dark stacks. *Night: saps Essence equal to the condition's level from the entity at the start of each of its turns.*
- **Light:** gives the burster the Dawn condition at a level that equals the amount of Light stacks, and its burst heals the burster instead of harming the target. *Dawn: heals a percentage of the entity's Life equal to the condition's level at the start of each of its turns.*

These ten are the only Conditions there are, save those that belong to one character's own Actions.

Stacks should be represented by an icon of the respective element under the Life bar of the entity. They shouldn't "stack"; three Fire stacks should be three icons one beside the other. They burst in left-to-right ordering. Example: an entity with 3 Bolt stacks and 3 Fire stacks, if attacked by an Action that gives 1 Bolt and 1 Fire, bursts the Bolt before the Fire. Same element stacks should stick together, however, so an entity with 1 Bolt and 2 Fire, when receiving another Bolt, becomes 2 Bolt and 2 Fire, and not 1 Bolt, 2 Fire, and 1 Bolt. The latter would be unnecessarily confusing.

### Encounters
Responsible for where and how a battle starts. Enemies either roam/wander or have set patrol routes, and when they see the player, they run towards them. If the enemy and the player touch, a combat starts, whoever touched whom: there is no ambush.

The enemies travel in packs when their respective combats are not singular, mimicking the traveling of the party.

### Initiative
The turn order is decided by order of the Dexterity value of each combatant, which is an attribute of the characters that also extends to nightmares. A Nightmare that has just recovered from being Broken acts first.

Once one starts a combat, there's no way to go back. No escape.

### Intents
Let the players plan ahead. Every enemy should declare, at the end of their turn, what they will do on their next one: every Action it will take, in order, the character each one targets, and whether it will be empowered. The declaration should be shown over the enemy, one line per Action, and the character each one names shows an alert on their card, so the players always know who is about to be hit.

An enemy does what it declared whenever it still can. If the character an Action names is no longer available to be targeted, it chooses something else for that Action. An Action that targets the party area lands on them all whether one of the characters is not available to be targeted or not, affecting them as well.

Seeing what an enemy will do is for everyone, but seeing how hard it will land is not. A character with Foresight (the passive of the Oracle archetype) shows the party the values of the intended declared Actions.

An enemy declares the best turn it could take with its whole Power and the Essence it has left. Anything it gains nothing from is not declared. Enemies should also plan around each other's declarations.

### Break
This gives the player a way to turn a fight. Every nightmare has poise, a small pool that its weaknesses wear down. Applying a stack of an element they are weak to, bursting that element (a point per stack burst), receiving a critical hit from an attack, or being dealt too much damage all at once cost the nightmare points of poise. When it reaches zero, it is Broken, losing its next turn and taking half again the damage from every hit until then. Once that turn passes, its Poise is whole again, and it acts first on the following round.

### Scars
When a character's Life reaches 0, they go unconscious, being out of the combat until its end. If that happens, they receive a scar. A scar is a negative value on top of a character's attribute. If what hits the character and zeroes its Life is an Action that uses Strength as a bonus, for example, the character that goes unconscious receives a scar that gives -1 Strength to them, which lasts until they heal themselves at a specialized NPC the player can encounter.

## Sheet
Every character has a character sheet. From the player, to the allies, to the enemies, to the bosses and to the NPCs (which may become additional allies or enemies during quests). This does not mean that general nightmares should have all this, though, because they should be built not necessarily through character aspects, but in terms of different patterns, behaviors, strengths and weaknesses. Nightmares, for example, are a separate thing altogether from characters, although they can sometimes collude with character-type entities such as specific NPCs, and villains.
___

### Information
Responsible to contain general information and lore on a character.

- **Name:** the character's given name.
- **Cognomen:** the character's title or nickname.
- **Story:** the character's backstory and biography.

The player character's cognomen is "Vanquisher of the Night".

### Progression
Responsible to set the overall power level of a character, and how well they can deal with any situation.

- **Level:** the character's current power level. Capped at 10.
- **Experience:** the amount of points needed to increase a level.

Every character, both the player and the allies they can recruit, can be respecced through a Tonic of Rebirth, a special item. This allows the player to change their level benefits, change the characters' traits, classes, and archetypes.

Level Ups should be always synchronized: if the player levels up, all characters, even those that are not in the party, should also level up. The actual level up should be just like in Baldur's Gate 3: the player chooses when to Level Up a character by opening the party menu on pause and seeing a Level Up screen in which it is shown every single thing that was added to the character, and what they can gain from that.

### Attributes
Responsible to affect scaling of Actions and the base value of the fundamentals of a character. Outside of combat, checks in dialogue roll a d20 plus an attribute against a difficulty, the way Disco Elysium resolves its dialogue: a natural 20 always succeeds and a natural 1 always fails, the rolls are seeded, and neither the roll nor the difficulty is ever shown, only whether it succeeded, with criticals highlighted. Every attribute starts from a base value of 1. Every level, a player may give one point to an attribute of their choosing on that character.

- **Strength:** defines the character's physique. Associated with the color Red.
- **Dexterity:** defines the character's motorics. Associated with the color Green.
- **Intellect:** defines the character's mind. Associated with the color Blue.
- **Psyche:** defines the character's soul. Associated with the color Yellow.

### Fundamentals
Responsible to measure the character's resources.

- **Life:** defines the health points of a character. When zeroed, the character goes down, becoming unconscious, and receives scar. If the character already has 3 Scars of any nature, the next time their Life goes down to zero, they die permanently. Refreshes only on Rest or through the usage of an item that heals. Base value: 20 + [(10 + Strength) * Level].
- **Guard:** defines the barriers of a character. A barrier nullifies 75% of the damage of one hit taken, and that hit removes it. Refreshes on every battle start (placeholder). Base value: 1 for every 2 points of Dexterity, the odd point counting (placeholder).
- **Power:** defines the action points of a character. When zeroed, the character cannot use any Actions in battle. Refreshes on every turn start. Base value: 4 + Intellect for every 2 points in it.
- **Essence:** defines the willpower points of a character. It is used to empower Actions. Refreshes only on Rest or through the usage of an item that heals it. Base value: 4 + Psyche for every 2 points in it.

In the Godot game, the player character is a Dreamer, an immortal being. If the Dreamer would take a fourth scar, the battle ends on the spot, the Dreamer falls, and the game returns to the tower instead of the Dreamer dying. Character deaths are permanent, but there should be different difficulties for the game that make them not permanent.

Death coming through a fourth scar is only applicable to allies. Enemy characters should die as soon as their Life hits zero.

### Races
Responsible in giving the character 2 Passives. The world in which the game takes place is a world where the night is eternal, and in the wake of living nightmares, a desert of white sand has been formed, calling all folks from around the land to face the calamity of darkness.

- **Dreamer (Player Character):** bringer of light, an emissary of the Goddess of Darkness sent to vanquish the eternal night and rid the world of the God of Light's nightmares while He slumbers.
- **Human:** an intelligent being of the world, inhabiting it since its origin, able to adapt to any environment.
- **Faerie:** a mystical being of the cosmos born out of the shine of the stars.
- **Daemon:** a mystical being of the occult born out of the shadows of the night.
- **Leshy:** a mystical being of nature born out of the desire of the land.
- **Drake:** a primordial being of the elements born out of the malevolence of the world.
- **Colossus:** a primordial being of the land born out of the benevolence of the world.

### Classes
Responsible to set the base Attributes of a character, and gives the character 2 Skills. A character can have only one Class.

- **Warrior:** +2 Strength, +2 Dexterity.
- **Rogue:** +2 Dexterity, +2 Intellect.
- **Wizard:** +2 Intellect, +2 Psyche.
- **Cleric:** +2 Psyche, +2 Strength.

### Archetypes
Responsible to add to the base Attributes of a character, and to give them 1 Passive and 1 Skill. Characters start with one that need not be associated with their class (a Rogue may be a Bard, a Wizard a Knight), and on level 5 they can get a new one that they can choose freely between all options. With a Tonic of Rebirth, any character can respec their archetypes.

Each race, class and archetype is a very different way of playing the game, and its uniqueness is reflected both in combat and in the overworld. A Hunter has an animal companion that sits beside them in combat and walks beside the party in the overworld: it has no turns of its own, but takes a large part in the Hunter's. A Knight has a mount, and rides it in combat and in the overworld. A Summoner invokes a fifth combatant to the ally side, with its own turns and its own kit, improved by the Summoner's capabilities. A Druid has a transformation, a different model for each character. These belong to the archetype, not to the character: Elinor's lioness fights beside her only while she is a Hunter (as a Knight she would ride it), and Aeron rides his griffin only while he is a Knight. Every character therefore has models and animations for every kit they could take. Characters are unique; classes and archetypes make them differ even more.

- **Warrior Associated:** colored Red.
	- **Barbarian:** +4 Strength.
	- **Gladiator:** +3 Strength, +1 Dexterity.
	- **Knight:** +3 Strength, +1 Intellect.
	- **Paladin:** +3 Strength, +1 Psyche.
	- **Duelist:** +2 Strength, +1 Dexterity, +1 Intellect
	- **Pugilist:** +2 Strength, +1 Dexterity, +1 Psyche
- **Rogue Associated:** colored Green.
    - **Thief:** +4 Dexterity.
    - **Reaver:** +3 Dexterity, +1 Strength.
    - **Sentinel:** +3 Dexterity, +1 Intellect.
    - **Hunter:** +3 Dexterity, +1 Psyche.
    - **Assassin:** +2 Dexterity, +1 Intellect, +1 Strength
    - **Trickster:** +2 Dexterity, +1 Intellect, +1 Psyche
- **Wizard Associated:** colored Blue.
    - **Mage:** +4 Intellect.
    - **Arcanist:** +3 Intellect, +1 Strength.
    - **Alchemist:** +3 Intellect, +1 Dexterity.
    - **Warlock:** +3 Intellect, +1 Psyche.
    - **Summoner:** +2 Intellect, +1 Psyche, +1 Strength
    - **Enchanter:** +2 Intellect, +1 Psyche, +1 Dexterity
- **Cleric Associated:** colored Yellow.
    - **Theurge:** +4 Psyche.
    - **Druid:** +3 Psyche, +1 Strength.
    - **Monk:** +3 Psyche, +1 Dexterity.
    - **Oracle:** +3 Psyche, +1 Intellect.
    - **Bard:** +2 Psyche, +1 Strength, +1 Dexterity
    - **Exorcist:** +2 Psyche, +1 Strength, +1 Intellect

### Traits
Perks a character picks as they level: at some levels, the character is offered a choice of traits, and takes one. A trait may raise an attribute, give a passive, or grant an Action. Each character has their own (CHARACTERS.md); the Dreamer has theirs. A Tonic of Rebirth gives them all back to be chosen again.

### Rings
A ring is the only gear that a character may equip, each having a special effect. A character wears up to five at once, and every one of them counts. Armaments and armor come with the character as their outfits, which can change, but are otherwise just visual, with no real impact on gameplay. In the later development phase, that will be more transparent with model variation and stuff. Rings have different variables:

- **Name:** the ring's name.
- **Tier:** the ring's own level. Can be upgraded in specific locations by a specific NPC.
- **Effect:** the special effect of a particular ring. Can be anything, already coming with the authored rings. The tier of the ring potentializes the effect it has.

### Inventory
General possessions of a character, divided between currencies and Items. These are shared by the party and used by the player either on the overworld or during battles as a separate option any character can use, and the only existing currency is the Sora (a sky fragment).

- **Sora:** exchange currency that can be used in shops.
- **Consumables:** potions (heal a specific fundamental), elixirs (temporarily increase an attribute), and tonics (various effects that can be used outside of battles as well such as the Tonic of Rebirth, which allows the player to respec a character). Using one in-battle costs 2 Power.
- **General Items:** grenades and other simpler goods (a grenade deals some damage and may cause a specific effect to all enemies).
- **Mystic Items:** stuff that impact certain outcomes of the story and can be used for different effects in-battle.
- **Key Items:** quest-specific items that may unlock story, dialogue, or progression on some parts of the game.