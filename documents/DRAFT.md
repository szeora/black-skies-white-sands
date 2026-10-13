# Draft — Progression

> **For Roberto's review (2026-10-13, revised with his decisions the same day).** The whole
> progression system remodelled: no Classes, no Archetypes, no Attribute front. A character is
> their Identity plus the Traits they take on one shared web of ten principia, laid out radially as
> Path of Exile lays out its passive tree.
>
> The earlier 53-tree draft is in git history (138329e). PROGRESSION.md keeps the research and the
> combat decisions this rests on (its Part 7).
>
> Every name is a placeholder except those already his; numbers are placeholders except costs and
> small counts. SOURCE.md is his; section 10 lists what in it would change.

## 1. What changes

| | Before | Now |
| --- | --- | --- |
| What defines a character | Identity, Class, two Archetypes | **Identity**, and the **Traits** they take |
| Races | Six playable, four characters each | **Ten playable, two characters each**, plus the Dreamer |
| Where Actions come from | The fronts' trees | **Four from the Identity** at the start; more from the web and the questline, eight at most |
| Progression | Five fronts of four levels | **One web** of ten principia; every level gives Trait points |
| Attributes | A front of their own | **Nodes on the web** |
| How a tree changes an Action | Options written for one tree | **Web nodes change Actions by their form** (Strikes, Hexes, Aids…), so one node reads differently on each character |
| Elements | Tied to Actions, Classes, a proposed principium each | **Apart from everything else**: each character's affinities, and the world's places |

## 2. What a character is

- **Race** is lore, plus one rule: where the character starts on the web, on their Olrún's side.
  That is their affinity to it: its nodes are the nearest. Race still has no other effect in a fight
  (SOURCE.md). The Dreamer, emissary of the Twin Moons and bound to no Olrún, starts at the centre,
  The Dream.
- **Identity** is the person, built from their story:
  - their cognomen, and their starting ring (a loadout, never a mechanic)
  - two element affinities
  - their starting attributes
  - one Identity Passive
  - **four Actions**, exactly one of which costs no Power: their dependable Action
- **Traits** are the nodes they take on the web. They raise attributes and pools, change how the
  character's Actions work, rewrite rules (keystones), and may grant up to four more Actions (gifts).
- **The questline** gives each companion two possible power-ups, one for each ending, and the
  Dreamer three. Each is a further reading of the Identity: one of their Actions transformed, or a
  new Action of their own.

## 3. The fight this rests on

As decided (PROGRESSION.md, Part 7):

- **One Action a turn**, and one follow-up when that Action bursts an element or Breaks a Nightmare.
  A follow-up never earns another; answers, bites and Conditions never earn one.
- **Life, Guard, Power and Essence are pools spent in a fight.** Nothing refills them but an Action
  or an Item. When a fight ends, each restores **half of what was lost, rounded up**; a Rest
  restores them whole.
  - Life is 30 plus Strength times level, Guard 1 plus Dexterity, Power 3 plus Intellect, and
    Essence 3 plus Psyche (SOURCE.md).
- **Defend**, which every character has, costs no Power and restores 1 Guard and 1 Power.
- **An Item** costs no Power but is the turn's Action.
- **Empowering** costs Essence equal to the Action's Power cost, at least 1. The default empowered
  form is half again as strong, and, landing on an enemy, lays 1 stack of one of the character's
  affinities, at random. An Action may author its own empowered form instead.
- **Enemies act once a turn, and bosses twice.** Each declares one intent.
- **Unchanged:** elements, bursts and the ten Conditions; Guard as barriers; poise and Break;
  Scars; initiative by Dexterity.
- **Raising the fallen** belongs to Sharona, the healer among the characters, and to the Healer in
  the world, and to nothing on the web. Restoring Life in a fight lives where Psyche leads on the
  web (Creation and Regression) and in the Identities whose stories heal.

## 4. Actions

### 4.1 What every Action states

| Part | What it says |
| --- | --- |
| **Cost** | Power, 0 to 3, set by what the Action does |
| **Empowered** | The default form, or its own |
| **Aim** | One enemy, every enemy, one ally, every ally, or the user |
| **Form** | What it fundamentally is (4.2). Traits find Actions by their form. |
| **Association** | Ferocity, finesse, magic or divinity: which attribute it scales with (SOURCE.md) |
| **Element** | Whatever element it lays, if any: always one of the character's affinities |

