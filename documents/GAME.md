# Game
___

## Entities
The units of the game.
___
### Characters
A roster of entities that can be recruited by one player character in order to form a party of allies. Characters have their own progression layer in the RPG format, being able to level up, increase their capacities, and unlock new potentials. The player creates one for themselves at the start of a game, being the Dreamer, a special character tied to the story of the game. There may be enemy characters as well, having the whole system but being hostile to the player.

The characters that may encounter the player and be recruited by them are contained within CHARACTERS.md along with their respective sheets.

**Leshen:**
- Orin (Warrior Duelist) M
- Mistra (Rogue Thief) F
- Theron (Wizard Alchemist) M
- Erinna (Cleric Druid) F
**Drakes:**
- Riven (Warrior Barbarian) F
- Neve (Rogue Assassin) M
- Maelor (Wizard Enchanter) M
- Nuria (Cleric Monk) F
**Colossi:**
- Ur (Warrior Pugilist) M
- Bren (Rogue Sentinel) M
- Dorn (Wizard Summoner) M
- Wyn (Cleric Theurge) F

None begin the game at the Dreamer's side. They should start alone, and gradually form new connections in the world. Thus, the game should have easy battles around the Tower, the starting point, as to not make the player suffer in lone combat.

### NPCs
Characters that aren't playable, strewn about in the world and able to engage in dialogue and hand out quests. They give life to the world, and have set purposes on the game's story.

### Nightmares
The monsters of the game, being the main enemies of the player. They don't conform to the same system as the characters in the progression sense; they have set values for their fundamentals and attributes, having specific actions and spells they can do that are independent of the classes and archetypes of the characters.

## Combat
Turn-based combat based on classic RPG systems.
___
### Battlefield
One side represents the player party, consisting of 4 characters including the Dreamer, which cannot be excluded from it, and the opposite side represents the enemies. This is a setup similar to how Clair Obscur: Expedition 33 and Persona 5 does its combats: the camera stays at the character whose turn is the current one, with the options of what they may be able to do right there at the side of their 3D model. Each side is a lineup of combatants, one beside the other.

### Actions
What the characters can do on their turns. These come as attacks, special effects and such. Each character has their own Actions alongside the ones they gain through their Races, Classes, Archetypes, and Traits. Every Action has a cost of Power, a character fundamental.

### Elements
Responsible for being the engine behind combat. Each element, when applied to a target, grants a stack of itself. The same element cannot be applied more than 3 times to a single enemy. An action that gives a fourth stack of an element bursts the stacks of those elements, spending the stacks, causing damage and a specific effect that. However, the amount of stacks applied during the burst is infinite, scaling the damage and the effect accordingly. For example: an enemy that has 3 Fire stacks may be the target of an Action that gives 3 more Fire stacks; in that case, 6 Fire stacks burst at the same time. That should be encouraged through a non-linear scaling to burst damage.

**Burst Triggers:**
- **Earth:** gives the target the Fracture condition at a level that equals the amount of Earth stacks. *Fracture: reduces the amount of Power that the target will start their next turn with by the amount of Earth stacks. Gets cleared once that turn ends.*
- **Water:** gives the burster the Confluence condition at a level that equals the amount of Water stacks. *Confluence: decreases the Power cost of the entity's next Action with a value equal to the condition's level. Gets cleared once an Action is used.*
- **Fire:** gives the target the Blaze condition at a level that equals the amount of Fire stacks. *Blaze: deals damage per turn to an entity that is a percentage of Life equal to the condition's level.*
- **Air:** gives the burster the Ether condition at a level that equals the amount of Air stacks. *Ether: adds a value of percentage to the entity's Guard that is equal to the condition's level.*
- **Bolt:** gives the Spark condition at a level that equals the amount of Bolt stacks. *Spark: deals damage to the entity equal to the condition's level every time that they use an action.*
- **Poison:** gives the Miasma condition at a level that equals the amount of Poison stacks. *Miasma: removes a percentage of the entity's damage capability that is equal to the condition's level.*
- **Bramble:** gives the target the Entanglement condition at a level that equals the amount of Bramble stacks. *Entanglement: reduces a value of percentage to the entity's Guard that is equal to the condition's level.*
- **Blood:** gives the burster the Vampirism condition at a level that equals the amount of Blood stacks. *Vampirism: heals a value of percentage of damage dealt that is equal to the condition's level.*
- **Dark:** gives the target the Night condition at a level that equals the amount of Dark stacks. each stack saps that much Essence of the target on the start of the target's turns.
- **Light:** each stack heals that much Life of the target on the start of the target's turns.

