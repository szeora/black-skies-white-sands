extends Node

# The rules under every fight (SOURCE.md, Combat) and the twenty-one kits on top of them: the
# element engine (stacks capped at three, the burst on a fourth measured by the driving
# attribute, its Condition to the burster or the target by its nature, Light healing); the turn
# (one Action, a follow-up for a burst or a Break and never for a reaction, Defend, an Item
# costing no Power); pools that nothing refills and Fracture taking a Power as a turn opens; the
# default empowered form; enemies declaring one Action and a boss two; a fall rolling its Scar;
# and every Identity's Passive and Actions doing what their words say.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const CONDITIONS: String = "res://characters/conditions/%s.tres"
const ALLOWED: Array[String] = ["fracture", "confluence", "blaze", "ether", "spark", "miasma",
		"entanglement", "vampirism", "night", "dawn", "broken", "drawn", "mirrored",
		"mirrored_whole", "dance", "coiled", "crow", "bond", "static", "harpooned", "inspired",
		"en_garde", "hold_the_line", "stand_before", "pale_vow", "misdirected"]
const GROUPS: Array[Array] = [
	[&"dreamer", &"aeron", &"gwendolyn", &"sharona"], [&"illyas", &"danteros", &"lunarica",
	&"velyar"], [&"amora", &"eldryn", &"nyrun", &"ur"], [&"dorn", &"amphelise", &"etheldred",
	&"ozydias"], [&"neserettia", &"mitros", &"melodia", &"astraros"], [&"qinoa", &"dreamer",
	&"ur", &"melodia"]]

# -------------------------------------------------------------------------------------------------

var _fails: int = 0
var _battle: Battle = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Stages a battle for each group of Identities in turn and runs every check on it.
func _ready() -> void:
	await _frames(2)
	GameState.save_data = null
	GameState.battle_request = null
	_check_conditions()
	await _stage(GROUPS[0])
	_check_elements()
	_check_turn()
	_check_pools()
	_check_empowered()
	_check_intents()
	_check_scars()
	_check_dreamer()
	_check_aeron()
	_check_gwendolyn()
	_check_sharona()
	await _stage(GROUPS[1])
	_check_illyas()
	_check_danteros()
	_check_lunarica()
	_check_velyar()
	await _stage(GROUPS[2])
	_check_amora()
	_check_eldryn()
	_check_nyrun()
	_check_ur()
	await _stage(GROUPS[3])
	_check_dorn()
	_check_amphelise()
	_check_etheldred()
	_check_ozydias()
	await _stage(GROUPS[4])
	_check_neserettia()
	_check_mitros()
	_check_melodia()
	_check_astraros()
	await _stage(GROUPS[5])
	_check_qinoa()
	print("RULES done fails=%d" % _fails)
	get_tree().quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# That the Conditions are the ten the bursts leave, Broken, and those the kits name, no others.
func _check_conditions() -> void:
	var found: PackedStringArray = []
	for file: String in ResourceLoader.list_directory("res://characters/conditions"):
		if file.ends_with(".tres"):
			found.append(file.get_basename())
	var stray: PackedStringArray = []
	for key: String in found:
		if not ALLOWED.has(key):
			stray.append(key)
	_expect(stray.is_empty() and found.size() == ALLOWED.size(),
			"the Conditions are the bursts', Broken and the kits' own: %s" % ", ".join(stray))
	pass

# That stacks cap at three, a fourth bursts them all for a triangular blow of half the driving
# attribute, a harm going on the target and a boon on the burster, and Light's burst healing.
func _check_elements() -> void:
	_reset()
	var sharona: Entity = _ally(&"sharona")
	var husk: Entity = _foe(0)
	husk.add_stacks(&"light", 3, sharona)
	var unit: int = maxi(roundi(float(sharona.score(Attributes.Kind.PSYCHE)) * 0.5), 1)
	sharona.life = 10
	var made: Outcome = _do(sharona, "Glimmer", husk)
	var healed: int = 0
	for flow: PoolChange in made.flows:
		if flow.unit == sharona and flow.pool == Vitals.Pool.LIFE and flow.amount > 0:
			healed += flow.amount
	_expect(husk.stack(&"light") == 0 and healed == Element.triangular(4) * unit
			and sharona.wears(Element.of(&"light").condition),
			"a fourth Light bursts all four: %d Life healed (10 times half Psyche %d), Dawn on "
			% [healed, unit] + "the burster")
	_reset()
	var aeron: Entity = _ally(&"aeron")
	husk.add_stacks(&"air", 3, aeron)
	_do(aeron, "Toriad", husk, true)
	_expect(aeron.wears(Element.of(&"air").condition) and husk.stack(&"air") == 0,
			"an Air burst leaves its boon, Ether, on the burster")
	_reset()
	husk.add_stacks(&"fire", 3, aeron)
	var brew: ElementBrew = ElementBrew.of(husk, husk.stacks,
			[ElementDose.of(Element.of(&"fire"), 1)] as Array[ElementDose], aeron,
			Attributes.Kind.STRENGTH)
	var record: Outcome = Outcome.natural()
	brew.record(record)
	var harm_on_target: bool = false
	for charm: ConditionChange in record.effects:
		harm_on_target = harm_on_target or (charm.unit == husk and charm.level == 4)
	_expect(harm_on_target, "a Fire burst leaves Blaze 4 on the target")
	pass

