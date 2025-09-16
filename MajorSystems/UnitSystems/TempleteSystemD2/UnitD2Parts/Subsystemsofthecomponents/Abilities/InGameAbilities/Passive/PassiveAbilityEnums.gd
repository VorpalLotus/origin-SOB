# PassiveAbilityEnums.gd
# Global enums for passive ability system - prevents circular dependencies
class_name PassiveAbilityEnums

# =========================
# STACKING BEHAVIOR
# =========================
enum StackBehavior {
	ADD_TO_EXISTING,      # Add values together
	REPLACE_IF_HIGHER,    # Only replace if new value is higher
	REPLACE_IF_LOWER,     # Only replace if new value is lower
	REFRESH_DURATION      # Reset duration but keep same value
}

# =========================
# REGENERATION SYSTEM
# =========================
enum RegenType {
	FLAT_HP,              # Fixed HP per turn
	PERCENT_MAX_HP,       # Percentage of max HP
	SHIELD_REGEN          # Shield regeneration instead
}

# =========================
# CONDITIONAL EFFECTS
# =========================
enum ConditionType {
	HP_BELOW_PERCENT,     # Active when HP below percentage
	HP_ABOVE_PERCENT,     # Active when HP above percentage
	SHIELD_ACTIVE,        # Active when unit has shield
	SHIELD_BROKEN,        # Active when shield is broken
	ENEMY_NEARBY,         # Active when enemies within range
	ALLY_DEAD,            # Active when ally has died
	TURN_NUMBER,          # Active after certain turn number
	UNIT_COUNT_ALIVE      # Active based on alive unit count
}

# =========================
# DAMAGE TYPE ENUM
# =========================
enum DamageType {
	PHYSICAL,
	MAGIC, 
	TRUE,
	VOID,
	BLOODLINE
}

# =========================
# PROTECTION LEVEL ENUM
# =========================
enum ProtectionLevel {
	NONE,
	RESISTANCE,  # Reduces damage/duration by percentage
	IMMUNITY     # Complete protection
}

# =========================
# STATUS EFFECTS ENUM
# =========================
enum Status {
	ACID,
	SLOW,
	SHOCK,
	SURPRISE,
	HASTE,
	WEB,
	BURN,
	IMMOBILIZED,
	CHARMED,
	ALERT,
	HOT,
	UNKNOWN,
	FROZEN,
	DEFENDING,
	BUFF,
	LOCKED,
	CONFUSED,
	DARKNESS,
	SLOWED,
	BLEED
}
# In PassiveAbilityEnums.gd
enum RegenTrigger {
	PER_TURN,
	ON_KILL,
	ON_DAMAGE_TAKEN,
	COMBAT_START,
	COMBAT_END
}
# =========================
# STATIC HELPER FUNCTIONS
# =========================

static func damage_type_to_string(damage_type: DamageType) -> String:
	"""Convert damage type enum to string"""
	match damage_type:
		DamageType.PHYSICAL: return "physical"
		DamageType.MAGIC: return "magic"
		DamageType.TRUE: return "true"
		DamageType.VOID: return "void"
		DamageType.BLOODLINE: return "bloodline"
		_: return "unknown"

static func string_to_damage_type(damage_string: String) -> DamageType:
	"""Convert string to damage type enum"""
	match damage_string.to_lower():
		"physical": return DamageType.PHYSICAL
		"magic", "magical": return DamageType.MAGIC
		"true": return DamageType.TRUE
		"void": return DamageType.VOID
		"bloodline": return DamageType.BLOODLINE
		_: return DamageType.PHYSICAL

static func status_to_string(status: Status) -> String:
	"""Convert status enum to string"""
	match status:
		Status.ACID: return "acid"
		Status.SLOW: return "slow"
		Status.SHOCK: return "shock"
		Status.SURPRISE: return "surprise"
		Status.HASTE: return "haste"
		Status.WEB: return "web"
		Status.BURN: return "burn"
		Status.IMMOBILIZED: return "immobilized"
		Status.CHARMED: return "charmed"
		Status.ALERT: return "alert"
		Status.HOT: return "hot"
		Status.UNKNOWN: return "unknown"
		Status.FROZEN: return "frozen"
		Status.DEFENDING: return "defending"
		Status.BUFF: return "buff"
		Status.LOCKED: return "locked"
		Status.CONFUSED: return "confused"
		Status.DARKNESS: return "darkness"
		Status.SLOWED: return "slowed"
		Status.BLEED: return "bleed"
		_: return "unknown"

static func string_to_status(status_string: String) -> Status:
	"""Convert string to status enum"""
	match status_string.to_lower():
		"acid": return Status.ACID
		"slow": return Status.SLOW
		"shock": return Status.SHOCK
		"surprise": return Status.SURPRISE
		"haste": return Status.HASTE
		"web": return Status.WEB
		"burn": return Status.BURN
		"immobilized": return Status.IMMOBILIZED
		"charmed": return Status.CHARMED
		"alert": return Status.ALERT
		"hot": return Status.HOT
		"frozen": return Status.FROZEN
		"defending": return Status.DEFENDING
		"buff": return Status.BUFF
		"locked": return Status.LOCKED
		"confused": return Status.CONFUSED
		"darkness": return Status.DARKNESS
		"slowed": return Status.SLOWED
		"bleed": return Status.BLEED
		_: return Status.UNKNOWN

static func protection_level_to_string(protection: ProtectionLevel) -> String:
	"""Convert protection level enum to string"""
	match protection:
		ProtectionLevel.NONE: return "none"
		ProtectionLevel.RESISTANCE: return "resistance"
		ProtectionLevel.IMMUNITY: return "immunity"
		_: return "none"
