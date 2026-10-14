# Source

The single source of truth for the game's gameplay: its world, its characters, its fights and its
progression. How the game is built lives in ARCHITECTURE.md, and what comes next in ROADMAP.md.
Where the game and this file disagree, this file is the target.

Every number but costs and small counts is a placeholder until tuned. A name or effect marked
*(proposed)* is a suggestion waiting for Roberto's word. **E** marks something not written yet.

## World

The night is eternal. In the wake of living Nightmares, a desert of white sand has formed at the
heart of the continent, calling folk from all around the land to face the calamity of darkness. The
Dreamer, emissary of the Twin Moons, is sent to vanquish the Nightmares and rid the world of Arcane
Dregs. The Tower stands in the desert, and every journey begins there.

Each race is ruled by an **Olrún**, and each Olrún is tied to one of the ten **principia**, the laws
of the universe that stand above the races (see Progression). The races live in places of their
own: the Humans in a Mediterranean landscape full of water, the Daemons in a volcano, the Dragons in
an archipelago. Elements belong to places and to characters, never to a race or a principium.

## Entities

The units of the game.

### Characters

A roster of entities that can be recruited by the player character to form a party of allies. They
have their own progression layer in the RPG format: they level up, grow in their capacities and
unlock new potentials. The player creates one for themselves at the start of a game: the Dreamer, a
special character tied to the story of the game. There may be enemy characters as well, who have
the whole system but are hostile to the player.

The characters who can meet the player and be recruited are listed under Identities.

None begin the game at the Dreamer's side. The Dreamer starts alone and gradually forms new
connections in the world, so the battles near the Tower, the starting point, are easier, and the
player does not suffer in lone combat.

Each companion has their own Quest. Besides the main questline, which is the Dreamer's alone, the
companions' quests are the only questlines of the game. Each has two possible conclusions, a good
ending and a bad ending for the character's arc, and each conclusion gives the character a different
power-up. The Dreamer can attain up to three power-ups along the journey.

### NPCs

Characters who are not playable, strewn about the world. They speak with the player and advance the
main questline. They give life to the world and have set purposes in its story. Some of them are:

- **Merchants**, who sell for Sora.
- **Smiths**, who raise a ring's tier.
- **Healers**, who heal Scars and raise the fallen.

### Nightmares

The monsters of the game, and the player's main enemies. They do not follow the characters'
progression: they have set values for their attributes and pools, and their own Actions, independent
of any character's. Each one has:

- Elements it is weak to and Elements it resists (see Elements and Break).
- Conditions it is immune to.
- Poise (see Break).
- At least one Action that costs no Power, so it can always act.

A Nightmare acts once a turn, and a boss twice. The Nightmares in the game so far (Wisp, Husk, Wraith,
Behemoth, Leviathan, Golem) are placeholders, and their numbers live in the game's files.

## Combat

Turn-based, after classic RPGs, with the presentation of Clair Obscur: Expedition 33 and Persona 5.

### Battlefield

Each side is a lineup of combatants, one beside the other:

- **The party:** up to four characters, the Dreamer always among them.
- **The enemies:** their own line, facing the party.

Creatures and decoys a character calls stand in their side's line. The camera stays with the
character whose turn it is, and that character's options appear beside their 3D model, never over an
enemy or its plate.

Nothing in a fight depends on where anyone stands but who stands **beside** whom in a line.

### Encounters

Enemies roam or patrol, and run at the party when they see it. When an enemy and the party touch, a
fight starts, whoever touched whom; there is no ambush. Enemies travel in packs when their fights are
not single, as the party travels together. Once a fight starts there is no escape.

### Turn order

Combatants act in order of Dexterity. A Nightmare that has just recovered from being Broken acts
first in the next round.

### The turn

Each combatant, on their turn, takes **one Action**: one of their own Actions, Defend, or an Item.
The turn ends when it resolves.

- **The follow-up.** Once a turn, if that Action bursts an element or Breaks a Nightmare, the
  character takes one more Action at once, paying for it as usual. A follow-up never earns another.
  Reactions (a Mark's answer, a beast's bite, a Condition) never earn one; only the Action itself
  does.
- **Defend.** Every character has it. It costs nothing and restores 1 Guard and 1 Power.
- **Item.** Any character may use an item from the party's bag. It costs no Power, but it is the
  turn's Action.

Nothing in a fight is rolled except critical hits, and which affinity an empowered form lays.

### Intents

Every enemy declares, at the end of its turn, what it will do on its next: the Action, the one it
targets, and whether it will be empowered. The declaration shows over the enemy, and the character it
names shows an alert on their card, so the player always knows who is about to be hit.

- An enemy does what it declared whenever it still can. If the one it named can no longer be
  targeted, it chooses another. An Action aimed at the whole party lands on all of them whatever
  happened to one.
- Enemies declare the best turn they can with what they have, and plan around one another's
  declarations.
- A boss declares two Actions.
- Everyone sees what an enemy will do, but not how hard it will land. A character with the Trait
  Foresight shows the party those values.

### The pools

Every character has four pools: **Life**, **Guard**, **Power** and **Essence** (see Fundamentals for
how big each is). All four are spent in a fight, and nothing refills them on its own. Only an Action
(Defend among them) or an Item restores them. When a fight ends, each restores **half of what was
lost, rounded up**. A Rest restores all four whole.

**Guard** is barriers. A barrier nullifies 75% of one blow and is spent by it. Every blow meets
Guard: a strike, a splash, a burst, a bite. What burns at the start of a turn does not.

### Empowering

Any Action may be taken **empowered**, for Essence equal to its Power cost (at least 1).

- **The default empowered form** is half again as strong, and, landing on an enemy, lays 1 stack of
  one of the character's affinities, at random.
- **Some Actions have an empowered form of their own,** written beside them; it replaces the
  default.

On the battle menu, the player turns Empower on to take an Action empowered. Enemies may empower
their Actions the same way, and their intents say so.

### Elements

The engine behind combat. There are ten: **Earth, Water, Fire, Air, Bolt, Poison, Bramble, Blood,
Dark and Light.** An element is laid as stacks, on enemies only: nobody lays an element on their own
side. Elements work both ways: enemies lay and burst them on the party exactly as the party does on
them.

- **Stacks.** A combatant carries at most three stacks of one element. Stacks never wear off on
  their own; they stay until they burst, are spent or are cleansed.
- **Bursts.** An Action that would lay a fourth stack bursts every stack of that element, those
  already there and those laid, however many. An enemy with 3 Fire hit by an Action laying 3 more
  bursts all 6 at once.
- **Burst damage** grows as a triangular number of the stacks burst: 4 deal 10 units, 5 deal 15,
  6 deal 21. A unit is half the attribute that drives the Action that set the burst off. Light is
  the exception: its burst heals whoever set it off, instead of harming.
- **Burst Conditions.** Every burst leaves its element's Condition at a level equal to the stacks
  burst. A boon goes to whoever set the burst off; a harm goes to whoever burst. Each loses a level
  at the end of each of its bearer's turns and goes at none, unless the table says otherwise. A
  bigger burst therefore both hits harder and lasts longer.