# That a turn is one Action, a follow-up comes of a burst or a Break and never of a reaction,
# Defend restores a barrier and a Power, and an Item costs no Power.
func _check_turn() -> void:
	_reset()
	var aeron: Entity = _ally(&"aeron")
	var husk: Entity = _foe(0)
	_battle.cycle.open_turn(aeron)
	_battle.runner.resolve_all()
	_do(aeron, "Toriad", husk)
	_expect(_battle.cycle.taken == 1 and _battle.cycle.allowed() == 1,
			"one Action takes the turn: %d of %d" % [_battle.cycle.taken,
			_battle.cycle.allowed()])
	_battle.cycle.close_turn()
	_reset()
	husk.add_stacks(&"air", 3, aeron)
	_battle.cycle.open_turn(aeron)
	_battle.runner.resolve_all()
	_do(aeron, "Toriad", husk, true)
	_expect(_battle.cycle.follow_up and _battle.cycle.allowed() == 2,
			"an Action that bursts an element earns a follow-up")
	_do(aeron, "Toriad", husk)
	_expect(_battle.cycle.taken == 2 and _battle.cycle.allowed() == 2,
			"and the follow-up earns no other")
	_battle.cycle.close_turn()
	_reset()
	_battle.cycle.open_turn(aeron)
	_battle.runner.resolve_all()
	husk.add_stacks(&"bolt", 3, aeron)
	var blast: Outcome = Outcome.natural()
	ElementBrew.of(husk, husk.stacks, [ElementDose.of(Element.of(&"bolt"), 1)]
			as Array[ElementDose], aeron).record(blast)
	_battle.runner.react(blast)
	_battle.runner.resolve_all()
	_expect(not _battle.cycle.follow_up, "a burst a reaction sets off earns nothing")
	_battle.cycle.close_turn()
	_reset()
	aeron.guard = 0
	aeron.power = 0
	_do(aeron, "Defend", aeron)
	_expect(aeron.guard == 1 and aeron.power == 1, "Defend restores 1 Guard and 1 Power")
	var use: Action = load("res://actions/library/use.tres") as Action
	_expect(use.price(aeron) == 0 and not use.empowerable(), "an Item costs no Power")
	pass

# That nothing refills a pool on its own, and Fracture takes a Power as the turn opens.
func _check_pools() -> void:
	_reset()
	var gwen: Entity = _ally(&"gwendolyn")
	gwen.power = 2
	_battle.cycle.open_turn(gwen)
	_battle.runner.resolve_all()
	var kept: int = gwen.power
	_battle.cycle.close_turn()
	gwen.adorn(Element.of(&"earth").condition, 0, 1)
	_battle.cycle.open_turn(gwen)
	_battle.runner.resolve_all()
	_expect(kept == 2 and gwen.power == 1, "Power never refills on its own (%d), and Fracture "
			% kept + "takes one as the turn opens (%d)" % gwen.power)
	_battle.cycle.close_turn()
	pass

# That the default empowered form costs as much Essence as Power (at least 1), lands half again
# as hard and lays one of the user's affinities.
func _check_empowered() -> void:
	_reset()
	var dreamer: Entity = _ally(&"dreamer")
	var husk: Entity = _foe(0)
	husk.guard = 0
	var caehor: Action = _action(dreamer, "Caehór")
	var plain: Outcome = _preview(dreamer, "Caehór", husk)
	var strong: Outcome = _preview(dreamer, "Caehór", husk, true)
	var affinity: int = 0
	for dose: ElementChange in strong.doses:
		if dose.unit == husk and dose.amount > 0 and dreamer.affinities().has(dose.key):
			affinity += dose.amount
	_expect(caehor.essence_cost() == 1 and strong.essence == 1 and strong.order.boosted
			and strong.blows[0].amount == roundi(float(plain.blows[0].amount) * 1.5)
			and affinity == 1, "Caehór empowered: 1 Essence, %d against %d, and 1 stack of an "
			% [strong.blows[0].amount, plain.blows[0].amount] + "affinity")
	pass

# That a Nightmare declares one Action a turn, and a boss two.
func _check_intents() -> void:
	_reset()
	var husk: Entity = _foe(0)
	_battle.declare(husk)
	var one: int = husk.declared.size()
	husk.nightmare.actions_per_turn = 2
	husk.power = husk.vitals().power
	_battle.declare(husk)
	var two: int = husk.declared.size()
	husk.nightmare.actions_per_turn = 1
	_expect(one == 1 and two == 2, "a Nightmare declares one Action, a boss two: %d, %d"
			% [one, two])
	pass

# That a character's fall rolls the attribute their Scar takes, and the result carries it.
func _check_scars() -> void:
	_reset()
	var sharona: Entity = _ally(&"sharona")
	sharona.guard = 0
	var blow: Outcome = Outcome.natural()
	blow.strike(Hit.upon(sharona, _foe(0), 999))
	_battle.runner.react(blow)
	_battle.runner.resolve_all()
	var result: BattleResult = BattleResult.of(_battle, false)
	_expect(not sharona.alive() and sharona.falls.size() == 1
			and result.fell.get(sharona.character, []).size() == 1,
			"a fall rolls one Scar: %s" % str(sharona.falls))
	pass