Stacks should be represented by an icon of the respective element under the Life bar of the entity. They shouldn't "stack"; three Fire stacks should be three icons one beside the other. They burst in left-to-right ordering. Example: an entity with 3 Bolt stacks and 3 Fire stacks, if attacked by an Action that gives 1 Bolt and 1 Fire, bursts the Bolt before the Fire. Same element stacks should stick together, however, so an entity with 1 Bolt and 2 Fire, when receiving another Bolt, becomes 2 Bolt and 2 Fire, and not 1 Bolt, 2 Fire, and 1 Bolt. The latter would be unnecessarily confusing.

### Encounters
Responsible for where and how a battle starts. Enemies either roam/wander or have set patrol routes, and when they see the player, they run towards them. If the enemy and the player touch, a combat starts, whoever touched whom: there is no ambush.

The enemies travel in packs when their respective combats are not singular, mimicking the traveling of the party.

### Initiative
The turn order is decided by order of the Dexterity value of each combatant, which is an attribute of the characters that also extends to nightmares.

Once one starts a combat, there's no way to go back. No escape.

### Intents
Let the players plan ahead. Every enemy should declare, at the end of their turn, what they will do on their next one: the action/spell/defiance and the character they will target. The declaration should be shown over the enemy as a line, so the players always know who is about to be hit and from where.

An enemy does what it declared whenever it still can. If the character it names is no longer available to be targeted, it declares something else. An action/spell/defiance that targets the party area lands on them all whether one of the characters is not available to be targeted or not, affecting them as well.

Seeing what an enemy will do is for everyone, but seeing how hard it will land is not. A character with Foresight (the passive of the Oracle archetype) shows the party the values of the intended declared action/spell/defiance.

An enemy declares the best action/spell/defiance it could take with their whole Energy/Power/Essence. Anything it gains nothing from is not declared. Enemies should also plan around each other's declarations.

### Fracture
This gives the player a way to turn a fight. Every nightmare has poise, a small pool that its weaknesses wear down. Applying a stack of an element they are weak to, receiving a critical hit from an attack, or being dealt too much damage all at once cost the nightmare points of poise. When it reaches zero, it is Fractured, losing its next turn and taking half again the damage from every hit until then. Once that turn passes, its Poise is whole again, and it acts first on the following round.

### Scars
When a character's Life reaches 0, they go unconscious, being out of the combat until its end. If that happens, they receive a scar. A scar is a negative value on top of a character's attribute. If what hits the character and zeroes its Life is an action/spell/defiance that uses Strength as a bonus, for example, the character that goes unconscious receives a scar that gives -1 Strength to them, which lasts until they heal themselves at a specialized NPC the player can encounter.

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
Responsible to affect scaling of actions/spells/defiances and the base value of the fundamentals and the skills of a character. Every attribute starts from a base value of 1. Every level, a player may give one point to an attribute of their choosing on that character.

- **Strength:** defines the character's physique. Associated with the color Red.
- **Dexterity:** defines the character's motorics. Associated with the color Green.
- **Intellect:** defines the character's mind. Associated with the color Blue.
- **Psyche:** defines the character's soul. Associated with the color Yellow.

### Fundamentals
Responsible to measure the character's resources.

- **Life:** defines the health points of a character. When zeroed, the character goes down, becoming unconscious, and receives scar. If the character already has 3 Scars of any nature, the next time their Life goes down to zero, they die permanently. Refreshes only on Rest or through the usage of an item that heals. Base value: 20 + [(10 + Strength) * Level].
- **Energy:** defines the action points of a character. When zeroed, the character cannot use any Actions in battle. Refreshes every turn start. Base value: 3 + Dexterity for every 2 points in it.
- **Power:** defines the spell points of a character. When zeroed, the character cannot cast any Spells in battle. Refreshes only on Rest or through the usage of an item that heals. Base value: 3 + Intellect for every 2 points in it.
- **Essence:** defines the willpower points of a character. When zeroed, the character cannot use any Defiances in battle. Refreshes only on Rest or through the usage of an item that heals. Base value: 3 + Psyche for every 2 points in it.

In the Godot game, the player character is a Dreamer, an immortal being. If the Dreamer would take a fourth scar, the battle ends on the spot, the Dreamer falls, and the game returns to the tower instead of the Dreamer dying. Character deaths are permanent, however, but there should be different difficulties for the game that make them not permanent.

Death coming through a fourth scar is only applicable to allies. Enemy characters should die as soon as their Life hits zero.

### Skills
Responsible to measure the results of character actions with Tests, or to fight an enemy through a Contest. Tests have a set difficulty class that the character must succeed against through the value of their Skill, while Contests are a fight between each contestant's respective Skill (for example, an Action that contests the caster's Ferocity against the target's Reflex may have its secondary effect fail if the target's Reflex is superior). Tests will be more common in dialogue, while Contests will be more common in combat, but both can happen at both instances.

