> **Deprecated (September 2026).** Superseded by `documents/GAME.md`, the reworked design.
> Anything here that GAME.md does not carry is obsolete: areas, positioning, hazards,
> armaments, armors, amulets, throwing, Guard and the old archetype kits. Kept for reference
> only; nothing in the game follows it any more.

# RPG
The mechanics of the role-playing game. This is supposed to be a turn-based type system for a tabletop RPG as well as the system used in the basis of code of Black Skies White Sands, a 2D game. This system is designed with focus on characters and what they can do in the world, so most of the systems are contained directly inside the Character, where a character is described in all their intricacies.

## Combat
One of the core parts of the game, in which the players are tested in strategy-making and turn efficiency. The combat is turn-based, with the order of turns between all combatant characters defined by their Dexterity scores, which is a character's attribute described in the Character section.

### Areas
Responsible to divide the battlegrounds into zones in which characters can inhabit. Each Area should contain at most 3 characters.

- **Vanguards:** there are two, directly opposed, at the center of the battlegrounds. One for each side, but can be populated by, effectively, anyone. For example, an enemy may close the gap by entering an ally vanguard, which also opens him up for every possible Attack from the ally side.
- **Rearguards:** there are two, each behind one of the vanguards, occupying the backmost position of either side. They can be populated by, effectively, anyone, as well. But they can't be reached by the opposite side's vanguard, or the opposite side's flanks, unless they have long range.
- **Flanks:** there are four, a pair on each side of the battlegrounds, being divided into top and bottom on each side. They have melee reach on any adjacent Area, those being the vanguard and rearguard of the side they're on, and the adjacent flank.

* Adjacency doesn't extend to diagonals. For example, the left-side Vanguard adjacent areas are the left-side Rearguard, the left-side Flanks, and the right-side Vanguard only.
* Every character starts a battle in the Area their Class calls for: Warriors and Clerics at the Vanguard, Rogues and Wizards at the Rearguard. When that Area is full, they take the nearest one of their side with room.

### Actions
Responsible for the actual behavior a character can take in battle. They all cost Energy, which is a character's fundamental described in the Character section. The Base Actions that all characters should have are:
- **Move:** stride to an adjacent Area (1 Energy cost).
- **Attack:** scaling, damage, range, and energy cost depend on the equipped Armament.

### Spells
Responsible for special behavior a character can take in battle. They all cost Power, which is a character's fundamental described in the Character section. There are no Base Spells, since those come from Races, Classes, Archetypes, and Traits directly.

### Elements
Responsible for giving flair to specific Actions and Spells. They should be the same ones that the vanquish-all-evil project uses for its 'Skills', but remade to work in a turn-based RPG with Conditions and other stuff.

* Recommendation for the turn-based remake — each Element acts on whatever an Action or Spell hits, and some also leave a field on an Area, which gives its Condition to everyone else standing there at the end of each round:
    - **Earth:** a hit Staggers (2 less Energy on the next turn).
    - **Water:** a hit Soaks (moving costs 1 more Energy for 2 turns); on an Area it becomes a Flood.
    - **Fire:** a hit sets Burning (4 Life a turn for 2 turns, past Guard); on an Area it keeps burning.
    - **Air:** a hit throws the target one Area away.
    - **Bolt:** a hit arcs to another enemy in the same Area for half its damage.
    - **Poison:** a hit Poisons (2 Life a turn for 3 turns, past Guard); on an Area it becomes a Miasma.
    - **Bramble:** a hit Roots (the target cannot move on its next turn); on an Area it becomes a Thicket.
    - **Blood:** a quarter of the damage dealt returns to the attacker as Life.
    - **Dark:** a hit Shrouds (Disadvantage on Perception and Reflex for 2 turns); on an Area it becomes Darkness.
    - **Light:** a hit Blinds (Disadvantage on every Test and Contest for 2 turns) and reveals the Hidden; on an Area it becomes a Glare.

* Recommendation — **field reactions.** Two fields that meet on the same Area should not simply replace one another: they react, once, on the spot, and everyone standing there feels it. The pairings below are the part worth keeping; the numbers are placeholders on the round grid, put there so the thing can be played, and meant to be re-cut in the authoring pass. A pairing reads the same in either order, reaction damage lands once and ignores Guard the way a Condition does, and any pairing not listed simply replaces what stood before.
    - **Burning + Flood → Steam (2 rounds):** the water boils off; whoever stands in the Steam is Shrouded.
    - **Burning + Thicket → Burning (3 rounds) and 8 damage:** the dry bramble catches and the fire roars up.
    - **Burning + Miasma → nothing, and 16 damage:** the foul air takes light and blows the Area bare.
    - **Flood + Miasma → Flood (2 rounds):** the water drags the vapour down and out.
    - **Flood + Thicket → Thicket (3 rounds):** watered, the bramble knits itself thicker.
    - **Darkness + Glare → nothing:** light and dark unmake each other.
    - **Veil + Glare → Glare (2 rounds):** the glare tears the veil away.
    - **Sanctuary + Burning, Miasma or Darkness → Sanctuary (2 rounds):** hallowed ground refuses the blight.