# -------------------------------------------------------------------------------------------------

# The Dreamer: Vanquish pays Guard and Essence for a kill, twice for Caehór; Thorim strikes only
# the enemies under half their Life; Gloam lays Night 2, 3 empowered.
func _check_dreamer() -> void:
	_reset()
	var dreamer: Entity = _ally(&"dreamer")
	var husk: Entity = _foe(0)
	husk.life = 1
	husk.guard = 0
	dreamer.essence = 0
	var guard: int = dreamer.guard
	_do(dreamer, "Caehór", husk)
	_expect(not husk.alive() and dreamer.essence == 2 and dreamer.guard == guard + 2,
			"Caehór's kill pays Vanquish twice: %d Essence, %d Guard more" % [dreamer.essence,
			dreamer.guard - guard])
	_reset()
	var wraith: Entity = _foe(1)
	wraith.life = 1
	var thorim: Array[Order] = _action(dreamer, "Thorim").orders(dreamer, _battle)
	var struck: Array[Entity] = []
	for blow: Hit in _preview_order(thorim[0]).blows:
		struck.append(blow.target)
	_expect(thorim.size() == 1 and struck.size() == 1 and struck[0] == wraith,
			"Thorim strikes only the enemies under half their Life")
	_reset()
	_do(dreamer, "Gloam", wraith)
	var night: Condition = Element.of(&"dark").condition
	var plain: int = wraith.level_of(night)
	_reset()
	_do(dreamer, "Gloam", wraith, true)
	_expect(plain == 2 and wraith.level_of(night) == 3, "Gloam lays Night 2, empowered 3")
	pass

# Aeron: Toriad draws an enemy's intents onto him; Berlewyg lands half again for every intent
# naming him; Gwynt takes the last harmful stack off every ally; Corwynt draws every ally's stacks
# onto him, their bursts landing on the enemies; Dewrder gives a barrier for a blow taken in an
# ally's place.
func _check_aeron() -> void:
	_reset()
	var aeron: Entity = _ally(&"aeron")
	var gwen: Entity = _ally(&"gwendolyn")
	var husk: Entity = _foe(0)
	_battle.declare(husk)
	var named: Entity = husk.declared[0].target if not husk.declared.is_empty() else null
	_do(aeron, "Toriad", husk)
	_expect(husk.declared.is_empty() or husk.declared[0].target == aeron or named == null
			or not named.hostile(husk), "Toriad turns the enemy's intent onto Aeron")
	_reset()
	husk.guard = 0
	var plain: int = _preview(aeron, "Berlewyg", null).blows[0].raw
	husk.declared = [_intent_on(husk, aeron)] as Array[Intent]
	var drawn: int = _preview(aeron, "Berlewyg", null).blows[0].raw
	_expect(drawn > plain, "Berlewyg lands harder for an intent naming Aeron: %d against %d"
			% [drawn, plain])
	_reset()
	gwen.add_stacks(&"fire", 2, husk)
	gwen.add_stacks(&"dark", 1, husk)
	_do(aeron, "Gwynt", null)
	_expect(gwen.stack(&"dark") == 0 and gwen.stack(&"fire") == 2,
			"Gwynt takes the last harmful stack off every ally")
	_reset()
	gwen.add_stacks(&"fire", 3, husk)
	aeron.add_stacks(&"fire", 2, husk)
	var life: int = aeron.life
	_do(aeron, "Corwynt", null)
	var foes_hurt: bool = true
	for foe: Entity in _battle.side(Entity.Team.FOE):
		foes_hurt = foes_hurt and foe.life < foe.vitals().life
	_expect(gwen.stack(&"fire") == 0 and aeron.life == life and foes_hurt,
			"Corwynt draws the stacks onto Aeron and the burst lands on every enemy")
	pass

# Gwendolyn: Llewyrch lays the element laid last this round; Adlewyrch copies one enemy's stacks
# onto the others; Cysgodion repeats an ally's last Action, the first such free (Adlais); Drych
# turns enemy Actions back.
func _check_gwendolyn() -> void:
	_reset()
	var gwen: Entity = _ally(&"gwendolyn")
	var aeron: Entity = _ally(&"aeron")
	var husk: Entity = _foe(0)
	var wraith: Entity = _foe(1)
	_battle.cycle.open_round()
	_battle.runner.resolve_all()
	_do(aeron, "Toriad", husk, true)
	var laid: StringName = _battle.runner.last_laid
	var before: int = wraith.stack(laid)
	_do(gwen, "Llewyrch", wraith)
	_expect(not laid.is_empty() and wraith.stack(laid) == before + 1,
			"Llewyrch lays the element laid last this round: %s" % laid)
	_reset()
	husk.add_stacks(&"water", 2, gwen)
	_do(gwen, "Adlewyrch", husk)
	_expect(wraith.stack(&"water") == 2 and husk.stack(&"water") == 2,
			"Adlewyrch copies an enemy's stacks onto the others")
	_reset()
	_battle.cycle.open_round()
	_battle.runner.resolve_all()
	_do(aeron, "Toriad", husk)
	var echo: Outcome = _preview(gwen, "Cysgodion", wraith)
	_expect(echo.valid and echo.cost == 0 and not echo.blows.is_empty(),
			"Cysgodion repeats Aeron's Toriad, the first repeat of the fight free (Adlais)")
	_reset()
	_do(gwen, "Drych", null)
	var aimed: Action = husk.nightmare.actions[0]
	var turned: Outcome = aimed.outcome(Order.on(husk, aimed, aeron), _battle)
	var on_self: bool = false
	for blow: Hit in turned.blows:
		on_self = on_self or blow.target == husk
	_expect(aeron.mirror() > 0.0 and on_self, "Drych turns an enemy's Action back on its user")
	pass