An Action aimed at a whole side is a **Sweep**. An Action with several effects takes the form of
the first one its text names.

### 4.2 The six forms

| Form | It… | For example |
| --- | --- | --- |
| **Strike** | lands a blow on an enemy | Toriad, Llewyrch |
| **Hex** | harms an enemy without a blow: stacks, Conditions, a Mark | Adlewyrch |
| **Ward** | protects: Guard, a blow turned or taken for another, an enemy's Action struck out | Drych, Corwynt, Avert |
| **Aid** | gives an ally something: Life, Power, Essence, a boon, a cleanse | Gwynt, Undo |
| **Call** | brings or commands a Body: a creature, a beast, a decoy | Summon, Beast, Image |
| **Shift** | enters or leaves a Stance | Shift |

These six are the whole vocabulary the web uses to change Actions, so the player learns them once.

### 4.3 How Traits change Actions

A node names a form, a Sweep or an association, and changes every Action of the character's that
matches. For example:

- **Calamity's Executioner** reads "Your Strikes put down any enemy they leave under a tenth of its
  Life". On Aeron it changes Toriad and Berlewyg; on Gwendolyn, Llewyrch.
- **Regression's Return to Sender** changes Aeron's Gwynt, his Aid that takes harmful stacks off his
  allies.

The same node landing on different Actions is how one shared web makes twenty characters develop
differently. It is also Path of Exile's model, where passive nodes reach skills through their tags.

### 4.4 Gaining Actions

- **Gifts** are web nodes that grant a new Action. There is one in each principium.
- **Questline power-ups** may grant one too.
- A character holds **at most eight Actions**, two pages of four; a gift cannot be taken at eight.
- Nothing is learned and set aside: every Action a character has is on their menu.

## 5. The web

### 5.1 Its shape

Ten principia in a ring, in his order going round: Creation, Calamity, Regression, Perpetuity,
Change, Equilibrium, Revocation, Domination, Divergence, Convergence. That order makes **each
duality's two halves neighbours**. The circle is five dualities, each a fifth of it, split down the
middle where its two laws meet:

```
                                   CREATION
                                Mylthár · Leshy
                CONVERGENCE        ╲      ╱        CALAMITY
             Calathea · Triton      ╲    ╱      Panthos · Revenant

      DIVERGENCE                                           REGRESSION
   Ouros · Celestial             ( THE DREAM )           Célios · Faerie
                                  the Dreamer
      DOMINATION                                           PERPETUITY
   Lugalách · Dragon                                     Hálrion · Wyrm

                REVOCATION                         CHANGE
             Helmorá · Colossus     ╱    ╲       Alma · Human
                                   ╱      ╲
                                  EQUILIBRIUM
                                  Nír · Daemon

   Dualities, side by side:  Creation | Calamity   ·   Regression | Perpetuity   ·
                              Change | Equilibrium   ·   Revocation | Domination   ·
                              Divergence | Convergence
```

Each duality's border holds a bridge where its two laws meet (section 7), and each border between
two dualities holds one too. **Distance is the cost**: principia far round the circle are a long
walk, through the centre or along the ring, and the points spent getting there are the price of the
mix.

### 5.2 The ten principia

| # | Principium | Olrún | Race | Its duality | Attributes |
| --- | --- | --- | --- | --- | --- |
| 1 | **Creation** | Mylthár | Leshy | Calamity | Psyche, Strength |
| 2 | **Calamity** | Panthos | Revenant | Creation | Strength, Dexterity |
| 3 | **Regression** | Célios | Faerie | Perpetuity | Psyche, Dexterity |
| 4 | **Perpetuity** | Hálrion | Wyrm | Regression | Intellect, Psyche |
| 5 | **Change** | Alma | Human | Equilibrium | Dexterity, Strength |
| 6 | **Equilibrium** | Nír | Daemon | Change | Intellect, Dexterity |
| 7 | **Revocation** | Helmorá | Colossus | Domination | Strength, Psyche |
| 8 | **Domination** | Lugalách | Dragon | Revocation | Strength, Intellect |
| 9 | **Divergence** | Ouros | Celestial | Convergence | Dexterity, Intellect |
| 10 | **Convergence** | Calathea | Triton | Divergence | Psyche, Intellect |