* In the Godot game this table is a single authored resource, `battle/hazard_reactions.tres`: each row names the two fields, what they become, how long it lasts and how hard it lands, so new pairings are a row and never code.

### Encounters
Responsible for where and how a battle starts. Enemies do not roam: every group stands its ground somewhere in the world, and every one of its combatants is visible there, so what a fight holds is known before it starts. The group turns to face the party as it nears, and coming within its reach starts the battle on the group's own spot. The battlegrounds are laid out around that spot and turned so the party's side faces the way the party came from: approaching from the other side, or around a dune, changes which ground each side stands on.

* In the Godot game the reach is a placeholder 10 metres, and the group turns to watch from 16. If the party runs away from a battle, the group waits in place, and will not start another until the party has left its reach and come back. When the ground the way the party came is too rough or wet for the battlegrounds, they turn a little to either side until it fits, up to an eighth of a turn.

### Intents
Responsible for letting the players plan ahead. Every enemy declares, at the end of its turn, what it will do on its next one: the Action or Spell, and the character or Area it will be aimed at. The declaration is shown over the enemy, as a ring under the character it names, and as a line inside the Area it names, so the players always know who is about to be hit and from where.

- **Holding to it:** an enemy does what it declared whenever it still can. If the character it named has stepped out of reach, it moves to reach them; if the character has fallen, it declares something else. An attack on an Area lands on the Area whether anyone is still standing there or not, which is the point of seeing it coming: whoever steps out is spared.
- **Foresight:** seeing what an enemy will do is for everyone, but seeing how hard it will land is not. A character with Foresight (the Design passive) shows the party the damage each declared move will deal.

* In the Godot game, an enemy declares the best Action it could take with its whole Energy, from where it stands or from one Area away. Anything it gains nothing from is not declared.
* Enemies plan around each other's declarations: damage another enemy has already declared on a character counts against what that character has left, a field already promised to an Area is not laid there twice, and a Condition already promised to a character is not declared again.

### Positioning
Responsible for making the Areas matter beyond reach. Where a character stands changes how well they fight, and every character, ally or enemy, follows the same rules.

- **Engagement:** a character sharing an Area with an enemy is Engaged. An Engaged character's long-range Attacks deal half damage, and walking out of that Area under their own power gives every enemy there a free Attack on them. Being pushed or thrown out does not.
- **Screening:** a Vanguard holding at least one character screens the Rearguard of its side. A long-range Attack on a screened Rearguard deals half damage, unless it is shot from a Flank, from that Vanguard, or from inside that Rearguard itself. Spells and attacks on a whole Area ignore screening.
- **Flanking:** a character with enemies in two or more of the Areas around it is Flanked. When a Flanked character is hit, one ally of the attacker standing on another of those sides follows the blow up with their own Attack, at half damage. The follow-up never sets off another one.

* Engaged, Screened and Flanked are Conditions (see Conditions below): they appear on a character the moment where they stand makes them true and go the moment it no longer does, so the whole field reads at a glance.
* A long-range Attack here means any long-range strike that is not a Spell: an Armament's Attack, or a Nightmare's own strike, such as the Wraith's.
* The halves are placeholders, on the round grid, meant to be re-cut in the balancing pass. Both halves stack: an Engaged character shooting a screened Rearguard deals a quarter.

### Break
Responsible for giving the players a way to turn a fight. Every Nightmare has Poise, a small pool that its weaknesses wear down: a hit of an Element it is weak to, a hit from a Flank, and a critical hit each cost it 1 Poise, and a single hit can cost up to 3. With no Poise left, the Nightmare is Broken: it loses its next turn and takes half again the damage from every hit until then. Once that turn passes, its Poise is whole again, and it acts first on the following round.

* Placeholder Poise: Husk 2, Wraith 3, Colossus 5, Leviathan 8. Characters, companions and villains have no Poise, and cannot be Broken.

### Battlefield Events
Responsible for battles that feel like a place rather than a board, and reserved for bosses and special locations. An event is something the battleground does on its own: every few rounds it marks the Area where the party stands thickest, and at the end of the next round it strikes whoever is still there, ignoring Guard, and may leave a field behind. The mark is shown the same way as an enemy's declared attack, so there is always a round to get out.

* The fight at sea against the Leviathan carries the first one, a placeholder Breaking Wave: from the first round and every other round after it, 10 damage and a Flood.
* Objectives beyond "defeat every enemy" and "survive" follow the same rule: kept for gimmick battles and special bosses, not for ordinary fights.

### Conditions
Responsible for everything that holds a character between turns: status effects that act on the bearer every turn, or change what they can do, until they run out or are lifted. A Condition lasts a number of the bearer's turns, or until something ends it. Negative Conditions (banes) can be warded off by immunity, and cleansed; positive ones (boons) cannot be. Guard never reduces what a Condition does, since it is not a hit. Every Condition a character carries is shown on them as a tag.