- **Chains.** When one Action sets off more than one burst, each burst after the first deals half
  again more than the one before. Laying two elements on a target that already carries both is how
  a chain is made.
- **Spending.** Some Actions spend a target's stacks instead of adding to them, for a bonus of their
  own. Spending is a choice between cashing in now and building to a burst.
- **Weaknesses and resistances.** Every stack laid of an element a Nightmare is weak to costs it a
  point of poise, and bursting that element costs as many points as the stacks burst. An element it
  resists lands with half its stacks, rounded down.
- **On the plate.** Stacks show as icons under the bearer's Life bar, one per stack, grouped by
  element, in the order the elements were first laid. That is also the order they burst in.

| Element | Leaves | On | Each level |
| --- | --- | --- | --- |
| Earth | **Fracture** | the target | A Power lost at the start of its next turn; clears when that turn ends |
| Water | **Confluence** | the burster | A Power off their next Action; clears once they act |
| Fire | **Blaze** | the target | 2% of its whole Life burned at the start of each of its turns |
| Air | **Ether** | the burster | A barrier of Guard, standing while it lasts |
| Bolt | **Spark** | the target | 1 Life lost every time it acts |
| Poison | **Miasma** | the target | 5% less damage dealt |
| Bramble | **Entanglement** | the target | A barrier of Guard lost |
| Blood | **Vampirism** | the burster | 5% of the damage they deal, healed |
| Dark | **Night** | the target | An Essence lost at the start of each of its turns |
| Light | **Dawn** | the burster | 5% of their whole Life healed at the start of each of their turns |

These ten are the only Conditions, together with Broken (see Break) and those a character's own
kit names: Drawn (Aeron), Mirrored (Gwendolyn), the Dance (Illyas), Coiled (Nyrún), the Crow
(Eldryn), the Bond (Etheldred), Static (Ozydias), Inspired (Neserettia) and Harpooned (Mitros).

### Break

This gives the player a way to turn a fight. Every Nightmare has **poise**, a small pool that its
weaknesses wear down. It loses a point:

- for every stack laid of an element it is weak to,
- for every stack burst of that element,
- for a critical hit,
- for a blow of at least a quarter of its Life,
- and for whatever an Action wears outright.

At none it is **Broken**: it loses its next turn and takes half again from every blow until then.
Once that turn passes its poise is whole again, and it acts first in the following round. Breaking a
Nightmare earns a follow-up. Characters have no poise.

### Falling, Scars and raising

- **Falling.** When a character's Life reaches 0, they go unconscious and are out of the fight until
  it ends.
- **Scars.** Each fall gives a **Scar**: -1 to a random attribute. A character with three Scars who
  falls again dies permanently; the game's difficulties may make that not permanent. Scars heal only
  through a Healer or an Item, never by Rest. Only the party takes Scars: an enemy dies the moment
  its Life reaches 0.
- **The Dreamer** is immortal. If the Dreamer would take a fourth Scar, the battle ends on the spot,
  the Dreamer falls, and the game returns to the Tower.
- **Raising the fallen** belongs to Sharona's Action in a fight, and to the Healers in the world.
- **Restoring Life in a fight** comes from:
  - Light and Blood bursts
  - the Traits of Creation and Regression, the two principia where Psyche leads
  - the Actions of characters whose stories heal

### Bodies and Stances

Two shapes of mechanic the Traits use.

- **A Body** is another figure on the party's side: a creature, a beast, a decoy.
  - Its Life is a share of its owner's. It fights with what its Trait says.
  - It wears no rings, uses no Items, and takes no Scar. When it falls it is gone until called back.
  - Two things set each Body apart: whether it takes turns, and whether it stands in the line, where
    it can be named and struck.
  - A blow it takes in its owner's place counts as a blow on the owner, for anything that counts
    blows.
- **A Stance** is a state a character is in, such as a beast's shape.
  - One at a time.
  - It changes what their Actions do.
  - It is entered and left by a named Action or trigger.
  - It ends with the fight and is never cleansed.

## Characters

Every character has a sheet: the player, the allies, the enemies, the bosses and the NPCs (who may
become allies or enemies during quests). General Nightmares do not; they are built from patterns,
behaviours, strengths and weaknesses instead.

### Information

- **Name:** the character's given name.
- **Cognomen:** their title or nickname.
- **Story:** their backstory and biography.

### Races

A race gives a character their story and culture. It has no impact on combat, but it has hidden
passives that are felt exploring the overworld. On the web of principia, it sets where the
character starts: on their Olrún's principium, whose Traits are therefore the nearest.

| Race | Being | Born of | Olrún | Principium |
| --- | --- | --- | --- | --- |
| **Dreamer** | Bringer of light, emissary of the Twin Moons; the player character's alone | — | — | The Dream, the centre |
| **Human** | intelligent | inhabiting the world since its origin, able to adapt to any environment | Alma | Change |
| **Faerie** | mystical | the shine of the stars | Célios | Regression |
| **Daemon** | intelligent | the shadows of the night | Nír | Equilibrium |
| **Leshy** | mystical | the desire of the land | Mylthár | Creation |
| **Dragon** | primordial | the malevolence of the elements | Lugalách | Domination |
| **Colossus** | primordial | the benevolence of the elements | Helmorá | Revocation |
| **Revenant** | eerie | the souls of the damned | Panthos | Calamity |
| **Wyrm** | eerie | the curiosity of the skies | Hálrion | Perpetuity |
| **Triton** | strange | the unknown of the seas | Calathea | Convergence |
| **Celestial** | strange | the light of the forgotten star | Ouros | Divergence |

All eleven are playable: the Dreamer, and two characters of each other race.

### Attributes

Every attribute starts at 1, and grows from the Identity's starting spread and the Traits taken on
the web.

- **Strength**, red. Raises Life, and the effects of ferocity Actions, Traits and rings.
- **Dexterity**, green. Raises Guard and decides turn order, and the effects of finesse Actions,
  Traits and rings.
- **Intellect**, blue. Raises Power, and the effects of magic Actions, Traits and rings.
- **Psyche**, yellow. Raises Essence, and the effects of divinity Actions, Traits and rings.

**Out of a fight**, a dialogue check rolls a d20 plus an attribute against a difficulty, the way
Disco Elysium resolves its dialogue. A natural 20 always succeeds and a natural 1 always fails. The
rolls are seeded. Neither the roll nor the difficulty is ever shown, only whether it succeeded, with
criticals highlighted.

### Fundamentals

The four pools (see The pools):

| Pool | Whole | Spent by |
| --- | --- | --- |
| **Life** | 30 + Strength × level | Blows. At 0 the character falls. |
| **Guard** | 1 + Dexterity, in barriers | Blows that meet a barrier |
| **Power** | 3 + Intellect | Actions |
| **Essence** | 3 + Psyche | Empowering, and Night |

### Identity

What a character is: their Identity, and the Traits they take. An Identity is built from the
character's story, and brings:

- their cognomen, and their starting ring (a loadout, never what their mechanics are built from)
- two element affinities, the elements their empowered forms lay
- their starting attributes: 8 points spread over the base of 1
- **one Identity Passive**
- **four Actions**, exactly one of which costs no Power: their **dependable Action**

A character may gain more Actions from the web's gifts and from their questline, up to eight in all.
Their questline's power-ups are further readings of the Identity: one of its Actions transformed, or
a new Action of their own. The roster and every Identity's sheet are under Identities, at the end.

### Actions

What a character does on their turn. Every Action states:

| Part | What it says |
| --- | --- |
| **Cost** | Power, 0 to 3, set by what the Action does |
| **Empowered** | The default form, or its own |
| **Aim** | One enemy, every enemy, one ally, every ally, or the user. An Action aimed at a whole side is a **Sweep**. |
| **Form** | What it fundamentally is (below). Traits find Actions by their form. |
| **Association** | Ferocity, finesse, magic or divinity: the attribute it scales with |
| **Element** | Whatever element it lays, if any: always one of the character's affinities |

**The six forms.** An Action with several effects takes the form of the first one its text names.

| Form | It… |
| --- | --- |
| **Strike** | lands a blow on an enemy |
| **Hex** | harms an enemy without a blow: stacks, Conditions, a Mark |
| **Ward** | protects: Guard, a blow turned or taken for another, an enemy's Action struck out |
| **Aid** | gives an ally something: Life, Power, Essence, a boon, a cleanse |
| **Call** | brings or commands a Body |
| **Shift** | enters or leaves a Stance |

A character holds **at most eight Actions**, two pages of four on the battle menu, keyed 1 to 4 on a
keyboard and Square, Triangle, Circle and Cross on a controller. Nothing is learned and set aside:
every Action a character has is on their menu. Whatever one device can do, the other can too.

### Rings

A ring is the only gear a character equips. Each has a special effect, and a character wears up to
five at once, every one of which counts. Armaments and armour come with the character's outfits,
which change their look and nothing else. A ring has:

- **Name.**
- **Tier:** the ring's own level, which a Smith can raise.
- **Effect:** what it does, raised by its tier.

### Inventory

The party's possessions, shared by everyone and usable in the overworld or in a fight. The only
currency is **Sora**, a fragment of the sky.

- **Consumables:**
  - potions, which restore a pool
  - elixirs, which raise an attribute for the rest of a fight
  - tonics, with various effects and usable outside battle too. The **Tonic of Rebirth** is one,
    and very expensive (see Progression).
- **General items:** grenades and other simple goods. A grenade deals some damage, and may cause a
  specific effect to every enemy.
- **Mystic items:** things that change outcomes of the story, and can be used to different effects
  in a fight.
- **Key items:** quest items that unlock story, dialogue or progress.

## Progression

What sets a character's power, and how well they deal with whatever they meet.

- **Level:** the character's power, from 0 to 20.
- **Experience:** earned by the party together. Levels are shared: the whole party levels at once.
  Each character stays at their level until the player opens them in the Party screen and activates
  their level-up.
- **Trait points:** every level-up gives **2**, each of which takes one node on the web of principia.
  That is 40 nodes by level 20.

**At level 0** a character has their Identity's four Actions and Passive, Defend, Items, and their
starting node on the web.

**A Tonic of Rebirth** returns every Trait point, so the character can rebuild with all the points
their level allows. It never changes their race, and so never their start. It is very expensive.

### The web of principia

One web of Traits, shared by everyone, laid out in a circle like the passive tree of Path of Exile.
Ten principia stand round it, each ruling a wedge, and the Dream lies at its centre. Each principium
stands across the circle from its duality:

```
                                   CREATION
                                Mylthár · Leshy
              REGRESSION                               CHANGE
            Célios · Faerie                         Alma · Human

     REVOCATION                                             DIVERGENCE
  Helmorá · Colossus            ( THE DREAM )            Ouros · Celestial
                                 the Dreamer
     CONVERGENCE                                            DOMINATION
  Calathea · Triton                                     Lugalách · Dragon

              EQUILIBRIUM                              PERPETUITY
              Nír · Daemon                           Hálrion · Wyrm
                                   CALAMITY
                               Panthos · Revenant
```

The five dualities, each a principium and the one facing it:

- Creation and Calamity
- Regression and Perpetuity
- Change and Equilibrium
- Revocation and Domination
- Divergence and Convergence

Mixing a law with its duality means a walk through the centre or round the ring, and the points
spent getting there are the price.

| Principium | Olrún | Race | Its duality | Attributes |
| --- | --- | --- | --- | --- |
| **Creation** | Mylthár | Leshy | Calamity | Psyche, Strength |
| **Calamity** | Panthos | Revenant | Creation | Strength, Dexterity |
| **Regression** | Célios | Faerie | Perpetuity | Psyche, Dexterity |
| **Perpetuity** | Hálrion | Wyrm | Regression | Intellect, Psyche |
| **Change** | Alma | Human | Equilibrium | Dexterity, Strength |
| **Equilibrium** | Nír | Daemon | Change | Intellect, Dexterity |
| **Revocation** | Helmorá | Colossus | Domination | Strength, Psyche |
| **Domination** | Lugalách | Dragon | Revocation | Strength, Intellect |
| **Divergence** | Ouros | Celestial | Convergence | Dexterity, Intellect |
| **Convergence** | Calathea | Triton | Divergence | Psyche, Intellect |

Each attribute leads two principia and seconds three, so no attribute has a single home.

**The kinds of node:**

| Node | What it gives | How many |
| --- | --- | --- |
| **Entry** | Where a race's two characters start: +1 to each of the principium's attributes, free | One a principium |
| **Minor** | +1 to one of the principium's attributes, or +1 Guard, +1 Power, +1 Essence, or a tenth more Life | About eighteen a principium |
| **Notable** | A Trait that changes Actions of a form, or a shared rule | Six a principium |
| **Gift** | A new Action | One a principium |
| **Keystone** | A rule rewritten, at a price | Two a principium, on the rim |
| **Bridge** | A Trait on a border, mixing the two principia it joins | Ten |
| **The Dream** | Four minors in a ring at the centre, one per attribute, joined to every entry; where the Dreamer starts | Four |

**One principium up close:**

```
   rim               [K]                                     [K]
                      │                                       │
   outer        o──o──(N)──o──o──────[Gift]──────o──o──(N)──o─┘
                      │                 │                │
   middle   ◇──o──(N)─o──o──o───────(N)───────o──o──o─(N)──o──◇     ◇ bridge on the border
                                        │
   inner                             o──o──o
                                        │
   entry                             [Entry]      ← the race's two characters start here
                                        │
                                      o─o
                                        │
   centre                         ( The Dream )
```

From an entry it is about 3 points to the first notable, 6 to the gift, 9 or 10 to a keystone,
6 to a bridge, and 9 to the first notable of a principium on the far side, through the Dream.

**The rules of the web:**