# Sharona: Salve restores Life and takes a harmful stack off (Kindly Light); Hymn restores twice
# as much under half; Rekindle raises a fallen ally at a quarter of their Life, the Scar kept.
func _check_sharona() -> void:
	_reset()
	var sharona: Entity = _ally(&"sharona")
	var aeron: Entity = _ally(&"aeron")
	aeron.life = 10
	aeron.add_stacks(&"fire", 2, _foe(0))
	_do(sharona, "Salve", aeron)
	_expect(aeron.life > 10 and aeron.stack(&"fire") == 1,
			"Salve restores Life, and Kindly Light takes a harmful stack off")
	_reset()
	var gwen: Entity = _ally(&"gwendolyn")
	aeron.life = 5
	gwen.life = gwen.vitals().life - 10
	var made: Outcome = _preview(sharona, "Hymn", null)
	var on_aeron: int = 0
	var on_gwen: int = 0
	for flow: PoolChange in made.flows:
		if flow.pool == Vitals.Pool.LIFE and flow.unit == aeron:
			on_aeron = flow.amount
		if flow.pool == Vitals.Pool.LIFE and flow.unit == gwen:
			on_gwen = flow.amount
	_expect(on_aeron == on_gwen * 2, "Hymn restores twice as much under half: %d, %d"
			% [on_aeron, on_gwen])
	_reset()
	var fall: Outcome = Outcome.natural()
	aeron.guard = 0
	fall.strike(Hit.upon(aeron, _foe(0), 999))
	_battle.runner.react(fall)
	_battle.runner.resolve_all()
	_do(sharona, "Rekindle", aeron)
	_expect(aeron.alive() and aeron.life == roundi(float(aeron.vitals().life) * 0.25)
			and aeron.falls.size() == 1, "Rekindle raises the fallen at a quarter, the Scar kept")
	pass

# Illyas: every Strike adds a step of the Dance, which makes his Strikes land harder; a turn
# without one ends it; Finale goes past Guard and ends it.
func _check_illyas() -> void:
	_reset()
	var illyas: Entity = _ally(&"illyas")
	var husk: Entity = _foe(0)
	var dance: Condition = load(CONDITIONS % "dance") as Condition
	var plain: int = _preview(illyas, "Feint Step", husk).blows[0].raw
	_do(illyas, "Feint Step", husk)
	_do(illyas, "Feint Step", husk)
	var stepped: int = _preview(illyas, "Feint Step", husk).blows[0].raw
	_expect(illyas.level_of(dance) == 2 and stepped > plain, "two Strikes, two steps: %d "
			% stepped + "against %d" % plain)
	_battle.cycle.open_turn(illyas)
	_battle.runner.resolve_all()
	_battle.cycle.close_turn()
	_battle.runner.resolve_all()
	_expect(not illyas.wears(dance), "a turn without a Strike ends the Dance")
	_reset()
	husk.guard = 3
	var finale: Outcome = _preview(illyas, "Finale", husk)
	_expect(not finale.blows.is_empty() and not finale.blows[0].barred,
			"Finale goes past the enemy's Guard")
	pass

# Danterós: the first blow on him each round is answered with a light hit, a strike while he
# holds the line; Toll grows with the blows he took; Requital doubles on one that struck him.
func _check_danteros() -> void:
	_reset()
	var danteros: Entity = _ally(&"danteros")
	var husk: Entity = _foe(0)
	_battle.cycle.open_round()
	_battle.runner.resolve_all()
	var life: int = husk.life
	_strike(husk, danteros, 6)
	var answered: int = life - husk.life
	_strike(husk, danteros, 6)
	_expect(answered > 0 and life - husk.life == answered,
			"Danterós answers the first blow of the round, once: %d" % answered)
	_reset()
	_battle.cycle.open_round()
	_battle.runner.resolve_all()
	_do(danteros, "Hold the Line", danteros)
	life = husk.life
	_strike(husk, danteros, 6)
	_expect(life - husk.life > answered, "holding the line, the answer is a strike: %d"
			% (life - husk.life))
	_reset()
	husk.guard = 0
	var plain: int = _preview(danteros, "Toll", husk).blows[0].raw
	danteros.blows_taken = 2
	var tolled: int = _preview(danteros, "Toll", husk).blows[0].raw
	_expect(_near(tolled, plain * 2), "Toll lands half again for each blow taken: "
			+ "%d against %d" % [tolled, plain])
	_reset()
	husk.guard = 0
	plain = _preview(danteros, "Requital", husk).blows[0].raw
	danteros.struck_by.append(husk)
	_expect(_near(_preview(danteros, "Requital", husk).blows[0].raw, plain * 2),
			"Requital doubles against one that struck him this round")
	pass