- **Where you stand** — worn and lifted by position alone; nothing can ward them off or cleanse them:
    - **Engaged:** an enemy shares your Area. Your long-range Attacks deal half damage, and walking out gives every enemy there a free Attack.
    - **Screened:** your Vanguard holds one of your side while you stand in the Rearguard. Long-range Attacks on you deal half damage, unless shot from a Flank.
    - **Flanked:** enemies stand in two or more of the Areas around you. A hit on you brings an enemy on another side in with a follow-up at half damage.
- **Banes:**
    - **Burning:** loses 4 Life each turn, for 2 turns (Fire).
    - **Poisoned:** loses 2 Life each turn, for 3 turns (Poison).
    - **Cursed:** loses 1 Essence each turn, for 3 turns. A Curse gets through even the Cleric's protection.
    - **Staggered:** 2 less Energy on the next turn (Earth).
    - **Soaked:** moving costs 1 more Energy, for 2 turns (Water).
    - **Shrouded:** Disadvantage on Perception and Reflex, for 2 turns (Dark).
    - **Blinded:** Disadvantage on every Test and Contest, for 2 turns (Light).
    - **Rooted:** cannot move on the next turn (Bramble).
    - **Stunned:** loses the next turn.
    - **Reversed:** the next turn is undone, and lost.
    - **Altered:** turned into a harmless creature, and cannot act, for 2 turns.
    - **Possessed:** fights for the enemy side, for 2 turns.
    - **Marked:** takes 2 more damage from every source, until it falls.
    - **Impaired:** the first Armament is trapped and cannot be used on the next turn.
    - **Dismounted:** the mount gives nothing on the next turn.
    - **Shaken:** Essence spent; loses the next turn. What a Character's broken mind costs, unless their kit says otherwise.
    - **Unnerved:** Essence spent; Disadvantage on every Test and Contest, for 2 turns. What a Nightmare's broken nerve costs, on top of a third of its Life.
    - **Broken:** a Nightmare's Poise is gone; it loses its next turn and takes half again the damage until then (see Break).
- **Boons** that anyone may come by:
    - **Hidden:** cannot be singled out until it attacks, and that attack is a certain critical hit. Effects on a whole Area still reach it.
- The rest of the boons belong to the abilities that grant them (Fury, Frenzy, Stance, Sworn, Presaged and the like) and are described with those abilities.

* Every number above is a placeholder, as authored in the Godot game today.

## Character
Every character should have all that is contained here in this sheet, from the player, to allies, to enemies, to bosses and to NPCs. This does not mean that general monsters should have all this, though, because they should be built not necessarily through character aspects, but in terms of different patterns, behaviors, strengths and weaknesses. In the Godot game, for example, monsters are called Nightmares, and are a separate thing altogether from characters, although they can sometimes collude with character-type entities such as specific NPCs, and villains.

### Information
Responsible to contain general information and lore on a character.

- **Name:** the character's given name.
- **Cognomen:** the character's title or nickname.
- **Story:** the character's backstory and biography.

* In the Godot game, the player character's cognomen is always "Vanquisher of the Night".

### Progression
Responsible to set the overall power level of a character, and how well they can deal with any situation.

- **Level:** the character's current power level. Capped at 20 for the tabletop, and capped at 10 for the Godot game.
- **Experience:** the amount of points needed to increase a level.

### Attributes
Responsible to affect scaling of Actions, Equipments, and the base value of the Fundamentals and the Skills of a character.

- **Strength:** defines the character's physique. Associated with the color Red.
- **Dexterity:** defines the character's motorics. Associated with the color Green.
- **Intellect:** defines the character's mind. Associated with the color Blue.
- **Psyche:** defines the character's soul. Associated with the color Yellow.

* Scars are a -1 flat modifier on an Attribute. If it is a Physical Scar, it affects either Strength or Dexterity. If it is a Metaphysical Scar, it affects either Intellect or Psyche.
* In the Godot game, every attribute starts from a base value of 1.

### Fundamentals
Responsible to measure the character's resources.

- **Life:** defines the health points of a character. When zeroed, the character goes down, becoming Unconscious, and receives a Physical Scar. If the character already has 3 Scars of any nature, the next time their Life goes down to zero, their Body dies permanently, and their Soul is freed. Refreshes only on Rest or through the usage of an item that heals. Base value: 20 + [(10 + Strength) * Level]. In the tabletop, instead of a 10, it would be a d12 with the possibility of a rerroll on 1s and 2s.
- **Energy:** defines the action points of a character. When zeroed, the character cannot use any Actions in battle. Refreshes every turn start. Base value: 3 + Dexterity for every 2 points in it.
- **Power:** defines the spell points of a character. When zeroed, the character cannot cast any Spells in battle. Refreshes only on Rest or through the usage of an item that heals. Base value: 3 + Intellect for every 2 points in it.
- **Essence:** defines the sanity points of a character. When zeroed, the character receives a Metaphysical Scar. If the character already has 3 Scars of any nature, the next time their Essence goes down to zero, their Soul dies permanently, and their Body may be reawakaned. Refreshes only on Rest or through the usage of an item that heals. Base value: 3 + Psyche for every 2 points in it.

