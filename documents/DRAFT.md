# Draft — Trait Trees

> **Superseded by PROGRESSION.md (2026-10-09).** Its review found these trees too fragmented: one
> system a tree, many tied to starting rings. They stay here only as a source of ideas.
>
> **For Roberto's review (2026-10-09).** Recommendations only: SOURCE.md is untouched and nothing
> here is built. Every tree is written in SOURCE.md's own format, so an entry can be copied across
> as it stands. Every name is a placeholder except those already his.

## How to read it

- **A tree** is SOURCE.md's: four levels, each offering two Actions (Power, and Essence to empower,
  equal to the level) and two Passives, of which a character takes one. The draft reads a level as
  open once the level before it on the same front is taken.
- **A system** is what makes a tree a way of playing ("their own respective systems, implemented
  through their Actions"). The starter Passive every Identity, Class and Archetype gives at level 0
  sets it up, and every option feeds it. A system that keeps a count (Rage, Facets, Lines) keeps a
  *state*, as KITS.md defines one: shown on the character, never a Condition, never cleansed.
- **Two paths.** Options 1 and 3 at every level grow one way of playing the tree, options 2 and 4
  another, and each tree names both. A character mixes them freely. The paths are only how the
  options were written to fit together, so that each level reads as a choice of direction.
- **Elements kept rare**, as SOURCE.md asks. Most trees lay none in their plain forms: elements come
  mostly in empowered forms, from the Identity's affinities, or from the few trees that are about
  one (the Cleric's Light, the Mage).
- **Words.** A *strike* is a tree's ordinary blow, scaled by its attribute; a *light hit* is half of
  one, a *heavy strike* twice one. *Half again* is half as much more. *Beside* is next to in the line.
- **Numbers** are only costs and small counts (stacks, Guard, Power, levels). Damage, the shares and
  how much "a little Life" is are his, for the balance pass.
- **Association.** Each tree names its own: ferocity (Strength), finesse (Dexterity), magic
  (Intellect) or divinity (Psyche), after SOURCE.md's Attributes.

## Questions it raised

1. **Four archetypes are missing from the list.** SOURCE.md lists 20, and the Identities name 24:
   Pugilist (Ur), Reaver (Astraros), Exorcist (Pandemonica) and Theurge (Wyn) are not in it. All
   four are drafted at the end so they can be kept or cut. The list's +2/+2 pairs skip
   Strength/Intellect and Dexterity/Psyche, which two of them could take.
2. **Affinity.** Only the Dreamer has one, but the level-0 Attack and Spell need one for everyone.
   Each Identity carries a proposed pair, mostly from what its Actions or ring already lay;
   Pandemonica's is every element, which is her system.
3. **Life and Guard restored in a fight.** SOURCE.md says both come back "only through Rest or by
   the usage of an Item". The draft reads that as *they do not come back on their own*, since Block
   gains Guard and the Dreamer's Passive restores Essence, so Actions here restore Life and Guard.
   It also reads Guard as never going past its whole, except where a Passive says so (the
   Warrior's Bastion, the Theurge's Overabundance). If either was meant strictly, every option that
   restores Life needs another look.
4. **What is in the game already.** Gwendolyn's and Idris's Actions keep their effects but take
   SOURCE.md's rule of Essence equal to the level, so Drych, Galar and Campwaith cost more Essence
   than today. Sic and the Knight's Charge, 2 Power in the game, sit at level 1.
5. **Skills.** SOURCE.md's Archetype line says "Passives and Actions and Skills", but its level
   lists hold only Actions and Passives, so everything here is an Action. Whether an archetype's
   options stand on the Skills page is a question about the menu, not the design.
6. **Race Passives.** With Races out of combat, KITS.md's twelve race Passives go. Two live on as
   options: the Dreamer's Lucid (level 2) and the Daemon's Pact, in Astraros's Bloodletter.
7. **The non-Human Identities have no stories yet.** His word on the last recommendations (too close
   to their classes and archetypes) is the rule here: each of the twenty hangs on its race's Olrún,
   its starter ring and its name, says which, and is checked against its own class and archetype.
   They are the most provisional part of the draft, to be done again from the stories once they
   exist.
8. **Twins.** Illyas and Illyana each have options that pay off when the other is in the party. That
   ties a pick to who is in the party, which is his call to keep.

## What it would cost to build

Most options are a number on a verb the engine already has (`Ability`'s exports, `Passive`'s
fields). The systems are the cost: about thirty states kept on a character through a fight (Rage,
Facets, Lines, Ferments, crows…), a few new moments to act at (before a blow lands, the end of a
round, a fall), and one verb many trees share, an enemy's declared Action struck out (Avert, Ur,
Bren, the Oracle, the Bard). That is the size ARCHITECTURE.md's "effects as parts" rework was
waiting for, and it should come before the trees are built rather than after.

## At a glance

| | Tree | System | Path of options 1 and 3 | Path of options 2 and 4 |
| --- | --- | --- | --- | --- |
| Identities | Dreamer | The Twin Moons | The Light moon | The Dark moon |
|  | Aeron | Drawn | The shield | Guard and thunder |
|  | Elinor | Marked | The hunt | The bounty |
|  | Gwendolyn | The Mirror | The Mirror Witch's mirror | Her own will |
|  | Idris | Stanzas | The minstrel | The exiled noble |
|  | Sharona | Facets | The gem's keeping | The gem's edge |
|  | Illyas | Heat | The hands | The burning away |
|  | Illyana | Incense | Incense over the party | Incense over the enemies |
|  | Belanor | Rewind | Allies turned back from what was done to them | Enemies turned back from what they gained |
|  | Danteros | The Scales and the Epitaph | The Scales | The Epitaph |
|  | Astraros | The Tithe | The price paid | The price shared |
|  | Pandemonica | Chaos, kept in balance | Wild gifts on the party | Wild harm on the enemies |
|  | Lunarica | Shards | Shards cast | Burdens shared |
|  | Velyar | Grafts | Bark | Roots |
|  | Amora | Trinkets | Trinkets made into gifts | Trinkets thrown |
|  | Vedomar | Ferment | The brewer's gift on allies | The rot on enemies |
|  | Jareva | The Answer | Calls for the party | Calls on the enemies |
|  | Veyrath | Dominance | The claw | The roar |
|  | Naeve | The Witch-hunt | The hunt on Essence | The slaying of the Bare and the empowered |
|  | Eldryn | The Murder | The crows | The scourge |
|  | Nyrun | The Coil | The coil | The fang |
|  | Ur | Weight | The weight that revokes | The mass of the giant himself |
|  | Bren | The Watch | The watch over allies | The rebuke |
|  | Dorn | Cairns | Harm taken off the party | The stones loosed on the enemies |
|  | Wyn | The Price Revoked | Costs given back | Falls and harm taken back |
| Classes | Warrior | Guard | The Bulwark | The Breaker |
|  | Rogue | The Opening | The Cutthroat | The Saboteur |
|  | Wizard | Spellcraft | The Conduit | The Elementalist |
|  | Cleric | Light | The Mender | The Zealot |
| Archetypes | Barbarian | Rage | Fury | Frenzy |
|  | Gladiator | Acclaim | The Showman | The Survivor |
|  | Knight | Mounted | The Lancer | The Rider |
|  | Paladin | The Oath | The Oathkeeper | Judgment |
|  | Duelist | The Parry | The Fencer | The Blade |
|  | Thief | Pockets | The Pickpocket | Fortune |
|  | Assassin | Unseen | The Shadow | Lethality |
|  | Sentinel | Overwatch | Overwatch | The Marksman |
|  | Hunter | The Companion | The Beastmaster | The Trapper |
|  | Trickster | The Decoy | The Illusionist | The Turncoat |
|  | Mage | Attunement | Divergence | Convergence |
|  | Arcanist | Inscribe | The Scribe | The Riftwarden |
|  | Alchemist | The Field Kit | The Brewer | The Transmuter |
|  | Enchanter | Lend | The Imbuer | The Runesmith |
|  | Summoner | The Summon | The Binder | The Bond |
|  | Oracle | Foresight | The Seer | The Weaver |
|  | Warlock | The Hex and the Pact | The Hexer | The Pact |
|  | Monk | Stillness | Stillness | The Open Palm |
|  | Bard | The Refrain and the two masks | Comedy | Tragedy |
|  | Druid | Wild Shape | The Shapeshifter | The Grove |
|  | Pugilist | The Combination | The Brawler | The Haymaker |
|  | Reaver | Bloodlust | The Reaper | The Raider |
|  | Exorcist | Purify | The Purifier | The Banisher |
|  | Theurge | Abundance | The Miracle-worker | The Saint |

## Identities

What is his already stands as he wrote it: the Dreamer's starter Passive, the names Caehór and
Thorim, Aeron's and Elinor's option 1 at every level (SOURCE.md), and Gwendolyn's and Idris's three
Actions that are in the game today (CHARACTERS.md), set at option 1 of levels 1 to 3. Everything else
is new. The Humans' new options keep their Welsh names, with the meaning beside each.

### Dreamer

**Player Character**
*Vanquisher of the Night*
Dreamer / ??? / ???
Affinity to Light and Dark
Starlight (Starter Ring)
*System — the Twin Moons. Each of the Dreamer's own Actions is of Light or of Dark. One taken of the other kind than the last they took this fight is* in eclipse*, and lands half again as hard. Paths: the Light moon, vanquishing (1, 3) / the Dark moon, the enemies' night turned on them (2, 4). Caehór and Thorim are his names; what they mean was not written, so their effects are a guess at the Light path.*
**E (Starter Passive):** When vanquishing an enemy, gain 1 additional Guard and restore 1 Essence.
- **Level 1:**
	1. **Caehór (1 Power):** Of Light. Strikes one enemy. If it falls, the Dreamer's starter Passive pays out twice. *Empowered (1 Essence): Also lays 1 Light.*
	2. **Gloam (1 Power):** Of Dark. A light hit on one enemy, which gains Night 1. *Empowered (1 Essence): Also lays 1 Dark.*
	3. **Starlit (Passive):** When the Dreamer bursts Light, every ally also gains 1 Guard.
	4. **Eventide (Passive):** When an enemy carrying Dark falls, the Dreamer restores 1 more Essence.
- **Level 2:**
	1. **Thorim (2 Power):** Of Light. Strikes every enemy under half its Life. *Empowered (2 Essence): Also lays 1 Light on each.*
	2. **Nightfall (2 Power):** Of Dark. Every enemy gains Night 1, and Night 2 if it carries Dark. *Empowered (2 Essence): The Dark it carries bursts as well.*
	3. **Vanquisher (Passive):** The Dreamer's strikes deal double to an enemy under a quarter of its Life.
	4. **Lucid (Passive):** Once a fight, a blow that would put the Dreamer down leaves them at 1 Life.
- **Level 3:**
	1. **Starfall (3 Power):** Of Light. The Dreamer's star falls on one enemy as a heavy strike, and on the enemies beside it as a strike. Every one it puts down pays out the starter Passive. *Empowered (3 Essence): Lays 2 Light on each.*
	2. **Dissolve (3 Power):** Of Dark. One enemy loses Essence equal to the Night it wears, and takes a strike for every Essence lost. *Empowered (3 Essence): Its Night stays.*
	3. **Guiding Star (Passive):** Every enemy the Dreamer vanquishes gives 1 Guard to every ally, not only to the Dreamer.
	4. **Dreamless (Passive):** An enemy with no Essence left takes half again from the Dreamer.
- **Level 4:**
	1. **Last Light (4 Power):** Of Light. Strikes one enemy once for every enemy the Dreamer has vanquished this fight, each a heavy strike. *Empowered (4 Essence): On every enemy.*
	2. **Black Skies (4 Power):** Of Dark. Bursts the Dark on every enemy, whatever its count; every enemy left with no Essence also takes a heavy strike. *Empowered (4 Essence): The Night those bursts leave never fades this fight.*
	3. **Bringer of Light (Passive):** Vanquishing an enemy makes the Dreamer's next Action this turn cost no Power.
	4. **Emissary (Passive):** Every Action of the Dreamer's own is in eclipse, whatever came before it.

### Humans

**Aeron Griffiths**
*Young Gryffin*
Human / Wizard / Knight
Eagle Talisman (Starter Ring)
Affinity to Air and Bolt *(proposed: his Actions lay them)*
*System — Drawn. Blows meant for the party are drawn onto Aeron, and he weathers them. Paths: the shield, his option 1 at every level (1, 3) / every blow weathered turned into Guard and thunder, as CHARACTERS.md says he plays (2, 4). The second path is his doubt overcome: it grows the more he is struck.*
**Dewrder ('courage') (Starter Passive):** The first blow each round that Aeron takes in an ally's place gives him 1 Guard.
- **Level 1:**
	1. **Toriad (1 Power):** Strikes one enemy. If that enemy's intent names an ally, it names Aeron instead. *Empowered (1 Essence): Also lays 1 Air.*
	2. **Mellt ('lightning') (1 Power):** Strikes one enemy, half again for every blow Aeron has taken since his last turn. *Empowered (1 Essence): Also lays 1 Bolt.*
	3. **Tarian ('shield') (Passive):** Blows Aeron takes in an ally's place deal a quarter less.
	4. **Eryr ('eagle') (Passive):** Every blow Aeron's Guard takes lays 1 Bolt on whoever struck it.
- **Level 2:**
	1. **Berlewyg (2 Power):** Strikes every enemy, dealing half again for every enemy intent that names Aeron. *Empowered (2 Essence): Also lays 1 Air.*
	2. **Taran ('thunder') (2 Power):** Bursts the Bolt every enemy carries, whatever its count. *Empowered (2 Essence): Aeron gains Ether at the level of the greatest burst.*
	3. **Anrhydedd ('honour') (Passive):** When an intent that named an ally names Aeron instead, his next strike on that enemy deals half again.
	4. **Hunanhyder ('self-belief') (Passive):** Dewrder pays out for every blow Aeron takes in an ally's place, not only the first each round.
- **Level 3:**
	1. **Gwynt (3 Power):** Every ally loses the last harmful stack laid on them. *Empowered (3 Essence): All the stacks taken are laid on one enemy.*
	2. **Dial ('vengeance') (3 Power):** Deals one enemy half of all the damage Aeron has taken since his last turn, past its Guard. *Empowered (3 Essence): All of it, shared among every enemy that struck him.*
	3. **Safiad ('stand') (Passive):** While any enemy intent names Aeron, harmful Conditions land on him a level lower.
	4. **Tymestl ('tempest') (Passive):** Every Air burst on Aeron's enemies, whoever sets it off, gives him Ether 1.
- **Level 4:**
	1. **Corwynt ('hurricane', name proposed) (4 Power):** Every ally transfers their harmful stacks to Aeron, and all Bursts are instead redirected to the enemies, divided equally. *Empowered (4 Essence): Also lays 2 Bolt.*
	2. **Mellten ('thunderbolt') (4 Power):** A heavy strike on every enemy that struck Aeron since his last turn, past its Guard. *Empowered (4 Essence): Each lays 1 Bolt for every blow that enemy dealt him.*
	3. **Griffwn Coronog ('crowned griffin') (Passive):** At the start of each round, every enemy's first single-target intent names Aeron, whatever it named.
	4. **Calon Llew ('lionheart') (Passive):** Aeron cannot fall while any intent still names him this round; a blow that would put him down leaves him at 1 Life.

**Elinor Llewellyn**
*Leonine Bloodhound*
Human / Warrior / Hunter
Arrowhead Sigil (Starter Ring)
Affinity to Blood and Bramble *(proposed: her Blood, and the forest she hunts in)*
*System — Marked. One quarry, struck by Elinor every time the party strikes it. Paths: the hunt, her option 1 at every level (1, 3) / the bounty: she hunts for silver, and a fall pays out (2, 4). The lioness stays in her story, as he asked: nothing here leans on the Hunter's companion.*
**Trywydd ('the trail') (Starter Passive):** When a Marked enemy falls, its Mark leaps to the enemy with the least Life, at the level it had.
- **Level 1:**
	1. **Arogl (1 Power):** Marks one enemy (Marked 1: every ally's blow on a Marked enemy is followed by a light hit from Elinor). *Empowered (1 Essence): Marked 2: two light hits.*
	2. **Gwobr ('bounty') (1 Power):** Names a price on one enemy: whoever puts it down this round has 2 Power given back at once. *Empowered (1 Essence): The price stands until it falls.*
	3. **Ffroen ('nostril') (Passive):** Elinor's light hits on a Marked enemy wear 1 poise every third one.
	4. **Arian ('silver') (Passive):** Every enemy that falls with a price on it pays the party half again its Sora.
- **Level 2:**
	1. **Helfa (2 Power):** Strikes one enemy. If that enemy falls, all other enemies get one stack of Marked. *Empowered (2 Essence): If the enemy falls, Elinor's next Action this turn costs no Power.*
	2. **Cyfrif ('reckoning up') (2 Power):** Strikes one enemy, half again for every enemy that has fallen this fight. *Empowered (2 Essence): Past its Guard.*
	3. **Crafanc ('claw') (Passive):** Every light hit Elinor's Mark makes is half again as hard on an enemy under half its Life.
	4. **Heliwr Tâl ('paid hunter') (Passive):** Putting down an enemy with a price on it restores 1 Essence to Elinor.
- **Level 3:**
	1. **Neidio (3 Power):** Strikes a Marked enemy once for every elemental stack it carries. Each hit can be a critical. *Empowered (3 Essence): Every strike lays 1 Blood.*
	2. **Magl ('snare') (3 Power):** Lays 2 Bramble on one enemy; if it carries a price, every ally's next strike on it is a critical. *Empowered (3 Essence): Lays 3, so any Bramble it carried bursts.*
	3. **Ysglyfaeth ('prey') (Passive):** A Marked enemy deals a quarter less to everyone.
	4. **Dim Trugaredd ('no mercy') (Passive):** Elinor's strikes on an enemy under a quarter of its Life are critical hits.
- **Level 4:**
	1. **Gwledd ('feast', name proposed) (4 Power):** Lays a stack of Blood for every stack of Marked on every enemy. *Empowered (4 Essence): Also strike all enemies.*
	2. **Pen ar Bost ('head on a post') (4 Power):** A heavy strike on the enemy with a price on it. If it falls, every other enemy loses 1 Power on its next turn and the party is paid double its Sora. *Empowered (4 Essence): Past its Guard.*
	3. **Helwraig ('huntress') (Passive):** Elinor may keep two Marks at once, each on its own enemy.
	4. **Gwerth Gwaed ('blood price') (Passive):** Every enemy the party puts down gives Elinor 1 Power on her next turn.

**Gwendolyn Morgan**
*Mirror Maiden*
Human / Cleric / Arcanist
Beloved Nightsbane (Starter Ring)
Affinity to Light and Water *(proposed: the gleam and the reflection)*
*System — the Mirror. She casts back what has just happened: the last element laid, the last Action taken, an enemy's own blow. Paths: the mirror as the Mirror Witch made her, her three Actions in the game at levels 1 to 3 (1, 3) / her own will: the glass that copies and keeps (2, 4).*
**Adlais ('echo') (Starter Passive):** Gwendolyn's Spell lays whichever element was laid last this turn, by anyone, when it is one the enemy can carry, in place of one of her affinities.
- **Level 1:**
	1. **Llewyrch (1 Power):** Light damage to one enemy, laying 1 of whichever element was laid last this turn, by anyone. *Empowered (1 Essence): Lays 2 of it.*
	2. **Adlewyrch ('reflection') (1 Power):** Every other enemy takes a copy of the stacks one enemy carries, laid by Gwendolyn, so whatever that bursts is hers. *Empowered (1 Essence): And a copy of every harmful Condition it wears.*
	3. **Gwydr ('glass') (Passive):** Whatever Gwendolyn turns back on an enemy lays 1 Light on it as well.
	4. **Hunan ('self') (Passive):** Gwendolyn's copies of stacks count one more on an enemy that already carries that element.
- **Level 2:**
	1. **Cysgodion (2 Power):** Repeats the last Action an ally took this round on a target of her choosing, in its plain form, for no Power of theirs. *Empowered (2 Essence): Repeats it in its empowered form.*
	2. **Delw ('likeness') (2 Power):** Gwendolyn takes the likeness of the last ally who acted: until her next turn, every blow aimed at either of them is split evenly between the two. *Empowered (2 Essence): And each half lands a quarter lighter.*
	3. **Ail Olwg ('second sight') (Passive):** Cysgodion and every Action that repeats another cost Gwendolyn 1 less Power.
	4. **Merch y Wrach ('the witch's daughter') (Passive):** Every harmful Condition on an enemy makes Gwendolyn's copies lay 1 more stack on it.
- **Level 3:**
	1. **Drych (3 Power):** Until her next turn, every enemy Action aimed at an ally is turned back on the enemy that used it, at half strength. *Empowered (3 Essence): At full strength.*
	2. **Chwalu ('shatter') (3 Power):** Gwendolyn breaks her mirror on one enemy: a strike for every Action turned back or repeated by her this fight. *Empowered (3 Essence): On every enemy.*
	3. **Arian Byw ('quicksilver') (Passive):** Gwendolyn acts right after the first ally to act in every round.
	4. **Rhith ('apparition') (Passive):** Every enemy blow Gwendolyn turns back also leaves her 1 Guard.
- **Level 4:**
	1. **Drych Hud ('magic mirror') (4 Power):** Repeats every Action her allies took this round, in order, each on the target it had, in its plain form. *Empowered (4 Essence): In their empowered forms.*
	2. **Myfyrdod ('contemplation') (4 Power):** Every enemy's declared turn is shown to Gwendolyn and copied: at the start of her next turn she takes each enemy's first Action, against that enemy. *Empowered (4 Essence): Its two first Actions.*
	3. **Gwrach y Drych ('the mirror witch') (Passive):** Drych and every Action of hers that turns a blow back turns it back whole.
	4. **Ewyllys ('will') (Passive):** Every Action of Gwendolyn's own that copies or repeats also restores 1 Essence to the ally whose Action it was.

**Idris Trevelyan**
*Traveling Minstrel*
Human / Rogue / Bard
Elk Signet (Starter Ring)
Affinity to Air and Dark *(proposed: the song and the grief in it)*
*System — Stanzas. Every verse he sings is a Stanza kept through the fight, and his finale grows with every one. Paths: the minstrel, his three Actions in the game at levels 1 to 3 (1, 3) / the exiled noble: the Elk Signet still commands, and the party moves when he says (2, 4).*
**Englyn ('stanza') (Starter Passive):** Idris starts every fight with 1 Stanza.
- **Level 1:**
	1. **Penillion (1 Power):** The party gains Inspired for a turn, and Idris gains a Stanza. *Empowered (1 Essence): Also cleanses one harmful stack from every ally.*
	2. **Gorchymyn ('command') (1 Power):** One ally acts right after Idris, out of turn. *Empowered (1 Essence): Their first Action costs 1 less Power.*
	3. **Cytgan ('chorus') (Passive):** Every Inspired ally that acts gives Idris a Stanza, once a round.
	4. **Sêl ('seal') (Passive):** Idris acts first in the first round of every fight.
- **Level 2:**
	1. **Galar (2 Power):** Every enemy gains Entanglement 2, and the next Action each takes costs a Power more. Idris gains a Stanza. *Empowered (2 Essence): Entanglement 4.*
	2. **Llys ('court') (2 Power):** Every ally starts their next turn with 1 more Power; Idris gains a Stanza. *Empowered (2 Essence): 2 more.*
	3. **Marwnad ('elegy') (Passive):** When an ally falls, Idris gains 2 Stanzas.
	4. **Tŷ ('house') (Passive):** Allies Idris has commanded this round deal a quarter more.
- **Level 3:**
	1. **Campwaith (3 Power):** Deals damage to every enemy and heals every ally, both growing with the Stanzas sung, which are all spent. *Empowered (3 Essence): The Stanzas are not spent.*
	2. **Hiraeth ('longing') (3 Power):** Restores to one ally the Life they have lost since the round began; Idris gains a Stanza. *Empowered (3 Essence): To the whole party.*
	3. **Cerdd Dant ('string song') (Passive):** Campwaith counts every Stanza twice.
	4. **Gwin ('wine') (Passive):** Every Stanza Idris holds is a tenth more to his allies' strikes.
- **Level 4:**
	1. **Awdl ('ode', name proposed) (4 Power):** Sings every verse he knows at once: every Action of his own that gains a Stanza happens, in its plain form, on the targets it would choose. *Empowered (4 Essence): In their empowered forms.*
	2. **Etifeddiaeth ('inheritance') (4 Power):** Every ally acts at once, out of turn, in the order Idris chooses; each first Action costs 1 less Power. *Empowered (4 Essence): Each is empowered at no Essence.*
	3. **Bardd y Gadair ('chaired bard') (Passive):** Stanzas are no longer spent by anything Idris does; they are kept until the fight ends.
	4. **Uchelwr ('nobleman') (Passive):** Every ally Idris commands is Inspired through their turn.
### Faeries

Ruled by Célios, the Olrún of Regression. Every Faerie's system takes something back to how it was.

**Sharona**
*E*
Faerie / Cleric / Paladin
Healing Gem (Starter Ring)
Affinity to Light and Earth *(proposed: the gem's light, and its stone)*
*System — Facets. The Healing Gem keeps a Facet for every blow the party takes, and Sharona spends them to give back what was lost, or cuts them loose as shards. Paths: the gem's keeping (1, 3) / the gem's edge (2, 4). Hangs on: the Healing Gem; Célios.*
**Facets (Starter Passive):** Every blow that takes Life from an ally cuts a Facet into the Healing Gem, up to 6, kept through the fight.
- **Level 1:**
	1. **Give Back (1 Power):** Spends 1 Facet: the ally the last blow struck regains the Life that blow took. *Empowered (1 Essence): And the Guard it spent.*
	2. **Shardlight (1 Power):** Spends up to 3 Facets: strikes one enemy, half again for each. *Empowered (1 Essence): Lays 1 Light for each Facet spent.*
	3. **Polished (Passive):** Every ally Sharona gives Life back to also loses their last harmful stack.
	4. **Keen Facets (Passive):** Every Facet the gem holds makes Sharona's strikes a tenth harder.
- **Level 2:**
	1. **Unwound (2 Power):** Spends 2 Facets: one ally regains every Life they lost this round. *Empowered (2 Essence): Every ally.*
	2. **Prism Burst (2 Power):** Spends every Facet: a light hit on every enemy for each. *Empowered (2 Essence): And lays 1 Light on each.*
	3. **Deep Cut (Passive):** A Facet is also cut when an ally loses a barrier of Guard.
	4. **Starshine (Passive):** Every two Facets Sharona spends on a strike give her 1 Guard.
- **Level 3:**
	1. **Encase (3 Power):** Spends 3 Facets: one ally is set in the gem until Sharona's next turn: no blow, stack or Condition reaches them, and they cannot act. *Empowered (3 Essence): They can act.*
	2. **Shatterstar (3 Power):** Spends every Facet: a heavy strike on one enemy for every two. *Empowered (3 Essence): Past its Guard.*
	3. **Grace of Célios (Passive):** Life the gem gives back is half again what was lost.
	4. **Brilliant Cut (Passive):** Every Facet spent on a strike wears 1 poise from a Nightmare.
- **Level 4:**
	1. **Gemlight (4 Power):** Spends every Facet: for each, every ally regains the Life of the largest blow that has struck them this fight, once. *Empowered (4 Essence): The Facets stay.*
	2. **Starburst (4 Power):** Spends every Facet: a strike on every enemy for each. *Empowered (4 Essence): A heavy strike each.*
	3. **Flawless (Passive):** The gem starts every fight with 3 Facets.
	4. **Heart of the Gem (Passive):** Facets are kept between fights, until the next Rest.

**Illyas**
*E*
Faerie / Warrior / Trickster
Burning Hands (Starter Ring)
Affinity to Fire and Bolt *(proposed: the hands, and the sparks off them)*
*System — Heat. His hands warm with every Action and burn at the top; and what fire touches goes back to ash: boons and Guard burned away. Paths: the hands (1, 3) / the burning away (2, 4). His twin Illyana has a passive of her own for him at levels 1 and 4, and he for her. Hangs on: Burning Hands; Célios; the twins.*
**Burning Hands (Starter Passive):** Every Action Illyas takes warms his hands a level of Heat, up to 3; at 3, his strikes lay 1 Fire. A turn he ends without striking cools them to none.
- **Level 1:**
	1. **Flare (1 Power):** A light hit on one enemy, and 1 Heat more. *Empowered (1 Essence): Lays 1 Fire, whatever his Heat.*
	2. **Searing Touch (1 Power):** Burns away one boon an enemy wears. *Empowered (1 Essence): And 1 barrier of its Guard.*
	3. **Kindling (Passive):** Illyas starts every fight at 1 Heat.
	4. **Twin Flame (Passive):** While Illyana stands in the party, Illyas's Heat never falls below 1, and every Fire burst he sets off gives her 1 Power on her next turn.
- **Level 2:**
	1. **Firebrand (2 Power):** Strikes one enemy, half again for every level of Heat, which is spent. *Empowered (2 Essence): The Heat is kept.*
	2. **Ashen Grasp (2 Power):** Strikes one enemy and burns away 2 barriers of its Guard. *Empowered (2 Essence): 3.*
	3. **Wildfire (Passive):** At 3 Heat, his strikes also lay 1 Fire on the enemies beside the target.
	4. **Smoulder (Passive):** An enemy whose boon Illyas burned away gains Blaze 1.
- **Level 3:**
	1. **Inferno Palm (3 Power):** A heavy strike on one enemy that lays Fire equal to his Heat. *Empowered (3 Essence): His Heat goes to 3.*
	2. **Burn Out (3 Power):** Every boon on every enemy is burned away, and each gains Blaze at the level it lost. *Empowered (3 Essence): And 1 barrier of each one's Guard.*
	3. **Starfire Hands (Passive):** His hands burn at 2 Heat, not 3.
	4. **Ember Bond (Passive):** Every Fire burst on an enemy, whoever sets it off, gives Illyas 1 Heat.
- **Level 4:**
	1. **Supernova (4 Power):** Spends all Heat: strikes every enemy, a heavy strike at 3 Heat, and lays 1 Fire on each for every Heat spent. *Empowered (4 Essence): His Heat goes back to 3.*
	2. **Pyre (4 Power):** Burns away every boon and every barrier on every enemy; each gains Blaze for every one it lost. *Empowered (4 Essence): Nothing burned away can be gained again until its next turn ends.*
	3. **Burning Soul (Passive):** Heat goes up to 5; every level past 3 is a quarter more to his strikes.
	4. **Twinned (Passive):** While Illyana stands, the twins act one after the other, whoever comes first, and each deals a quarter more to an enemy the other struck this round.

**Illyana**
*E*
Faerie / Wizard / Oracle
Hallowed Censer (Starter Ring)
Affinity to Light and Air *(proposed: the censer's glow and its smoke)*
*System — Incense. The censer leaves smoke hanging over a side for rounds; each Incense acts at the end of every round, a prayer rising. Over the enemies it makes them forget and slow. Paths: Incense over the party (1, 3) / Incense over the enemies (2, 4). Hangs on: the Hallowed Censer; Célios; the twins.*
**Censer (Starter Passive):** Incense Illyana lays hangs over a side for 3 rounds and acts at the end of each; a side holds one of each kind at once, laid again to last anew.
- **Level 1:**
	1. **Hallowed Smoke (1 Power):** Incense over the party: at the end of each round, every ally loses their last harmful stack. *Empowered (1 Essence): It hangs 5 rounds.*
	2. **Haze (1 Power):** Incense over the enemies: at the end of each round, every enemy's boons lose a level. *Empowered (1 Essence): And their critical hits do not land while it hangs.*
	3. **Thurible (Passive):** Incense hangs 5 rounds, not 3.
	4. **Twin Prayer (Passive):** While Illyas stands in the party, Incense over the enemies also lays 1 Fire at the end of each round on the enemy he struck last.
- **Level 2:**
	1. **Vigil (2 Power):** Incense over the party: at the end of each round, every ally with no Guard left gains 1. *Empowered (2 Essence): It hangs 5 rounds.*
	2. **Forgetting (2 Power):** Incense over the enemies: at the end of each round, every enemy forgets a Power of its next turn (Fracture 1). *Empowered (2 Essence): Fracture 2.*
	3. **Rising Prayer (Passive):** Every round an Incense of hers acts gives Illyana 1 Power on her next turn.
	4. **Stinging Smoke (Passive):** Enemies under her Incense lose 1 poise at the end of each round.
- **Level 3:**
	1. **Censing (3 Power):** Swings the censer: every Incense over the party acts at once, twice. *Empowered (3 Essence): And each hangs 3 rounds more.*
	2. **Oblivion (3 Power):** Incense over the enemies: at the end of each round, whatever each enemy's last Action laid on the party comes off it. *Empowered (3 Essence): And is laid back on that enemy.*
	3. **Holy Smoke (Passive):** Enemy critical hits do not land on an ally under her Incense.
	4. **Thick Haze (Passive):** Enemies under her Incense act after the whole party in every round.
- **Level 4:**
	1. **Cathedral (4 Power):** Every Incense over the party she has learned hangs over it at once, for 3 rounds. *Empowered (4 Essence): For 5.*
	2. **Slumber (4 Power):** Incense over the enemies: at the end of each round, the enemy with the most Life falls asleep and loses its next turn, unless it is struck before then. *Empowered (4 Essence): The two with the most.*
	3. **Eternal Flame (Passive):** Her Incense never fades while she stands.
	4. **Twin Souls (Passive):** While Illyas stands, every Incense of hers also acts at the end of each of his turns.

**Belanor Rioswarn**
*E*
Faerie / Rogue / Enchanter
Célios Blessing (Starter Ring)
Affinity to Water and Air *(proposed: what flows back, and what blows away)*
*System — Rewind. Blessed by the Olrún of Regression himself, Belanor remembers how everyone stood at the start of the round, and turns them back to it. Paths: allies turned back from what was done to them (1, 3) / enemies turned back from what they gained (2, 4). Hangs on: Célios Blessing.*
**Célios's Blessing (Starter Passive):** At the start of every round, Belanor remembers how everyone stands: Life, Guard, Power, stacks and Conditions. His Actions turn back to that moment.
- **Level 1:**
	1. **Undo (1 Power):** One ally's stacks go back to what they were at the start of the round. *Empowered (1 Essence): And their Conditions.*
	2. **Unravel (1 Power):** One enemy's boons go back to what they were at the start of the round. *Empowered (1 Essence): And its Guard.*
	3. **Gentle Hand (Passive):** Every ally Belanor turns back gains 1 Guard.
	4. **Unmade (Passive):** An enemy Belanor turns back starts its next turn with 1 Power less.
- **Level 2:**
	1. **Rewind (2 Power):** One ally goes back to how they stood at the start of the round: Life, Guard, stacks and Conditions. *Empowered (2 Essence): And the Essence they spent.*
	2. **Regress (2 Power):** One enemy goes back to how it stood at the start of the round in Guard and boons. *Empowered (2 Essence): And it loses the Essence it gained since.*
	3. **Ripple (Passive):** Turning an ally back also takes back the Life the last blow on them took, if it struck before the round began.
	4. **Undertow (Passive):** An enemy Belanor turns back takes a quarter more from the party until its next turn.
- **Level 3:**
	1. **Turn Back the Hour (3 Power):** Every ally goes back to how they stood at the start of the round. *Empowered (3 Essence): And their Power is made whole.*
	2. **Unbecome (3 Power):** One enemy goes back to how it stood when the fight began, in Guard and boons. *Empowered (3 Essence): And Essence.*
	3. **Echo of Célios (Passive):** The first Action of Belanor's own each fight costs no Power.
	4. **Unwinding (Passive):** An enemy Belanor turns back cannot gain a boon until its next turn ends.
- **Level 4:**
	1. **Regression (4 Power):** The whole party goes back to how it stood at the start of the last round, and every ally who fell in it rises. *Empowered (4 Essence): And their Power is made whole.*
	2. **Before the Night (4 Power):** Every enemy goes back to how it stood when the fight began in Guard, boons, Power and Essence; its stacks stay. *Empowered (4 Essence): And it declares its turn anew, with no Essence.*
	3. **Timeless (Passive):** Belanor remembers the round before as well, and may turn back to either.
	4. **Olrún's Favour (Passive):** Once a fight, when an ally falls, Belanor turns them back at once, for nothing.

### Daemons

Ruled by Nír, the Olrún of Equilibrium. Every Daemon's system evens something out, or makes an
enemy pay what they pay.

**Danteros Caelamir**
*E*
Daemon / Warrior / Gladiator
Nír Epitaph (Starter Ring)
Affinity to Blood and Dark *(proposed)*
*System — the Scales and the Epitaph. Danteros weighs his share of Life against an enemy's and evens them out, and carries the names of the fallen as Lines. Paths: the Scales (1, 3) / the Epitaph (2, 4). Hangs on: Nír Epitaph; Nír.*
**Nír's Epitaph (Starter Passive):** Every enemy that falls adds a Line to the Epitaph Danteros carries, up to 9, kept until the next Rest.
- **Level 1:**
	1. **Weigh (1 Power):** Strikes one enemy, double if its share of Life is greater than Danteros's. *Empowered (1 Essence): Also lays 1 Blood.*
	2. **Read a Line (1 Power):** Spends 1 Line: Danteros restores 1 Essence and gains 1 Guard. *Empowered (1 Essence): The Line stays.*
	3. **Equipoise (Passive):** Danteros deals a quarter more to an enemy with a greater share of its Life than his own, and takes a quarter less from one with less.
	4. **Graven (Passive):** Every 3 Lines in the Epitaph make Danteros's strikes a tenth harder.
- **Level 2:**
	1. **Balance the Ledger (2 Power):** Danteros and one enemy trade their barriers of Guard. *Empowered (2 Essence): And their boons.*
	2. **Epitaph Blade (2 Power):** Spends up to 3 Lines: strikes one enemy, half again for each. *Empowered (2 Essence): The Lines stay.*
	3. **Equal Footing (Passive):** An enemy with more Guard than Danteros loses a barrier to each of his strikes.
	4. **Mourner (Passive):** When an ally falls, Danteros gains 2 Lines.
- **Level 3:**
	1. **Scales of Nír (3 Power):** Danteros and one enemy are set to the same share of their Life, the average of the two; a boss moves only halfway. *Empowered (3 Essence): Danteros moves only halfway.*
	2. **Requiem of Names (3 Power):** Spends every Line: a strike on every enemy for every 3. *Empowered (3 Essence): The Lines stay.*
	3. **Counterbalance (Passive):** Each time Danteros loses a barrier, the enemy who took it loses one too.
	4. **Remembered Dead (Passive):** Lines are kept past every Rest; only a Tonic of Rebirth wipes them.
- **Level 4:**
	1. **Nír's Judgment (4 Power):** Danteros and every enemy are set to the average of their shares of Life; bosses move halfway. *Empowered (4 Essence): Danteros does not move.*
	2. **Epitaph (4 Power):** Spends every Line: a heavy strike on one enemy for each; if it falls, its name is written twice. *Empowered (4 Essence): Past its Guard.*
	3. **Equilibrium (Passive):** At the end of each round, Danteros's share of Life and that of the enemy with the most move a tenth toward each other.
	4. **Last Name (Passive):** When Danteros would fall, he spends 3 Lines to stand at a quarter of his Life instead.

**Astraros**
*E*
Daemon / Rogue / Reaver
Bloodletter (Starter Ring)
Affinity to Blood and Poison *(proposed)*
*System — the Tithe. Astraros pays in Life where others pay in Power, and what he pays an enemy pays as well: the blood-price he was given before, made his by Nír's evening of it. Paths: the price paid, Life for strength (1, 3) / the price shared, his losses laid on enemies (2, 4). Hangs on: Bloodletter; Nír.*
**Bloodletter (Starter Passive):** Astraros may pay for any Action of his own in Life instead of Power, a tenth of his whole Life for each Power.
- **Level 1:**
	1. **Open a Vein (1 Power):** Astraros loses a tenth of his Life and gains 2 Power this turn. *Empowered (1 Essence): 3.*
	2. **Shared Wound (1 Power):** Astraros loses a tenth of his Life; one enemy loses twice as much, past its Guard. *Empowered (1 Essence): Also lays 1 Blood.*
	3. **Blood Price (Passive):** Actions Astraros pays for in Life deal a quarter more.
	4. **Covenant (Passive):** Whenever Astraros loses Life to his own Actions, the enemy he last struck loses as much.
- **Level 2:**
	1. **Transfusion (2 Power):** Astraros gives one ally a fifth of his Life; they start their next turn with 2 more Power. *Empowered (2 Essence): 3 more.*
	2. **Blood Bond (2 Power):** Binds one enemy to Astraros until his next turn: every Life he loses, it loses too. *Empowered (2 Essence): Twice as much.*
	3. **Thin Blood (Passive):** Paying in Life costs Astraros half as much.
	4. **Echo of Pain (Passive):** Blows on Astraros also strike every enemy bound to him, at half.
- **Level 3:**
	1. **Red Rite (3 Power):** Astraros pays a third of his Life: his Power is made whole, and his next Action is empowered for nothing. *Empowered (3 Essence): His next two.*
	2. **Shared Fate (3 Power):** Every enemy is bound to Astraros until his next turn. *Empowered (3 Essence): Each loses twice what he loses.*
	3. **Iron Vein (Passive):** No price of his own can put Astraros down: one that would leaves him at 1 Life.
	4. **Red Debt (Passive):** At the end of Astraros's turn, every enemy bound to him gains 1 Blood for every tenth of his Life he lost while it was bound.
- **Level 4:**
	1. **Bloodletting (4 Power):** Astraros pays half his Life: every enemy loses as much, past its Guard. *Empowered (4 Essence): Each loses it twice.*
	2. **Debt Called (4 Power):** Every Life Astraros has lost this fight is paid at once by the enemies, shared among them. *Empowered (4 Essence): Each pays it whole.*
	3. **Bottomless (Passive):** While Astraros is under a quarter of his Life, his prices in Life cost nothing.
	4. **Debt of Nír (Passive):** At the end of each round, every enemy bound to Astraros loses as much Life as he lost in it.

**Pandemonica**
*E*
Daemon / Cleric / Exorcist
Chaos Shimmer (Starter Ring)
Affinity to every element *(proposed: her Spell may lay any of the ten)*
*System — Chaos, kept in balance. Her Actions pick at random; every pick that goes against the party adds a Shimmer, and Shimmers weigh her next pick their way. It is the one tree that rolls, which SOURCE.md's Attack and Spell already do. Paths: wild gifts on the party (1, 3) / wild harm on the enemies (2, 4). Hangs on: Chaos Shimmer; Nír.*
**Chaos Shimmer (Starter Passive):** Every random pick of hers that goes against the party adds a Shimmer; every Shimmer she holds weighs her next pick toward the party, and a pick that goes their way spends them all.
- **Level 1:**
	1. **Wild Gift (1 Power):** One ally gains a random boon at level 2. *Empowered (1 Essence): Level 3.*
	2. **Wild Curse (1 Power):** Lays 2 stacks of a random element on one enemy. *Empowered (1 Essence): 3.*
	3. **Lucky Shimmer (Passive):** Pandemonica starts every fight with 2 Shimmers.
	4. **Unstable (Passive):** A burst on an enemy carrying stacks she laid counts a random 0 to 2 stacks more.
- **Level 2:**
	1. **Fortune's Wheel (2 Power):** One ally gains, at random, 2 Power, 2 Guard or 2 Essence. *Empowered (2 Essence): All three.*
	2. **Pandemonium (2 Power):** Every enemy gains a random harmful Condition at level 2. *Empowered (2 Essence): Level 3.*
	3. **Second Roll (Passive):** Once a turn, Pandemonica may have a pick made again.
	4. **Contagion (Passive):** A random Condition she lays also lands, a level lower, on another enemy at random.
- **Level 3:**
	1. **Miracle or Madness (3 Power):** Every ally, at random, regains a quarter of their Life or gains 2 Power. *Empowered (3 Essence): Both.*
	2. **Chaos Storm (3 Power):** Lays a stack of a random element on every enemy, three times over. *Empowered (3 Essence): Four times.*
	3. **Shimmer Cascade (Passive):** A pick she spends 3 Shimmers or more on happens twice.
	4. **Entropy (Passive):** Her random elements never fall on one the enemy resists.
- **Level 4:**
	1. **Divine Chaos (4 Power):** Every ally gains every boon, each at a random level from 1 to 4. *Empowered (4 Essence): From 2 to 4.*
	2. **Maelstrom (4 Power):** Bursts a random element on every enemy, whatever its count, three times over. *Empowered (4 Essence): The element each carries most of, in place of a random one.*
	3. **Order from Chaos (Passive):** Once a turn, Pandemonica chooses the result of a pick.
	4. **Balanced Chaos (Passive):** Every pick that goes against the party adds 2 Shimmers, not 1.

**Lunarica**
*E*
Daemon / Wizard / Mage
Moon Shard (Starter Ring)
Affinity to Dark and Water *(proposed: the night and the tide)*
*System — Shards. A blow of hers may break into equal shards across every enemy, more in sum than the whole; and what falls on her side she shares out evenly. Paths: shards cast (1, 3) / burdens shared (2, 4). Hangs on: Moon Shard; Nír. The moons are the story's Gods, so the shard is lore of his to confirm.*
**Moon Shard (Starter Passive):** Any Action of Lunarica's own aimed at one enemy may be split into equal shards on every enemy instead, a quarter more in all than the whole.
- **Level 1:**
	1. **Moonsliver (1 Power):** Strikes one enemy. *Empowered (1 Essence): Also lays 1 Dark.*
	2. **Share the Weight (1 Power):** The harmful stacks on the party are evened out among every ally, the odd ones on Lunarica. *Empowered (1 Essence): The odd ones come off.*
	3. **Fracture Lines (Passive):** Her split Actions come to half again the whole, not a quarter more.
	4. **Tide (Passive):** Blows aimed at an ally beside Lunarica are split evenly between them.
- **Level 2:**
	1. **Even Night (2 Power):** The Dark on the enemies is evened out among them, and each gains 1. *Empowered (2 Essence): Any that reaches 4 bursts.*
	2. **Moonward (2 Power):** Until Lunarica's next turn, every blow on an ally is split evenly among every ally. *Empowered (2 Essence): Lunarica takes no share of it.*
	3. **Sharpened (Passive):** Every shard of hers that lands on an enemy carrying Dark wears 1 poise.
	4. **Communion (Passive):** Blows split among the party lose a quarter.
- **Level 3:**
	1. **Crescent (3 Power):** A heavy strike on one enemy; whatever it deals past the enemy's Life is split among the rest. *Empowered (3 Essence): Past its Guard.*
	2. **Evening Tide (3 Power):** Every ally is set to the same share of their Life, the average of the party's. *Empowered (3 Essence): And of their Guard.*
	3. **Splintered Moon (Passive):** Her split Actions lay their elements whole on every enemy, not split.
	4. **Equal Shares (Passive):** Boons Lunarica gains are shared, at their level, by every ally, and fade twice as fast on each.
- **Level 4:**
	1. **Moonfall (4 Power):** A heavy strike on every enemy; then their shares of Life are evened out among them. *Empowered (4 Essence): Bosses are evened too.*
	2. **Nír's Balance (4 Power):** Every stack and every harmful Condition on the party is taken off and evened out across the enemies. *Empowered (4 Essence): Doubled as it lands.*
	3. **Full Moon (Passive):** Her split Actions come to double the whole.
	4. **Even Ground (Passive):** While Lunarica stands, no blow takes more than a quarter of an ally's whole Life; the rest is split among the others.
### Leshy

Ruled by Mylthár, the Olrún of Creation. Every Leshy's system makes something that grows,
ripens or answers over the rounds.

**Velyar Vallandir**
*E*
Leshy / Rogue / Duelist
Heart of Mylthár (Starter Ring)
Affinity to Bramble and Blood *(proposed: the wood, and the heart in it)*
*System — Grafts. Velyar grafts living wood on allies and on enemies, and it grows a level every round: Bark that guards a friend, a Root that saps a foe. Paths: Bark (1, 3) / Roots (2, 4). Hangs on: Heart of Mylthár; Mylthár.*
**Heart of Mylthár (Starter Passive):** A Graft Velyar sets grows a level at the end of every round, up to 4. On an ally it is Bark: a barrier of Guard for each level, standing, spent as blows spend Guard. On an enemy it is a Root: it deals a tenth less for each level.
- **Level 1:**
	1. **Bark (1 Power):** Grafts Bark at level 1 on one ally. *Empowered (1 Essence): At level 2.*
	2. **Seed of Thorns (1 Power):** A light hit that grafts a Root at level 1 on one enemy. *Empowered (1 Essence): Also lays 1 Bramble.*
	3. **Heartwood (Passive):** Bark on Velyar himself grows two levels a round.
	4. **Rootbound (Passive):** An enemy with a Root acts after Velyar in every round.
- **Level 2:**
	1. **Quicken (2 Power):** Every Graft on the party grows a level at once. *Empowered (2 Essence): Two levels.*
	2. **Uproot (2 Power):** Tears out one enemy's Root: a strike for every level it had. *Empowered (2 Essence): And a Bramble for every level.*
	3. **Living Armour (Passive):** Bark also makes blows on its bearer a tenth lighter for each level.
	4. **Deep Roots (Passive):** Roots grow to 6.
- **Level 3:**
	1. **Sap of Mylthár (3 Power):** Every ally with Bark regains a tenth of their Life for each level, and the Bark falls to 1. *Empowered (3 Essence): The Bark stays.*
	2. **Overgrow (3 Power):** Every Root on every enemy grows two levels. *Empowered (3 Essence): And each enemy takes a strike for every level of its Root.*
	3. **Greenwood (Passive):** Bark Velyar grafts starts at level 2.
	4. **Bloodroot (Passive):** When a rooted enemy falls, its Root goes to the enemy with the most Life, at its level.
- **Level 4:**
	1. **Heart's Bloom (4 Power):** Every ally gains Bark at level 4. *Empowered (4 Essence): It stays past the fight, until the next Rest.*
	2. **World Root (4 Power):** Every enemy is grafted with a Root at level 3. *Empowered (4 Essence): At level 4, growing two levels a round.*
	3. **Ancient Bark (Passive):** Each barrier of Bark takes a whole blow.
	4. **Overgrown (Passive):** An enemy rooted at 4 or more starts each of its turns with 1 Power less.

**Amora**
*E*
Leshy / Wizard / Thief
Shiny Thing (Starter Ring)
Affinity to Light and Bolt *(proposed: what shines)*
*System — Trinkets. Whatever breaks in a fight leaves something shiny, and Amora picks it up and makes things of it. She finds rather than steals, which keeps her apart from the Thief she plays. Paths: trinkets made into gifts (1, 3) / trinkets thrown (2, 4). Hangs on: Shiny Thing; Mylthár.*
**Shiny Thing (Starter Passive):** Every critical hit, Break or burst anyone sets off drops a Trinket that Amora picks up, up to 5, kept for the fight.
- **Level 1:**
	1. **Bauble (1 Power):** Spends a Trinket: one ally gains 1 Guard and starts their next turn with 1 more Power. *Empowered (1 Essence): 2 more Power.*
	2. **Pelt (1 Power):** Spends up to 3 Trinkets: a light hit on one enemy for each. *Empowered (1 Essence): Each lays 1 Bolt.*
	3. **Magpie (Passive):** Amora also picks up a Trinket at the start of each of her turns.
	4. **Dazzle (Passive):** Trinkets thrown at an enemy whose intents name Amora are critical hits.
- **Level 2:**
	1. **Lucky Charm (2 Power):** Spends 2 Trinkets: one ally's critical chance is doubled until the fight ends. *Empowered (2 Essence): And their criticals drop a Trinket each.*
	2. **Glitterbomb (2 Power):** Spends every Trinket: a light hit on every enemy for each. *Empowered (2 Essence): And 1 Light on each.*
	3. **Hoard (Passive):** Amora holds 8 Trinkets, not 5.
	4. **Distraction (Passive):** An enemy Amora threw a Trinket at deals a quarter less until its next turn.
- **Level 3:**
	1. **Tinker (3 Power):** Spends 3 Trinkets: makes a potion, an elixir or a grenade into the bag. *Empowered (3 Essence): Two of them.*
	2. **Treasure Trove (3 Power):** Spends every Trinket: a strike on one enemy for each. *Empowered (3 Essence): Past its Guard.*
	3. **Keepsakes (Passive):** Trinkets are kept between fights, until the next Rest.
	4. **Ricochet (Passive):** A Trinket that puts an enemy down bounces on to another at once.
- **Level 4:**
	1. **Masterpiece (4 Power):** Spends 5 Trinkets: one ally wears a sixth ring until the fight ends, a copy of a ring another ally wears. *Empowered (4 Essence): Until the next Rest.*
	2. **Shower of Gold (4 Power):** Spends every Trinket: a heavy strike on every enemy for every two. *Empowered (4 Essence): Past their Guard.*
	3. **Collector (Passive):** Every 2 Trinkets Amora holds are 1 more Power at the start of her turns.
	4. **Bright Eyes (Passive):** Amora picks up two Trinkets from every drop.

**Vedomar**
*E*
Leshy / Cleric / Alchemist
Brewer's Mark (Starter Ring)
Affinity to Poison and Water *(proposed: the ferment and the cask)*
*System — Ferment. Vedomar sets a Ferment on anyone, it ripens every round, and he uncorks it when it is ready: on an ally it pours out as Power and Essence, on an enemy as rot. It is time, not items, which keeps it apart from the Alchemist he plays. Paths: the brewer's gift on allies (1, 3) / the rot on enemies (2, 4). Hangs on: Brewer's Mark; Mylthár.*
**Brewer's Mark (Starter Passive):** A Ferment Vedomar sets ripens a level at the end of every round, up to 5; it does nothing until it is uncorked.
- **Level 1:**
	1. **Set a Cask (1 Power):** Sets a Ferment on one ally. *Empowered (1 Essence): At level 2.*
	2. **Sour (1 Power):** A light hit that sets a Ferment on one enemy. *Empowered (1 Essence): Also lays 1 Poison.*
	3. **Patience (Passive):** Every Ferment ripens two levels in a round in which Vedomar takes no Action of his own.
	4. **Rot (Passive):** An enemy with a Ferment takes a tenth more for every two levels.
- **Level 2:**
	1. **Uncork (2 Power):** Uncorks one ally's Ferment: they start their next turn with Power equal to half its level, and regain Essence equal to half. *Empowered (2 Essence): Equal to its whole level.*
	2. **Spoil (2 Power):** Uncorks one enemy's Ferment: a strike for every level, and 1 Poison for every two. *Empowered (2 Essence): 1 Poison for every level.*
	3. **Vintage (Passive):** Ferments ripen up to 7.
	4. **Spread (Passive):** An enemy's Ferment, uncorked, sets a new one at level 1 on the enemies beside it.
- **Level 3:**
	1. **Round on the House (3 Power):** Sets a Ferment on every ally. *Empowered (3 Essence): At level 2.*
	2. **Blight Cask (3 Power):** Sets a Ferment on every enemy. *Empowered (3 Essence): At level 2.*
	3. **Brewmaster (Passive):** An ally's Ferment, uncorked, also gives them Confluence at half its level.
	4. **Mould (Passive):** A Ferment on an enemy carrying Poison ripens two levels a round.
- **Level 4:**
	1. **Feast Hall (4 Power):** Uncorks every Ferment on the party at once. *Empowered (4 Essence): And sets each again at level 1.*
	2. **Pestilence (4 Power):** Uncorks every Ferment on the enemies at once. *Empowered (4 Essence): And sets each again at level 1.*
	3. **Aged in Oak (Passive):** Ferments on allies are kept between fights at their level, until the next Rest.
	4. **Mylthár's Yeast (Passive):** Ferments Vedomar sets on enemies start at level 2.

**Jareva**
*E*
Leshy / Warrior / Druid
Nature's Call (Starter Ring)
Affinity to Bramble and Earth *(proposed)*
*System — the Answer. When Jareva calls, the land answers at the end of the round, after the enemies have acted: everything she does happens twice, once now and once later. Nothing here leans on the Druid's shape, which is the archetype's. Paths: calls for the party (1, 3) / calls on the enemies (2, 4). Hangs on: Nature's Call; Mylthár.*
**Nature's Call (Starter Passive):** Every Action of Jareva's own is answered by the land once, at the end of the round: its plain form happens again on the same targets, at half for damage and Life, and laying no elements.
- **Level 1:**
	1. **Birdsong (1 Power):** Every ally with no Guard left gains 1. *Empowered (1 Essence): Every ally gains 1.*
	2. **Stone Call (1 Power):** Strikes one enemy. *Empowered (1 Essence): Also lays 1 Earth.*
	3. **Shelterwood (Passive):** The land's answers on the party also give 1 Guard to an ally who has none.
	4. **Landslide (Passive):** The land's answers on an enemy wear 1 poise.
- **Level 2:**
	1. **Spring Rain (2 Power):** Every ally loses their last harmful stack. *Empowered (2 Essence): Their last two.*
	2. **Thornburst (2 Power):** Strikes every enemy and lays 1 Bramble on each. *Empowered (2 Essence): 2 Bramble.*
	3. **Deep Echo (Passive):** The land answers twice: at the end of the round, and again at the end of the next.
	4. **Thornwild (Passive):** The land's answers on enemies lay their elements as well.
- **Level 3:**
	1. **Call of the Grove (3 Power):** Every ally regains 1 barrier of Guard, and a blow that spends it lays 1 Bramble on whoever struck. *Empowered (3 Essence): 2 barriers.*
	2. **Earthquake (3 Power):** Strikes every enemy; every enemy carrying Earth also loses 1 poise. *Empowered (3 Essence): Also lays 1 Earth on each.*
	3. **Wild Heart (Passive):** Every answer gives Jareva 1 Power on her next turn.
	4. **Tremor (Passive):** An enemy struck by an answer starts its next turn with 1 Power less.
- **Level 4:**
	1. **The Wild Answers (4 Power):** Every Action Jareva has taken this fight is answered at once, in order, at half. *Empowered (4 Essence): At full.*
	2. **Wrath of the Land (4 Power):** A heavy strike on every enemy. *Empowered (4 Essence): Past their Guard.*
	3. **One Voice (Passive):** The land answers Jareva whole, not at half.
	4. **Primeval (Passive):** While Jareva stands, every ally's Actions are answered by the land as well, at a quarter.

### Dragons

Ruled by Lugalách, the Olrún of Domination. Every Dragon's system holds power over an enemy:
its pride, its magic, its fate, its body.

**Veyrath**
*E*
Dragon / Warrior / Barbarian
Claw of Lugalách (Starter Ring)
Affinity to Fire and Earth *(proposed)*
*System — Dominance. Every enemy with a lesser share of its Life than Veyrath's is Cowed by him, worked out as the fight goes: the weak fear the dragon. Paths: the claw, tearing the Cowed (1, 3) / the roar, commanding them (2, 4). Hangs on: Claw of Lugalách; Lugalách.*
**Claw of Lugalách (Starter Passive):** An enemy with a lesser share of its Life than Veyrath has is Cowed by him: it deals a quarter less to him and takes a quarter more from him.
- **Level 1:**
	1. **Rend Pride (1 Power):** Strikes one enemy, double if it is Cowed. *Empowered (1 Essence): Also lays 1 Fire.*
	2. **Dragon's Glare (1 Power):** One Cowed enemy starts its next turn with 1 Power less. *Empowered (1 Essence): 2 less.*
	3. **Apex (Passive):** Veyrath's strikes on a Cowed enemy wear 1 poise.
	4. **Tyrant (Passive):** Cowed enemies act after Veyrath in every round.
- **Level 2:**
	1. **Savage Claw (2 Power):** Strikes one enemy twice; each is a critical on a Cowed one. *Empowered (2 Essence): Each lays 1 Fire.*
	2. **Roar of Lugalách (2 Power):** Every Cowed enemy deals a quarter less to the whole party until its next turn. *Empowered (2 Essence): Half.*
	3. **Pride (Passive):** Veyrath counts his own share of Life a quarter higher when telling who is Cowed.
	4. **Subjugate (Passive):** A Cowed enemy cannot gain boons.
- **Level 3:**
	1. **Maul the Weak (3 Power):** Strikes every Cowed enemy. *Empowered (3 Essence): Heavy strikes.*
	2. **Kneel (3 Power):** Every Cowed enemy loses 2 poise, and the empowered forms of its declared turn. *Empowered (3 Essence): 3 poise.*
	3. **Unbowed (Passive):** While no enemy has a greater share of its Life than Veyrath, he takes a quarter less from everything.
	4. **Dread (Passive):** Cowed enemies land no critical hits on Veyrath's party.
- **Level 4:**
	1. **Dragon's Due (4 Power):** A heavy strike on one enemy, double again if it is Cowed. If it falls, every enemy is Cowed until Veyrath's next turn, whatever its Life. *Empowered (4 Essence): Past its Guard.*
	2. **Dominion (4 Power):** Every enemy is Cowed until Veyrath's next turn, whatever its Life. *Empowered (4 Essence): Until the end of the next round.*
	3. **Lord of Ruin (Passive):** Cowed enemies take half again from Veyrath, not a quarter more.
	4. **Sovereign (Passive):** Every enemy that falls Cowed gives Veyrath 1 Power and 1 Guard.

**Naeve**
*E*
Dragon / Cleric / Assassin
Witch Slayer (Starter Ring)
Affinity to Poison and Bolt *(proposed)*
*System — the Witch-hunt. Naeve dominates magic: she burns away an enemy's Essence and punishes what it empowers, and an enemy left with none is Bare to her. Her killing is of the Bare, by Essence, not of the weak, by Life, which keeps her apart from the Assassin she plays. Paths: the hunt on Essence (1, 3) / the slaying of the Bare and the empowered (2, 4). Hangs on: Witch Slayer; Lugalách.*
**Witch Slayer (Starter Passive):** An enemy with no Essence left is Bare to Naeve: her strikes on it are critical hits.
- **Level 1:**
	1. **Silver Needle (1 Power):** A light hit that burns 2 Essence off one enemy. *Empowered (1 Essence): Also lays 1 Poison.*
	2. **Punish (1 Power):** Strikes one enemy, double if any Action it has declared is empowered. *Empowered (1 Essence): Also lays 1 Bolt.*
	3. **Iron Gall (Passive):** Naeve's strikes burn 1 Essence off whoever they land on.
	4. **Hex Breaker (Passive):** An empowered enemy Action aimed at Naeve lands in its plain form.
- **Level 2:**
	1. **Dispel (2 Power):** One enemy's declared Actions lose their empowered forms, and the Essence they would have cost burns away. *Empowered (2 Essence): Every enemy's.*
	2. **Burn the Witch (2 Power):** A heavy strike on one Bare enemy, past its Guard. *Empowered (2 Essence): Also lays 2 Bolt.*
	3. **Null (Passive):** Enemies cannot empower an Action aimed at the allies beside Naeve.
	4. **Silver Edge (Passive):** Naeve's strikes on a Bare enemy wear 1 poise.
- **Level 3:**
	1. **Purge the Coven (3 Power):** Burns 2 Essence off every enemy. *Empowered (3 Essence): 3.*
	2. **Execution (3 Power):** A Bare enemy under a third of its Life falls outright; any other takes a heavy strike. *Empowered (3 Essence): Under half its Life.*
	3. **Witch's Bane (Passive):** While Naeve is in the party, enemies start every fight with half their Essence.
	4. **Trophy (Passive):** Every Bare enemy Naeve puts down restores 2 Essence to her.
- **Level 4:**
	1. **Inquisition (4 Power):** Every enemy loses all its Essence. *Empowered (4 Essence): And every one declares its turn anew.*
	2. **Slayer's Oath (4 Power):** A heavy strike on every Bare enemy, past their Guard. *Empowered (4 Essence): Every one under a quarter of its Life falls outright.*
	3. **Mageslayer (Passive):** Every Essence an enemy spends while Naeve stands costs it a light hit from her.
	4. **Final Rite (Passive):** A Bare enemy cannot regain Essence while Naeve stands.

**Eldryn**
*Scourge of Bellásco*
Dragon / Wizard / Warlock
Black Crow (Starter Ring)
Affinity to Dark and Air *(proposed: the crows' night and wing)*
*System — the Murder. Eldryn's crows settle on enemies, peck at them every turn, and move on to the next when one falls; and, as the Scourge of Bellásco, he razes the whole line at once. Paths: the crows (1, 3) / the scourge (2, 4). Hangs on: Black Crow and his cognomen; Lugalách. What Bellásco was is his to write.*
**Black Crow (Starter Passive):** Crows Eldryn sets on an enemy, up to 3 each, peck it for a light hit each at the start of each of his turns; when it falls, its crows and one more settle on the enemy with the least Life.
- **Level 1:**
	1. **Murder (1 Power):** Sets 1 crow on one enemy. *Empowered (1 Essence): 2 crows.*
	2. **Scourge (1 Power):** A light hit on every enemy. *Empowered (1 Essence): Also lays 1 Dark on each.*
	3. **Carrion (Passive):** Crows peck an enemy under half its Life as strikes, not light hits.
	4. **Bellásco's Ash (Passive):** Every enemy Eldryn strikes along with the rest of its line takes a tenth more from the party until its next turn.
- **Level 2:**
	1. **Eyes of the Crow (2 Power):** Every crow on every enemy pecks now, twice. *Empowered (2 Essence): Three times.*
	2. **Razing (2 Power):** Strikes every enemy and lays 1 Air on each. *Empowered (2 Essence): And 1 Dark.*
	3. **Omen (Passive):** An enemy with 3 crows on it loses 1 Essence at the start of each of its turns.
	4. **No Quarter (Passive):** Eldryn's strikes on the whole enemy line deal double to an enemy under half its Life.
- **Level 3:**
	1. **Black Wings (3 Power):** Sets 1 crow on every enemy. *Empowered (3 Essence): 2 on each.*
	2. **Devastation (3 Power):** Strikes every enemy, then again every enemy under half its Life. *Empowered (3 Essence): The second strikes are heavy.*
	3. **Unkindness (Passive):** Up to 5 crows can settle on one enemy.
	4. **Scourge of Bellásco (Passive):** Every enemy that falls while Eldryn stands gives him 1 Power on his next turn.
- **Level 4:**
	1. **Feast of Crows (4 Power):** Every crow on every enemy pecks as a heavy strike, then they all fly to the enemy with the least Life. *Empowered (4 Essence): They stay where they were.*
	2. **Bellásco Burns (4 Power):** A heavy strike on every enemy. *Empowered (4 Essence): Past their Guard.*
	3. **Lord of Crows (Passive):** Every enemy starts every fight with a crow on it.
	4. **Ruin (Passive):** Eldryn's strikes on the whole enemy line wear 1 poise from every Nightmare in it.

**Nyrun**
*E*
Dragon / Rogue / Monk
Fang of Lugalách (Starter Ring)
Affinity to Poison and Water *(proposed)*
*System — the Coil. Nyrun holds one enemy at a time in her coils: the longer it is held, the more every Action costs it, and her fang works on it the while. It squeezes Power rather than drawing blows, which keeps it apart from Aeron's. Paths: the coil (1, 3) / the fang (2, 4). Hangs on: Fang of Lugalách; Lugalách.*
**Fang of Lugalách (Starter Passive):** Nyrun may hold one enemy Coiled: its Actions cost it 1 Power more for every turn it has been held. It is let go when Nyrun falls or coils another.
- **Level 1:**
	1. **Coil (1 Power):** A light hit that Coils one enemy. *Empowered (1 Essence): As if held 2 turns already.*
	2. **Fang (1 Power):** Strikes one enemy and lays 1 Poison; 2 on the Coiled one. *Empowered (1 Essence): One more.*
	3. **Constrict (Passive):** The Coiled enemy loses a barrier of Guard at the start of each of its turns.
	4. **Venom Sac (Passive):** Poison Nyrun lays on the Coiled enemy is never resisted.
- **Level 2:**
	1. **Squeeze (2 Power):** The Coiled enemy takes a strike for every turn it has been held. *Empowered (2 Essence): Past its Guard.*
	2. **Bite Deep (2 Power):** Bursts the Poison on one enemy, whatever its count. *Empowered (2 Essence): On the Coiled one, the burst counts 2 stacks more.*
	3. **Hold Fast (Passive):** The Coiled enemy cannot gain boons.
	4. **Toxic Blood (Passive):** An enemy that strikes Nyrun gains 1 Poison.
- **Level 3:**
	1. **Crush (3 Power):** A heavy strike on the Coiled enemy; if it falls, Nyrun coils the next at once, held as many turns. *Empowered (3 Essence): Past its Guard.*
	2. **Venom Spray (3 Power):** Lays 1 Poison on every enemy, and 3 on the Coiled one. *Empowered (3 Essence): 2 on every enemy.*
	3. **Dragon's Grip (Passive):** The Coiled enemy acts last in every round.
	4. **Lingering Venom (Passive):** Miasma from Poison Nyrun bursts loses a level only every other turn.
- **Level 4:**
	1. **Lugalách's Embrace (4 Power):** Nyrun coils every enemy at once until her next turn, each as if held 2 turns. *Empowered (4 Essence): Until the end of the next round.*
	2. **Venom of Lugalách (4 Power):** Lays 3 Poison on the Coiled enemy and doubles the Miasma it wears. *Empowered (4 Essence): The Poison bursts at once.*
	3. **Unbreakable Coil (Passive):** Nyrun may hold two enemies Coiled.
	4. **Fang and Coil (Passive):** Every turn the Coiled enemy is held lays 1 Poison on it.

### Colossi

Ruled by Helmorá, the Olrún of Revocation. Every Colossus's system takes something back and
cancels it: an Action, a blow aimed at a friend, a stack, a price paid. None of the four has a
named ring yet, so these hang on Helmorá alone.

**Ur**
*E*
Colossus / Warrior / Pugilist
E (Starter Ring)
Affinity to Earth and Fire *(proposed)*
*System — Weight. Ur's blows lay Weight on an enemy, and when it is heavy enough its next Action is revoked. Paths: the weight that revokes (1, 3) / the mass of the giant himself (2, 4). Hangs on: Helmorá.*
**Weight of Helmorá (Starter Passive):** Every blow Ur lands lays 1 Weight on the enemy, up to 3; at 3, its next declared Action is revoked and the Weight is spent.
- **Level 1:**
	1. **Hammerfist (1 Power):** Strikes one enemy, laying 1 Weight more. *Empowered (1 Essence): Also lays 1 Earth.*
	2. **Plant Feet (1 Power):** Ur gains 1 Guard; until his next turn, every blow on him lays 1 Weight on whoever dealt it. *Empowered (1 Essence): 2 Guard.*
	3. **Aftershock (Passive):** An enemy whose Action Ur revoked also starts its next turn with 1 Power less.
	4. **Giant's Hide (Passive):** Ur's Guard is 2 barriers higher.
- **Level 2:**
	1. **Topple (2 Power):** A heavy strike on one enemy; at 3 Weight, its next two Actions are revoked. *Empowered (2 Essence): Lays 2 Weight.*
	2. **Bulk (2 Power):** Ur regains 2 barriers of Guard. *Empowered (2 Essence): 3.*
	3. **Gravity (Passive):** Every Weight on an enemy makes it act a place later in the round.
	4. **Unmoved (Passive):** Ur loses no Power to Fracture and no Guard to Entanglement.
- **Level 3:**
	1. **Earthfall (3 Power):** Strikes every enemy, laying 1 Weight on each. *Empowered (3 Essence): 2 on each.*
	2. **Stomp (3 Power):** Every enemy loses 1 poise, and Ur gains 1 Guard for each. *Empowered (3 Essence): 2 poise.*
	3. **Revoked (Passive):** An enemy whose Action Ur revoked takes half again from the party until its next turn.
	4. **Bedrock (Passive):** Ur regains 1 barrier of Guard at the start of each of his turns while he has under half.
- **Level 4:**
	1. **Helmorá's Verdict (4 Power):** A heavy strike on one enemy, and every Action it has declared is revoked. *Empowered (4 Essence): On every enemy carrying 2 Weight or more.*
	2. **Titan's Fall (4 Power):** Ur falls on the enemy line: a heavy strike on every enemy, and 3 Weight on the one with the most Life. *Empowered (4 Essence): Past their Guard.*
	3. **Crushing Weight (Passive):** Weight revokes at 2, not 3.
	4. **Living Mountain (Passive):** Ur cannot fall while he has Guard left: a blow that would put him down spends all of it instead.

**Bren**
*E*
Colossus / Rogue / Sentinel
E (Starter Ring)
Affinity to Earth and Light *(proposed)*
*System — the Watch. Bren keeps watch over a friend, and an enemy Action that names them is revoked as it would land, at the cost of a barrier of his Guard. He cancels the blow; Aeron takes it. Paths: the watch over allies (1, 3) / the rebuke, what is revoked thrown back (2, 4). Hangs on: Helmorá.*
**Watch (Starter Passive):** Bren may keep one ally under Watch: an enemy Action that names them is revoked as it would land, spending a barrier of Bren's Guard. With no Guard he keeps no Watch.
- **Level 1:**
	1. **Keep Watch (1 Power):** Puts one ally under Watch. *Empowered (1 Essence): And they gain 1 Guard.*
	2. **Rebuke (1 Power):** Strikes one enemy, double if Bren revoked an Action of its since his last turn. *Empowered (1 Essence): Also lays 1 Light.*
	3. **Vigil Stone (Passive):** The first Action Bren revokes each round spends no Guard.
	4. **Stern (Passive):** An enemy whose Action Bren revoked starts its next turn with 1 Power less.
- **Level 2:**
	1. **Second Watch (2 Power):** Puts a second ally under Watch until Bren's next turn. *Empowered (2 Essence): Until the fight ends.*
	2. **Return to Sender (2 Power):** Until Bren's next turn, every Action he revokes lands on its sender instead, at half. *Empowered (2 Essence): Whole.*
	3. **Wide Watch (Passive):** Bren also revokes an Action aimed at the whole party, for 2 barriers.
	4. **Lesson (Passive):** An enemy whose Action Bren revoked loses a barrier of its own Guard.
- **Level 3:**
	1. **All Under Watch (3 Power):** Every ally is under Watch until Bren's next turn. *Empowered (3 Essence): Revoking spends no Guard until then.*
	2. **Judgment of Stone (3 Power):** A heavy strike on every enemy whose Action Bren revoked this fight. *Empowered (3 Essence): Past their Guard.*
	3. **Steadfast Watch (Passive):** With no Guard left, Bren keeps his Watch with Life, a tenth of his whole for each Action revoked.
	4. **Unforgiving (Passive):** Every Action Bren revokes wears 1 poise from its user.
- **Level 4:**
	1. **Inviolable (4 Power):** Until Bren's next turn, every enemy Action naming any ally is revoked, spending no Guard. *Empowered (4 Essence): And each lands on its sender, at half.*
	2. **Stone Verdict (4 Power):** A heavy strike on one enemy for every Action Bren has revoked this fight. *Empowered (4 Essence): Past its Guard.*
	3. **Ever-watchful (Passive):** In the first round of every fight, every ally is under Watch.
	4. **Wall of the World (Passive):** Every Action Bren revokes lands on its sender, whole.

**Dorn**
*E*
Colossus / Wizard / Summoner
E (Starter Ring)
Affinity to Water and Earth *(proposed)*
*System — Cairns. Dorn revokes stacks: he takes them off anyone, friend or foe, into standing stones, and lets them loose later where he likes. Stones, not creatures, which keeps him apart from the Summoner he plays. Paths: harm taken off the party (1, 3) / the stones loosed on the enemies (2, 4). Hangs on: Helmorá.*
**Cairns (Starter Passive):** Stacks Dorn takes off anyone go into his Cairns, up to 9, kept for the fight, and are laid again as the elements they were.
- **Level 1:**
	1. **Lift (1 Power):** Takes 2 harmful stacks off one ally into the Cairns. *Empowered (1 Essence): 3.*
	2. **Loose (1 Power):** Lays 2 stacks from the Cairns on one enemy. *Empowered (1 Essence): 3.*
	3. **Cairn Ward (Passive):** An ally Dorn takes stacks off takes a quarter less from the next blow on them.
	4. **Heavy Stones (Passive):** Stacks loosed from the Cairns land with 1 more.
- **Level 2:**
	1. **Revoke (2 Power):** Takes every stack off one enemy into the Cairns. *Empowered (2 Essence): And revokes its boons.*
	2. **Rockfall (2 Power):** Lays every stack in the Cairns on one enemy. *Empowered (2 Essence): In the order that bursts the most.*
	3. **Standing Stones (Passive):** The Cairns hold 15.
	4. **Sling (Passive):** Every stack loosed from the Cairns also deals a light hit.
- **Level 3:**
	1. **Cleansing Cairn (3 Power):** Takes every harmful stack off every ally into the Cairns. *Empowered (3 Essence): And revokes their harmful Conditions.*
	2. **Stone Rain (3 Power):** Lays the stacks in the Cairns on every enemy, shared out evenly. *Empowered (3 Essence): Every enemy takes them all.*
	3. **Keystone (Passive):** The Cairns are kept between fights, until the next Rest.
	4. **Cairnbreak (Passive):** A burst set off by stacks from the Cairns counts 2 stacks more.
- **Level 4:**
	1. **Helmorá's Revocation (4 Power):** Every stack and every harmful Condition on every ally is revoked into the Cairns. *Empowered (4 Essence): And every boon on every enemy.*
	2. **Landfall (4 Power):** Lays every stack in the Cairns on every enemy, each taking them all. *Empowered (4 Essence): The Cairns fill again with whatever burst.*
	3. **Mountain's Memory (Passive):** Dorn starts every fight with 3 stacks of each of his affinities in the Cairns.
	4. **Monolith (Passive):** Every stack loosed from the Cairns wears 1 poise.

**Wyn**
*E*
Colossus / Cleric / Theurge
E (Starter Ring)
Affinity to Light and Water *(proposed)*
*System — the Price Revoked. Wyn takes back what the party paid: the Power and Essence an Action cost, a fall, a Scar. Giving back what was spent, not mending, keeps Wyn apart from the Cleric and the Theurge. Paths: costs given back (1, 3) / falls and harm taken back (2, 4). Hangs on: Helmorá.*
**Helmorá's Grace (Starter Passive):** Once a round, the first ally to act after Wyn has the Power of their first Action given back as it lands.
- **Level 1:**
	1. **Unpaid (1 Power):** The last ally to act regains the Power their last Action cost. *Empowered (1 Essence): And its Essence.*
	2. **Not This Blow (1 Power):** The next blow on one ally cannot put them down: it leaves them at 1 Life. *Empowered (1 Essence): The next two blows.*
	3. **Open Hand (Passive):** Allies beside Wyn pay 1 less Power for their first Action each turn.
	4. **Absolution (Passive):** Once a fight, Wyn revokes a Scar an ally took in it.
- **Level 2:**
	1. **Unspend (2 Power):** Every ally regains 1 Power at once. *Empowered (2 Essence): 2.*
	2. **Revoke Harm (2 Power):** The last harmful Condition laid on each ally is revoked. *Empowered (2 Essence): Every one laid on them this round.*
	3. **Open Purse (Passive):** Each ally's first empowered form each fight has its Essence given back.
	4. **Shelter of Stone (Passive):** An ally under a quarter of their Life takes a quarter less while Wyn stands.
- **Level 3:**
	1. **Freely Given (3 Power):** One ally's next two Actions cost them nothing. *Empowered (3 Essence): And are empowered at no Essence.*
	2. **Not Yet (3 Power):** Revokes the fall of an ally who fell this round: they rise with the Life they had before the blow. *Empowered (3 Essence): The Scar is revoked too.*
	3. **Abundant Grace (Passive):** Helmorá's Grace pays out for every ally once a round, not only the first.
	4. **Benevolence (Passive):** Every ally Wyn keeps from falling gains 1 Guard.
- **Level 4:**
	1. **Debt Forgiven (4 Power):** Every ally regains all the Power and Essence they spent this round. *Empowered (4 Essence): And the Life they paid for any of it.*
	2. **Second Dawn (4 Power):** Revokes every fall this round: every ally who fell in it rises with the Life they had before the blow. *Empowered (4 Essence): Their Scars are revoked too.*
	3. **Helmorá's Bounty (Passive):** While Wyn stands, the first Action each ally takes each turn costs 1 less Power.
	4. **Gentle Ending (Passive):** When Wyn would fall, every ally first regains the Power and Essence they spent this round.
## Classes

Each class owns one of the game's pillars outright: the Warrior Guard, the Rogue the critical hit,
the Wizard Power and the Spell, the Cleric Light. Fortress and Overflow are his and stand where he
put them. A class's Actions scale by its own attribute.

**Warrior**
+2 Strength / +2 Dexterity
*Ferocity. System — Guard. The Warrior gains barriers, holds more than anyone, lends them, and spends them as force. Paths: the Bulwark, holding and lending Guard (1, 3) / the Breaker, spending it into blows and poise (2, 4).*
**Shield Arm (Starter Passive):** Block gains 1 more Guard.
- **Level 1:**
	1. **Shield Wall (1 Power):** One ally gains 1 Guard. *Empowered (1 Essence): The allies beside them gain 1 as well.*
	2. **Shield Bash (1 Power):** Strikes one enemy and wears 1 poise. *Empowered (1 Essence): The Warrior spends 1 Guard to wear 2 more.*
	3. **Fortress (Passive):** Guard nullifies 100% of damage instead of only 75%.
	4. **Retaliate (Passive):** Every barrier the Warrior loses to a blow makes their next strike deal half again, up to three times over.
- **Level 2:**
	1. **Brace (2 Power):** The Warrior and the allies beside them gain 1 Guard each. *Empowered (2 Essence): 2 each.*
	2. **Sunder (2 Power):** Strikes one enemy past its Guard and wears 1 poise; if that Breaks it, the Power comes back. *Empowered (2 Essence): Wears 2 poise.*
	3. **Bastion (Passive):** Guard the Warrior gains may go past their whole, up to twice it; what stands above it fades when the fight ends.
	4. **Spoils of Ruin (Passive):** Breaking an enemy gives the Warrior 1 Guard and 1 Power at once.
- **Level 3:**
	1. **Stand Fast (3 Power):** Until the Warrior's next turn, blows on any ally spend the Warrior's barriers instead of their own. *Empowered (3 Essence): Every barrier spent so takes the whole blow.*
	2. **Cleave (3 Power):** Strikes one enemy and the enemies beside it. *Empowered (3 Essence): The Warrior spends all their Guard; each barrier spent adds half again to every strike.*
	3. **Unbroken (Passive):** The Warrior starts each of their turns with at least 1 Guard.
	4. **Heavy Hand (Passive):** The Warrior's blows lose only half to a barrier, not three quarters.
- **Level 4:**
	1. **Aegis (4 Power):** Every ally's Guard is made whole. *Empowered (4 Essence): And each gains 1 more above their whole, until the fight ends.*
	2. **Earthshaker (4 Power):** Spends all the Warrior's Guard: a strike on every enemy for each barrier spent. *Empowered (4 Essence): Every strike also wears 1 poise.*
	3. **Indomitable (Passive):** Once a fight, a blow that would put an ally down is taken by the Warrior's Guard instead, spending all of it, and the ally is left untouched.
	4. **Avalanche (Passive):** When the Warrior Breaks an enemy, every other enemy loses 1 poise.

**Rogue**
+2 Dexterity / +2 Intellect
*Finesse. System — the Opening. The one thing a fight rolls, the critical hit, made certain: a Rogue's strike on an enemy that is not watching them always lands as one. Paths: the Cutthroat, criticals and finishing (1, 3) / the Saboteur, Poison and the enemy's Power (2, 4).*
**Opening (Starter Passive):** The Rogue's strikes on an enemy none of whose intents names them are critical hits.
- **Level 1:**
	1. **Backstab (1 Power):** Strikes one enemy, half again if it is a critical. *Empowered (1 Essence): It is a critical whatever the enemy intends.*
	2. **Envenom (1 Power):** A light hit that lays 1 Poison. *Empowered (1 Essence): 2 Poison.*
	3. **Precision (Passive):** The first critical hit the Rogue lands each turn gives back 1 Power.
	4. **Low Blow (Passive):** The Rogue's strikes deal a quarter more for every harmful Condition the target wears.
- **Level 2:**
	1. **Exploit (2 Power):** Strikes one enemy, spending every stack it carries, half again for each. *Empowered (2 Essence): The stacks stay.*
	2. **Hobble (2 Power):** Strikes one enemy; it starts its next turn with 1 Power less. *Empowered (2 Essence): 2 less.*
	3. **Killer Instinct (Passive):** A critical hit on an enemy under half its Life deals double.
	4. **First Move (Passive):** The Rogue acts first in the first round of every fight.
- **Level 3:**
	1. **Flurry (3 Power):** Three light hits on one enemy, each able to be a critical. *Empowered (3 Essence): Five.*
	2. **Wither (3 Power):** Spends every Poison on one enemy without bursting it: the enemy gains Miasma at twice the stacks spent. *Empowered (3 Essence): The Poison stays.*
	3. **Ruthless (Passive):** Putting an enemy down with a critical makes the Rogue's next Action this turn cost no Power.
	4. **Sabotage (Passive):** A Poison burst the Rogue sets off also leaves Fracture at its level.
- **Level 4:**
	1. **Coup de Grâce (4 Power):** A heavy strike on one enemy, a sure critical on one under half its Life; if it falls, the Power comes back. *Empowered (4 Essence): Past its Guard.*
	2. **Venom Storm (4 Power):** Lays 2 Poison on every enemy. *Empowered (4 Essence): 3, so every one already carrying Poison bursts.*
	3. **No Escape (Passive):** The Rogue's strikes put down any enemy they leave under a tenth of its Life.
	4. **Paralysis (Passive):** An enemy carrying 3 Poison starts each of its turns with 1 Power less.

**Wizard**
+2 Intellect / +2 Psyche
*Magic. System — Spellcraft. The Wizard is the class of Power and of the Spell: cheaper Actions, Power kept and poured out, and the bursts the Spell sets up. Paths: the Conduit, Power (1, 3) / the Elementalist, stacks and bursts (2, 4).*
**Focus (Starter Passive):** The Wizard's Spell lays whichever of their affinities they choose, not a random one.
- **Level 1:**
	1. **Arcane Bolt (1 Power):** Strikes one enemy, half again for every Power the Wizard still holds after paying for it. *Empowered (1 Essence): Also lays 1 stack of an affinity.*
	2. **Amplify (1 Power):** Adds 1 stack to every element the target already carries. *Empowered (1 Essence): 2 to each.*
	3. **Overflow (Passive):** The first Action each turn costs 1 less Power.
	4. **Resonance (Passive):** Every burst the Wizard sets off counts 1 stack more than were burst.
- **Level 2:**
	1. **Reserve (2 Power):** The Wizard's next turn starts with 3 more Power. *Empowered (2 Essence): 4 more.*
	2. **Detonate (2 Power):** Bursts the element the target carries most of, now, whatever its count. *Empowered (2 Essence): Bursts every element it carries, one after another, as a chain.*
	3. **Wellspring (Passive):** Power the Wizard leaves unspent carries into their next turn, up to 2.
	4. **Catalyst (Passive):** Every burst the Wizard sets off restores 1 Essence.
- **Level 3:**
	1. **Twincast (3 Power):** The Wizard's next Action this turn happens twice; the second costs nothing. *Empowered (3 Essence): The second is in its empowered form, at no Essence.*
	2. **Chain Reaction (3 Power):** Bursts one element on one enemy, whatever its count, and the same element on every other enemy that carries it. *Empowered (3 Essence): Lays 1 more of it on each first.*
	3. **Spellweave (Passive):** The Wizard's Spell costs 1 less Power and lays 1 more stack.
	4. **Volatile (Passive):** Each burst after the first in a chain the Wizard sets off deals double the one before, not half again.
- **Level 4:**
	1. **Overload (4 Power):** Strikes every enemy once for every Power the Wizard has spent this turn, this included. *Empowered (4 Essence): Twice.*
	2. **Cataclysm (4 Power):** Bursts every element on every enemy, whatever their count, each burst a link in one chain. *Empowered (4 Essence): Every burst counts 2 stacks more.*
	3. **Limitless (Passive):** The Wizard's first two Actions each turn cost 1 less Power.
	4. **Critical Mass (Passive):** Elements the Wizard lays burst at 3 stacks, not 4.

**Cleric**
+2 Psyche / +2 Strength
*Divinity. System — Light. Light laid on an enemy bursts into Life for whoever set it off; the Cleric is the one who can hand that Life to the party, and who mends outright. Paths: the Mender, Life, cleansing and the fallen (1, 3) / the Zealot, Light on the enemies and Dawn (2, 4).*
**Benediction (Starter Passive):** When the Cleric bursts Light, the Life it restores goes to whichever ally has the least of it.
- **Level 1:**
	1. **Mend (1 Power):** Restores Life to one ally, twice as much under half their Life. *Empowered (1 Essence): And takes the last harmful stack off them.*
	2. **Smite (1 Power):** Strikes one enemy, half again if it carries Light. *Empowered (1 Essence): Also lays 1 Light.*
	3. **Purifying Touch (Passive):** Whenever the Cleric restores an ally's Life, the last harmful stack on them comes off.
	4. **Radiant (Passive):** The Cleric's Attack and Spell may lay Light in place of one of their affinities.
- **Level 2:**
	1. **Absolve (2 Power):** Takes the last harmful stack off every ally, and restores Life to each for every stack taken. *Empowered (2 Essence): Every stack and every harmful Condition.*
	2. **Consecrate (2 Power):** Lays 1 Light on every enemy. *Empowered (2 Essence): 2.*
	3. **Sheltering Grace (Passive):** An ally the Cleric restores gains 1 Guard if they have none.
	4. **Dawnbringer (Passive):** When the Cleric bursts Light, every ally also gains Dawn at half its level.
- **Level 3:**
	1. **Prayer (3 Power):** Restores Life to every ally. *Empowered (3 Essence): And takes every harmful Condition off them.*
	2. **Judgment (3 Power):** Bursts the Light on one enemy, whatever its count; the Life goes to the whole party. *Empowered (3 Essence): On every enemy.*
	3. **Devotion (Passive):** The Cleric's Actions that restore Life cost 1 less Power aimed at an ally under half their Life.
	4. **Zeal (Passive):** Every Light the Cleric lays wears 1 poise, whether the Nightmare is weak to it or not.
- **Level 4:**
	1. **Sanctify (4 Power):** Until the Cleric's next turn, no ally can fall: a blow that would put one down leaves them at 1 Life. *Empowered (4 Essence): Each ally held so also gains 1 Guard.*
	2. **Daybreak (4 Power):** Lays 3 Light on every enemy, bursting it wherever any was already laid. *Empowered (4 Essence): The Life of every burst goes to the whole party.*
	3. **Grace (Passive):** Once a fight, the first ally to fall rises at the start of the Cleric's next turn with a quarter of their Life; the Scar stays.
	4. **Halo (Passive):** The Cleric wears Dawn 1 for the whole fight, and it never fades.
## Archetypes

Every archetype's starter Passive is its way of playing from KITS.md; the five built in the game
(Mounted, Companion, Summon, Wild Shape, Foresight) are kept exactly, and the tree grows out of it.
*From the cards* names what was carried over from the Class Cards, where a card exists. An
archetype's Actions scale by its larger attribute; an even split takes the one its group in
SOURCE.md is named for.

### Strength

**Barbarian**
+4 Strength
*Ferocity. System — Rage. Every blow the Barbarian deals or takes stokes it, and Rage is spent for more blows. Paths: Fury, building and spending Rage (1, 3) / Frenzy, kept going by putting enemies down (2, 4). From the cards: Fortaleza (Thick Skin), Fúria (Fury), Frenesi (the Frenzy path).*
**Wrath (Starter Passive):** Every blow the Barbarian deals or takes adds 1 Rage, up to 5; each Rage makes their strikes a tenth harder. Rage empties when the fight ends.
- **Level 1:**
	1. **Rampage (1 Power):** Strikes one enemy, and once more for every 2 Rage, spending it. *Empowered (1 Essence): The Rage is not spent.*
	2. **Reckless Swing (1 Power):** A heavy strike on one enemy; the Barbarian loses 1 Guard. *Empowered (1 Essence): They lose none.*
	3. **Thick Skin (Passive):** Every 2 Rage the Barbarian holds stand as 1 barrier of Guard, gone when the Rage is.
	4. **Frenzy (Passive):** Putting an enemy down gives the Barbarian 1 Power at once.
- **Level 2:**
	1. **Blood Up (2 Power):** The Barbarian gains 3 Rage. *Empowered (2 Essence): 5.*
	2. **Carve Through (2 Power):** Strikes one enemy; if it falls, strikes the enemy with the least Life at once. *Empowered (2 Essence): And on, while each one falls.*
	3. **Fury (Passive):** At 5 Rage, the Barbarian's Actions cost 1 less Power.
	4. **Bloodthirst (Passive):** Every enemy the Barbarian puts down restores a tenth of their Life.
- **Level 3:**
	1. **Unleash (3 Power):** Spends all Rage: a strike on every enemy for every 2 spent. *Empowered (3 Essence): Half the Rage is kept.*
	2. **Headhunter (3 Power):** A heavy strike on the enemy with the least Life, double under half its Life. *Empowered (3 Essence): If it falls, the Barbarian's Power is made whole.*
	3. **Undying Rage (Passive):** Once a fight, with 3 Rage or more, a blow that would put the Barbarian down spends all their Rage instead and leaves them at 1 Life.
	4. **Killing Spree (Passive):** While the Barbarian has put an enemy down this turn or the last, their strikes deal half again.
- **Level 4:**
	1. **Worldbreaker (4 Power):** Spends all Rage: a heavy strike on one enemy, past its Guard, double again at 5 Rage. *Empowered (4 Essence): The Rage is not spent.*
	2. **Massacre (4 Power):** Strikes every enemy, then every enemy again for each one it put down. *Empowered (4 Essence): Every strike on an enemy under half its Life is heavy.*
	3. **Boundless Rage (Passive):** Rage goes up to 10.
	4. **Red Mist (Passive):** Every enemy the Barbarian puts down gives them 2 Rage and 1 Power.

**Gladiator**
+3 Strength / +1 Dexterity
*Ferocity. System — Acclaim. The crowd pays for spectacle: criticals, Breaks and enemies put down earn Acclaim, and the Gladiator spends it on a show. Paths: the Showman, earning and spending Acclaim (1, 3) / the Survivor, still standing when they should not be (2, 4). From the cards: Tenacidade (Tenacity, the Survivor path).*
**Showmanship (Starter Passive):** Every critical hit, Break or enemy put down earns the Gladiator 1 Acclaim, up to 5; the first each turn also gives back 1 Power.
- **Level 1:**
	1. **Flourish (1 Power):** Strikes one enemy; with 3 Acclaim or more, it is a critical. *Empowered (1 Essence): Earns 1 Acclaim.*
	2. **Second Wind (1 Power):** The Gladiator restores a tenth of their Life for every blow they took since their last turn. *Empowered (1 Essence): A fifth.*
	3. **Play to the Crowd (Passive):** Every enemy intent that names the Gladiator earns them 1 Acclaim when it lands.
	4. **Tenacity (Passive):** Once a fight, a blow that would put the Gladiator down leaves them at 1 Life.
- **Level 2:**
	1. **Showstopper (2 Power):** Spends all Acclaim: strikes one enemy, half again for each spent. *Empowered (2 Essence): Half the Acclaim is kept.*
	2. **Blood and Sand (2 Power):** Strikes one enemy, half again for every quarter of their own Life the Gladiator has lost. *Empowered (2 Essence): Past its Guard.*
	3. **Crowd Favourite (Passive):** While the Gladiator holds 5 Acclaim, every strike of theirs is a critical.
	4. **Scarred Veteran (Passive):** Every Scar the Gladiator carries makes their strikes a quarter harder.
- **Level 3:**
	1. **Spectacle (3 Power):** Strikes every enemy; every critical among them lands twice. *Empowered (3 Essence): Every strike on an enemy under half its Life is a critical.*
	2. **Defiance (3 Power):** Until the Gladiator's next turn, they cannot fall below 1 Life, and every blow on them earns 1 Acclaim. *Empowered (3 Essence): And each gives them 1 Guard.*
	3. **Reputation (Passive):** Acclaim is kept between fights, until the next Rest.
	4. **Bloodied (Passive):** While under a quarter of their Life, the Gladiator takes half from every blow.
- **Level 4:**
	1. **Grand Finale (4 Power):** Spends all Acclaim: strikes every enemy, half again for each spent. *Empowered (4 Essence): Half the Acclaim is kept.*
	2. **Champion's Return (4 Power):** Taken only under a quarter of their Life: the Gladiator restores half their Life and gains 2 Guard. *Empowered (4 Essence): All their Life.*
	3. **Legend (Passive):** Acclaim goes up to 10, and every 5 held is 1 more Power at the start of each turn.
	4. **Unscarred (Passive):** When the Gladiator falls, they take no Scar for it.

**Knight**
+3 Strength / +1 Intellect
*Ferocity. System — Mounted, as built: the Knight rides into every fight, the mount takes blows first, and the first melee blow of each turn is a charge. Paths: the Lancer, the charge (1, 3) / the Rider, the mount itself (2, 4). From the cards: Montaria (the mount), Pose (Pose), Ímpeto (Impetus and Grand Charge).*
**Mounted (Starter Passive):** The Knight rides their own mount into the fight. The first melee blow of each of their turns is a charge: half again the damage and a point of poise. The mount has Life of its own, half the Knight's: blows aimed at the Knight land on it first, and at none the Knight is unhorsed and fights on foot, without this Passive, until the fight ends.
- **Level 1:**
	1. **Charge (1 Power):** Rides one enemy down, and through it into the enemies beside it, for half. *Empowered (1 Essence): If the target falls, the charge carries on to the next.*
	2. **Spur (1 Power):** The mount restores a quarter of its Life. *Empowered (1 Essence): If the Knight is on foot, the mount comes back at a quarter of its Life instead.*
	3. **Impetus (Passive):** Every charge the Knight makes in a fight deals a quarter more than the one before.
	4. **Barding (Passive):** The mount has as much Guard as the Knight.
- **Level 2:**
	1. **Couched Lance (2 Power):** A heavy strike that counts as a charge, even if one was made this turn. *Empowered (2 Essence): Wears 2 poise.*
	2. **Trample (2 Power):** The mount tramples every enemy, a light hit on each. *Empowered (2 Essence): Each also loses 1 poise.*
	3. **Thundering Hooves (Passive):** A charge wears 2 poise, not 1.
	4. **Pose (Passive):** While mounted, Fracture takes no Power from the Knight, and gives them a Power instead.
- **Level 3:**
	1. **Ride Down (3 Power):** Charges the whole enemy line, at full on the first and at half on the rest. *Empowered (3 Essence): At full on all.*
	2. **Remount (3 Power):** The mount comes back at half its Life, the Knight in the saddle again. *Empowered (3 Essence): At its whole Life.*
	3. **Unstoppable (Passive):** A charge that puts an enemy down gives back the Power it cost.
	4. **Bond of the Saddle (Passive):** Once a fight, a blow that would fell the mount leaves it at 1 Life.
- **Level 4:**
	1. **Grand Charge (4 Power):** Charges four times, each at the next enemy in the line (round again if there are fewer), each a quarter harder than the last. *Empowered (4 Essence): Each wears 2 poise.*
	2. **Last Ride (4 Power):** Until the Knight's next turn, the mount takes every blow aimed at any ally. *Empowered (4 Essence): Its Life is made whole first.*
	3. **Vanguard (Passive):** While mounted, the Knight acts first in every round.
	4. **Warhorse (Passive):** The mount's Life is the Knight's whole, not half.

**Paladin**
+3 Strength / +1 Psyche
*Ferocity. System — the Oath. Each fight the Paladin swears to guard one ally, their Ward; keeping the Ward whole pays Essence, and losing them costs it. The Ward is guarded by taking its blows, never by drawing an enemy's intents, which is Aeron's. Paths: the Oathkeeper, the Ward (1, 3) / Judgment, Essence turned into force (2, 4). From the cards: Juramento (the Oath), Valentia (Valor), Julgamento (Verdict); KITS.md's Vow, narrowed to the Ward.*
**Oath (Starter Passive):** At the start of every fight the Paladin swears to guard the ally with the least Life, their Ward. Every round the Ward ends unharmed restores 1 Essence to the Paladin; if the Ward falls, the Paladin loses 2.
- **Level 1:**
	1. **Valor (1 Power):** Until the Paladin's next turn, the first blow on their Ward lands on the Paladin instead. *Empowered (1 Essence): Every blow on the Ward.*
	2. **Retribution (1 Power):** Strikes one enemy, double if it harmed the Ward since the Paladin's last turn. *Empowered (1 Essence): Also lays 1 Light.*
	3. **Vow (Passive):** Every boon the Paladin gains is also given, a level lower, to their Ward.
	4. **Conviction (Passive):** The Paladin's strikes are a tenth harder for every 2 Essence they hold.
- **Level 2:**
	1. **Swear Anew (2 Power):** The Paladin names any ally their Ward; the Ward gains 1 Guard and the Paladin restores 1 Essence. *Empowered (2 Essence): The Ward gains 2 Guard.*
	2. **Verdict (2 Power):** The Paladin gathers a judgment and strikes no more this turn: at the start of their next, one enemy takes a heavy strike, a tenth harder for every Essence the Paladin then holds. *Empowered (2 Essence): Every enemy.*
	3. **Sworn Shield (Passive):** While the Ward stands, the Paladin's Guard cannot fall below 1.
	4. **Wrath of the Oath (Passive):** When the Ward is harmed, the Paladin's next strike deals half again.
- **Level 3:**
	1. **Sacred Bond (3 Power):** Until the Paladin's next turn, every stack and Condition meant for the Ward goes to the Paladin instead. *Empowered (3 Essence): And lands on the Paladin a level lower.*
	2. **Hammer of Dawn (3 Power):** Strikes one enemy and lays 2 Light. *Empowered (3 Essence): Bursts the Light on it, whatever its count, and the Life goes to the Ward.*
	3. **Unwavering (Passive):** If the Ward falls, the Paladin loses no Essence; their strikes deal double until the fight ends instead.
	4. **Radiant Oath (Passive):** Every round the Ward ends unharmed, the Ward and the Paladin each gain 1 Guard.
- **Level 4:**
	1. **Martyrdom (4 Power):** Until the Paladin's next turn, every blow on any ally lands on the Paladin instead, at half. *Empowered (4 Essence): At a quarter.*
	2. **Day of Judgment (4 Power):** Strikes every enemy, a tenth harder for every Essence the Paladin holds. *Empowered (4 Essence): Also lays 1 Light on each.*
	3. **Oathbound (Passive):** The Paladin swears to two Wards, the two allies with the least Life.
	4. **Avenger (Passive):** When any ally falls, the Paladin's next Action costs no Power and is empowered at no Essence.

**Duelist**
+2 Strength / +2 Dexterity
*Ferocity. System — the Parry. The first blow aimed at the Duelist each round is parried and answered at once. Paths: the Fencer, parries and ripostes (1, 3) / the Blade, single combat against whoever comes at them (2, 4). There is no card for it.*
**Riposte (Starter Passive):** The first single-target blow aimed at the Duelist each round is parried: it lands at half, and the Duelist strikes back at once.
- **Level 1:**
	1. **En Garde (1 Power):** Until the Duelist's next turn, they parry the first two blows, not only the first. *Empowered (1 Essence): Every blow.*
	2. **Lunge (1 Power):** Strikes one enemy, double if its intents name the Duelist. *Empowered (1 Essence): Also wears 1 poise.*
	3. **Sharp Riposte (Passive):** A riposte deals half again.
	4. **Read the Blade (Passive):** The Duelist's strikes on an enemy that struck them since their last turn are critical hits.
- **Level 2:**
	1. **Disarm (2 Power):** Strikes one enemy; the next blow it has declared lands at half. *Empowered (2 Essence): It does not land at all.*
	2. **Flèche (2 Power):** A heavy strike on one enemy; the Duelist parries nothing this round. *Empowered (2 Essence): They still parry.*
	3. **Deflect (Passive):** Every blow the Duelist parries gives them 1 Guard.
	4. **Duel (Passive):** The Duelist's strikes deal half again on the enemy that last struck them.
- **Level 3:**
	1. **Counterstroke (3 Power):** Until the Duelist's next turn, they parry and answer every blow aimed at the allies beside them as well. *Empowered (3 Essence): At every ally.*
	2. **Coup Droit (3 Power):** Strikes one enemy past its Guard, double if the Duelist parried a blow since their last turn. *Empowered (3 Essence): A critical as well.*
	3. **Perfect Parry (Passive):** A parried blow lands at nothing, not at half.
	4. **Tempo (Passive):** Every blow parried gives the Duelist 1 Power on their next turn.
- **Level 4:**
	1. **Impenetrable (4 Power):** Until the Duelist's next turn, they parry every blow on any ally and answer each. *Empowered (4 Essence): Parried blows land at nothing.*
	2. **Reprise (4 Power):** Strikes one enemy once for every blow the Duelist has parried this fight. *Empowered (4 Essence): Each a critical.*
	3. **Untouchable (Passive):** The Duelist parries the first two blows each round.
	4. **Master of Arms (Passive):** Ripostes are critical hits and wear 1 poise.

### Dexterity

**Thief**
+4 Dexterity
*Finesse. System — Pockets. What the Thief lifts (stacks, boons, Power, an item) they carry and use. Paths: the Pickpocket, taking from enemies (1, 3) / Fortune, luck bent their way (2, 4). From the cards: Furto (Lift), Fortuna (Fortune's Favour, the Fortune path).*
**Sticky Fingers (Starter Passive):** Every critical hit the Thief lands lifts something from the target: a boon it wears, at its level, or with none, Sora.
- **Level 1:**
	1. **Pilfer (1 Power):** A light hit that takes every stack the target carries into the Thief's pockets; their next Action lays them on whoever it lands on. *Empowered (1 Essence): The target keeps its stacks; the Thief pockets a copy.*
	2. **Loaded Dice (1 Power):** The Thief's next strike this turn is a critical. *Empowered (1 Essence): Their next two.*
	3. **Deep Pockets (Passive):** Pocketed stacks are kept from turn to turn until laid, up to 6.
	4. **Lucky (Passive):** The Thief's critical chance is doubled.
- **Level 2:**
	1. **Snatch (2 Power):** Takes 2 Power from one enemy's next turn and gives them to the Thief at once. *Empowered (2 Essence): 3.*
	2. **Fortune's Favour (2 Power):** The next two critical rolls on the field go the party's way: an ally's strike lands as one, an enemy's does not. *Empowered (2 Essence): The next three.*
	3. **Pickpocket (Passive):** The Thief's first strike each fight lifts something from the target, as a critical would.
	4. **Charmed (Passive):** Enemy critical hits never land on the Thief.
- **Level 3:**
	1. **Purloin (3 Power):** Takes every boon one enemy wears, at its level, onto the Thief. *Empowered (3 Essence): Onto every ally.*
	2. **Gamble (3 Power):** Strikes one enemy: a critical deals triple, and anything less gives the Thief 1 Power back. *Empowered (3 Essence): It is a critical.*
	3. **Rummage (Passive):** Once a fight, a critical hit on a Nightmare lifts an item from it into the bag.
	4. **Streak (Passive):** Every critical the Thief lands doubles their critical chance again, until a strike is not one.
- **Level 4:**
	1. **Grand Heist (4 Power):** Takes every stack and every boon from every enemy, and 1 Power from each one's next turn, into the Thief's pockets. *Empowered (4 Essence): And lays every stack taken on one enemy at once.*
	2. **All In (4 Power):** Every strike the party lands until the Thief's next turn is a critical. *Empowered (4 Essence): Until the end of the next round.*
	3. **Master Thief (Passive):** Pocketed stacks land doubled.
	4. **Fortune's Child (Passive):** The Thief's strikes are always critical hits.

**Assassin**
+3 Dexterity / +1 Strength
*Finesse. System — Unseen. The Assassin starts every fight where no intent can name them, strikes from there, and gets back there. Paths: the Shadow, being Unseen (1, 3) / Lethality, criticals that chain and kill (2, 4). From the cards: Letalidade (Lethality), Rubrica (Eviscerate's Poison), Máscara (Mask).*
**Unseen (Starter Passive):** The Assassin starts every fight Unseen: no enemy intent can name them. Acting reveals them; a blow struck from Unseen is a critical that deals double; putting an enemy down hides them again.
- **Level 1:**
	1. **Mask (1 Power):** The Assassin becomes Unseen at the end of this turn. *Empowered (1 Essence): At once.*
	2. **Eviscerate (1 Power):** A strike that deals half again for every harmful Condition the target wears. *Empowered (1 Essence): Also lays 1 Poison.*
	3. **Lurk (Passive):** An Assassin who ends a turn without striking becomes Unseen.
	4. **Lethality (Passive):** After a critical hit, the Assassin strikes the same enemy once more, free; that strike may chain again.
- **Level 2:**
	1. **Ambush (2 Power):** Strikes one enemy; from Unseen, a heavy strike past its Guard. *Empowered (2 Essence): The Assassin stays Unseen.*
	2. **Garrote (2 Power):** Strikes one enemy; it starts its next turn with 2 Power less. *Empowered (2 Essence): And loses the empowered forms of its declared turn.*
	3. **Smoke and Mirrors (Passive):** While Unseen, the Assassin's Actions that strike no one cost 1 less Power.
	4. **Opportunist (Passive):** Strikes on a Broken enemy are critical hits.
- **Level 3:**
	1. **Blade in the Dark (3 Power):** From Unseen, a critical on every enemy; otherwise, a strike on one. *Empowered (3 Essence): The Assassin is still Unseen after it.*
	2. **Cull (3 Power):** Strikes one enemy; one under a third of its Life falls outright. *Empowered (3 Essence): Under half.*
	3. **Unseen Hand (Passive):** While Unseen, the Assassin is untouched by elements and Conditions laid on the whole party.
	4. **Killing Rhythm (Passive):** Every enemy the Assassin puts down gives back the Power of the Action that did it.
- **Level 4:**
	1. **Phantom (4 Power):** The Assassin is Unseen until the end of their next turn, and striking does not reveal them. *Empowered (4 Essence): Until the end of the round after.*
	2. **Assassinate (4 Power):** A heavy strike on one enemy, a sure critical, double from Unseen; if it falls, the Assassin is Unseen again. *Empowered (4 Essence): Past its Guard.*
	3. **Shadow Mastery (Passive):** The first strike each turn does not reveal the Assassin.
	4. **Vital Points (Passive):** The Assassin's critical hits deal double.

**Sentinel**
+3 Dexterity / +1 Intellect
*Finesse. System — Overwatch. Power the Sentinel does not spend becomes shots held, loosed at the next enemy to act against an ally before its Action lands. Paths: Overwatch, held shots (1, 3) / the Marksman, aimed shots (2, 4). From the cards: Oportunidade (Sentry Line), Preparo (Aim), Vigilância (Eagle Eye).*
**Overwatch (Starter Passive):** Power the Sentinel has left when their turn ends is not lost: each point is a shot held, loosed at the next enemy to act against an ally, before its Action lands.
- **Level 1:**
	1. **Pin (1 Power):** A shot at one enemy; it acts last in the next round. *Empowered (1 Essence): Every held shot this round is aimed at it, for double.*
	2. **Aim (1 Power):** The Sentinel takes aim at one enemy: their next shot at it, next turn, deals double, past its Guard. *Empowered (1 Essence): And the Power comes back when it lands.*
	3. **Vigilant (Passive):** Held shots deal half again.
	4. **Deadeye (Passive):** Aimed shots are critical hits.
- **Level 2:**
	1. **Watchful Eye (2 Power):** The Sentinel holds 2 shots without keeping Power for them. *Empowered (2 Essence): 3.*
	2. **Piercing Shot (2 Power):** A shot through one enemy and the enemy beside it, past both their Guards. *Empowered (2 Essence): Also lays 1 Bolt on each.*
	3. **Interception (Passive):** A held shot takes a quarter off the Action it answers.
	4. **Spotter (Passive):** The enemy the Sentinel aims at takes a quarter more from the whole party.
- **Level 3:**
	1. **Sentry Line (3 Power):** Until the Sentinel's next turn, every enemy Action against an ally draws a shot, held or not. *Empowered (3 Essence): Each shot deals double.*
	2. **Volley (3 Power):** A shot at every enemy. *Empowered (3 Essence): Also lays 1 Bolt on each.*
	3. **Unblinking (Passive):** Held shots are kept from turn to turn until loosed, up to 4.
	4. **Long Breath (Passive):** Aim holds until the shot is taken, across turns, and can be held on two enemies.
- **Level 4:**
	1. **Killzone (4 Power):** Every Power the Sentinel still holds after this becomes two held shots. *Empowered (4 Essence): Three.*
	2. **Headshot (4 Power):** A heavy shot on one enemy, past its Guard, a sure critical; double if aimed. *Empowered (4 Essence): Also wears 3 poise.*
	3. **Eagle Eye (Passive):** While the Sentinel has not been struck this fight, their shots deal half again.
	4. **One Shot (Passive):** A shot that Breaks an aimed enemy or puts it down gives back its Power.

**Hunter**
+3 Dexterity / +1 Psyche
*Finesse. System — the Companion, as built: an animal of the Hunter's own bites every enemy they land an Action on. Paths: the Beastmaster, the companion (1, 3) / the Trapper, snares that spring when an enemy acts (2, 4). Marks stay Elinor's: the card's Marca is left out on purpose. From the cards: Companheiro (The Pack), Território (Lay of the Land).*
**Companion (Starter Passive):** An animal of the Hunter's own fights at their side. It takes no turns and is never a target; after every Action the Hunter lands on one enemy, it bites that enemy (a light hit, by the Hunter's Dexterity).
- **Level 1:**
	1. **Sic (1 Power):** Sets the companion on one enemy until it falls: it bites at the start of each of the Hunter's turns, and that enemy deals a quarter less to anyone but the Hunter. *Empowered (1 Essence): Every bite lays 1 Blood.*
	2. **Snare (1 Power):** Sets a trap on one enemy: the next time it acts, it is caught, taking a light hit and 1 Bramble. *Empowered (1 Essence): 2 Bramble.*
	3. **Pack Bond (Passive):** The companion's bites deal half again.
	4. **Fieldcraft (Passive):** A trap the Hunter set wears 1 poise when it springs.
- **Level 2:**
	1. **Maul (2 Power):** The companion leaps at one enemy: two bites. *Empowered (2 Essence): Each wears 1 poise.*
	2. **Pitfall (2 Power):** Sets a trap on one enemy and on the enemies beside it. *Empowered (2 Essence): Each springs twice.*
	3. **Guardian Beast (Passive):** The companion bites any enemy that strikes the Hunter.
	4. **Lay of the Land (Passive):** In the first round of every fight, every enemy starts with a trap set on it.
- **Level 3:**
	1. **Pack Tactics (3 Power):** Until the Hunter's next turn, the companion bites after every ally's Action on one enemy, not only the Hunter's. *Empowered (3 Essence): Each bite wears 1 poise.*
	2. **Barbed Snare (3 Power):** Sets a trap on one enemy that springs every time it acts, until it falls. *Empowered (3 Essence): 2 Bramble each time.*
	3. **Feral (Passive):** Bites on an enemy under half its Life deal double.
	4. **Snare Expert (Passive):** Traps lay 1 Bramble more when they spring.
- **Level 4:**
	1. **The Pack (4 Power):** Two more beasts join the companion until the fight ends: every bite comes three times. *Empowered (4 Essence): Every bite lays 1 Blood.*
	2. **Deadfall (4 Power):** Springs every trap on the field at once, each as a heavy strike. *Empowered (4 Essence): And sets them again.*
	3. **Alpha (Passive):** The companion's bites on the enemy it is set on are critical hits.
	4. **Patient Hunter (Passive):** Every 2 Power the Hunter leaves unspent set a trap on the enemy with the most Life.

**Trickster**
+2 Dexterity / +2 Intellect
*Finesse. System — the Decoy. A false ally stands beside the Trickster, the enemies aim at it, and it bursts on whoever strikes it. Paths: the Illusionist, decoys (1, 3) / the Turncoat, the enemies' own Actions turned on their own side (2, 4). There is no card for it.*
**Decoy (Starter Passive):** The Trickster starts every fight with a decoy standing beside them in the line: enemies name it as they would an ally, and the first Action to land on it bursts it, laying 2 Dark on whoever struck.
- **Level 1:**
	1. **Mirror Image (1 Power):** Sets a new decoy beside the Trickster, two at most. *Empowered (1 Essence): Beside another ally.*
	2. **Turncoat (1 Power):** The next single-target Action one enemy has declared is aimed at the enemy beside it instead. *Empowered (1 Essence): Its whole turn.*
	3. **Lingering Illusion (Passive):** A decoy takes two Actions before it bursts.
	4. **Confusion (Passive):** Blows an enemy deals its own side are critical hits.
- **Level 2:**
	1. **Phantasm (2 Power):** Sets a decoy beside every ally. *Empowered (2 Essence): Each bursts for 3 Dark.*
	2. **Puppet Strings (2 Power):** One enemy acts at once, out of turn, its first declared Action aimed at the enemy with the most Life. *Empowered (2 Essence): Its two first.*
	3. **Volatile Decoys (Passive):** A decoy bursts its Dark on every enemy, not only the one that struck it.
	4. **Gaslight (Passive):** An enemy turned on its own side starts its next turn with 1 Power less.
- **Level 3:**
	1. **Hall of Mirrors (3 Power):** Until the Trickster's next turn, every enemy Action naming an ally lands on a decoy instead while any stands. *Empowered (3 Essence): And sets one first.*
	2. **Mutiny (3 Power):** Every enemy's first declared single-target Action is aimed at another enemy. *Empowered (3 Essence): Every one of their Actions.*
	3. **Doppelganger (Passive):** The enemy that bursts a decoy also takes a light hit from the Trickster.
	4. **Disarray (Passive):** An enemy struck by its own side loses 1 poise.
- **Level 4:**
	1. **Grand Illusion (4 Power):** Until the Trickster's next turn, every ally stands behind a decoy of their own, and every enemy Action naming an ally lands on it. *Empowered (4 Essence): The decoys burst for double.*
	2. **Coup (4 Power):** One enemy fights for the party until the end of its next turn: its turn is taken against its own side. *Empowered (4 Essence): Its next two turns.*
	3. **Master of Illusion (Passive):** The Trickster starts every fight with a decoy beside every ally.
	4. **Mayhem (Passive):** Whenever an enemy's Action lands on its own side, the Trickster gains 1 Power.
### Intellect

**Mage**
+4 Intellect
*Magic. System — Attunement. Elements are rare everywhere else; the Mage is where they are common, laid more, shaped and turned. The Wizard bursts what is there; the Mage puts it there. Paths: Divergence, elements cast out (1, 3) / Convergence, elements drawn together and enemy magic turned back (2, 4). From the cards: Divergência (Divergence), Convergência (Convergence).*
**Attunement (Starter Passive):** Every element the Mage lays lands with one stack more.
- **Level 1:**
	1. **Chromatic Ray (1 Power):** Lays 1 stack of one of the Mage's affinities on one enemy. *Empowered (1 Essence): On two enemies.*
	2. **Refract (1 Power):** Turns every stack of one element on an enemy into one of the Mage's affinities. *Empowered (1 Essence): Into the element it is weak to.*
	3. **Prismatic Mind (Passive):** The Mage's Spell lays both their affinities, not one.
	4. **Drawn Together (Passive):** The Mage's strikes deal half again on an enemy carrying both their affinities.
- **Level 2:**
	1. **Divergence (2 Power):** Spends all the Mage's remaining Power: lays 1 stack of one affinity on one enemy for each Power spent. *Empowered (2 Essence): On every enemy.*
	2. **Convergence (2 Power):** The next element an enemy would lay on the party this round lands on that enemy instead. *Empowered (2 Essence): Every element it lays this round.*
	3. **Arcane Surge (Passive):** The Mage's first element each turn lands with 2 stacks more, not 1.
	4. **Absorb (Passive):** When an enemy bursts an element on the Mage, the Mage starts their next turn with 1 more Power.
- **Level 3:**
	1. **Elemental Storm (3 Power):** Lays 1 of each of the Mage's affinities on every enemy. *Empowered (3 Essence): 2 of each.*
	2. **Unmake (3 Power):** Takes every stack off one enemy and lays them on another. *Empowered (3 Essence): On every other enemy.*
	3. **Elemental Mastery (Passive):** No enemy resists the Mage's elements.
	4. **Reflective Ward (Passive):** Once a round, the elements an enemy lays on the Mage are laid back on it.
- **Level 4:**
	1. **Prismatic Cascade (4 Power):** Lays 3 of one affinity on every enemy, bursting it on every one that carried any. *Empowered (4 Essence): Of both affinities.*
	2. **Grand Convergence (4 Power):** Draws every stack off every enemy onto one, and bursts every element there in one chain. *Empowered (4 Essence): Every link deals double the one before.*
	3. **Archmage (Passive):** Attunement lays 2 stacks more, not 1.
	4. **Mana Well (Passive):** Every burst on an enemy, whoever sets it off, gives the Mage 1 Power on their next turn.

**Arcanist**
+3 Intellect / +1 Strength
*Magic. System — Inscribe. Any Action may be written down instead of cast, to go off next turn, stronger. Paths: the Scribe, glyphs and inscriptions (1, 3) / the Riftwarden, a ward made of unspent Power and the rift that moves the turn (2, 4). From the cards: Barreira (Arcane Barrier and the Ward), Fissura (Rift), Centelha (Spark Field).*
**Inscribe (Starter Passive):** Any Action may be inscribed instead of cast (hold its key): it costs the same and goes off at the start of the Arcanist's next turn, half again as strong.
- **Level 1:**
	1. **Glyph (1 Power):** Writes a glyph on one enemy: the next Action it takes costs it a light hit for every Power that Action costs. *Empowered (1 Essence): And that Action lands at half.*
	2. **Ward (1 Power):** Until the Arcanist's next turn, every Power they leave unspent stands as a barrier of Guard on them. *Empowered (1 Essence): On the ally of their choosing instead.*
	3. **Deep Ink (Passive):** Inscribed Actions cost 1 less Power.
	4. **Arcane Barrier (Passive):** While the Arcanist holds any Power, blows from afar on them lose half.
- **Level 2:**
	1. **Rune (2 Power):** Writes a rune on one enemy that goes off at the start of the Arcanist's next turn: a heavy strike, and every element it carries bursts with it, whatever the count. *Empowered (2 Essence): On every enemy.*
	2. **Rift (2 Power):** One ally acts right after the Arcanist, out of turn. *Empowered (2 Essence): And their first Action costs 1 less Power.*
	3. **Patient Script (Passive):** Inscribed Actions also lay 1 stack of an affinity.
	4. **Spellshield (Passive):** The Arcanist's Ward covers the allies beside them as well.
- **Level 3:**
	1. **Codex (3 Power):** The Arcanist's next two Actions this turn are inscribed for no Power; they go off next turn at plain strength. *Empowered (3 Essence): At half again.*
	2. **Spark Field (3 Power):** Turns the enemies' ground to one of the Arcanist's affinities: at the end of each round, every enemy gains 1 stack of it, for 3 rounds. *Empowered (3 Essence): 2 stacks.*
	3. **Scribe's Patience (Passive):** Inscribed Actions go off empowered, at no Essence.
	4. **Displacement (Passive):** Once a fight, the first blow that would put the Arcanist down passes through them.
- **Level 4:**
	1. **Sigil of Ruin (4 Power):** Until the Arcanist's next turn, every Action an enemy takes costs it a strike for every Power. *Empowered (4 Essence): And every one costs it twice the Power.*
	2. **Sanctum (4 Power):** Until the Arcanist's next turn, every Power they hold stands as a barrier of Guard on every ally. *Empowered (4 Essence): And blows from afar on the party land on their senders.*
	3. **Master Scribe (Passive):** Inscribed Actions go off double, not half again.
	4. **Unbroken Ward (Passive):** Each barrier the Arcanist's Ward makes takes a whole blow.

**Alchemist**
+3 Intellect / +1 Dexterity
*Magic. System — the Field Kit. Brews of their own each fight, the bag worked harder, and stacks turned into what hurts most. Paths: the Brewer, brews and items (1, 3) / the Transmuter, turning stacks and the enemy itself (2, 4). From the cards: Elixir (Quick Brew), Alteração (Polymorph); Pesquisa was unwritten.*
**Field Kit (Starter Passive):** Starts every fight with two brews of their own, not taken from the bag, chosen at a Rest; and whatever the Alchemist uses from the bag works half again as well.
- **Level 1:**
	1. **Quick Brew (1 Power):** Brews a potion of Life into the bag. *Empowered (1 Essence): An elixir instead.*
	2. **Transmute (1 Power):** Turns every stack one enemy carries into the element it is weak to, or into one of the Alchemist's affinities when it has none. *Empowered (1 Essence): And adds 1.*
	3. **Potency (Passive):** Items the Alchemist uses cost 1 less Power.
	4. **Volatile Compounds (Passive):** Every stack the Alchemist turns into another lands with one more.
- **Level 2:**
	1. **Splash (2 Power):** Uses one potion or elixir from the bag on every ally at once. *Empowered (2 Essence): It works half again as well.*
	2. **Corrode (2 Power):** Lays 2 Poison on one enemy and eats 1 barrier of its Guard. *Empowered (2 Essence): 3 Poison.*
	3. **Distiller (Passive):** The Field Kit holds three brews, not two.
	4. **Catalytic (Passive):** A burst on an enemy the Alchemist transmuted counts one stack more.
- **Level 3:**
	1. **Elixir of Might (3 Power):** One ally's every attribute is 2 higher until the fight ends, as an elixir's boost. *Empowered (3 Essence): Every ally's, 1 higher.*
	2. **Polymorph (3 Power):** Turns one enemy into something harmless until the end of its next turn: it loses its declared Actions and takes half again from blows. A boss cannot be turned. *Empowered (3 Essence): Two turns.*
	3. **Bottomless Flask (Passive):** Once a fight, an item the Alchemist uses is not spent.
	4. **Reagents (Passive):** Every burst on an enemy the Alchemist transmuted puts a brew in the kit.
- **Level 4:**
	1. **Magnum Opus (4 Power):** Brews the great elixir: one ally's Life, Guard and Essence are made whole, as at a Rest. *Empowered (4 Essence): And a second goes into the bag.*
	2. **Transmogrify (4 Power):** Turns every stack on every enemy into the element each is weak to, and adds 1. *Empowered (4 Essence): And bursts them.*
	3. **Grand Alchemist (Passive):** Items the Alchemist uses work twice.
	4. **Philosopher's Stone (Passive):** Every stack the Alchemist lays is of the element the target is weak to.

**Enchanter**
+3 Intellect / +1 Psyche
*Magic. System — Lend. The Enchanter's Essence is the party's: their allies' Actions come out empowered on it, and their gear grows stronger under it. Paths: the Imbuer, empowering allies (1, 3) / the Runesmith, Enchantments that sit on an ally for the fight (2, 4). There is no card for it.*
**Lend (Starter Passive):** An ally with no Essence left pays for an empowered form out of the Enchanter's instead, while the Enchanter stands.
- **Level 1:**
	1. **Imbue (1 Power):** One ally's next Action is taken in its empowered form, at no Essence. *Empowered (1 Essence): And costs 1 less Power.*
	2. **Enchant Weapon (1 Power):** An Enchantment on one ally for the fight: their strikes deal a quarter more. An ally holds one Enchantment at a time. *Empowered (1 Essence): Half again.*
	3. **Generous (Passive):** Essence the Enchanter lends costs them 1 less, at least 1.
	4. **Attuned Gear (Passive):** Every Enchantment also gives its ally 1 Guard as it is laid.
- **Level 2:**
	1. **Channel (2 Power):** Gives 2 of the Enchanter's Essence to one ally. *Empowered (2 Essence): 3, and their next empowered form costs 1 less.*
	2. **Enchant Armour (2 Power):** An Enchantment on one ally for the fight: each of their barriers takes a whole blow. *Empowered (2 Essence): And they gain 1 Guard.*
	3. **Flowing Will (Passive):** Every empowered form an ally takes restores 1 Essence to the Enchanter.
	4. **Twin Enchantments (Passive):** An ally may hold two Enchantments.
- **Level 3:**
	1. **Grand Imbue (3 Power):** Every ally's next Action is empowered, at no Essence. *Empowered (3 Essence): And costs 1 less Power.*
	2. **Enchant Ring (3 Power):** An Enchantment on one ally for the fight: their rings count a tier higher. *Empowered (3 Essence): Two tiers.*
	3. **Amplified Imbue (Passive):** An Action the Enchanter imbued is half again as strong.
	4. **Spellbound Gear (Passive):** Enchantments last past the fight, until the next Rest.
- **Level 4:**
	1. **Apotheosis (4 Power):** Until the end of the next round, every ally's Actions are empowered, at no Essence. *Empowered (4 Essence): And cost 1 less Power.*
	2. **Runeforged (4 Power):** Every ally holds every Enchantment the Enchanter knows, for the fight. *Empowered (4 Essence): Past the fight, until the next Rest.*
	3. **Boundless Will (Passive):** Once a turn, lending costs the Enchanter nothing.
	4. **Artificer (Passive):** Every Enchantment on an ally also counts their rings a tier higher.

**Summoner**
+2 Intellect / +2 Psyche
*Magic. System — the Summon, as built: a creature of the Summoner's own stands as a fifth in the line, with turns and Actions of its own. Paths: the Binder, the creature grown stronger and given more (1, 3) / the Bond, Summoner and creature sharing what they are (2, 4). There is no card for it.*
**Summon (Starter Passive):** Calls a creature of their own to stand as a fifth in the line. It takes its own turns with Actions of its own; its Life and attributes are a share of the Summoner's (half, growing with level), and it wears nothing the party gives it. If it falls it is gone until called again.
- **Level 1:**
	1. **Call (1 Power):** Calls the creature back at half its Life if it is gone; if it stands, it acts at once, out of turn. *Empowered (1 Essence): At its whole Life, or twice.*
	2. **Soul Link (1 Power):** Until the Summoner's next turn, blows on the Summoner land on the creature instead. *Empowered (1 Essence): At half.*
	3. **Greater Bond (Passive):** The creature has half again its Life.
	4. **Shared Strength (Passive):** Every boon the Summoner gains, the creature gains too.
- **Level 2:**
	1. **Command (2 Power):** The creature's next Action happens twice. *Empowered (2 Essence): Three times.*
	2. **Sacrifice (2 Power):** Dismisses the creature: the Summoner gains 3 Power now, and every ally 1 Guard. *Empowered (2 Essence): It comes back at the start of the next round, at half its Life.*
	3. **Third Action (Passive):** The creature learns a third Action of its own.
	4. **Kinship (Passive):** When the creature falls, the Summoner restores a quarter of their Life.
- **Level 3:**
	1. **Evolve (3 Power):** The creature takes its greater form until the fight ends: its Life made whole, its Actions half again as strong. *Empowered (3 Essence): And its Life is doubled.*
	2. **Merge (3 Power):** Summoner and creature are one until the Summoner's next turn: the Summoner takes the creature's Actions with their own, and blows land on the creature's Life first. *Empowered (3 Essence): Until the end of the next round.*
	3. **Right Hand (Passive):** The creature acts right after the Summoner in every round.
	4. **Life Bond (Passive):** Every blow on the Summoner or the creature is split evenly between them.
- **Level 4:**
	1. **Second Summon (4 Power):** Calls a second creature of the same kind, at half its Life, until the fight ends. *Empowered (4 Essence): At its whole Life.*
	2. **Final Gift (4 Power):** The creature is spent: its remaining Life is dealt as damage, divided equally among the enemies. *Empowered (4 Essence): It returns at the start of the next round at half its Life.*
	3. **Eternal Bond (Passive):** While gone, the creature returns at a quarter of its Life at the start of every round.
	4. **Soul Bound (Passive):** When the Summoner would fall, the creature falls in their place, if it stands.

### Psyche

**Oracle**
+4 Psyche
*Divinity. System — Foresight, as built: the party sees how hard every declared Action will land. The Oracle knows the turn ahead and bends it. Paths: the Seer, answering what is foretold (1, 3) / the Weaver, unwriting it (2, 4). From the cards: Desígnio (Premonition), Reversão (Reversal); Presságio was unwritten.*
**Foresight (Starter Passive):** The party sees how hard each enemy's declared Actions will land.
- **Level 1:**
	1. **Forewarn (1 Power):** Every ally an enemy intent names gains 1 Guard. *Empowered (1 Essence): 2.*
	2. **Avert (1 Power):** The first Action one enemy has declared lands at half and cannot be empowered. *Empowered (1 Essence): It does not happen.*
	3. **Premonition (Passive):** The first enemy Action each round lands a quarter lighter.
	4. **Twist of Fate (Passive):** Every time an Action of the Oracle's changes an enemy's declared turn, the Oracle restores 1 Essence.
- **Level 2:**
	1. **Prophecy (2 Power):** One ally acts first in the next round and starts it with 1 more Power. *Empowered (2 Essence): The whole party acts first.*
	2. **Unwrite (2 Power):** The last Action one enemy has declared does not happen. *Empowered (2 Essence): Its last two.*
	3. **Augury (Passive):** The party acts first in the first round of every fight.
	4. **Doom (Passive):** An enemy whose Action the Oracle struck out loses 1 Essence.
- **Level 3:**
	1. **Sanctuary of Fate (3 Power):** Until the Oracle's next turn, the first enemy Action naming each ally lands at nothing. *Empowered (3 Essence): The first two.*
	2. **Reversal (3 Power):** One enemy's whole declared turn does not happen. *Empowered (3 Essence): And it loses 2 Essence.*
	3. **Forearmed (Passive):** An ally an enemy intent names deals half again to that enemy until it acts.
	4. **Paradox (Passive):** Every Action the Oracle strikes out gives them 1 Power on their next turn.
- **Level 4:**
	1. **Fate Sealed (4 Power):** Every ally acts before every enemy next round, and starts it with 1 more Power. *Empowered (4 Essence): 2 more.*
	2. **Rewrite (4 Power):** Every enemy's first declared Action does not happen. *Empowered (4 Essence): Their whole turns.*
	3. **Omniscience (Passive):** Enemies cannot empower an Action the Oracle has seen declared.
	4. **Fate's Reward (Passive):** Every Action the Oracle strikes out gives 1 Power to the ally it named.

**Warlock**
+3 Psyche / +1 Strength
*Divinity. System — the Hex and the Pact. The Warlock binds one enemy, whose harms do not fade, and drinks the Essence of every enemy they strike, as their patron demands. Paths: the Hexer, the bond (1, 3) / the Pact, Essence taken (2, 4). From the cards: Contrato (Contract, and the patron's possession in Patron's Hand), Horror (Horror); Malícia is left for a ring.*
**Hexbound (Starter Passive):** At the start of a fight the Warlock binds the enemy with the most Life: harmful Conditions on the bound enemy lose no level while the Warlock stands. The bond passes on when it falls.
- **Level 1:**
	1. **Curse (1 Power):** Lays 1 Dark and moves the bond to the target. *Empowered (1 Essence): Every harmful Condition the bound enemy wears gains a level.*
	2. **Drain Will (1 Power):** A light hit that takes 1 Essence from one enemy for the Warlock. *Empowered (1 Essence): 2.*
	3. **Malediction (Passive):** The bound enemy wears every harmful Condition a level higher.
	4. **Contract (Passive):** Every blow the Warlock lands takes 1 Essence from the target; an enemy whose Essence the Warlock empties takes a heavy strike.
- **Level 2:**
	1. **Blight (2 Power):** The bound enemy gains Miasma 2 and Night 2. *Empowered (2 Essence): 3 each.*
	2. **Horror (2 Power):** A light hit on every enemy, and each loses 1 Essence; one with none left starts its next turn with 1 Power less. *Empowered (2 Essence): 2 Essence each.*
	3. **Spreading Curse (Passive):** When the bound enemy falls, its harmful Conditions pass with the bond, at their levels.
	4. **Patron's Due (Passive):** Essence the Warlock takes past their whole is kept as Power for their next turn.
- **Level 3:**
	1. **Torment (3 Power):** Every harmful Condition on the bound enemy acts at once, as at the start of its turn. *Empowered (3 Essence): Twice.*
	2. **Soul Siphon (3 Power):** Takes 2 Essence from every enemy for the Warlock. *Empowered (3 Essence): 3.*
	3. **Twin Hex (Passive):** The bond holds two enemies.
	4. **Patron's Hand (Passive):** While the Warlock has no Essence, the patron acts through them: their strikes deal double, and they pay for empowered forms in Life.
- **Level 4:**
	1. **Damnation (4 Power):** Binds every enemy until the Warlock's next turn, and each gains Night 2. *Empowered (4 Essence): And every harmful Condition on them gains a level.*
	2. **Soul Harvest (4 Power):** Strikes every enemy, double on any with no Essence left. *Empowered (4 Essence): Any of those under a quarter of its Life falls outright.*
	3. **Arch-hex (Passive):** Harmful Conditions on the bound enemy gain a level at the end of each of its turns, instead of losing one.
	4. **Pact Fulfilled (Passive):** Every enemy that falls with no Essence left restores 2 Essence to the Warlock.

**Monk**
+3 Psyche / +1 Dexterity
*Divinity. System — Stillness. Power the Monk does not spend becomes Essence, and the Monk's blows go through Guard and unbalance. Paths: Stillness, calm turned into Essence (1, 3) / the Open Palm, blows that take the enemy's footing (2, 4). From the cards: Carma (Karma, which was unwritten there), Palma (Repulse), Equilíbrio (Serenity).*
**Stillness (Starter Passive):** Power the Monk has left when their turn ends is not lost: every 2 points restore 1 Essence.
- **Level 1:**
	1. **Centre (1 Power):** The Monk throws off one harmful Condition. *Empowered (1 Essence): Every one.*
	2. **Open Palm (1 Power):** A blow past Guard that leaves Fracture 1. *Empowered (1 Essence): Fracture 2.*
	3. **Inner Peace (Passive):** Stillness turns every point of unspent Power into an Essence, not every two.
	4. **Karma (Passive):** Every enemy Action that names the Monk restores 1 Essence to them when it lands.
- **Level 2:**
	1. **Serenity (2 Power):** Until the Monk's next turn, harmful stacks and Conditions do not land on them. *Empowered (2 Essence): Nor on the allies beside them.*
	2. **Repulse (2 Power):** A blow past Guard on one enemy and the enemies beside it, each losing 1 poise; the Monk restores 1 Essence for each one it Breaks. *Empowered (2 Essence): 2 poise each.*
	3. **Discipline (Passive):** The first empowered form each turn costs the Monk 1 less Essence.
	4. **Pressure Points (Passive):** The Monk's blows past Guard wear 1 poise.
- **Level 3:**
	1. **Still Mountain (3 Power):** Ends the Monk's turn: until their next, every blow on them loses half, and every one that lands restores 1 Essence. *Empowered (3 Essence): And their Stillness counts double.*
	2. **Hundred Palms (3 Power):** Three blows past Guard on one enemy, each leaving Fracture 1, the levels adding up. *Empowered (3 Essence): Five.*
	3. **Balance of Body (Passive):** The Monk loses no Power to Fracture and no Essence to Night.
	4. **Stagger (Passive):** An enemy wearing Fracture the Monk laid takes half again from the Monk's blows.
- **Level 4:**
	1. **Enlightenment (4 Power):** Every Power the Monk still holds after paying for it restores 1 Essence to every ally. *Empowered (4 Essence): 2.*
	2. **Quivering Palm (4 Power):** A blow past Guard on one enemy; at the end of its next turn, it takes the blow again, doubled. *Empowered (4 Essence): And a Nightmare loses all its poise when it does.*
	3. **Perfect Stillness (Passive):** Power the Monk leaves unspent is also kept into their next turn, as well as turned into Essence.
	4. **Unbalanced (Passive):** An enemy wearing Fracture the Monk laid deals a quarter less.

**Bard**
+3 Psyche / +1 Intellect
*Divinity. System — the Refrain and the two masks. The Bard's last Action sings again next turn for nothing, and each song is Comedy or Tragedy. Stanzas, Inspired and the finale are Idris's own, so the Bard keeps away from them; the masks do echo his two endings, Comedic Resolution and Tragic Revenge. Paths: Comedy, lifting the party (1, 3) / Tragedy, grief on the enemies (2, 4). From the cards: Fábula (the masks), Coringa (Jester's Gambit); Inspiração is left to Idris.*
**Refrain (Starter Passive):** The last Action the Bard took on their turn is sung again at the start of their next, at half strength, for nothing.
- **Level 1:**
	1. **Comedy (1 Power):** Every ally regains a little Life. *Empowered (1 Essence): And the enemy with the most Life laughs: its first declared Action does not happen.*
	2. **Tragedy (1 Power):** A light hit on every enemy. *Empowered (1 Essence): Also lays 1 Dark on each.*
	3. **Encore (Passive):** The Refrain is sung at full strength, not half.
	4. **Pathos (Passive):** The Bard's songs that strike deal half again to an enemy under half its Life.
- **Level 2:**
	1. **Ballad (2 Power):** Every ally starts their next turn with 1 more Power. *Empowered (2 Essence): 2 more.*
	2. **Dirge (2 Power):** Every enemy starts its next turn with 1 Power less. *Empowered (2 Essence): 2 less.*
	3. **Second Verse (Passive):** The Refrain sings the Bard's last two Actions, not one.
	4. **Tragic Flaw (Passive):** Every enemy the Bard's Tragedy struck takes a quarter more from the party until its next turn.
- **Level 3:**
	1. **Jester's Gambit (3 Power):** Every ally loses every harmful Condition. *Empowered (3 Essence): And every enemy starts its next turn with 1 Power less.*
	2. **Lacrimosa (3 Power):** Strikes every enemy; each under half its Life also gains Night 2. *Empowered (3 Essence): Night 3.*
	3. **Applause (Passive):** Every enemy put down while the Bard stands restores 1 Essence to the ally who did it.
	4. **Mourning (Passive):** When an ally falls, every enemy takes a light hit and the Bard gains 2 Power.
- **Level 4:**
	1. **Ode (4 Power):** Every ally's Power is made whole, and each gains 1 Guard. *Empowered (4 Essence): And Confluence 1.*
	2. **Swan Song (4 Power):** A heavy strike on every enemy; the Bard cannot act on their next turn. *Empowered (4 Essence): They can.*
	3. **Virtuoso (Passive):** The Refrain sings an Action in its empowered form, if it was taken so, at no Essence.
	4. **Final Act (Passive):** Once a fight, when the Bard would fall, their last Action happens again first, empowered and at no cost.

**Druid**
+2 Psyche / +2 Strength
*Divinity. System — Wild Shape, as built: a beast's shape of the Druid's own. Paths: the Shapeshifter, the beast (1, 3) / the Grove, what grows round the Druid in their own shape (2, 4). From the cards: Autoridade (Thornwall and the Grove path), Mutação (Mutation); Elo belongs to the world, not the fight.*
**Wild Shape (Starter Passive):** Has a beast's shape of their own. Shifted, their Class Actions give way to the beast's two, Strength stands in for Psyche, their barriers take half again as much off a blow, and they cannot use Items.
- **Level 1:**
	1. **Shift (1 Power):** Changes shape, either way, restoring a tenth of their Life. *Empowered (1 Essence): And throws off every harmful Condition.*
	2. **Thornwall (1 Power):** One ally gains 1 Guard; a blow that spends it lays 1 Bramble on whoever struck. *Empowered (1 Essence): The allies beside the Druid too.*
	3. **Mutation (Passive):** Taking the beast's shape gives the Druid a fifth of their whole Life above it; the shape falls away when that is gone.
	4. **Lifebloom (Passive):** At the start of each of the Druid's turns in their own shape, the ally with the least Life regains a little.
- **Level 2:**
	1. **Savage Maul (2 Power):** In the beast's shape: a heavy strike on one enemy that wears 1 poise. *Empowered (2 Essence): Also lays 1 Blood.*
	2. **Entangle (2 Power):** Lays 2 Bramble on one enemy. *Empowered (2 Essence): 3.*
	3. **Primal (Passive):** In the beast's shape, the Druid's strikes deal half again.
	4. **Thick Bark (Passive):** Thornwall gives 2 Guard, not 1.
- **Level 3:**
	1. **Pounce (3 Power):** Takes the beast's shape and makes a heavy strike in one. *Empowered (3 Essence): Two heavy strikes.*
	2. **Sanctuary Grove (3 Power):** Every ally gains 1 Guard, and until the Druid's next turn every blow that spends one lays 1 Bramble on the striker. *Empowered (3 Essence): 2 Guard.*
	3. **Feral Instinct (Passive):** Once a turn, shifting costs no Power.
	4. **Nature's Authority (Passive):** A Bramble burst the Druid sets off also gives every ally 1 Guard.
- **Level 4:**
	1. **Avatar of the Wild (4 Power):** Takes the beast's greater form until the fight ends: Mutation's Life is doubled, and its strikes are heavy. *Empowered (4 Essence): And its barriers take a whole blow.*
	2. **Wildwood (4 Power):** Lays 2 Bramble on every enemy, and every ally gains 1 Guard. *Empowered (4 Essence): 3 Bramble.*
	3. **One with the Beast (Passive):** In the beast's shape, the Druid keeps their Class Actions as well.
	4. **Circle of Life (Passive):** When an enemy carrying Bramble falls, every ally regains 1 barrier of Guard.

### Named by Identities, missing from the list

Ur, Astraros, Pandemonica and Wyn take archetypes SOURCE.md does not list. Drafted here so they can
be kept or cut; their attributes are his to set, and GAME.md's older splits are quoted beside each.

**Pugilist**
*(GAME.md: +2 Strength, +1 Dexterity, +1 Psyche)*
*Ferocity. System — the Combination. Blows on the same enemy in one turn grow, and the third wears poise. Paths: the Brawler, combinations (1, 3) / the Haymaker, single great blows that Break (2, 4).*
**Combination (Starter Passive):** Each blow after the first on the same enemy in one turn deals a quarter more than the one before, and the third wears a point of poise.
- **Level 1:**
	1. **One-Two (1 Power):** Two quick light hits on one enemy, each counting for the combination. *Empowered (1 Essence): Three.*
	2. **Haymaker (1 Power):** A heavy strike that wears 1 poise; it ends any combination. *Empowered (1 Essence): 2 poise.*
	3. **Footwork (Passive):** The combination carries into the next turn if the Pugilist's first blow lands on the same enemy.
	4. **Rattled (Passive):** A Nightmare the Pugilist Breaks acts last, not first, when it rallies.
- **Level 2:**
	1. **Three-Piece (2 Power):** Three light hits on one enemy, the third wearing 1 poise. *Empowered (2 Essence): Four.*
	2. **Uppercut (2 Power):** A heavy strike past Guard, double on a Broken enemy. *Empowered (2 Essence): Wears 2 poise.*
	3. **Rhythm (Passive):** Every third blow of a combination is a critical.
	4. **Concussive (Passive):** Every poise the Pugilist wears also leaves Fracture 1.
- **Level 3:**
	1. **Barrage (3 Power):** Six light hits on one enemy, each counting for the combination. *Empowered (3 Essence): Eight.*
	2. **Liver Shot (3 Power):** A heavy strike; the enemy starts its next turn with 2 Power less. *Empowered (3 Essence): 3 less.*
	3. **Momentum (Passive):** Each blow of a combination deals half again more than the one before, not a quarter.
	4. **Heavyweight (Passive):** The Pugilist's heavy strikes wear 1 poise more.
- **Level 4:**
	1. **Finisher (4 Power):** A heavy strike, half again for every blow the Pugilist landed this turn. *Empowered (4 Essence): Past its Guard.*
	2. **Knockout (4 Power):** A heavy strike past Guard; if it Breaks the enemy, it stays Broken a turn longer. *Empowered (4 Essence): Wears 3 poise.*
	3. **Endless Combo (Passive):** The combination never ends while the Pugilist keeps striking the same enemy, turn after turn.
	4. **Title Fight (Passive):** Against a lone enemy, every blow of the Pugilist's wears 1 poise.

**Reaver**
*(GAME.md: +3 Dexterity, +1 Strength)*
*Finesse. System — Bloodlust. Blood on an enemy feeds the Reaver, and every enemy put down pays out. Paths: the Reaper, Blood drunk (1, 3) / the Raider, spoils of the fall (2, 4).*
**Bloodlust (Starter Passive):** The Reaver heals a tenth of the damage they deal to an enemy carrying Blood, and putting an enemy down gives them 1 Power.
- **Level 1:**
	1. **Rend (1 Power):** A blow that lays 1 Blood, and 1 more for every Action the Reaver has already taken this turn. *Empowered (1 Essence): Heals the Reaver for the damage dealt.*
	2. **Raid (1 Power):** Strikes the enemy with the least Life; if it falls, the Power comes back. *Empowered (1 Essence): And the Reaver's next Action costs 1 less.*
	3. **Sanguine (Passive):** Vampirism on the Reaver loses a level only every other turn.
	4. **Plunder (Passive):** Enemies the party puts down while the Reaver stands drop half again the Sora.
- **Level 2:**
	1. **Exsanguinate (2 Power):** Spends every Blood on one enemy, half again for each; the Reaver heals for the damage. *Empowered (2 Essence): The Blood stays.*
	2. **Reave (2 Power):** Strikes one enemy and the enemies beside it; each that falls gives the Reaver 1 Power. *Empowered (2 Essence): Heavy strikes on any under half their Life.*
	3. **Blood Frenzy (Passive):** While the Reaver wears Vampirism, their strikes deal a quarter more.
	4. **Spoils of War (Passive):** Putting an enemy down also gives the Reaver 1 Guard.
- **Level 3:**
	1. **Crimson Tide (3 Power):** Lays 1 Blood on every enemy, and 2 on any under half its Life. *Empowered (3 Essence): 2 and 3.*
	2. **Pillage (3 Power):** Strikes one enemy; if it falls, every ally starts their next turn with 1 more Power. *Empowered (3 Essence): 2 more.*
	3. **Hemomancy (Passive):** A Blood burst the Reaver sets off heals every ally for a quarter of the damage it deals.
	4. **Warpath (Passive):** Every enemy the Reaver puts down this fight makes their strikes a tenth harder.
- **Level 4:**
	1. **Bloodbath (4 Power):** Bursts the Blood on every enemy, whatever its count; the Reaver heals for every burst. *Empowered (4 Essence): The whole party heals.*
	2. **Sack (4 Power):** Strikes every enemy; each that falls gives the party 1 Power and the Reaver 1 Essence. *Empowered (4 Essence): Heavy strikes.*
	3. **Immortal Thirst (Passive):** The Reaver cannot fall while wearing Vampirism: a blow that would put them down leaves them at 1 Life and takes a level of it.
	4. **Conqueror (Passive):** After every fight won, the Reaver restores a quarter of their Life.

**Exorcist**
*(GAME.md: +2 Psyche, +1 Strength, +1 Intellect)*
*Divinity. System — Purify. Whatever the Exorcist takes off anyone hurts the enemy it came from. Naeve's Witch-hunt owns Essence and empowered forms, so the Exorcist keeps to stacks and boons. Paths: the Purifier, harm taken off allies and hurled back (1, 3) / the Banisher, enemies stripped and their boons turned to harm (2, 4).*
**Purify (Starter Passive):** Every stack or Condition level the Exorcist takes off anyone is a light hit: on the enemy it came off, or, taken off an ally, on the enemy who laid it.
- **Level 1:**
	1. **Cleanse (1 Power):** Takes the last harmful stack off one ally. *Empowered (1 Essence): Every one.*
	2. **Exorcise (1 Power):** Strips every boon one enemy wears. *Empowered (1 Essence): And its stacks.*
	3. **Backlash (Passive):** Purify's hits also lay 1 Light.
	4. **Seal (Passive):** An enemy the Exorcist stripped cannot gain a boon until its next turn ends.
- **Level 2:**
	1. **Purge (2 Power):** Takes every harmful Condition off one ally. *Empowered (2 Essence): Off every ally.*
	2. **Unhallow (2 Power):** One enemy's boons turn to their opposite harms at the same level: Confluence to Fracture, Ether to Entanglement, Vampirism to Miasma, Dawn to Blaze. *Empowered (2 Essence): Every enemy's.*
	3. **Rebound (Passive):** Stacks the Exorcist takes off an ally are laid on the enemy who laid them.
	4. **Anathema (Passive):** An enemy the Exorcist stripped takes a quarter more from the party until its next turn.
- **Level 3:**
	1. **Holy Ground (3 Power):** Until the Exorcist's next turn, harmful stacks laid on an ally come off as they land, and Purify answers each. *Empowered (3 Essence): Harmful Conditions too.*
	2. **Exile (3 Power):** Strips every boon from every enemy. *Empowered (3 Essence): And every stack.*
	3. **Zealot's Fire (Passive):** Purify's hits wear 1 poise.
	4. **Unclean (Passive):** An enemy the Exorcist stripped this fight cannot be cleansed of harm by its own side.
- **Level 4:**
	1. **Rite of Purification (4 Power):** Takes every harmful stack and Condition off every ally, and Purify answers each. *Empowered (4 Essence): And every ally gains 1 Guard.*
	2. **Excommunicate (4 Power):** One enemy can neither gain boons nor burst elements on the party until the fight ends. *Empowered (4 Essence): Two enemies.*
	3. **Holy Conduit (Passive):** Purify's hits are strikes, not light hits.
	4. **Banishment (Passive):** An enemy with no boons and no stacks takes half again from the Exorcist.

**Theurge**
*(GAME.md: +4 Psyche)*
*Divinity. System — Abundance. Life the Theurge restores past an ally's whole becomes Guard, and the fallen come back. KITS.md called this Passive Overflow, a name SOURCE.md now gives the Wizard, so it is renamed. Paths: the Miracle-worker, Life and the raised (1, 3) / the Saint, falls held off and Scars spared (2, 4).*
**Abundance (Starter Passive):** Life the Theurge restores past an ally's whole becomes Guard on them, a barrier for every tenth of their Life over.
- **Level 1:**
	1. **Lay on Hands (1 Power):** Restores Life to one ally. *Empowered (1 Essence): Twice as much.*
	2. **Blessing (1 Power):** One ally gains Dawn 2. *Empowered (1 Essence): Dawn 3.*
	3. **Bounty (Passive):** The Theurge's restoring Actions restore half again.
	4. **Hallowed Rest (Passive):** At every Rest, the Theurge takes one Scar off one companion.
- **Level 2:**
	1. **Mercy (2 Power):** Restores Life to every ally. *Empowered (2 Essence): Half again.*
	2. **Ward of Faith (2 Power):** One ally cannot fall below 1 Life until the Theurge's next turn. *Empowered (2 Essence): And the allies beside them.*
	3. **Overabundance (Passive):** Guard from Abundance may go past an ally's whole Guard.
	4. **Sacred Vigil (Passive):** An ally the Theurge restored this round takes a quarter less from blows.
- **Level 3:**
	1. **Miracle (3 Power):** Raises a fallen ally at a quarter of their Life; the Scar they took stays. *Empowered (3 Essence): At half, with nothing harmful on them.*
	2. **Hallow (3 Power):** Every ally gains Dawn 2 and 1 Guard. *Empowered (3 Essence): Dawn 3.*
	3. **Second Life (Passive):** Allies the Theurge raises rise at half their Life.
	4. **Saint's Grace (Passive):** While the Theurge stands, an ally under a quarter of their Life gains Dawn 1 at the start of each of their turns.
- **Level 4:**
	1. **Resurrection (4 Power):** Raises every fallen ally at a quarter of their Life. *Empowered (4 Essence): At half.*
	2. **Saint's Covenant (4 Power):** Until the fight ends, the first blow that would put each ally down leaves them at 1 Life. *Empowered (4 Essence): The first two.*
	3. **Life Eternal (Passive):** Once a fight, the Theurge rises from a fall at the start of their next turn with half their Life.
	4. **Scarward (Passive):** An ally who falls while the Theurge stands takes no Scar for it.