- **Taking a node.** A node is taken only if it touches one already taken, or the start.
- **How Traits change Actions.** A Trait names a form, a Sweep or an association, and changes every
  Action of the character's that matches. "Your Strikes put down any enemy they leave under a tenth
  of its Life" changes Toriad and Berlewyg on Aeron, and Llewyrch on Gwendolyn.
- **Features.** A principium may have one feature, a Body or a Stance. A node marked with a feature
  does nothing without that feature's gift, and lies past it.
- **Forms exclude one another.** A node marked *form* changes what a feature is, and a character
  holds one form of each feature.
- **Keystones cost something.** Each rewrites one rule and gives something up.
- **Nothing a Trait gives lasts past the fight,** beyond the pools.
- **Healing lives where Psyche leads:** in Creation and Regression.
- **No principium owns an element.**

### The ten principia

#### Creation — Mylthár, Leshy

*What is made, grows: allies made, and Life that grows back. Feature: the **Creature**, a Body that
takes turns and stands in the line.*

- **Gift — Summon (1 Power, Call):** Calls the character's creature to stand as a fifth in the line, at half their Life, if it is not standing; if it stands, it acts at once. It takes a turn after theirs, using their dependable Action on half their attributes. *Empowered (1 Essence): At its whole Life, or it acts twice.*
- **Greater Bond** *(Creature)*: The creature takes three quarters of the Life and attributes.
- **Brood** *(Creature, form)*: The creature comes as three, a third of its Life each, acting with light hits; Summon calls back any that have fallen.
- **Titan** *(Creature, form)*: The creature is one great body with double Life, acting every other round, its Action landing on every enemy.
- **Verdant:** Aid Actions that restore Life restore half again.
- **Nurture:** An ally the character Aids also regains 1 Power.
- **Thornhide:** An enemy that strikes the character in melee takes a light hit.
- **Keystone — Lifegiver:** Aid Actions restore twice as much Life, but Strikes deal half.
- **Keystone — Soul Bound** *(Creature)*: A blow that would put the character down lands on the creature instead, if it stands; they still take the Scar.

#### Calamity — Panthos, Revenant

*All things end: finishing blows, harm to the whole line, power drawn from one's own wounds. No
feature.*

- **Gift — Ruin (2 Power, Strike, Sweep):** A strike on every enemy, double on any under a quarter of its Life.
- **Executioner:** Strikes put down any enemy they leave under a tenth of its Life.
- **Bloodied:** While under half their Life, the character's Strikes deal half again.
- **Reckless:** Strikes deal half again, but each costs the character a barrier.
- **Terror:** Enemies wearing any harmful Condition take a quarter more from the character.
- **Carrion:** Every enemy that falls restores 1 Power to the character.
- **Despoil:** When a Strike puts an enemy down, the character takes one boon it wore.
- **Keystone — Revenant:** When the character would fall, they fight on for one more turn first; then they fall, and take two Scars.
- **Keystone — Death Wish:** Strikes deal double, but nothing can restore the character's Life in a fight.

#### Regression — Célios, Faerie

*All returns to what it was: harm cleansed and turned back, Life returned, an enemy's gains
reverted. No feature.*

- **Gift — Undo (1 Power, Aid):** One ally regains the Life the last blow on them took, and loses the last harmful stack laid on them.
- **Restore:** Aid Actions also restore a little Life.
- **Cleansing:** Aid Actions also take the last harmful stack off their target.
- **Return to Sender:** Harmful stacks the character takes off an ally are laid on the enemy who laid them.
- **Revert:** Hexes also strip the last boon the target gained.
- **Recoil:** Once a round, the first harmful stack laid on the character goes back onto whoever laid it.
- **Rewind:** Once a fight, one ally goes back to how they stood at the start of the round: Life, Guard and stacks.
- **Keystone — Return:** Half of every blow that takes the character's Life comes back at the start of their next turn, but nothing else can restore their Life.
- **Keystone — Unmaking:** Hexes strip every boon and every barrier the target gained this fight, but the character can no longer Strike.

#### Perpetuity — Hálrion, Wyrm

*What is, endures: effects that do not fade, Actions that come again, standing when one should fall.
No feature.*

- **Gift — Encore (1 Power, the form of what it repeats):** The character's last Action this fight happens again at half, on a target of their choosing.
- **Unending:** Conditions the character lays lose a level only every other turn.
- **Persistence:** Stacks the character lays never leave an enemy except by bursting.
- **Refrain:** Empowered Actions happen again at the start of the next turn, at half, for nothing.
- **Steadfast:** The character starts each turn with at least 1 barrier.
- **Last Stand:** Once a fight, a blow that would put the character down leaves them at 1 Life.
- **Patience:** An Action taken after a turn spent Defending deals or gives half again.
- **Keystone — Overflow:** Actions cost 1 less Power, but the character can never empower.
- **Keystone — Echoing Soul:** Every Action happens again at the start of the next turn at half, but the character always acts last in the round.

#### Change — Alma, Human

*Nothing stays as it was: variety rewarded, and becoming something else. Feature: the **Shape**, a
Stance.*

- **Gift — Shift (1 Power, Shift):** Changes into the character's beast shape, or back. Shifted, their Strikes scale with Strength, their barriers take half again off a blow, and they cannot use Items.
- **Versatile:** An Action of a different form from the last one deals or gives a quarter more.
- **Adaptable:** Harmful Conditions land a level lower.
- **Mutable:** The character chooses which of their affinities each element they lay is.
- **Second Skin** *(Shape)*: Taking the shape gives a fifth of the whole Life above it; the shape falls away when that is gone.
- **Feral** *(Shape)*: Shifted, Strikes wear 1 poise.
- **Molt:** Changing shape throws off every harmful stack.
- **Keystone — Ever-Changing:** Every Action deals or gives half again, but no Action can be used two turns running.
- **Keystone — Beast Within** *(Shape)*: The character starts every fight shifted and cannot leave the shape; their Strikes are heavy strikes, but they can no longer use Aid or Ward Actions.

#### Equilibrium — Nír, Daemon

*Every gain is paid for: trades between one's own pools, and evening the scales with the enemy. No
feature.*

- **Gift — Pact (0 Power, Aid, the user):** Lose a tenth of the whole Life; gain 2 Power.
- **Blood Price:** With no Essence left, the character may empower with Life, a tenth of the whole for each Essence.
- **Scales:** The character deals a quarter more to an enemy with a greater share of its Life than theirs, and takes a quarter less from one with less.
- **Exchange:** Defend may restore 1 Essence instead of 1 Power.
- **Counterweight:** Every barrier the character loses to a blow costs the striker one of its own.
- **Transmute:** Once a turn, the character may pay 1 Essence in place of 1 Power, or the reverse.
- **Shared Fortune:** When the character gains a boon, the ally with the least Life gains it too, a level lower.
- **Keystone — Blood Magic:** The character has no Power: their Actions cost Life, a tenth of the whole for each Power.
- **Keystone — Nír's Scales:** At the end of each round, the character's share of Life and that of the enemy with the most move a tenth toward each other.

#### Revocation — Helmorá, Colossus