* In the Godot game, the player character is a Dreamer, an immortal being. If the Dreamer would take a fourth Scar, the battle ends on the spot, the Dreamer falls, and the game returns to the tower instead of the Dreamer dying. Character deaths are permanent, however, but there should be a checkmark option on New Game that asks the player if they want "Permanent Death" on or off.
* Death coming through a fourth Scar is only applicable to allies. Enemy characters should die as soon as their Life hits zero, and when their Essence gets zeroed, they lose a third of the Life they currently have (not based on the max value) and get debuffed in some way.
    - Recommendation for the debuff: *Unnerved* — Disadvantage on every Test and Contest for 2 turns.

### Skills
Responsible to measure the results of character actions with Tests, or to fight an enemy through a Contest. Tests have a set difficulty class that the character must succeed against through the value of their Skill, while Contests are a fight between each contestant's respective Skill (for example, an Action that contests the caster's Ferocity against the target's Reflex may have its secondary effect fail if the target's Reflex is superior). Tests will be more common in dialogue, while Contests will be more common in combat, but both can happen at both instances.

* In the Godot game, a Test is a d20 plus the Skill against the difficulty, and a Contest is a d20 plus the Skill for each side, with the defender winning ties. Advantage rolls two d20 and keeps the highest, Disadvantage keeps the lowest, and a natural 20 is a critical success. The rolls are seeded, and every preview shows the chance of success. This should mimic Disco Elysium's way of resolving things through Dialogue, and Baldur's Gate 3 way of resolving things through Combat immediate calculations.

* Recommendation for the difficulty of a Test that an Action or Spell forces on someone: 10 + the caster's Attribute that drives the ability (Strength for Warrior archetypes, Dexterity for Rogue ones, Intellect for Wizard ones, Psyche for Cleric ones).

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
Responsible in giving a special Action and a special Spell for the character, each costing 2 Energy and 2 Power, respectively. This differs greatly from the tabletop to the Godot game because of the scenario; the tabletop system is for a general scenario, contains a bunch of races, and can be pruned to be simpler should a campaign need it to be. The Godot game, however, has its own races because of the world in which it takes place - a world where the night is eternal, and in the wake of living nightmares, a desert of white sand has been formed. The Godot game's races are the following ones, with the first reserved for the player character:

* IMPORTANT: I need help in making the actions and spells of the races, can you recommend them to me?

- **Dreamer (Player Character):** bringer of light, an emissary of the Goddess of Light sent to vanquish the eternal night and the God of Darkness.
    - *Dawn (Action, Support) — recommendation:* lay a hand of light on an ally within your reach, or on yourself: they regain Life equal to twice your Psyche and are cleansed of one Condition that is not a Curse.
    - *Radiance (Spell, Offense) — recommendation:* burst into daylight over an Area: every enemy there takes 4 + your Psyche in damage and is struck by Light (Blinded, and revealed if Hidden).
- **Human:** an intelligent being of the world, inhabiting it since its origin, able to adapt to any environment.
    - *Adapt (Action, Support) — recommendation:* shake off what holds you: every Condition on you that is not a Curse ends.
    - *Improvise (Spell, Support) — recommendation:* find a way where there was none: you regain 2 Energy this turn.
- **Faerie:** a mystical being of the cosmos born out of the shine of the stars.
    - *Flit (Action, Control) — recommendation:* vanish as starlight and shine again elsewhere: move to any Area with room, adjacent or not.
    - *Starfall (Spell, Offense) — recommendation:* call a falling star down on one enemy anywhere: 8 damage, and it is Blinded.
- **Daemon:** a mystical being of the occult born out of the shadows of the night.
    - *Siphon (Action, Offense) — recommendation:* drink from the soul of an enemy within your reach: it loses 2 Essence and you regain 2.
    - *Umbra (Spell, Control) — recommendation:* pour the night over an Area: it becomes Darkness, Shrouding your enemies there every round.
- **Leshen:** a mystical being of nature born out of the desire of the land.
    - *Take Root (Action, Defense) — recommendation:* sink your feet into the earth until your next turn: +4 Guard, and nothing can push or pull you.
    - *Overgrowth (Spell, Control) — recommendation:* raise a Thicket over an Area: your enemies standing there are Rooted every round.