- **Each attribute leads two principia and seconds three,** so no attribute has a single home and
  every build crosses at least two laws to stay rounded.
- **Healing lives where Psyche leads,** in Creation and Regression. Convergence also leads with
  Psyche but does not heal. That is his "cleric-adjacent are the ones with the most Psyche",
  carried over to the web.
- **No principium owns an element.** Elements belong to each character's affinities and to the
  world's places (the Daemons' volcano, the Dragons' archipelago, the Humans' sea), never to a law.

### 5.3 Kinds of node

| Kind | What it gives | How many |
| --- | --- | --- |
| **Entry** | Where a race's two characters start: +1 to each of the principium's attributes, taken for free | One a principium |
| **Minor** | +1 to one of the principium's attributes, or +1 Guard, +1 Power, +1 Essence, or a tenth more Life | About 18 a principium |
| **Notable** | A named Trait: a change to Actions of a form, or to a shared rule | Six a principium |
| **Gift** | A new Action | One a principium |
| **Keystone** | A rule rewritten, at a price | Two a principium, on the rim |
| **Bridge** | A notable on a border, mixing the two principia it joins | Ten |
| **Centre** | Four minors in a ring, one per attribute, joined to every entry; the Dreamer's start | Four |

That is about 300 nodes. What has to be written and balanced is about 100 Traits (60 notables,
20 keystones, 10 gifts, 10 bridges). Minors are numbers.

### 5.4 One principium up close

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

Approximate costs, in points:

| From the entry to | Points |
| --- | --- |
| The first notable | 3 |
| The gift | about 6 |
| A keystone | 9 to 10 |
| A bridge | about 6 |
| The first notable of a principium on the far side, through the centre | about 9 |

**A node marked with a feature** (*Creature*, *Beast*, *Shape*, *Decoy*) does nothing without that
feature's gift, and lies past it on the web.

### 5.5 Points and rules

- **Trait points:** each level-up gives Trait points, and each point takes one node. The proposal is
  **two a level**, so 40 nodes by level 20, about a seventh of the web. That buys four or five
  notables, a gift or two and a keystone, joined by a spine of minors. For comparison:
  - one point a level (20 nodes) reaches two or three notables and rarely a keystone
  - three a level (60 nodes) spreads a character across three or four principia
  - (section 11 asks him to settle this)
- **Level-ups:** the party levels together, and each character's level-up is activated by the player
  from the Party page.
- **A node is taken only if it touches one already taken** (or the start).
- **Attributes:** each starts at 1, plus the Identity's spread, plus the web's minors.
- **Forms exclude one another.** A node marked *form* changes what a feature is (Brood, Titan,
  Exoskeleton, Haunt; Mounted), and a character holds one form of each feature. This is the one
  exclusion rule the web needs.
- **Nothing a Trait gives lasts past the fight**, beyond the pools SOURCE.md already keeps.
- **A Tonic of Rebirth** returns every point. The race, and so the start, never changes.

## 6. The ten principia

Each has a law, a way of playing, at most one feature, one gift, six notables and two keystones. A
feature is a Body or a Stance, as defined in PROGRESSION.md Part 3. Four principia have one; the
other six work only on shared rules.

### 1. Creation — Mylthár, Leshy

*Law: what is made, grows. It makes allies, and Life that grows back. Feature: the **Creature**, a
Body that takes turns (the built Summon).*

- **Gift — Summon (1 Power, Call):** Calls the character's creature to stand as a fifth in the line,
  at half their Life, if it is not standing; if it stands, it acts at once. It takes a turn after
  theirs, using their dependable Action on half their attributes, wears nothing, and takes no Scar.
  *Empowered (1 Essence): At its whole Life, or it acts twice.*
- **Greater Bond** *(Creature)*: The creature takes three quarters of the Life and attributes.
- **Brood** *(Creature, form)*: The creature comes as three, a third of its Life each, acting with
  light hits; Summon calls back any that have fallen.
- **Titan** *(Creature, form)*: The creature is one great body with double Life, acting every other
  round, its Action landing on every enemy.
- **Verdant:** Aid Actions that restore Life restore half again.
- **Nurture:** An ally the character Aids also regains 1 Power.
- **Thornhide:** An enemy that strikes the character in melee takes a light hit.
- **Keystone — Lifegiver:** Aid Actions restore twice as much Life, but Strikes deal half.
- **Keystone — Soul Bound** *(Creature)*: A blow that would put the character down lands on the
  creature instead, if it stands; they still take the Scar.