*What was given can be taken back: enemy Actions struck out, boons stripped, Power denied, damage
refused. No feature.*

- **Gift — Avert (2 Power, Ward):** The first Action one enemy has declared lands at half and cannot be empowered. *Empowered (2 Essence): It does not happen.*
- **Foresight:** The party sees how hard each enemy's declared Action will land.
- **Fortress:** Guard nullifies 100% of a blow instead of 75%.
- **Watch:** Avert may guard an ally instead: the first enemy Action naming them lands at half.
- **Deny:** An enemy whose Action the character struck out or halved starts its next turn with 1 Power less.
- **Strip:** Strikes and Hexes strip one boon from their target.
- **Shatter Guard:** The character's Strikes on an enemy whose Action they struck out or halved this round meet none of its barriers.
- **Keystone — Null:** No one may empower an Action aimed at the character or the allies beside them, and they can no longer empower either.
- **Keystone — Verdict:** Every enemy Action the character strikes out or halves wears 2 poise from its user, but they can no longer use Aid Actions.

#### Domination — Lugalách, Dragon

*The strong rule the weak: heavy blows, Breaking, cowing the weaker, a tamed beast. Feature: the
**Beast**, a Body without turns.*

- **Gift — Beast (1 Power, Call):** The character's beast fights at their side. It takes no turns and is never a target; after each of their Actions on one enemy, it bites that enemy. The Action sets it on one enemy until that enemy falls: it bites it at the start of each of the character's turns, and that enemy deals a quarter less to anyone else.
- **Mounted** *(Beast, form)*: The character rides the beast. It stands in the line with half their Life and takes the blows aimed at them first; their first Strike each turn is a charge, half again and a point of poise. When it falls, they fight on foot.
- **Pack Bond** *(Beast)*: Bites deal half again.
- **Cowing:** An enemy with a lesser share of its Life than the character's deals them a quarter less, and takes a quarter more from them.
- **Sunder:** Strikes wear 1 poise.
- **Heavy Hand:** The character's blows lose only half to a barrier, not three quarters.
- **Overwhelm:** A Strike on an enemy with no barriers left deals half again.
- **Keystone — Tyrant:** Enemies with a lesser share of their Life can never name the character in their intents; enemies with a greater share deal them half again.
- **Keystone — Juggernaut:** The character can no longer Defend; every Strike gains them 1 Guard instead.

#### Divergence — Ouros, Celestial

*One becomes many: blows split across enemies, criticals, images of oneself. Feature: the
**Decoy**, a Body without turns that stands in the line.*

- **Gift — Image (1 Power, Call):** Sets a decoy of the character beside them, two at most. Enemies may name it as they would the character; the first Action to land on it bursts it, laying 2 stacks of one of the character's affinities on whoever struck.
- **Split:** Single-target Strikes may land on the target and the enemies beside it, at half on each.
- **Chance:** The character's critical chance is doubled.
- **Many Hands:** Actions that strike more than once strike once more.
- **Branching:** A critical hit also earns the turn's follow-up.
- **Arc:** A burst the character sets off strikes the next enemy in the line for half its damage.
- **Lingering Image** *(Decoy)*: A decoy takes two Actions before it bursts.
- **Keystone — Myriad:** Actions aimed at one enemy land on every enemy instead, at half.
- **Keystone — Dice of Ouros:** Criticals deal triple, but every other blow deals three quarters.

#### Convergence — Calathea, Triton

*All things flow together: stacks drawn together, bursts chained, the party striking as one. No
feature.*

- **Gift — Gather (2 Power, Hex):** Draws every stack every enemy carries onto one enemy, bursting whatever reaches four.
- **Chain:** Each burst after the first in one Action deals double the one before, not half again.
- **Pressure:** Elements the character lays burst at 3 stacks, not 4.
- **Focus:** Blows deal a quarter more on an enemy an ally struck this round.
- **Converge:** Actions deal half again to an enemy carrying three or more elements.
- **Wellspring:** Every burst the character sets off restores 1 Power.
- **Wash:** A burst the character sets off also takes the last harmful stack off every ally.
- **Keystone — One Point:** The character can no longer aim at a whole side; Actions aimed at one target deal and give double.
- **Keystone — Maelstrom:** Elements the character lays add one stack to every element the target already carries, but lay nothing on a target carrying none.

### The Dream and the borders

**The Dream** is the centre: four minors in a ring, one per attribute, joined to every entry by two
more. The Dreamer starts there, a few points from any principium. No one else can reach everywhere so
cheaply, which is the Dreamer's mark in progression.

**The bridges** sit one on each border between neighbouring principia:

| Border | Bridge | What it does |
| --- | --- | --- |
| Creation – Change | **Exoskeleton** *(Creature, form)* | The creature folds around the character: out of the line, its Life sits over theirs and takes their blows first, and it acts as part of them after each of their Actions. |
| Change – Divergence | **Shapeless** *(Shape, Decoy)* | Taking the shape leaves a decoy where the character stood. |
| Divergence – Domination | **Shrapnel** | When a Strike puts an enemy down, what it dealt past the enemy's Life splits among the others. |
| Domination – Perpetuity | **Long Break** | An enemy the character Breaks stays Broken through one more of its turns. |
| Perpetuity – Calamity | **Lingering Death** | When an enemy falls, the harmful Conditions it wore pass to the enemy with the least Life, at their levels. |
| Calamity – Equilibrium | **Grave Return** | When the character puts an enemy down, the ally it last struck regains the Life that blow took. |
| Equilibrium – Convergence | **Shared Boon** | When the character sets off a burst, its boon may go to any ally instead. |
| Convergence – Revocation | **Recant** | An enemy Action the character strikes out lays its stacks on its own user. |
| Revocation – Regression | **Forfeit** | An enemy Action the character strikes out or halves costs its user the Power it would have spent, and gives it to the character. |
| Regression – Creation | **Regrowth** *(Creature)* | Once a fight, a fallen creature returns at the start of the next round at a quarter of its Life. |

## Identities

| Character | Race | Starts at | Cognomen | Starting ring |
| --- | --- | --- | --- | --- |
| **Player Character** | Dreamer | The Dream | Vanquisher of the Night | Starlight |
| **Aeron Griffiths** | Human | Change | Young Gryffin | Eagle Talisman |
| **Gwendolyn Morgan** | Human | Change | Mirror Maiden | Beloved Nightsbane |
| **Sharona** | Faerie | Regression | E | Healing Gem |
| **Illyas** | Faerie | Regression | E | Burning Hands |
| **Danterós Caelamir** | Daemon | Equilibrium | E | Nír Epitaph |
| **Lunarica** | Daemon | Equilibrium | E | Moon Shard |
| **Velyar Vallandir** | Leshy | Creation | E | Heart of Mylthár |
| **Amora** | Leshy | Creation | E | Shiny Thing |
| **Eldryn** | Dragon | Domination | Scourge of Bellásco | Black Crow |
| **Nyrún** | Dragon | Domination | E | Fang of Lugalách |
| **Úr** | Colossus | Revocation | E | E |
| **Dorn** | Colossus | Revocation | E | E |
| **Amphelise** | Revenant | Calamity | E | E |
| **Etheldred** | Revenant | Calamity | E | E |
| **Ozydias** | Wyrm | Perpetuity | E | E |
| **Neserettia** | Wyrm | Perpetuity | E | E |
| **Mitros** | Triton | Convergence | E | E |
| **Melodia** | Triton | Convergence | E | E |
| **Astrarós** | Celestial | Divergence | E | Bloodletter |
| **Qinoa** | Celestial | Divergence | E | E |