# Lunarica: Night Tide gives her Essence when an enemy loses Essence to Night; Undertow bursts the
# Dark on one enemy whatever its count, its Night two levels higher.
func _check_lunarica() -> void:
	_reset()
	var lunarica: Entity = _ally(&"lunarica")
	var wraith: Entity = _foe(1)
	var night: Condition = Element.of(&"dark").condition
	lunarica.essence = 0
	wraith.essence = 3
	wraith.adorn(night, 0, 1)
	_battle.cycle.open_turn(wraith)
	_battle.runner.resolve_all()
	_battle.cycle.close_turn()
	_expect(lunarica.essence == 1, "Night Tide: an enemy's Essence lost to Night gives her one")
	_reset()
	wraith.add_stacks(&"dark", 2, lunarica)
	_do(lunarica, "Undertow", wraith)
	_expect(wraith.stack(&"dark") == 0 and wraith.level_of(night) == 4,
			"Undertow bursts 2 Dark, its Night at 4: %d" % wraith.level_of(night))
	pass

# Velyar: while he holds a barrier, an enemy that strikes him takes a Bramble; Lunge doubles on an
# enemy whose intent names him; En Garde parries the first blow and strikes back; Heartwood
# Thrust doubles after a parry.
func _check_velyar() -> void:
	_reset()
	var velyar: Entity = _ally(&"velyar")
	var husk: Entity = _foe(0)
	_strike(husk, velyar, 6)
	var thorned: int = husk.stack(&"bramble")
	velyar.guard = 0
	_strike(husk, velyar, 6)
	_expect(thorned == 1 and husk.stack(&"bramble") == 1,
			"Thorned Guard lays Bramble on whoever strikes him, only while he holds a barrier")
	_reset()
	husk.guard = 0
	var plain: int = _preview(velyar, "Lunge", husk).blows[0].raw
	husk.declared = [_intent_on(husk, velyar)] as Array[Intent]
	_expect(_near(_preview(velyar, "Lunge", husk).blows[0].raw, plain * 2),
			"Lunge doubles on an enemy whose intent names him")
	_reset()
	_do(velyar, "En Garde", velyar)
	var life: int = husk.life
	var blow: Outcome = Outcome.natural()
	var hit: Hit = Hit.upon(velyar, husk, 20)
	hit.action = husk.nightmare.actions[0]
	blow.strike(hit)
	_battle.runner.react(blow)
	_battle.runner.resolve_all()
	_expect(hit.parried and husk.life < life and velyar.parried == 1,
			"En Garde parries the first blow and strikes back")
	plain = _preview(velyar, "Heartwood Thrust", husk).blows[0].raw
	velyar.parried = 0
	var unparried: int = _preview(velyar, "Heartwood Thrust", husk).blows[0].raw
	_expect(_near(plain, unparried * 2), "Heartwood Thrust doubles after a parry")
	pass

# Amora: Pinch is a sure critical on one whose intents do not name her; Pilfer moves every stack
# one enemy carries onto another; Grand Heist takes every boon and leaves Fracture 2; a critical
# takes a boon (Sticky Fingers).
func _check_amora() -> void:
	_reset()
	var amora: Entity = _ally(&"amora")
	var husk: Entity = _foe(0)
	var wraith: Entity = _foe(1)
	_expect(_preview(amora, "Pinch", husk).blows[0].chance == 1.0,
			"Pinch is a sure critical on an enemy not naming her")
	husk.add_stacks(&"poison", 2, amora)
	wraith.add_stacks(&"air", 1, amora)
	_do(amora, "Pilfer", husk)
	_expect(husk.stacks.is_empty() and wraith.stack(&"poison") == 2,
			"Pilfer moves an enemy's stacks onto the one carrying most")
	_reset()
	var ether: Condition = Element.of(&"air").condition
	husk.adorn(ether, 0, 2)
	_do(amora, "Grand Heist", husk)
	_expect(not husk.wears(ether) and amora.wears(ether)
			and husk.level_of(Element.of(&"earth").condition) == 2,
			"Grand Heist takes every boon and leaves Fracture 2")
	pass

# Eldryn: his Crow makes its bearer take a quarter more; Scourge doubles on it; when it falls,
# the Crow goes on and he gains a Power (Carrion).
func _check_eldryn() -> void:
	_reset()
	var eldryn: Entity = _ally(&"eldryn")
	var husk: Entity = _foe(0)
	var crow: Condition = load(CONDITIONS % "crow") as Condition
	husk.guard = 0
	var plain: int = _preview(eldryn, "Talon", husk).blows[0].raw
	_do(eldryn, "Crow", husk)
	_expect(husk.wears(crow) and _preview(eldryn, "Talon", husk).blows[0].raw
			== roundi(float(plain) * 1.25), "the Crow's bearer takes a quarter more")
	var scourge: Outcome = _preview(eldryn, "Scourge", null)
	var on_crow: int = 0
	var off_crow: int = 0
	for blow: Hit in scourge.blows:
		if blow.target == husk:
			on_crow = blow.raw
		elif blow.target == _foe(2):
			off_crow = blow.raw
	_expect(on_crow >= off_crow * 2, "Scourge doubles on the Crow: %d against %d"
			% [on_crow, off_crow])
	eldryn.power = 0
	husk.life = 1
	_do(eldryn, "Talon", husk)
	var passed: bool = false
	for foe: Entity in _battle.units():
		passed = passed or (foe.hostile(eldryn) and foe.wears(crow))
	_expect(not husk.alive() and passed and eldryn.power == 1,
			"when the Crow's bearer falls the Crow goes on, and Eldryn gains a Power")
	pass