### 2. Calamity — Panthos, Revenant

*Law: all things end. Endings: finishing blows, harm to the whole line, power drawn from one's own
wounds. No feature.*

- **Gift — Ruin (2 Power, Strike, Sweep):** A strike on every enemy, double on any under a quarter
  of its Life. *(default empowered)*
- **Executioner:** Strikes put down any enemy they leave under a tenth of its Life.
- **Bloodied:** While under half their Life, the character's Strikes deal half again.
- **Reckless:** Strikes deal half again, but each costs the character a barrier.
- **Terror:** Enemies wearing any harmful Condition take a quarter more from the character.
- **Carrion:** Every enemy that falls restores 1 Power to the character.
- **Despoil:** When a Strike puts an enemy down, the character takes one boon it wore.
- **Keystone — Revenant:** When the character would fall, they fight on for one more turn first;
  then they fall, and take two Scars.
- **Keystone — Death Wish:** Strikes deal double, but nothing can restore the character's Life in a
  fight.

### 3. Regression — Célios, Faerie

*Law: all returns to what it was. Undoing: harm cleansed and turned back, Life returned, an enemy's
gains reverted. No feature.*

- **Gift — Undo (1 Power, Aid):** One ally regains the Life the last blow on them took and loses the
  last harmful stack laid on them. *(default empowered)*
- **Restore:** Aid Actions also restore a little Life.
- **Cleansing:** Aid Actions also take the last harmful stack off their target.
- **Return to Sender:** Harmful stacks the character takes off an ally are laid on the enemy who
  laid them.
- **Revert:** Hexes also strip the last boon the target gained.
- **Recoil:** Once a round, the first harmful stack laid on the character goes back onto whoever
  laid it.
- **Rewind:** Once a fight, one ally goes back to how they stood at the start of the round: Life,
  Guard and stacks.
- **Keystone — Return:** Half of every blow that takes the character's Life comes back at the start
  of their next turn, but nothing else can restore their Life.
- **Keystone — Unmaking:** Hexes strip every boon and every barrier the target gained this fight,
  but the character can no longer Strike.

### 4. Perpetuity — Hálrion, Wyrm

*Law: what is, endures. Effects that do not fade, Actions that come again, standing when one should
fall. No feature.*

- **Gift — Encore (1 Power, as what it repeats):** The character's last Action this fight happens
  again at half, on a target of their choosing. *(default empowered)*
- **Unending:** Conditions the character lays lose a level only every other turn.
- **Persistence:** Stacks the character lays never leave an enemy except by bursting.
- **Refrain:** Empowered Actions happen again at the start of the next turn, at half, for nothing.
- **Steadfast:** The character starts each turn with at least 1 barrier.
- **Last Stand:** Once a fight, a blow that would put the character down leaves them at 1 Life.
- **Patience:** An Action taken after a turn spent Defending deals or gives half again.
- **Keystone — Overflow** (his name, from the Wizard): Actions cost 1 less Power, but the character
  can never empower.
- **Keystone — Echoing Soul:** Every Action happens again at the start of the next turn at half, but
  the character always acts last in the round.

### 5. Change — Alma, Human

*Law: nothing stays as it was. It rewards variety, and becoming something else. Feature: the
**Shape**, a Stance (the built Wild Shape).*

- **Gift — Shift (1 Power, Shift):** Changes into the character's beast shape, or back. Shifted,
  their Strikes scale with Strength, their barriers take half again off a blow, and they cannot use
  Items. *(default empowered)*
- **Versatile:** An Action of a different form from the last one deals or gives a quarter more.
- **Adaptable:** Harmful Conditions land a level lower.
- **Mutable:** The character chooses which of their affinities each element they lay is.
- **Second Skin** *(Shape)*: Taking the shape gives a fifth of the whole Life above it; the shape
  falls away when that is gone.
- **Feral** *(Shape)*: Shifted, Strikes wear 1 poise.
- **Molt:** Changing shape throws off every harmful stack.
- **Keystone — Ever-Changing:** Every Action deals or gives half again, but no Action can be used two
  turns running.