* In the Godot game, there should be 16 recruitable characters for the roster and party of the player. 4 for each Race, and each of those four, for each race, should be one of the 4 Classes, and be of one of the four associated Archetypes. Even though it should be possible for the player to respec all characters including party members and from the roster besides the player's one, they should start with archetypes. They should be like this:
    - Human Warrior Knight (Adam), Human Rogue Hunter (Leonie), Human Wizard Arcanist (Gwendolyn), Human Cleric Bard (Trevelyan);
    - Faerie Warrior Paladin (Sharona), Faerie Rogue Trickster (Owen), Faerie Wizard Mage (Morgan), Faerie Cleric Oracle (Bellanor);
    - Daemon Warrior Pugilist (Evan), Daemon Rogue Reaver (Astraros), Daemon Wizard Warlock (Rya), Daemon Cleric Exorcist (Olga);
    - Leshen Warrior Duelist (Wallace), Leshen Rogue Thief (Mistra), Leshen Wizard Alchemist (Alpachol), Leshen Cleric Druid (Erina).
    - Drake Warrior Barbarian (Eleonora), Drake Rogue Assassin (Neve), Drake Wizard Enchanter (Jarengar), Drake Cleric Monk (Nuria).
    - Colossus Warrior Gladiator (Ur), Colossus Rogue Sentinel (Beric), Colossus Wizard Summoner (Cal), Colossus Cleric Theurge (Wyn).

* Character names are not final, and may change along development.
* None begin the game at the Dreamer's side. They should start alone, and gradually form new connections in the sands. Thus, the game should have easy battles around the Tower, the starting point, as to not make the player suffer in lone combat.

### Classes
Responsible to set the base Attributes of a character, and gives the passive a character can benefit from in battle. A character can have only one Class, and the one they start with can never be changed (unless that character is the Player character, who can use a Tonic of Rebirth to respec their entire build).

- **Warrior:** +2 Strength, +2 Dexterity. Starts at the Vanguard.
    - *Passive:* when hitting an Attack, the Warrior can choose an additional effect to happen: Bolster (add +2 to the hit damage), Dash (move one Area), Repel (move the target one Area), Block (impede the target from moving next turn), Impair (trap one armament of the target, turning it unusable on their next turn), or Dismount (push the target off its mount). All of those effects prompt a contest of the Warrior's Instinct against the Reflex of their targets.
- **Rogue:** +2 Dexterity, +2 Intellect. Starts at the Rearguard.
    - *Passive:* when starting on the Rearguard or on one of the Flanks, the Rogue hides themselves away, which prompts a contest of their Finesse agains the Perception of every enemy that has reach on them. If the Rogue wins every contest, they become Hidden: untargetable by any Action or Spell aimed at a single target, until they Attack, which is a guaranteed critical hit. Effects that cover a whole Area still reach them.
- **Wizard:** +2 Intellect, +2 Psyche. Starts at the Rearguard.
    - *Passive:* the Wizard can apply the effects of any Element to their next Action or Spell, causing the associated Conditions as additional effects on targets or Areas.
- **Cleric:** +2 Psyche, +2 Strength. Starts at the Vanguard.
    - *Passive:* the Cleric cannot be affected by negative Conditions besides Curses.

### Archetypes
Responsible to give the character a special Passive, a special Action, and a special Spell. Characters start with one that should be associated with their Class, and on level 5 they can get a new one that they can choose freely between all options. With a Tonic of Rebirth, any character can respec their Archetypes.

The first ability after the Passive is always an Action costing 2 Energy, and the second is always a Spell costing 2 Power. Each ability keeps the card's category: Defense, Offense, Control or Support.

- **Warrior Associated:** colored Red.
    - **Barbarian:** +4 Strength.
        - *Fortress (Passive, Defense):* your body was forged in the flames of war. While you wear no Armor, your flesh and bones act as an extension of your shield: you gain +5 Guard and Advantage on Endurance Tests and Contests.
        - *Fury (Action, Offense):* tap into the wrath of your ancestors and enter a state of Fury. Your Attacks with Heavy armaments become wilder and more brutal: they cost 1 less Energy and deal +2 damage. You stay in Fury as long as you Attack at least once every turn.
        - *Frenzy (Spell, Offense):* rediscover the thirst for blood in the depths of your soul and enter a state of Frenzy, driven purely by hatred and carnage. Your Attacks deal bonus damage equal to your Ferocity. You stay in Frenzy as long as you bring down an enemy every turn.
    - **Gladiator:** +3 Strength, +1 Dexterity.
        - *Tenacity (Passive, Defense):* you laugh in the face of your imminent ruin, finding resolve through the pain. You heal 2 Life whenever you take damage, and the first time you would fall in each battle, you stay standing with 1 Life instead.
        - *Roar (Action, Control):* taunt your enemies and reshape the battlefield. Every enemy makes an Instinct Test; those who fail are overwhelmed and driven one Area away from you.
        - *Arena (Spell, Control):* exert your authority as a glorious champion. While at least one enemy stands in an Area adjacent to yours, you have Advantage on every Test and Contest.
    - **Knight:** +3 Strength, +1 Intellect.
        - *Mount (Passive, Support):* to get where you are, you needed a worthy and honorable mount. You fight mounted: moving between Areas costs you no Energy, and you gain +4 Guard.
        - *Stance (Action, Defense):* plant yourself firmly and stand unshakeable. Until your next turn, any effect that would knock you down, push you or pull you is cancelled, and each attempt restores 1 Power.
        - *Impetus (Spell, Offense):* cross up to 4 Areas with the drive of a noble knight, then return to your own. You make a free Attack in each Area you charge through, growing with your momentum: a half, three quarters, full, and one and a quarter of your damage.
    - **Paladin:** +3 Strength, +1 Psyche.
        - *Oath (Passive, Defense):* you swore an oath of benevolence and protection. Whenever you protect an ally, you gain 2 Essence and your Guard is doubled until you take damage. Whenever an ally falls while you stand beside them, you lose 2 Essence and your Guard is zeroed until you take damage.
        - *Valor (Action, Support):* place yourself in front of any source of damage aimed at an ally, investing in your resolve and courage. A reaction to an enemy's Action: you take the hit in your ally's place, with +5 Guard against it.
        - *Judgement (Spell, Offense):* channel the power of your conviction into your armament. You cannot Attack this turn, but at your next turn you call divine judgement down on every enemy in one Area within your reach, adding your Essence to the damage.
    - **Duelist:** +2 Strength, +1 Dexterity, +1 Intellect
    - **Pugilist:** +2 Strength, +1 Dexterity, +1 Psyche