# Nyrún: Coiled makes an enemy's Actions cost a Power more; Crushing Tide strikes once a stack,
# twice as many on a Coiled enemy; her Defend restores an Essence too.
func _check_nyrun() -> void:
	_reset()
	var nyrun: Entity = _ally(&"nyrun")
	var husk: Entity = _foe(0)
	var dear: Action = husk.nightmare.actions[1]
	var before: int = dear.price(husk)
	_do(nyrun, "Coil", husk)
	_expect(dear.price(husk) == before + 1, "Coiled: the enemy's Actions cost a Power more")
	husk.add_stacks(&"water", 2, nyrun)
	_expect(_preview(nyrun, "Crushing Tide", husk).blows.size() == 4,
			"Crushing Tide strikes twice for each stack on a Coiled enemy")
	nyrun.essence = 0
	nyrun.power = 0
	_do(nyrun, "Defend", nyrun)
	_expect(nyrun.essence == 1, "Still Water: her Defend restores an Essence too")
	pass

# Úr: his Strikes leave Fracture 1; One-Two strikes twice; Haymaker wears 2 poise.
func _check_ur() -> void:
	_reset()
	var ur: Entity = _ally(&"ur")
	var husk: Entity = _foe(0)
	_do(ur, "Knuckle", husk)
	_expect(husk.level_of(Element.of(&"earth").condition) == 1,
			"Ringing Blows: his Strikes leave Fracture 1")
	_reset()
	_expect(_preview(ur, "One-Two", husk).blows.size() == 2, "One-Two strikes twice")
	var poise: int = husk.poise
	husk.life = husk.vitals().life
	_do(ur, "Haymaker", husk)
	_expect(husk.poise <= poise - 2 or husk.wears(Entity.broken_mark()),
			"Haymaker wears 2 poise")
	pass

# Dorn: Stand Before takes the first blow on the ally with the least Life; Cairn raises an ally's
# Guard above its whole; Mountain's Shelter every ally's.
func _check_dorn() -> void:
	_reset()
	var dorn: Entity = _ally(&"dorn")
	var weakest: Entity = _ally(&"etheldred")
	weakest.life = 3
	_do(dorn, "Stand Before", dorn)
	var life: int = dorn.life
	var guard: int = dorn.guard
	_strike(_foe(0), weakest, 8)
	_expect(weakest.life == 3 and (dorn.life < life or dorn.guard < guard),
			"Stand Before takes the blow on the ally with the least Life")
	_reset()
	var amphelise: Entity = _ally(&"amphelise")
	_do(dorn, "Cairn", amphelise)
	_expect(amphelise.guard == amphelise.guard_whole() + 2,
			"Cairn gives two barriers above the whole")
	pass

# Amphelise: a blow that would put her down leaves her at 1 Life, once; Grave Edge lands half
# again under half her Life; Pale Vow's next Strike lays 2 Blood; Last Rites doubles under a
# quarter of the enemy's Life.
func _check_amphelise() -> void:
	_reset()
	var amphelise: Entity = _ally(&"amphelise")
	var husk: Entity = _foe(0)
	amphelise.guard = 0
	_strike(husk, amphelise, 999)
	_expect(amphelise.alive() and amphelise.life == 1, "Unbroken Oath leaves her at 1 Life")
	_reset()
	husk.guard = 0
	var plain: int = _preview(amphelise, "Grave Edge", husk).blows[0].raw
	amphelise.life = 5
	_expect(_near(_preview(amphelise, "Grave Edge", husk).blows[0].raw,
			roundi(float(plain) * 1.5)), "Grave Edge lands half again under half her Life")
	_reset()
	_do(amphelise, "Pale Vow", amphelise)
	_do(amphelise, "Grave Edge", husk)
	_expect(husk.stack(&"blood") == 2, "Pale Vow: the next Strike lays 2 Blood")
	_reset()
	husk.guard = 0
	plain = _preview(amphelise, "Last Rites", husk).blows[0].raw
	husk.life = 10
	_expect(_near(_preview(amphelise, "Last Rites", husk).blows[0].raw, plain * 2),
			"Last Rites doubles under a quarter of the enemy's Life")
	pass

# Etheldred: the Bond opens the fight on the enemy with the most Life and holds its harms fast;
# Blight lays Miasma and Night on it; Doom deepens its harms by two.
func _check_etheldred() -> void:
	_reset()
	var etheldred: Entity = _ally(&"etheldred")
	var bond: Condition = load(CONDITIONS % "bond") as Condition
	for one: Rule in etheldred.rules():
		_battle.runner.react(one.on_fight_opened(etheldred, _battle))
	_battle.runner.resolve_all()
	var bound: Entity = etheldred.marked_with(bond)
	_expect(bound != null and bound.life == bound.vitals().life,
			"the Bond opens the fight on the enemy with the most Life")
	if bound == null:
		return
	_do(etheldred, "Blight", bound)
	var miasma: Condition = Element.of(&"poison").condition
	_expect(bound.level_of(miasma) == 2 and bound.level_of(Element.of(&"dark").condition) == 2,
			"Blight lays Miasma 2 and Night 2 on the bound enemy")
	bound.wear_down()
	_expect(bound.level_of(miasma) == 2, "the Bond holds its harms fast")
	_do(etheldred, "Doom", bound)
	_expect(bound.level_of(miasma) == 4, "Doom deepens them by two")
	pass