- **Keystone — Beast Within** *(Shape)*: The character starts every fight shifted and cannot leave
  the shape. Their Strikes are heavy strikes, but they can no longer use Aid or Ward Actions.

### 6. Equilibrium — Nír, Daemon

*Law: every gain is paid for. Trades between one's own pools, and evening the scales with the
enemy. No feature.*

- **Gift — Pact (0 Power, Aid, the user):** Lose a tenth of the whole Life; gain 2 Power.
  *(default empowered: 3 Power)*
- **Blood Price:** With no Essence left, the character may empower with Life, a tenth of the whole
  for each Essence.
- **Scales:** The character deals a quarter more to an enemy with a greater share of its Life than
  theirs, and takes a quarter less from one with less.
- **Exchange:** Defend may restore 1 Essence instead of 1 Power.
- **Counterweight:** Every barrier the character loses to a blow costs the striker one of its own.
- **Transmute:** Once a turn, the character may pay 1 Essence in place of 1 Power, or the reverse.
- **Shared Fortune:** When the character gains a boon, the ally with the least Life gains it too, a
  level lower.
- **Keystone — Blood Magic:** The character has no Power: their Actions cost Life, a tenth of the
  whole for each Power.
- **Keystone — Nír's Scales:** At the end of each round, the character's share of Life and that of
  the enemy with the most move a tenth toward each other.

### 7. Revocation — Helmorá, Colossus

*Law: what was given can be taken back. Denial: enemy Actions struck out, boons stripped, Power
denied, damage refused. No feature.*

- **Gift — Avert (2 Power, Ward):** The first Action one enemy has declared lands at half and cannot
  be empowered. *Empowered (2 Essence): It does not happen.*
- **Foresight** (as built): The party sees how hard each enemy's declared Action will land.
- **Fortress** (his, from the Warrior): Guard nullifies 100% of damage instead of only 75%.
- **Watch:** Avert may guard an ally instead: the first enemy Action naming them lands at half.
- **Deny:** An enemy whose Action the character struck out or halved starts its next turn with 1
  Power less.
- **Strip:** Strikes and Hexes strip one boon from their target.
- **Shatter Guard:** The character's Strikes on an enemy whose Action they struck out or halved this
  round meet none of its barriers.
- **Keystone — Null:** No one may empower an Action aimed at the character or the allies beside
  them, and they can no longer empower either.
- **Keystone — Verdict:** Every enemy Action the character strikes out or halves wears 2 poise from
  its user, but they can no longer use Aid Actions.

### 8. Domination — Lugalách, Dragon

*Law: the strong rule the weak. Force and mastery: heavy blows, Breaking, cowing the weaker, a
tamed beast. Feature: the **Beast**, a Body without turns (the built Companion and Mount).*

- **Gift — Beast (1 Power, Call):** The character's beast fights at their side. It takes no turns
  and is never a target, and after each of their Actions on one enemy, it bites that enemy. The
  Action sets it on one enemy until that enemy falls: it bites it at the start of each of the
  character's turns, and that enemy deals a quarter less to anyone else. *(default empowered)*
- **Mounted** *(Beast, form)*: The character rides the beast. It stands in the line with half their
  Life and takes the blows aimed at them first; their first Strike each turn is a charge, half again
  and a point of poise. When it falls, they fight on foot.
- **Pack Bond** *(Beast)*: Bites deal half again.
- **Cowing:** An enemy with a lesser share of its Life than the character's deals them a quarter
  less, and takes a quarter more from them.
- **Sunder:** Strikes wear 1 poise.
- **Heavy Hand:** The character's blows lose only half to a barrier, not three quarters.
- **Overwhelm:** A Strike on an enemy with no barriers left deals half again.
- **Keystone — Tyrant:** Enemies with a lesser share of their Life can never name the character in
  their intents; enemies with a greater share deal them half again.
- **Keystone — Juggernaut:** The character can no longer Defend; every Strike gains them 1 Guard
  instead.

### 9. Divergence — Ouros, Celestial

*Law: one becomes many. Spreading: blows split across enemies, criticals, images of oneself.
Feature: the **Decoy**, a Body without turns that stands in the line.*

- **Gift — Image (1 Power, Call):** Sets a decoy of the character beside them, two at most. Enemies
  may name it as they would the character; the first Action to land on it bursts it, laying 2 stacks
  of one of the character's affinities on whoever struck. *(default empowered: 3 stacks)*