- **Rogue Associated:** colored Green.
    - **Thief:** +4 Dexterity.
        - *Silence (Passive, Control):* a master of subterfuge, efficient in everything that means hiding in the shadows. You have Advantage on Finesse Tests and Contests, and while you are Hidden, moving between Areas costs you no Energy.
        - *Pilfer (Action, Control):* take what others hold most dear from an enemy in your Area. Contest your Finesse against their Perception: on a success you take a random item or Sora from them unseen; on a failure you still take it, but they notice, and you are no longer Hidden.
        - *Fortune (Spell, Control):* touch your innate, holistic luck. Add or remove 5 from the result of up to 2 Tests or Contests that happen after you cast it, yours or an ally's. The effect stacks.
    - **Reaver:** +3 Dexterity, +1 Strength.
    - **Sentinel:** +3 Dexterity, +1 Intellect.
        - *Opportunity (Passive, Offense):* your eyes catch every movement, even in the chaos of battle. Whenever an enemy adjacent to you or to an ally moves to another Area, you make a free Attack against it, if your armament reaches its original Area.
        - *Readiness (Action, Offense):* align your aim and breathe deeply. You give up Attacking this turn; at your next turn, your first Attack deals double damage, and if that damage is at least twice the target's Guard, you restore 1 Power.
        - *Vigilance (Spell, Control):* push your senses past their limits and discern every figure and movement around you. Until you take damage, your Attacks reach every Area, and you have Advantage on Perception Tests and Contests.
    - **Hunter:** +3 Dexterity, +1 Psyche.
        - *Companion (Passive, Support):* your hunting grounds are a second home to your spirit, and a beast you tamed fights by your side. At the start of each of your turns, it strikes a Marked enemy, or the nearest one.
        - *Mark (Action, Offense):* track your target with grit and blood. You mark an enemy anywhere on the battlefield, exposing its weaknesses: a Marked enemy takes +2 damage from every source. You may keep up to 3 Marks, never two on the same enemy.
        - *Territory (Spell, Control):* bind yourself to the natural cycle of the land, breathing with it as one. Until you take damage, you have Advantage on Reflex Tests and Contests, moving costs you no Energy, and nothing can impede your movement.
    - **Assassin:** +2 Dexterity, +1 Intellect, +1 Strength
        - *Lethality (Passive, Offense):* apt in the art of reaping lives, you can deepen an enemy's wounds after a critical hit with a Light armament: you make a free extra Attack on the same enemy. It chains if you land another critical hit.
        - *Rubric (Action, Offense):* your wits turn any resource into a deadly weapon. You brew a Poison onto your armaments; the next 3 enemies you hit make an Endurance Test, and those who fail are Poisoned for 3 turns.
        - *Mask (Spell, Control):* hide your true intentions under an illusion cast upon your own body. You become Invisible until you Attack, and that Attack is automatically a critical hit.
    - **Trickster:** +2 Dexterity, +1 Intellect, +1 Psyche