A test is a d20 plus the skill against the difficulty, and a contest is a d20 plus the skill for each side, with the defender winning ties. Advantage rolls two d20 and keeps the highest, while disadvantage keeps the lowest. A natural 20 is a critical success, and a natural 1 is a critical failure. The rolls are seeded, and every preview may show the chance of success. This should mimic Disco Elysium's way of resolving things through dialogue, and Baldur's Gate 3 way of resolving things through combat immediate calculations. No need to ever show the results of a roll or the value of a difficulty class, though, only if it was a success or a failure, with criticals being highlighted.

The difficulty of a test that an action/spell/defiance forces on someone is 10 + the caster's attribute that drives the ability (Strength for Warrior archetypes, Dexterity for Rogue ones, Intellect for Wizard ones, and Psyche for Cleric ones).

- **Strength Associated:**
    - **Ferocity:** the power to do impetuous violence.
    - **Endurance:** the power to resist with muscle.
    - **Instinct:** the fight or flight response.
    - **Connection:** the physical touch with the environment.
- **Dexterity Associated:**
    - **Reflex:** the evasion capacity.
    - **Finesse:** the skillful stealth ability.
    - **Perception:** the power to perceive everything.
    - **Interaction::** the ability to interface with anything.
- **Intellect Associated:**
    - **Logic:** the mind's power to solve puzzles.
    - **Wisdom:** the mind's ability to secure information.
    - **Rhetoric:** the ability to suggest and persuade.
    - **Deception:** the ability to deceive and lie.
- **Psyche Associated:**
    - **Volition:** the willpower to act as yourself.
    - **Empathy:** the ability to connect with others.
    - **Intimidation:** the power to exert pressure.
    - **Performance:** the skill to act and perform.

### Races
Responsible in giving a special Action, a special Spell, and a special Defiance for the character, each costing 1 Energy, 1 Power, and 1 Essence, respectively. The world in which the game takes place is a world where the night is eternal, and in the wake of living nightmares, a desert of white sand has been formed, calling all folks from around the land to face the calamity of darkness.

- **Dreamer (Player Character):** bringer of light, an emissary of the Goddess of Darkness sent to vanquish the eternal night and rid the world of the God of Light's nightmares while He slumbers.
- **Human:** an intelligent being of the world, inhabiting it since its origin, able to adapt to any environment.
- **Faerie:** a mystical being of the cosmos born out of the shine of the stars.
- **Daemon:** a mystical being of the occult born out of the shadows of the night.
- **Leshen:** a mystical being of nature born out of the desire of the land.
- **Drake:** a primordial being of the elements born out of the malevolence of the world.
- **Colossus:** a primordial being of the land born out of the benevolence of the world.

### Classes
Responsible to set the base Attributes of a character, and gives the character a passive that can benefit them in battle. A character can have only one Class.

- **Warrior:** +2 Strength, +2 Dexterity.
- **Rogue:** +2 Dexterity, +2 Intellect.
- **Wizard:** +2 Intellect, +2 Psyche.
- **Cleric:** +2 Psyche, +2 Strength.

### Archetypes
Responsible to give the character a special action, a special spell, and a special defiance. They cost 2 Energy, 2 Power, and 2 Essence, respectively. Characters start with one that should be associated with their class, and on level 5 they can get a new one that they can choose freely between all options. With a Tonic of Rebirth, any character can respec their archetypes.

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

### Rings
A ring is the only gear that a character may equip, each having a special effect. Armaments and armor come with the character as their outfits, which can change, but are otherwise just visual, with no real impact on gameplay. In the later development phase, that will be more transparent with model variation and stuff. Rings have different variables:

- **Name:** the ring's name.
- **Tier:** the ring's own level. Can be upgraded in specific locations by a specific NPC.
- **Effect:** the special effect of a particular ring. Can be anything, already coming with the authored rings. The tier of the ring potentializes the effect it has.

### Inventory
General possessions of a character, divided between currencies and Items. These are shared by the party and used by the player either on the overworld or during battles as a separate option any character can use, and the only existing currency is the Sora (a sky fragment).

- **Sora:** exchange currency that can be used in shops.
- **Consumables:** potions (heal a specific fundamental), elixirs (temporarily increase an attribute), and tonics (various effects that can be used outside of battles as well such as the Tonic of Rebirth, which allows the player to respec a character). Using one in-battle costs 2 Energy.
- **General Items:** grenades and other simpler goods (a grenade deals some damage and may cause a specific effect to all enemies).
- **Mystic Items:** stuff that impact certain outcomes of the story and can be used for different effects in-battle.
- **Key Items:** quest-specific items that may unlock story, dialogue, or progression on some parts of the game.