Where the old character sheets placed the meeting with each race's companions, all drafts: Fae Falls
(Faeries), Dae Volcano (Daemons), Lush Woods (Leshy), Dragon Mounts (Dragons), Giant Lagoons
(Colossi).

Each Identity follows this shape:

```
**Name**
*Cognomen*
Race (where they start)
Affinity to X and Y
Starting attributes: Strength a / Dexterity b / Intellect c / Psyche d
Starting ring (Starter Ring)
**Passive (Identity Passive):** …
- **Dependable Action (0 Power, Form):** … *Empowered (1 Essence): …*
- **Action (n Power, Form):** …
- **Action (n Power, Form):** …
- **Action (n Power, Form):** …
Story: …
Encounter: …
Questline: … (good) / … (evil)
```

**Player Character**
*Vanquisher of the Night*
Dreamer (The Dream)
Affinity to Light and Dark
Starting attributes: chosen at New Game, 8 points
Starlight (Starter Ring)
**E (Identity Passive):** When vanquishing an enemy, gain 1 additional Guard and restore 1 Essence.
- **Caehór (0 Power, Strike):** *(proposed)* Strikes one enemy. If it falls, the Identity Passive pays out twice.
- **Thorim (2 Power, Strike, Sweep):** *(proposed)* Strikes every enemy under half its Life.
- **Gloam (1 Power, Hex):** *(proposed)* One enemy gains Night 2. *Empowered (1 Essence): Night 3.*
- **Starfall (3 Power, Strike):** *(proposed)* A heavy strike on one enemy and a strike on the enemies beside it; each one it puts down pays the Identity Passive.
Questline: the main quest, with three power-ups along it, each a further reading of vanquishing.