- **Wizard Associated:** colored Blue.
    - **Mage:** +4 Intellect.
        - *Cognition (Passive, Support):* your mind, deeply bound to the mystic arts, is always a step ahead. You have Advantage on Logic Tests and Contests, and every critical success restores 1 Power.
        - *Convergence (Action, Control):* channel the arcane forces around you. A reaction to an enemy's Spell: its caster contests their Volition against your Logic, and on a failure the Spell is cancelled.
        - *Divergence (Spell, Offense):* unleash an incredible, limitless magical reaction: two chromatic rays of a single element fired into one Area, split between the enemies there — or both into the same enemy, if it stands alone.
    - **Arcanist:** +3 Intellect, +1 Strength.
        - *Barrier (Passive, Defense):* with a vast mastery of magic, arcane structures come trivially to you, and an invisible barrier always surrounds your body. While you have any Power, you deflect every Long-range Attack aimed at you.
        - *Rift (Action, Control):* tear the fabric of reality. You teleport to any Area, or swap places with any combatant, ally or enemy; the rift's power roots in your flesh, and your next Attack costs 1 less Energy.
        - *Spark (Spell, Control):* tear a high-intensity energy from behind the veil of the material plane. Your Area becomes an element of your choice, and everyone else standing in it gains the respective Condition every round. You may end it at any moment.
    - **Alchemist:** +3 Intellect, +1 Dexterity.
        - *Research (Passive, Support):* the fruits of long study in your laboratory. Your potions and elixirs work as if they were one tier higher, and consumables you throw keep their full effect instead of being halved.
        - *Elixir (Action, Support):* find in the depths of your knowledge the formula for any substance and create it on the spot with your alchemical tools. You brew a potion into the inventory; its tier rises as you level.
        - *Alteration (Spell, Control):* change the shape and physical properties of an individual to leave it helpless. The target makes an Endurance Test; on a failure, it turns into a harmless creature for 2 turns, unable to act, its Intellect reduced to nothing.
    - **Warlock:** +3 Intellect, +1 Psyche.
        - *Contract (Passive, Offense):* you signed a pact in exchange for power. Every time you deal damage, you drain 1 Essence from your target, and a target whose Essence is drained to zero this way takes a burst of 20 metaphysical damage. But if your own Essence reaches zero, your patron takes your body for 2 turns.
        - *Malice (Action, Offense):* curse the material of an armament you carry with malign energy. Attacks with that armament create Darkness in the Area they target, critical hits restore 1 Power, and you cannot be Disarmed. You may have only one armament bound this way at a time.
        - *Horror (Spell, Offense):* plant a primal fear in the psyche of all under your dominion. Every enemy makes a Volition Test: those who pass take 4 metaphysical damage; those who fail take 8 and lose 4 Essence.
    - **Summoner:** +2 Intellect, +1 Psyche, +1 Strength
    - **Enchanter:** +2 Intellect, +1 Psyche, +1 Dexterity
- **Cleric Associated:** colored Yellow.
    - **Theurge:** +4 Psyche.
        - *Communion (Passive, Support):* the divine flows through you into those who stand with you. Allies in your Area regain 2 Life at the start of each of your turns.
        - *Mend (Action, Support):* lay hands on an ally within your reach and close their wounds, restoring Life equal to twice your Psyche.
        - *Sanctuary (Spell, Support):* hallow an Area. Allies standing in it regain Life every round and are cleansed of their Conditions.
    - **Druid:** +3 Psyche, +1 Strength.
        - *Bond (Passive, Support):* your soul is tied to the cyclical nature of the world, and in your own form your mind is impenetrable. You are never at Disadvantage on Tests and Contests of Psyche skills.
        - *Dominion (Action, Defense):* you govern the natural world as one born from its purity, commanding plants and fungi to protect you and your allies. You and every ally in your Area gain +10 Guard for 2 turns, and the growth strikes back for 4 damage at anyone who hits you.
        - *Mutation (Spell, Support):* transform into a different, wild creature. You keep your Attributes and Fundamentals, but gain bonus Life equal to 4 times your Level; the form ends when that bonus Life is gone, or when you choose.
    - **Monk:** +3 Psyche, +1 Dexterity.
        - *Karma (Passive, Support):* what is done to you returns. When an enemy damages you, your next hit on that enemy adds the damage you took, up to twice your Psyche.
        - *Palm (Action, Control):* channel psychic energy into your palms and release an intense force of repulsion. Enemies in one adjacent Area are driven back to their Rearguard and make an Endurance Test; those who fail are Stunned, and you gain 1 Essence for each.
        - *Balance (Spell, Support):* meditate into the core of your spirit and find inner peace, spreading positive energy around you. You become immune to Conditions, and neither you nor the allies in your Area can fall this turn or the next.
    - **Oracle:** +3 Psyche, +1 Intellect.
        - *Design (Passive, Support):* you were chosen as the voice of the changes of the world and its ages, reading every situation through vision and premonition. You always see what each enemy will do on its next turn.
        - *Presage (Action, Control):* foresee an ally's fate and turn it aside. Choose an ally within your reach: the next Attack that would hit them misses entirely.
        - *Reversal (Spell, Control):* manipulate the chronology of events to change something in the present reality. Contest your Volition against the target's Logic: on a success you cancel the target's next turn; on a failure, you and the target each lose 3 Essence.
    - **Bard:** +2 Psyche, +1 Strength, +1 Dexterity
    - **Exorcist:** +2 Psyche, +1 Strength, +1 Intellect

### Traits
Traits are special Passives, Actions, and Spells that are available to a specific character in the game. For the tabletop, there should be a complete list that the players can pick from every 2 Levels, adding a trait to their character for a maximum of 10 (since the level cap is 20); for the Godot game, in which the level cap is 10, there should be a Trait for each Level Up. Each character should have a specific list of traits that they can choose from, and they should function like this: there is a "Trait Tree" for each character that opens up during Level Up, and for each Level, there should be two possible Traits that the player can choose for that specific character. The player character will also have a specific set of traits, and they will be more general and unlock new mechanics to the game.