- **Split:** Single-target Strikes may land on the target and the enemies beside it, at half on
  each.
- **Chance:** The character's critical chance is doubled.
- **Many Hands:** Actions that strike more than once strike once more.
- **Branching:** A critical hit also earns the turn's follow-up.
- **Arc:** A burst the character sets off strikes the next enemy in the line for half its damage.
- **Lingering Image** *(Decoy)*: A decoy takes two Actions before it bursts.
- **Keystone — Myriad:** Actions aimed at one enemy land on every enemy instead, at half. It is the
  mirror of One Point, on the other half of the same duality.
- **Keystone — Dice of Ouros:** Criticals deal triple, but every other blow deals three quarters.

### 10. Convergence — Calathea, Triton

*Law: all things flow together. Focus: stacks drawn together, bursts chained, the party striking as
one. No feature.*

- **Gift — Gather (2 Power, Hex):** Draws every stack every enemy carries onto one enemy, bursting
  whatever reaches four. *(default empowered)*
- **Chain:** Each burst after the first in one Action deals double the one before, not half again.
- **Pressure:** Elements the character lays burst at 3 stacks, not 4.
- **Focus:** Blows deal a quarter more on an enemy an ally struck this round.
- **Converge:** Actions deal half again to an enemy carrying three or more elements.
- **Wellspring:** Every burst the character sets off restores 1 Power.
- **Wash:** A burst the character sets off also takes the last harmful stack off every ally.
- **Keystone — One Point:** The character can no longer aim at a whole side; Actions aimed at one
  target deal and give double.
- **Keystone — Maelstrom:** Elements the character lays add one stack to every element the target
  already carries, but lay nothing on a target carrying none.

## 7. The centre and the borders

**The Dream** is the centre: four minors in a ring, one per attribute, joined to every entry by two
more. The Dreamer starts there, a few points from any principium. No one else can go everywhere so
cheaply, which is the Dreamer's mark in progression.

**The ten bridges.** Five sit inside the dualities, where a law meets its other half; those are
two-edged. Five sit between dualities.

| Border | Bridge | What it does |
| --- | --- | --- |
| Creation – Calamity *(duality)* | **Haunt** *(Creature, form)* | The creature sinks into the enemy named when it is Summoned: it acts against that enemy whenever that enemy acts, and steps out when it falls. |
| Calamity – Regression | **Grave Return** | When the character puts an enemy down, the ally it last struck regains the Life that blow took. |
| Regression – Perpetuity *(duality)* | **Echo of Old** | A Condition the character laid, once it runs out, comes back once at its full level. |
| Perpetuity – Change | **Habit** | An Action used two turns running costs 1 less Power the second time. |
| Change – Equilibrium *(duality)* | **Turning Scales** | Whenever the character changes shape or uses an Action of a new form, they may move 1 point between their Power and their Guard. |
| Equilibrium – Revocation | **Forfeit** | An enemy Action the character strikes out or halves costs its user the Power it would have spent, and gives it to the character. |
| Revocation – Domination *(duality)* | **Long Break** | An enemy the character Breaks stays Broken through one more of its turns. |
| Domination – Divergence | **Shrapnel** | When a Strike puts an enemy down, what it dealt past the enemy's Life splits among the others. |
| Divergence – Convergence *(duality)* | **Ebb and Flow** | Actions aimed at one enemy may instead be split across every enemy at half, and Sweeps may instead be gathered on one enemy at double. |
| Convergence – Creation | **Exoskeleton** *(Creature, form)* | The creature folds around the character: out of the line, its Life sits over theirs and takes their blows first, and it acts as part of them after each of their Actions. |

## 8. Identities

### 8.1 The roster

| Race | Starts at | Characters |
| --- | --- | --- |
| Dreamer | The Dream, the centre | the Player |
| Human | Change | Aeron, Gwendolyn |
| Faerie | Regression | Sharona, Illyas |
| Daemon | Equilibrium | Danterós, Lunarica |
| Leshy | Creation | Velyar, Amora |
| Dragon | Domination | Eldryn, Nyrún |
| Colossus | Revocation | Úr, Dorn |
| Revenant | Calamity | Amphelise, Etheldred |
| Wyrm | Perpetuity | Ozydias, Neserettia |
| Triton | Convergence | Mitros, Melodia |
| Celestial | Divergence | Astrarós, Qinoa |

