class_name CheckGate
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

var checks: Array[SkillCheck] = []
var wanted: bool = true
var then: Outcome = Outcome.natural()
var otherwise: Outcome = Outcome.natural()
var landed: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# A gate that fires its branch when a check is failed.
static func unless(one: SkillCheck) -> CheckGate:
	var made: CheckGate = CheckGate.new()
	made.checks.append(one)
	made.wanted = false
	return made

# A gate that fires its branch when every check is passed.
static func winning(tests: Array[SkillCheck]) -> CheckGate:
	var made: CheckGate = CheckGate.new()
	made.checks = tests
	made.wanted = true
	return made

# -------------------------------------------------------------------------------------------------

# The odds the gate lands, from its checks combined.
func chance() -> float:
	var odds: float = 1.0
	for one: SkillCheck in checks:
		odds *= one.chance() if wanted else 1.0 - one.chance()
	return odds

# Rolls every check and records whether the gate landed.
func roll(rolls: RandomNumberGenerator) -> bool:
	landed = true
	for one: SkillCheck in checks:
		if one.roll(rolls) != wanted:
			landed = false
	return landed

# The preview text: the odds the branch lands, and what has to pass or fail for it.
func line() -> String:
	var names: PackedStringArray = []
	for one: SkillCheck in checks:
		names.append(one.line())
	if names.is_empty():
		return tr("%d%%  certain") % roundi(chance() * 100.0)
	return tr("%d%%  %s %s") % [roundi(chance() * 100.0),
			tr("if it wins") if wanted else tr("if it fails"),
			", ".join(names)]