**Aeron Griffiths**
*Young Gryffin*
Human (Change)
Affinity to Air and Bolt *(proposed)*
Starting attributes: Strength 4 / Dexterity 1 / Intellect 4 / Psyche 3 *(proposed)*
Eagle Talisman (Starter Ring)
**Dewrder (Identity Passive):** *(proposed)* The first blow each round that Aeron takes in an ally's place gives him 1 Guard.
- **Toriad (0 Power, Strike):** Strikes one enemy. If that enemy's intent names an ally, it names Aeron instead. *Empowered (1 Essence): Also lays 1 Air.*
- **Berlewyg (2 Power, Strike, Sweep):** Strikes every enemy, dealing half again for every enemy intent that names Aeron. *Empowered (2 Essence): Also lays 1 Air.*
- **Gwynt (2 Power, Aid, Sweep):** Every ally loses the last harmful stack laid on them. *Empowered (2 Essence): All the stacks taken are laid on one enemy.*
- **Corwynt (3 Power, Ward, Sweep):** *(name proposed)* Every ally transfers their harmful stacks to Aeron, and all Bursts are instead redirected to the enemies, divided equally. *Empowered (3 Essence): Also lays 2 Bolt.*
Story: Aeron is a knight of the Griffiths nobles, dispatched by the Light Lords of the Bastion to seek the star that fell down on the desert. He has a lot of promise, being a young man of honor and valor, though he struggles with a subtle self-doubt at the outset of his journey. He is the first ally that the Dreamer encounters, saving him from the grasp of the Silver Wyrm in the white sands of the east. (Aeron appears as companion in the middle of the player's first boss fight)
Encounter: Silver Wyrm's Boss Fight
Questline: Crowned Griffin (good) / Night Wanderer (evil)

**Gwendolyn Morgan**
*Mirror Maiden*
Human (Change)
Affinity to Light and Water *(proposed)*
Starting attributes: Strength 4 / Dexterity 1 / Intellect 4 / Psyche 3 *(proposed)*
Beloved Nightsbane (Starter Ring)
**Adlais (Identity Passive):** *(proposed)* The first Action Gwendolyn repeats or turns back each fight costs no Power.
- **Llewyrch (0 Power, Strike):** Light damage to one enemy, laying 1 of whichever element was laid last this round, by anyone. *Empowered (1 Essence): Lays 2 of it.*
- **Adlewyrch (2 Power, Hex):** *(proposed)* Every other enemy takes a copy of the stacks one enemy carries, laid by Gwendolyn. *Empowered (2 Essence): And a copy of its harmful Conditions.*
- **Cysgodion (2 Power, the form of what it repeats):** Repeats the last Action an ally took this round on a target of her choosing, in its plain form. *Empowered (2 Essence): In its empowered form.*
- **Drych (3 Power, Ward, Sweep):** Until her next turn, every enemy Action aimed at an ally is turned back on the enemy that used it, at half strength. *Empowered (3 Essence): At full strength.*
Story: Gwendolyn is one of the maidens of the Mirror Tower, a circle of wizards located in the depths of the night to fend off the evils of darkness. She was sent to the wastes by the Mirror Witch, the head of the circle, to search for the Dreamer. She has a mission to enact under the witch's command, but soon comes to find she has a will of her own, as well.
Encounter: Mountains (Draft)
Questline: Clear Reflection (good) / Daughter of the Witch (evil)

The kits below for everyone but the Dreamer's two named Actions, Aeron and Gwendolyn are
*(proposed)*, each built round a one-line **concept** standing in for the story Roberto will write.
When a story comes, the kit is redone from it.

**Sharona**
*E*
Faerie (Regression)
Concept: a faerie healer who walks the battlefields mending what the night breaks.
Affinity to Light and Water
Starting attributes: Strength 1 / Dexterity 2 / Intellect 3 / Psyche 6
Healing Gem (Starter Ring)
**Kindly Light (Identity Passive):** Whenever Sharona restores an ally's Life, that ally also loses the last harmful stack laid on them.
- **Salve (0 Power, Aid):** Restores a little Life to one ally.
- **Glimmer (1 Power, Strike):** A light hit on one enemy that lays 1 Light. *Empowered (1 Essence): Lays 2.*
- **Hymn (2 Power, Aid, Sweep):** Restores Life to every ally, twice as much to those under half their Life.
- **Rekindle (3 Power, Aid):** Raises a fallen ally at a quarter of their Life; the Scar they took stays. *Empowered (3 Essence): At half their Life.* The only Action in the game that raises the fallen.
Story: E. The healer among the companions.

**Illyas**
*E*
Faerie (Regression)
Concept: a faerie blade-dancer who never stops moving, each cut quicker than the last.
Affinity to Fire and Air
Starting attributes: Strength 3 / Dexterity 5 / Intellect 2 / Psyche 2
Burning Hands (Starter Ring)
**Unbroken Dance (Identity Passive):** Every Strike Illyas lands adds a step to the Dance, up to 3, and each step makes Illyas's Strikes deal a quarter more. A turn without a Strike ends the Dance.
- **Feint Step (0 Power, Strike):** Strikes one enemy.
- **Twin Cut (1 Power, Strike):** Two light hits on one enemy.
- **Ember Wheel (2 Power, Strike, Sweep):** Strikes every enemy and lays 1 Fire on each.
- **Finale (3 Power, Strike):** A heavy strike on one enemy, past its Guard; the Dance ends.
Story: E.

**Danterós Caelamir**
*E*
Daemon (Equilibrium)
Concept: an exiled daemon champion who answers every wound in kind.
Affinity to Blood and Dark
Starting attributes: Strength 5 / Dexterity 3 / Intellect 2 / Psyche 2
Nír Epitaph (Starter Ring)
**Answer in Kind (Identity Passive):** The first time each round an enemy strikes Danterós, Danterós strikes it back with a light hit.
- **Cleft (0 Power, Strike):** Strikes one enemy.
- **Hold the Line (1 Power, Ward):** Danterós gains 2 Guard, and until the next turn every answer is a strike, not a light hit.
- **Toll (2 Power, Strike):** Strikes one enemy, half again for every blow Danterós took since the last turn.
- **Requital (3 Power, Strike):** A heavy strike on one enemy, past its Guard, double if it struck Danterós this round.
Story: E.

**Lunarica**
*E*
Daemon (Equilibrium)
Concept: a daemon sorceress of the night, drinking the will of every foe.
Affinity to Dark and Water
Starting attributes: Strength 2 / Dexterity 2 / Intellect 5 / Psyche 3
Moon Shard (Starter Ring)
**Night Tide (Identity Passive):** Whenever an enemy loses Essence to Night, Lunarica regains 1 Essence.
- **Moonsliver (0 Power, Strike):** A light hit from afar that lays 1 Dark.
- **Eclipse (1 Power, Hex):** One enemy gains Night 2. *Empowered (1 Essence): Night 3.*
- **Low Tide (2 Power, Hex, Sweep):** Lays 1 Water on every enemy.
- **Undertow (3 Power, Hex):** Bursts the Dark on one enemy, whatever its count, and the Night it leaves gains 2 levels.
Story: E.

**Velyar Vallandir**
*E*
Leshy (Creation)
Concept: a Leshy duellist of the old groves, patient as bark and quick as thorn.
Affinity to Bramble and Earth
Starting attributes: Strength 3 / Dexterity 5 / Intellect 1 / Psyche 3
Heart of Mylthár (Starter Ring)
**Thorned Guard (Identity Passive):** While Velyar has any Guard, an enemy that strikes Velyar takes 1 Bramble.
- **Lunge (0 Power, Strike):** Strikes one enemy, double if its intent names Velyar.
- **En Garde (1 Power, Ward):** Until the next turn, the first blow aimed at Velyar lands at half, and Velyar strikes back.
- **Briar Cut (2 Power, Strike):** Strikes one enemy and lays 2 Bramble.
- **Heartwood Thrust (3 Power, Strike):** Strikes one enemy past its Guard, double if Velyar parried a blow since the last turn.
Story: E.

**Amora**
*E*
Leshy (Creation)
Concept: a Leshy who takes whatever glitters, from pockets and from foes alike.
Affinity to Poison and Air
Starting attributes: Strength 2 / Dexterity 5 / Intellect 3 / Psyche 2
Shiny Thing (Starter Ring)
**Sticky Fingers (Identity Passive):** Every critical hit Amora lands takes one boon the target wears onto Amora.
- **Pinch (0 Power, Strike):** Strikes one enemy; a critical if none of its intents names Amora.
- **Pilfer (1 Power, Hex):** Takes every stack one enemy carries and lays them on another enemy.
- **Sour Cut (2 Power, Strike):** A light hit that lays 2 Poison.
- **Grand Heist (3 Power, Strike):** Strikes one enemy, takes every boon it wears, and leaves it Fracture 2.
Story: E.

**Eldryn**
*Scourge of Bellásco*
Dragon (Domination)
Concept: a dragon who burned a city to ash, and has been followed by crows ever since.
Affinity to Fire and Dark
Starting attributes: Strength 3 / Dexterity 2 / Intellect 3 / Psyche 4
Black Crow (Starter Ring)
**Carrion (Identity Passive):** When an enemy wearing Eldryn's Crow falls, the Crow passes to the enemy with the least Life, and Eldryn regains 1 Power.
- **Talon (0 Power, Strike):** Strikes one enemy.
- **Crow (1 Power, Hex):** One enemy wears Eldryn's Crow: it takes a quarter more from every blow.
- **Scourge (2 Power, Strike, Sweep):** Strikes every enemy, double on the one wearing the Crow.
- **Bellásco Burns (3 Power, Hex, Sweep):** Lays 2 Fire on every enemy.
Story: E.

**Nyrún**
*E*
Dragon (Domination)
Concept: a dragon ascetic who fights with an open hand and binds foes in coils.
Affinity to Water and Poison
Starting attributes: Strength 2 / Dexterity 4 / Intellect 2 / Psyche 4
Fang of Lugalách (Starter Ring)
**Still Water (Identity Passive):** Nyrún's Defend also restores 1 Essence.
- **Open Palm (0 Power, Strike):** A light hit past the target's Guard.
- **Coil (1 Power, Hex):** One enemy is Coiled: its Actions cost 1 Power more while Nyrún stands.
- **Fang (2 Power, Strike):** Strikes one enemy and lays 2 Poison.
- **Crushing Tide (3 Power, Strike):** Strikes one enemy once for every stack it carries, at least once; twice as many times on a Coiled one.
Story: E.

**Úr**
*E*
Colossus (Revocation)
Concept: a colossus brawler whose blows knock the plan out of anything they land on.
Affinity to Earth and Bolt
Starting attributes: Strength 6 / Dexterity 2 / Intellect 2 / Psyche 2
E (Starter Ring)
**Ringing Blows (Identity Passive):** Úr's Strikes leave Fracture 1 on whatever they land on.
- **Knuckle (0 Power, Strike):** Strikes one enemy.
- **One-Two (1 Power, Strike):** Two light hits on one enemy.
- **Haymaker (2 Power, Strike):** A heavy strike on one enemy that wears 2 poise.
- **Earthfall (3 Power, Strike, Sweep):** Strikes every enemy and lays 1 Earth on each.
Story: E.

**Dorn**
*E*
Colossus (Revocation)
Concept: a colossus who stands between the party and the night, as the old stones stand.
Affinity to Earth and Water
Starting attributes: Strength 4 / Dexterity 2 / Intellect 2 / Psyche 4
E (Starter Ring)
**Shelter (Identity Passive):** The allies beside Dorn take a quarter less from Actions aimed at the whole party.
- **Stand Before (0 Power, Ward):** Dorn gains 1 Guard, and until the next turn the first blow on the ally with the least Life lands on Dorn instead.
- **Cairn (1 Power, Ward):** One ally gains 2 Guard.
- **Rockslide (2 Power, Strike):** Strikes one enemy and the enemies beside it, laying 1 Earth on each.
- **Mountain's Shelter (3 Power, Ward, Sweep):** Every ally gains 2 Guard.
Story: E.

**Amphelise**
*E*
Revenant (Calamity)
Concept: a revenant knight who swore an oath that death could not break.
Affinity to Dark and Blood
Starting attributes: Strength 5 / Dexterity 3 / Intellect 2 / Psyche 2
E (Starter Ring)
**Unbroken Oath (Identity Passive):** Once a fight, a blow that would put Amphelise down leaves Amphelise at 1 Life.
- **Grave Edge (0 Power, Strike):** Strikes one enemy, half again while Amphelise is under half Life.
- **Pale Vow (1 Power, Ward):** Amphelise gains 2 Guard, and the next Strike lays 2 Blood.
- **Reaping (2 Power, Strike):** Strikes one enemy and the enemies beside it, laying 1 Blood on each.
- **Last Rites (3 Power, Strike):** A heavy strike on one enemy, double on one under a quarter of its Life.
Story: E.

**Etheldred**
*E*
Revenant (Calamity)
Concept: a revenant who walked out of the grave cursing, and has not stopped.
Affinity to Dark and Poison
Starting attributes: Strength 2 / Dexterity 3 / Intellect 3 / Psyche 4
E (Starter Ring)
**Grave Bond (Identity Passive):** At the start of every fight, Etheldred binds the enemy with the most Life. Harmful Conditions on the bound enemy lose no level while Etheldred stands, and when it falls the bond passes to the enemy with the most Life.
- **Wither (0 Power, Strike):** A light hit that lays 1 Poison.
- **Bind (1 Power, Hex):** Moves the bond to one enemy and lays 1 Dark on it.
- **Blight (2 Power, Hex):** The bound enemy gains Miasma 2 and Night 2.
- **Doom (3 Power, Hex):** Every harmful Condition the bound enemy wears gains 2 levels.
Story: E.

**Ozydias**
*E*
Wyrm (Perpetuity)
Concept: an old wyrm who reads the storms, and keeps one in reserve.
Affinity to Air and Bolt
Starting attributes: Strength 2 / Dexterity 2 / Intellect 5 / Psyche 3
E (Starter Ring)
**Static (Identity Passive):** Each of Ozydias's Actions builds 1 Static, up to 3. A Strike spends it all, laying 1 Bolt for each.
- **Spark (0 Power, Strike):** Strikes one enemy from afar.
- **Gale (1 Power, Aid):** One ally gains Ether 2.
- **Thunderhead (2 Power, Hex, Sweep):** Lays 1 Bolt on every enemy.
- **Skyfall (3 Power, Strike):** Bursts the Bolt on one enemy, whatever its count, half again for every Static spent.
Story: E.

**Neserettia**
*E*
Wyrm (Perpetuity)
Concept: a wyrm whose songs are older than the Tower, and keep sounding after the singing stops.
Affinity to Air and Light
Starting attributes: Strength 2 / Dexterity 2 / Intellect 3 / Psyche 5
E (Starter Ring)
**Long Echo (Identity Passive):** The last Aid Neserettia used sounds again at the start of the next turn, at half, for nothing.
- **Shrill Note (0 Power, Strike):** Strikes one enemy from afar.
- **Verse of Valour (1 Power, Aid):** One ally is Inspired until their next turn ends: every attribute 1 higher.
- **Choir of Winds (2 Power, Aid, Sweep):** Every ally gains Ether 1.
- **Hymn of the Ages (3 Power, Aid, Sweep):** Restores Life to every ally.
Story: E.

**Mitros**
*E*
Triton (Convergence)
Concept: a triton harpooner who hooks one prey and drags it into the party's reach.
Affinity to Water and Bolt
Starting attributes: Strength 3 / Dexterity 4 / Intellect 3 / Psyche 2
E (Starter Ring)
**Harpooned (Identity Passive):** The enemy Mitros last struck is Harpooned, and takes a quarter more from Mitros's allies.
- **Harpoon (0 Power, Strike):** Strikes one enemy.
- **Reel In (1 Power, Hex):** The Harpooned enemy acts last in the next round and loses 1 barrier.
- **Riptide (2 Power, Strike):** Strikes the Harpooned enemy and lays 2 Water.
- **Breaker (3 Power, Strike):** Bursts every element the Harpooned enemy carries, one after another, whatever their counts.
Story: E.

**Melodia**
*E*
Triton (Convergence)
Concept: a triton tide-singer whose song moves the party as one current.
Affinity to Water and Light
Starting attributes: Strength 2 / Dexterity 2 / Intellect 3 / Psyche 5
E (Starter Ring)
**Flowing (Identity Passive):** Every ally Melodia Aids gains Confluence 1.
- **Ripple (0 Power, Strike):** A light hit from afar that lays 1 Water.
- **Current (1 Power, Aid):** One ally regains 1 Power.
- **Spring Rain (2 Power, Aid, Sweep):** Every ally regains a little Life.
- **High Tide (3 Power, Aid):** One ally acts at once, out of turn.
Story: E.

**Astrarós**
*E*
Celestial (Divergence)
Concept: a celestial swordsman of the forgotten star, whose every stroke breaks into shards of light.
Affinity to Light and Bolt
Starting attributes: Strength 3 / Dexterity 5 / Intellect 2 / Psyche 2
Bloodletter (Starter Ring)
**Starstruck (Identity Passive):** Every critical hit Astrarós lands gives back 1 Power.
- **Shard (0 Power, Strike):** Two light hits on one enemy.
- **Scatter (1 Power, Strike, Sweep):** A light hit on every enemy.
- **Constellation (2 Power, Strike):** Strikes one enemy once for every enemy standing.
- **Supernova (3 Power, Strike):** A heavy strike on one enemy, a sure critical.
Story: E.

**Qinoa**
*E*
Celestial (Divergence)
Concept: a celestial weaver of mirages, who lets enemies strike at what they think they see.
Affinity to Air and Dark
Starting attributes: Strength 2 / Dexterity 3 / Intellect 4 / Psyche 3
E (Starter Ring)
**Glamour (Identity Passive):** The first single-target Action aimed at Qinoa each fight lands on the enemy beside its user instead.
- **Glint (0 Power, Strike):** A light hit from afar that lays 1 Air.
- **Misdirect (1 Power, Hex):** One enemy's next single-target Action is aimed at the enemy beside it instead.
- **Haze (2 Power, Hex, Sweep):** Every enemy gains Miasma 2.
- **Mutiny (3 Power, Hex, Sweep):** Every enemy's next single-target Action is aimed at another enemy.
Story: E.

When a story is written, its Identity is redone from it in the same shape, as Aeron's and
Gwendolyn's were. The ring, the race and the Olrún are never what an Identity's Actions are built
from; the race only sets where a character starts on the web.