* Level Ups should be always synchronized - if the player levels up, all characters, even those that are not in the party, should also level up. The actual level up should be just like in Baldur's Gate 3: the player chooses when to Level Up a character by opening the party menu on pause and seeing a Level Up screen in which it is shown every single thing that was added to the character, and what they can gain from that.

### Armaments
An armament is a type of equipment that a character may use, affecting their Attack Action. Characters can equip up to two armaments, but their Attacks are individual, so players should always declare which armament they are using for the attack. Armaments have different variables:

- **Name:** the armament's name.
- **Tier:** the armament's own level. Can be upgraded in specific locations by a specific NPC.
- **Type:** the armament's type, which can be either Physical (bonus to damage of either Strength or Dexterity) or Metaphysical (bonus to damage of either Intellect or Psyche).
- **Weight:** the armament's weight, which can be either Light (no bonus to damage, but costs 2 Energy to Attack), Medium (bonus to damage of 2, but costs 3 Energy to Attack), or Heavy (bonus to damage of 4, but costs 4 Energy to Attack).
- **Range:** the armament's reach, which can be either Melee (able to Attack only adjacent Areas, adding a bonus to damage of 2) or Long (able to Attack any Area).
- **Damage:** the amount that the armament takes of a target's Life. Its sum is: Base Damage + (Type Bonus + Weight Bonus + Range Bonus + Level) * Tier. In the tabletop, the base damage value would be a dice or a multitude of them, but in the Godot game, it should be a standard number.
- **Effect:** the special effect of a particular armament. Can be anything. In the tabletop, those should be made by the Dungeon Master, while in the Godot game, those already come with the authored armaments.

* Unarmed, the Attack damage should be equal to the character's Strength value.

### Armors
An armor is a type of equipment that a character may use, affecting the value of damage that they actually receive. Armors have different variables:

- **Name:** the armor's name.
- **Tier:** the armor's own level. Can be upgraded in specific locations by a specific NPC.
- **Weight:** the armor's weight, which can be either Light (bonus to Guard of Dexterity), Medium (bonus to Guard of Strength), or Heavy (bonus to Guard of Strength * 2 but a penalty to Finesse of -5).
- **Guard:** the amount that the armor resists of every incoming hit to the wearer's Life, physical or metaphysical. Its sum is: Base Guard + (Weight Bonus + Level) * Tier. In the tabletop, the base guard value would be a dice or a multitude of them, but in the Godot game, it should be a standard number. If the Guard is higher than the incoming damage, the damage should be 0, and not negative, because then it would heal the character, which would be a bug.
- **Penalty:** the armor's penalty, which can come from is weight (-5 in Finesse for heavy armor), but also from a Curse placed on it, which comes from an authored armor.
- **Effect:** the special effect of a particular armor. Can be anything. In the tabletop, those should be made by the Dungeon Master, while in the Godot game, those already come with the authored armors.

* With no armor, a character receives the damage normally.
* Guard is a single value: the armor's Guard plus every bonus to Guard that Passives, Actions, Spells and Conditions grant. Burning, Poison, Curses and the like are not hits but Conditions — status effects that act on the bearer every turn — so Guard does not reduce them.

### Amulets
An amulet is a type of equipment that a character may use, having special effects. Amulets have different variables:

- **Name:** the amulet's name.
- **Tier:** the amulet's own level. Can be upgraded in specific locations by a specific NPC.
- **Effect:** the special effect of a particular amulet. Can be anything. In the tabletop, those should be made by the Dungeon Master, while in the Godot game, those already come with the authored amulets. The tier of the amulet potentializes the effect it has.

* Recommendation — **Reserve:** an amulet may let its bearer keep Energy they leave unspent, up to a limit, and add it to their next turn. It is the light version of a tempo system: saving a turn's worth of Energy for a bigger one later, through equipment, rather than for everyone. The placeholder Hourglass Charm keeps up to 2.

### Inventory
General possessions of a character, divided between currencies and Items. In the tabletop game, these would be separate from each character, but in the Godot game, since it's a singleplayer game, these are shared by the party and used by the player, and the only existing currency is the Sora (a sky fragment).

- **Sora:** exchange currency that can be used in shops.
- **Consumables:** potions (heal a specific fundamental), elixirs (temporarily increase an attribute), and tonics (various effects that can be used outside of battles as well such as the Tonic of Rebirth, which allows the player to respec a character). Using one in-battle costs 1 Energy.
- **General Items:** grenades and other simpler goods (a grenade deals some damage and may cause a specific effect).
- **Mystic Items:** stuff that impact certain outcomes of the story and can be used for different effects in-battle.
- **Key Items:** quest-specific items that may unlock story, dialogue, or progression on some parts of the game.

* Any item may be throwable — throwing is a property of an item, not a kind of item. A thrown General item such as a grenade lands on an Area with its effect; a thrown consumable affects the entire Area, but its effects are halved because it is dilluted; a thrown armament (unequipped, from the inventory) strikes as a hit, and heavy ones need at least 5 Strength to be thrown. Throwing something in-battle costs 2 Energy.