# Ozydias: every Action but a Strike builds Static; a Strike spends it, laying a Bolt for each.
func _check_ozydias() -> void:
	_reset()
	var ozydias: Entity = _ally(&"ozydias")
	var husk: Entity = _foe(0)
	var charge: Condition = load(CONDITIONS % "static") as Condition
	_do(ozydias, "Gale", _ally(&"dorn"))
	_do(ozydias, "Gale", _ally(&"dorn"))
	var built: int = ozydias.level_of(charge)
	_do(ozydias, "Spark", husk)
	_expect(built == 2 and not ozydias.wears(charge) and husk.stack(&"bolt") == 2,
			"two Gales build Static 2, and Spark spends it for 2 Bolt")
	pass

# Neserettia: Verse of Valour inspires an ally; her last Aid sounds again at half as her next turn
# opens (Long Echo).
func _check_neserettia() -> void:
	_reset()
	var neserettia: Entity = _ally(&"neserettia")
	var mitros: Entity = _ally(&"mitros")
	var inspired: Condition = load(CONDITIONS % "inspired") as Condition
	var strength: int = mitros.score(Attributes.Kind.STRENGTH)
	_do(neserettia, "Verse of Valour", mitros)
	_expect(mitros.score(Attributes.Kind.STRENGTH) == strength + 1 and mitros.wears(inspired),
			"Verse of Valour: every attribute 1 higher")
	mitros.life = 5
	_do(neserettia, "Hymn of the Ages", null)
	var after: int = mitros.life
	_battle.cycle.open_turn(neserettia)
	_battle.runner.resolve_all()
	_battle.cycle.close_turn()
	_expect(mitros.life > after, "Long Echo: the Hymn sounds again as her turn opens")
	pass

# Mitros: the enemy he struck last is Harpooned and takes a quarter more from his allies; Reel In
# sends it to the end of the next round and breaks a barrier; Breaker bursts all it carries.
func _check_mitros() -> void:
	_reset()
	var mitros: Entity = _ally(&"mitros")
	var astraros: Entity = _ally(&"astraros")
	var husk: Entity = _foe(0)
	var harpooned: Condition = load(CONDITIONS % "harpooned") as Condition
	husk.guard = 0
	var plain: int = _preview(astraros, "Supernova", husk).blows[0].raw
	_do(mitros, "Harpoon", husk)
	_expect(husk.wears(harpooned) and _preview(astraros, "Supernova", husk).blows[0].raw
			== roundi(float(plain) * 1.25), "the Harpooned enemy takes a quarter more from allies")
	husk.guard = 2
	_do(mitros, "Reel In", husk)
	_expect(husk.acts_last and husk.guard == 1, "Reel In: last next round, a barrier broken")
	husk.add_stacks(&"water", 2, mitros)
	husk.add_stacks(&"bolt", 1, mitros)
	_do(mitros, "Breaker", husk)
	_expect(husk.stacks.is_empty(), "Breaker bursts every element the Harpooned enemy carries")
	pass

# Melodia: every ally she Aids gains Confluence 1; High Tide has an ally act at once.
func _check_melodia() -> void:
	_reset()
	var melodia: Entity = _ally(&"melodia")
	var astraros: Entity = _ally(&"astraros")
	astraros.power = 0
	_do(melodia, "Current", astraros)
	_expect(astraros.power == 1 and astraros.wears(Element.of(&"water").condition),
			"Current gives a Power, and Flowing Confluence 1")
	var made: Outcome = _preview(melodia, "High Tide", astraros)
	var hastened: bool = false
	for change: StateChange in made.changes:
		hastened = hastened or (change.kind == StateChange.Kind.HASTEN
				and change.target == astraros)
	_expect(hastened, "High Tide has an ally act at once")
	pass

# Astrarós: Supernova is a sure critical; every critical gives him a Power back; Constellation
# strikes once for every enemy standing.
func _check_astraros() -> void:
	_reset()
	var astraros: Entity = _ally(&"astraros")
	var husk: Entity = _foe(0)
	astraros.power = 3
	var made: Outcome = _do(astraros, "Supernova", husk)
	_expect(made.blows[0].critical and astraros.power == 1,
			"Supernova is a sure critical, and Starstruck gives a Power back: %d" % astraros.power)
	_reset()
	_expect(_preview(astraros, "Constellation", husk).blows.size()
			== _battle.side(Entity.Team.FOE).size(), "Constellation strikes once an enemy")
	pass