Astrarós moves from the Daemons to the Celestials. Elinor, Idris, Illyana, Belanor, Pandemonica,
Vedomar, Jareva, Veyrath, Naeve, Bren and Wyn are cut; their earlier kits stay in git history.

### 8.2 The shape of one

```
**Name**
*Cognomen*
Race (where they start)
Affinity to X and Y
Starting attributes: Strength a / Dexterity b / Intellect c / Psyche d
Starting ring (loadout only)
**Passive name (Identity Passive):** …
- **Dependable Action (0 Power, Form):** … *Empowered (1 Essence): …*
- **Action (n Power, Form):** … *Empowered (n Essence): …*
- **Action (n Power, Form):** …
- **Action (n Power, Form):** …
Questline: good ending → …; bad ending → …
```

**Starting attributes** are a spread of 8 points over the base of 1. That is what a Class and an
Archetype used to give together, and Aeron and Gwendolyn keep their old totals.

### 8.3 The Dreamer and the two Humans

The kits are his existing Actions, re-costed for one Action a turn and finite Power, with their forms
named; **proposed** marks what is new.

**Player Character**
*Vanquisher of the Night*
Dreamer (The Dream)
Affinity to Light and Dark
Starting attributes: chosen at New Game
Starlight (Starter Ring)
**E (Identity Passive):** When vanquishing an enemy, gain 1 additional Guard and restore 1 Essence.
- **Caehór (0 Power, Strike):** *proposed.* Strikes one enemy. If it falls, the Identity Passive pays out twice. *(default empowered)*
- **Gloam (1 Power, Hex):** *proposed.* One enemy gains Night 2. *Empowered (1 Essence): Night 3.*
- **Thorim (2 Power, Strike, Sweep):** *proposed.* Strikes every enemy under half its Life. *(default empowered)*
- **Starfall (3 Power, Strike):** *proposed.* A heavy strike on one enemy and a strike on the enemies beside it; each one it puts down pays the Identity Passive. *(default empowered)*
Questline: three power-ups along the main quest, each a further reading of vanquishing.

**Aeron Griffiths**
*Young Gryffin*
Human (Change)
Affinity to Air and Bolt
Starting attributes: Strength 4 / Dexterity 1 / Intellect 4 / Psyche 3
Eagle Talisman (Starter Ring)
**Dewrder ('courage') (Identity Passive):** *proposed.* The first blow each round that Aeron takes in an ally's place gives him 1 Guard.
- **Toriad (0 Power, Strike):** Strikes one enemy. If that enemy's intent names an ally, it names Aeron instead. *Empowered (1 Essence): Also lays 1 Air.*
- **Berlewyg (2 Power, Strike, Sweep):** Strikes every enemy, dealing half again for every enemy intent that names Aeron. *Empowered (2 Essence): Also lays 1 Air.*
- **Gwynt (2 Power, Aid, Sweep):** Every ally loses the last harmful stack laid on them. *Empowered (2 Essence): All the stacks taken are laid on one enemy.*
- **Corwynt ('hurricane', name proposed) (3 Power, Ward, Sweep):** Every ally transfers their harmful stacks to Aeron, and all Bursts are instead redirected to the enemies, divided equally. *Empowered (3 Essence): Also lays 2 Bolt.*
Questline: Crowned Griffin (good) / Night Wanderer (evil).

**Gwendolyn Morgan**
*Mirror Maiden*
Human (Change)
Affinity to Light and Water
Starting attributes: Strength 4 / Dexterity 1 / Intellect 4 / Psyche 3
Beloved Nightsbane (Starter Ring)
**Adlais ('echo') (Identity Passive):** *proposed.* The first Action Gwendolyn repeats or turns back each fight costs no Power.
- **Llewyrch (0 Power, Strike):** Light damage to one enemy, laying 1 of whichever element was laid last this round, by anyone. *Empowered (1 Essence): Lays 2 of it.* ("This turn" became "this round", since her turn is now one Action.)
- **Adlewyrch ('reflection') (2 Power, Hex):** *proposed.* Every other enemy takes a copy of the stacks one enemy carries, laid by Gwendolyn. *Empowered (2 Essence): And a copy of its harmful Conditions.*
- **Cysgodion (2 Power, the form of what it repeats):** Repeats the last Action an ally took this round on a target of her choosing, in its plain form. *Empowered (2 Essence): In its empowered form.*
- **Drych (3 Power, Ward, Sweep):** Until her next turn, every enemy Action aimed at an ally is turned back on the enemy that used it, at half strength. *Empowered (3 Essence): At full strength.*
Questline: Clear Reflection (good) / Daughter of the Witch (evil).