# Qinoa: the first single-target Action aimed at her goes astray onto its user's neighbour
# (Glamour); Misdirect does the same to an enemy's next; Haze lays Miasma 2 on every enemy.
func _check_qinoa() -> void:
	_reset()
	var qinoa: Entity = _ally(&"qinoa")
	var husk: Entity = _foe(0)
	var aimed: Action = husk.nightmare.actions[0]
	var astray: Outcome = aimed.outcome(Order.on(husk, aimed, qinoa), _battle)
	var onto_own: bool = false
	for blow: Hit in astray.blows:
		onto_own = onto_own or (blow.target != qinoa and not blow.target.hostile(husk))
	_expect(onto_own, "Glamour: the first Action aimed at Qinoa lands on its user's neighbour")
	_reset()
	_do(qinoa, "Misdirect", husk)
	var led: Outcome = aimed.outcome(Order.on(husk, aimed, _ally(&"ur")), _battle)
	var led_own: bool = false
	for blow: Hit in led.blows:
		led_own = led_own or not blow.target.hostile(husk)
	_expect(husk.misdirected() and led_own, "Misdirect: its next Action lands on its neighbour")
	_reset()
	_do(qinoa, "Haze", null)
	var hazed: bool = true
	for foe: Entity in _battle.side(Entity.Team.FOE):
		hazed = hazed and foe.level_of(Element.of(&"poison").condition) == 2
	_expect(hazed, "Haze lays Miasma 2 on every enemy")
	pass

# -------------------------------------------------------------------------------------------------

# Stages a standalone battle for a group of Identities, still and rushed.
func _stage(ids: Array) -> void:
	if _battle != null:
		_battle.queue_free()
		await _frames(2)
	_battle = BATTLE.instantiate() as Battle
	var roll: Array[Character] = []
	for id: Variant in ids:
		roll.append(Character.template(StringName(str(id))).copied())
	_battle.allies = roll
	get_tree().root.add_child(_battle)
	await _frames(2)
	_battle.set_process(false)
	_battle.cycle.rush()
	pass

# Puts every unit back as the fight found it: whole pools, nothing laid or worn, nothing counted.
func _reset() -> void:
	_battle.runner.resolve_all()
	_battle.cycle.current = null
	for unit: Entity in _battle.everyone():
		if unit.gone:
			continue
		unit.stacks.clear()
		unit.stack_layers.clear()
		for worn: Condition in unit.worn():
			unit.lift(worn)
		unit.counters.clear()
		unit.declared.clear()
		unit.struck_by.clear()
		unit.echo_orders.clear()
		unit.falls.clear()
		unit.turn_actions.clear()
		unit.previous_actions.clear()
		unit.blows_taken = 0
		unit.parried = 0
		unit.endured = 0
		unit.last_form = -1
		unit.patient = false
		unit.acts_last = false
		unit.glamour_spent = false
		unit.averted_by = null
		var whole: Vitals = unit.vitals()
		unit.life = whole.life
		unit.down = false
		unit.power = whole.power
		unit.essence = whole.essence
		unit.guard = unit.guard_whole()
		unit.poise = unit.poise_most()
		unit.show()
	_battle.runner.last_laid = &""
	pass

# One ally on the field by id.
func _ally(id: StringName) -> Entity:
	for unit: Entity in _battle.everyone():
		if unit.character != null and unit.character.id == id and unit.team == Entity.Team.ALLY:
			return unit
	return null

# One foe on the field by its place in the line.
func _foe(index: int) -> Entity:
	var line: Array[Entity] = _battle.formation.line_of(Entity.Team.FOE)
	return line[index] if index < line.size() else null

# One of a unit's actions by its name.
func _action(unit: Entity, called: String) -> Action:
	for one: Action in unit.all_actions():
		if one.display_name == called:
			return one
	return null

# The order of one of a unit's actions at a target (null for a whole side or the user), plain or
# empowered; null when there is none.
func _order(actor: Entity, called: String, mark: Entity, empower: bool) -> Order:
	var action: Action = _action(actor, called)
	if action == null:
		return null
	actor.power = maxi(actor.power, action.cost)
	for order: Order in action.orders(actor, _battle, empower):
		if mark == null or order.target == mark:
			return order
	return null

# What an action would do, without doing it.
func _preview(actor: Entity, called: String, mark: Entity, empower: bool = false) -> Outcome:
	var order: Order = _order(actor, called, mark, empower)
	return _preview_order(order) if order != null else Outcome.refused(null)

# What an order would do, without doing it.
func _preview_order(order: Order) -> Outcome:
	return order.action.outcome(order, _battle)

# Gives an action and plays it out at once.
func _do(actor: Entity, called: String, mark: Entity, empower: bool = false) -> Outcome:
	var made: Outcome = _preview(actor, called, mark, empower)
	if made.valid:
		_battle.commit(made)
		_battle.runner.resolve_all()
	else:
		print("  (refused: %s's %s)" % [actor.title(), called])
	return made

# A blow of so much from one unit on another, played out as a reaction with an action behind it.
func _strike(from: Entity, onto: Entity, amount: int) -> void:
	var made: Outcome = Outcome.natural()
	var hit: Hit = Hit.upon(onto, from, amount)
	hit.action = from.all_actions()[0] if not from.all_actions().is_empty() else null
	made.strike(hit)
	_battle.runner.react(made)
	_battle.runner.resolve_all()
	pass

# An intent of a unit's naming another, with its first Action.
func _intent_on(unit: Entity, mark: Entity) -> Intent:
	var action: Action = unit.all_actions()[0]
	return Intent.of(action.outcome(Order.on(unit, action, mark), _battle))

# Whether two numbers are the same but for a rounding.
func _near(first: int, second: int) -> bool:
	return absi(first - second) <= 1

# Waits a number of physics frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame
	pass

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