### 8.4 Sharona and the rest

**Sharona** is the healer among the characters, so her kit holds the only Action that raises the
fallen. Its rules are proposed here; its name, and the rest of her kit, come from her story:

- **(name his) (3 Power, Aid):** *proposed.* Raises a fallen ally at a quarter of their Life; the
  Scar they took stays. *Empowered (3 Essence): At half their Life.*

Every other character is written from their story in the shape of 8.2, as Aeron and Gwendolyn were.
The ring, the race and the Olrún are never what an Identity's Actions are built from; the race only
sets where they start on the web.

## 9. A build, walked through

**Aeron, the shield, at level 10, with 20 points.** He starts at Change's entry, which is free.

| Where | Taken | Points |
| --- | --- | --- |
| Change | Minors, **Adaptable** (Corwynt pulls the party's harmful stacks onto him, and now they land a level lower), **Versatile** (Toriad, Gwynt and Berlewyg alternate forms, earning it most turns) | 6 |
| Across the border into Perpetuity | Minors, **Steadfast** (at least one barrier each turn), **Last Stand** | 7 |
| Through the centre into Domination | Minors to the **Beast** gift: his griffin, his own in the story, now in the fight | 7 |

**At level 20, with 20 more points,** he takes **Mounted** (the griffin carries him and takes the
blows aimed at him first), then crosses into Domination's other half for Revocation's **Fortress**,
and ends on the keystone **Juggernaut**. That Aeron draws every blow with a Toriad that costs nothing
and gains him a barrier each turn, and his barriers take whole blows.

**A different Aeron** spends the same 40 points in Equilibrium and Divergence instead (Scales,
Split, Many Hands) and becomes a storm that grows as the enemies turn on him. He keeps the same four
Actions.

**One interaction to watch:** Juggernaut on a free Strike, with Fortress, may make him close to
unkillable. The balance pass should try it first.

## 10. What it changes elsewhere

**In SOURCE.md, his to edit:**

- The Classes and Archetypes sections, and their attribute grants: gone.
- Progression's five fronts: one web of Traits, so many points a level (section 11).
- The level-0 Actions: each Identity's four.
- The Races: ten playable (he has already renamed E to Celestial), each starting on its Olrún's
  principium. The Identities are re-cast as the twenty of 8.1, plus the Dreamer.
- Attributes: base 1, the Identity's 8 points, and the web.
- The Tonic of Rebirth: returns every point on the web.
- The rule that "the second Archetype becomes available at level 10": gone with the Archetypes,
  with no milestone in its place.

**In the game and the other documents:**

- **The four built ways of playing find homes:** Wild Shape in Change, Summon in Creation, and the
  Companion and the Mount in Domination's Beast. The Mount becomes the Beast's other form, so a
  griffin and a lioness are the same kind of Body, ridden or not.
- **Foresight** goes into Revocation. Fortress and Overflow keep his names, in Revocation and
  Perpetuity.
- **The class Skills and archetype Skills** in the game and in KITS.md retire, as KITS.md does.
- **The roster** in the game shrinks to the twenty of 8.1. Ten new characters need portraits and
  models.
- **New Game and the Party page** lose their class and archetype pickers, and gain the web.
- **The web is the largest new piece of interface:** a radial graph to pan, zoom and allocate on.
  It could be drawn as the night sky the drawn layer already paints, with stars for nodes and
  brighter stars for keystones. That look is his to judge.
- **Every Body gift wants a model per character:** a creature, a beast, a shape, a decoy.

## 11. Questions only he can answer

1. **Trait points per level** (5.5): two, giving 40 nodes by level 20? The numbers are his either
   way.
2. **The ring's order.** It is read here as the order going round, which makes each duality's two
   halves neighbours. If he meant each duality's halves to face each other across the circle
   instead, the ring would run Creation, Regression, Change, Revocation, Divergence, then Calamity,
   Perpetuity, Equilibrium, Domination, Convergence, and every bridge would change.
