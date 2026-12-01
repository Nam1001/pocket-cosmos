class_name StagesData
extends RefCounted

## 10 Cosmic Sectors × 5 Stages = 50 Curated Levels.
## Goal types: "orb" (craft target tier), "score" (reach target score), "shatter" (crack all meteorites).
## Modifiers: gravity_scale, wall_bounce, max_drops, seed (pre-placed orbs), meteorites, hurdles.

static func _s(
	id: int, title: String, goal_type: String, target_tier: int, target_count: int,
	target_score: int, tag: String, extra: Dictionary = {}
) -> Dictionary:
	return {
		"id": id,
		"title": title,
		"goal_type": goal_type,
		"target_tier": target_tier,
		"target_count": target_count,
		"target_score": target_score,
		"tag": tag,
		"jar_width": float(extra.get("jar_width", 420.0)),
		"max_drops": int(extra.get("max_drops", 0)),
		"gravity_scale": float(extra.get("gravity", 1.0)),
		"wall_bounce": float(extra.get("wall_bounce", 0.25)),
		"hurdles": extra.get("hurdles", []),
		"seed": extra.get("seed", []),
		"meteorites": extra.get("meteorites", []),
	}


static func get_all_stages() -> Array[Dictionary]:
	return [
		# --- SECTOR 1: DEEP ORBIT (1–5) ---
		_s(1,  "First Spark",     "orb",     4, 1, 0,    "32"),
		_s(2,  "Twin Moons",      "orb",     4, 2, 0,    "2×32"),
		_s(3,  "Tight Orbit",     "orb",     5, 1, 0,    "64 ⇥",  {"jar_width": 330.0}),
		_s(4,  "Meteor Pin",      "orb",     5, 1, 0,    "64 ●",  {"hurdles": [{"type": "pin", "pos": Vector2(270, 500), "radius": 17.0}]}),
		_s(5,  "Earth Arrival",   "orb",     6, 1, 0,    "128🌍", {"earth_chance": 0.16}),

		# --- SECTOR 2: SOLAR NEBULA (6–10) ---
		_s(6,  "Plasma Pinball",  "score",   5, 1, 1000, "1K ⚡",  {"hurdles": [{"type": "bouncy", "pos": Vector2(195, 455), "radius": 18.0}, {"type": "bouncy", "pos": Vector2(345, 555), "radius": 18.0}]}),
		_s(7,  "Orbit Patrol",    "orb",     6, 1, 0,    "128↔",  {"hurdles": [{"type": "moving", "pos": Vector2(270, 465), "radius": 17.0, "amp": 100.0, "speed": 1.45}]}),
		_s(8,  "Fuel Crunch",     "orb",     5, 2, 0,    "2×64🌍",{"jar_width": 400.0, "max_drops": 22, "earth_chance": 0.16}),
		_s(9,  "Twin Trap Rescue","orb",     6, 1, 0,    "128🧩", {"seed": [{"tier": 5, "pos": Vector2(150, 770)}, {"tier": 5, "pos": Vector2(390, 770)}, {"tier": 2, "pos": Vector2(270, 795)}], "hurdles": [{"type": "pin", "pos": Vector2(270, 520), "radius": 16.0}]}),
		_s(10, "Twin Nebula",     "orb",     6, 2, 0,    "2×128", {"earth_chance": 0.14, "hurdles": [{"type": "bouncy", "pos": Vector2(270, 500), "radius": 20.0}]}),

		# --- SECTOR 3: CRYO BELT (11–15) — Low Gravity + Shatter Meteorites ---
		_s(11, "Moon Float",      "orb",     6, 1, 0,    "128☁",  {"gravity": 0.64}),
		_s(12, "Ice Breakers",    "shatter", 4, 2, 0,    "2☄️",   {"gravity": 0.72, "meteorites": [{"pos": Vector2(180, 790), "hp": 1}, {"pos": Vector2(360, 790), "hp": 1}]}),
		_s(13, "Frost Cage",      "shatter", 5, 3, 0,    "3☄️",   {"gravity": 0.70, "meteorites": [{"pos": Vector2(145, 790), "hp": 1}, {"pos": Vector2(270, 790), "hp": 2}, {"pos": Vector2(395, 790), "hp": 1}]}),
		_s(14, "Cryo Rescue",     "orb",     7, 1, 0,    "256🧩", {"gravity": 0.68, "earth_chance": 0.15, "seed": [{"tier": 6, "pos": Vector2(270, 760)}, {"tier": 3, "pos": Vector2(150, 780)}, {"tier": 3, "pos": Vector2(390, 780)}]}),
		_s(15, "Glacier Core",    "shatter", 6, 3, 0,    "3☄️↔",  {"gravity": 0.68, "earth_chance": 0.14, "hurdles": [{"type": "moving", "pos": Vector2(270, 460), "radius": 17.0, "amp": 95.0, "speed": 1.35}], "meteorites": [{"pos": Vector2(165, 790), "hp": 2}, {"pos": Vector2(270, 730), "hp": 2}, {"pos": Vector2(375, 790), "hp": 2}]}),

		# --- SECTOR 4: MAGMA RIFT (16–20) — Hyper Gravity + Fast Slams ---
		_s(16, "Heavy Impact",    "orb",     6, 1, 0,    "128⬇",  {"gravity": 1.50}),
		_s(17, "Volcano Stack",   "score",   5, 1, 1800, "1.8K🧩",{"gravity": 1.45, "seed": [{"tier": 4, "pos": Vector2(160, 780)}, {"tier": 4, "pos": Vector2(380, 780)}, {"tier": 3, "pos": Vector2(270, 785)}]}),
		_s(18, "Magma Slalom",    "orb",     7, 1, 0,    "256●",  {"gravity": 1.40, "hurdles": [{"type": "pin", "pos": Vector2(190, 470), "radius": 16.0}, {"type": "pin", "pos": Vector2(350, 560), "radius": 16.0}]}),
		_s(19, "Lava Rocks",      "shatter", 5, 3, 0,    "3☄️⬇",  {"gravity": 1.45, "max_drops": 28, "meteorites": [{"pos": Vector2(155, 790), "hp": 2}, {"pos": Vector2(270, 790), "hp": 2}, {"pos": Vector2(385, 790), "hp": 2}]}),
		_s(20, "Caldera Boss",    "orb",     7, 1, 0,    "256⚡",  {"gravity": 1.50, "earth_chance": 0.15, "hurdles": [{"type": "bouncy", "pos": Vector2(270, 490), "radius": 20.0}]}),

		# --- SECTOR 5: EMERALD NEBULA (21–25) — Pinball Ricochet Walls ---
		_s(21, "Ricochet Rim",    "orb",     6, 1, 0,    "128🏀", {"wall_bounce": 0.72}),
		_s(22, "Pinball Arcade",  "score",   6, 1, 3200, "3.2K⚡",{"wall_bounce": 0.75, "hurdles": [{"type": "bouncy", "pos": Vector2(180, 440), "radius": 18.0}, {"type": "bouncy", "pos": Vector2(360, 440), "radius": 18.0}, {"type": "bouncy", "pos": Vector2(270, 580), "radius": 18.0}]}),
		_s(23, "Emerald Purge",   "shatter", 5, 4, 0,    "4☄️",   {"wall_bounce": 0.68, "meteorites": [{"pos": Vector2(125, 790), "hp": 1}, {"pos": Vector2(220, 790), "hp": 2}, {"pos": Vector2(320, 790), "hp": 2}, {"pos": Vector2(415, 790), "hp": 1}]}),
		_s(24, "Bio Surge",       "orb",     7, 1, 0,    "256🌍", {"wall_bounce": 0.70, "earth_chance": 0.16, "max_drops": 38}),
		_s(25, "Jade Core",       "orb",     7, 2, 0,    "2×256", {"wall_bounce": 0.72, "earth_chance": 0.15, "hurdles": [{"type": "moving", "pos": Vector2(270, 470), "radius": 17.0, "amp": 100.0, "speed": 1.5}]}),

		# --- SECTOR 6: BINARY SUNSET (26–30) — Pre-Seeded Traps & Budgets ---
		_s(26, "Twin Sun Trap",   "orb",     7, 1, 0,    "256🧩", {"seed": [{"tier": 6, "pos": Vector2(150, 755)}, {"tier": 6, "pos": Vector2(390, 755)}, {"tier": 4, "pos": Vector2(270, 780)}]}),
		_s(27, "Solar Harvest",   "score",   6, 1, 3600, "3.6K",  {"max_drops": 28, "earth_chance": 0.16}),
		_s(28, "Sunset Funnel",   "shatter", 5, 3, 0,    "3☄️⇥",  {"jar_width": 350.0, "meteorites": [{"pos": Vector2(190, 790), "hp": 2}, {"pos": Vector2(270, 735), "hp": 2}, {"pos": Vector2(350, 790), "hp": 2}]}),
		_s(29, "Dual Patrol",     "orb",     7, 1, 0,    "256↔",  {"hurdles": [{"type": "moving", "pos": Vector2(270, 415), "radius": 15.0, "amp": 95.0, "speed": 1.5, "phase": 0.0}, {"type": "moving", "pos": Vector2(270, 575), "radius": 15.0, "amp": 95.0, "speed": 1.5, "phase": 3.14159}]}),
		_s(30, "Eclipse Boss",    "orb",     8, 1, 0,    "512🌍", {"earth_chance": 0.16, "hurdles": [{"type": "bouncy", "pos": Vector2(270, 515), "radius": 19.0}]}),

		# --- SECTOR 7: PULSAR STORM (31–35) — High-Energy Combos ---
		_s(31, "Pulsar Float",    "orb",     7, 1, 0,    "256☁",  {"gravity": 0.65, "wall_bounce": 0.70, "hurdles": [{"type": "bouncy", "pos": Vector2(270, 480), "radius": 18.0}]}),
		_s(32, "Storm Breakers",  "shatter", 5, 4, 0,    "4☄️⚡",  {"earth_chance": 0.15, "hurdles": [{"type": "bouncy", "pos": Vector2(195, 460), "radius": 17.0}, {"type": "bouncy", "pos": Vector2(345, 460), "radius": 17.0}], "meteorites": [{"pos": Vector2(130, 790), "hp": 2}, {"pos": Vector2(225, 790), "hp": 2}, {"pos": Vector2(315, 790), "hp": 2}, {"pos": Vector2(410, 790), "hp": 2}]}),
		_s(33, "Warp Blitz",      "score",   6, 1, 4500, "4.5K",  {"gravity": 1.40, "earth_chance": 0.18, "max_drops": 32}),
		_s(34, "Crossfire",       "orb",     7, 2, 0,    "2×256", {"hurdles": [{"type": "moving", "pos": Vector2(270, 420), "radius": 16.0, "amp": 100.0, "speed": 1.75}, {"type": "pin", "pos": Vector2(190, 580), "radius": 15.0}, {"type": "pin", "pos": Vector2(350, 580), "radius": 15.0}]}),
		_s(35, "Neutron Star",    "orb",     8, 1, 0,    "512↔",  {"earth_chance": 0.15, "hurdles": [{"type": "moving", "pos": Vector2(270, 455), "radius": 17.0, "amp": 105.0, "speed": 1.65}]}),

		# --- SECTOR 8: OBSIDIAN CORE (36–40) — Armored Rocks & Tight Vaults ---
		_s(36, "Tight Vault",     "orb",     7, 1, 0,    "256⇥",  {"jar_width": 330.0, "earth_chance": 0.15}),
		_s(37, "Obsidian Wall",   "shatter", 5, 3, 0,    "3☄️🪨", {"jar_width": 370.0, "meteorites": [{"pos": Vector2(175, 790), "hp": 3}, {"pos": Vector2(270, 790), "hp": 3}, {"pos": Vector2(365, 790), "hp": 3}]}),
		_s(38, "Core Overload",   "orb",     7, 1, 0,    "256🧩", {"seed": [{"tier": 5, "pos": Vector2(140, 770)}, {"tier": 5, "pos": Vector2(270, 770)}, {"tier": 5, "pos": Vector2(400, 770)}, {"tier": 3, "pos": Vector2(205, 705)}, {"tier": 3, "pos": Vector2(335, 705)}], "max_drops": 26}),
		_s(39, "Score Blitz",     "score",   6, 1, 6000, "6K ⚡",  {"earth_chance": 0.18, "wall_bounce": 0.65, "hurdles": [{"type": "bouncy", "pos": Vector2(270, 485), "radius": 20.0}]}),
		_s(40, "Dark Star",       "orb",     8, 1, 0,    "512⇥",  {"jar_width": 355.0, "earth_chance": 0.16, "hurdles": [{"type": "pin", "pos": Vector2(270, 520), "radius": 17.0}]}),

		# --- SECTOR 9: AURORA CROWN (41–45) — Pre-Seeded 256 Rescue & Purges ---
		_s(41, "Aurora Drift",    "orb",     8, 1, 0,    "512🧩", {"gravity": 0.72, "seed": [{"tier": 7, "pos": Vector2(155, 745)}, {"tier": 5, "pos": Vector2(320, 775)}, {"tier": 4, "pos": Vector2(405, 785)}], "earth_chance": 0.16}),
		_s(42, "Crown Purge",     "shatter", 5, 4, 0,    "4☄️↔",  {"hurdles": [{"type": "moving", "pos": Vector2(270, 445), "radius": 16.0, "amp": 95.0, "speed": 1.6}], "meteorites": [{"pos": Vector2(130, 790), "hp": 2}, {"pos": Vector2(225, 790), "hp": 3}, {"pos": Vector2(315, 790), "hp": 3}, {"pos": Vector2(410, 790), "hp": 2}]}),
		_s(43, "Precision Orbit", "orb",     7, 2, 0,    "2×256", {"max_drops": 42, "earth_chance": 0.18, "hurdles": [{"type": "bouncy", "pos": Vector2(205, 505), "radius": 16.0}, {"type": "bouncy", "pos": Vector2(335, 505), "radius": 16.0}]}),
		_s(44, "Solar Finale",    "score",   6, 1, 7500, "7.5K",  {"gravity": 1.35, "earth_chance": 0.20, "hurdles": [{"type": "moving", "pos": Vector2(270, 440), "radius": 16.0, "amp": 100.0, "speed": 1.7}]}),
		_s(45, "Twin Crowns",     "orb",     8, 1, 0,    "512🌍", {"earth_chance": 0.16, "hurdles": [{"type": "moving", "pos": Vector2(270, 430), "radius": 16.0, "amp": 95.0, "speed": 1.6}, {"type": "bouncy", "pos": Vector2(270, 610), "radius": 18.0}]}),

		# --- SECTOR 10: QUANTUM VOID (46–50) — Grand Mastery ---
		_s(46, "Void Gates",      "orb",     8, 1, 0,    "512●",  {"jar_width": 380.0, "earth_chance": 0.16, "hurdles": [{"type": "pin", "pos": Vector2(190, 460), "radius": 16.0}, {"type": "pin", "pos": Vector2(350, 460), "radius": 16.0}, {"type": "bouncy", "pos": Vector2(270, 590), "radius": 18.0}]}),
		_s(47, "Quantum Purge",   "shatter", 6, 4, 0,    "4☄️🪨", {"gravity": 1.30, "earth_chance": 0.16, "meteorites": [{"pos": Vector2(130, 790), "hp": 3}, {"pos": Vector2(225, 790), "hp": 3}, {"pos": Vector2(315, 790), "hp": 3}, {"pos": Vector2(410, 790), "hp": 3}]}),
		_s(48, "Singularity Race","score",   7, 1, 9000, "9K⚡",  {"wall_bounce": 0.72, "earth_chance": 0.20, "max_drops": 44, "hurdles": [{"type": "bouncy", "pos": Vector2(185, 450), "radius": 17.0}, {"type": "bouncy", "pos": Vector2(355, 450), "radius": 17.0}]}),
		_s(49, "Final Rescue",    "orb",     8, 2, 0,    "2×512", {"earth_chance": 0.18, "seed": [{"tier": 7, "pos": Vector2(150, 745)}, {"tier": 7, "pos": Vector2(390, 745)}], "hurdles": [{"type": "moving", "pos": Vector2(270, 445), "radius": 17.0, "amp": 95.0, "speed": 1.8}]}),
		_s(50, "Singularity",     "orb",     9, 1, 0,    "1024👑",{"earth_chance": 0.18, "seed": [{"tier": 7, "pos": Vector2(160, 745)}, {"tier": 6, "pos": Vector2(375, 760)}], "hurdles": [{"type": "moving", "pos": Vector2(270, 430), "radius": 16.0, "amp": 100.0, "speed": 1.6}, {"type": "bouncy", "pos": Vector2(270, 610), "radius": 18.0}]}),
	]


const SECTOR_THEMES: Array[Dictionary] = [
	{"name": "Deep Orbit",     "sub": "Core & Earth Intro",        "accent": Color("#38BDF8"), "bg_base": Color("#070B16"), "nebula_a": Color(0.18, 0.12, 0.42, 0.24), "nebula_b": Color(0.04, 0.28, 0.44, 0.22), "jar_fill": Color(0.06, 0.09, 0.17, 0.74), "rim_outer": Color(0.25, 0.62, 0.96, 0.34), "rim_inner": Color(0.58, 0.80, 1.0, 0.80), "guide": Color(0.45, 0.62, 0.92, 0.06)},
	{"name": "Solar Nebula",   "sub": "Bumpers, Patrols & Rescue", "accent": Color("#FB923C"), "bg_base": Color("#130912"), "nebula_a": Color(0.46, 0.14, 0.18, 0.26), "nebula_b": Color(0.42, 0.24, 0.06, 0.22), "jar_fill": Color(0.13, 0.07, 0.12, 0.74), "rim_outer": Color(0.96, 0.52, 0.24, 0.34), "rim_inner": Color(1.0, 0.76, 0.46, 0.82),  "guide": Color(0.96, 0.64, 0.38, 0.06)},
	{"name": "Cryo Belt",      "sub": "Low-G Float & Meteorites",  "accent": Color("#67E8F9"), "bg_base": Color("#06131C"), "nebula_a": Color(0.08, 0.32, 0.46, 0.26), "nebula_b": Color(0.16, 0.42, 0.52, 0.22), "jar_fill": Color(0.05, 0.12, 0.18, 0.74), "rim_outer": Color(0.32, 0.85, 0.96, 0.34), "rim_inner": Color(0.72, 0.95, 1.0, 0.84),  "guide": Color(0.55, 0.90, 0.98, 0.06)},
	{"name": "Magma Rift",     "sub": "Hyper-G Slams & Stacks",    "accent": Color("#F87171"), "bg_base": Color("#170709"), "nebula_a": Color(0.52, 0.10, 0.08, 0.28), "nebula_b": Color(0.46, 0.22, 0.04, 0.22), "jar_fill": Color(0.16, 0.06, 0.07, 0.76), "rim_outer": Color(0.96, 0.30, 0.22, 0.36), "rim_inner": Color(1.0, 0.58, 0.42, 0.84),  "guide": Color(0.98, 0.42, 0.32, 0.07)},
	{"name": "Emerald Nebula", "sub": "Pinball Ricochet Walls",    "accent": Color("#34D399"), "bg_base": Color("#051410"), "nebula_a": Color(0.05, 0.36, 0.24, 0.26), "nebula_b": Color(0.08, 0.28, 0.36, 0.22), "jar_fill": Color(0.05, 0.13, 0.10, 0.74), "rim_outer": Color(0.16, 0.82, 0.52, 0.34), "rim_inner": Color(0.46, 0.96, 0.74, 0.82), "guide": Color(0.30, 0.85, 0.62, 0.06)},
	{"name": "Binary Sunset",  "sub": "Traps, Cages & Budgets",    "accent": Color("#F472B6"), "bg_base": Color("#160816"), "nebula_a": Color(0.48, 0.14, 0.34, 0.26), "nebula_b": Color(0.44, 0.24, 0.12, 0.22), "jar_fill": Color(0.14, 0.07, 0.14, 0.74), "rim_outer": Color(0.96, 0.42, 0.68, 0.34), "rim_inner": Color(1.0, 0.70, 0.84, 0.82),  "guide": Color(0.96, 0.52, 0.74, 0.06)},
	{"name": "Pulsar Storm",   "sub": "High-Speed Combos",         "accent": Color("#60A5FA"), "bg_base": Color("#070B1E"), "nebula_a": Color(0.14, 0.22, 0.56, 0.28), "nebula_b": Color(0.44, 0.12, 0.42, 0.24), "jar_fill": Color(0.06, 0.08, 0.20, 0.74), "rim_outer": Color(0.32, 0.56, 1.0, 0.36),  "rim_inner": Color(0.68, 0.84, 1.0, 0.84),  "guide": Color(0.48, 0.68, 1.0, 0.07)},
	{"name": "Obsidian Core",  "sub": "Tight Vaults & 3-HP Rocks", "accent": Color("#94A3B8"), "bg_base": Color("#080A10"), "nebula_a": Color(0.16, 0.20, 0.28, 0.24), "nebula_b": Color(0.08, 0.24, 0.30, 0.22), "jar_fill": Color(0.06, 0.07, 0.10, 0.80), "rim_outer": Color(0.48, 0.62, 0.78, 0.34), "rim_inner": Color(0.76, 0.86, 0.96, 0.80), "guide": Color(0.55, 0.65, 0.78, 0.06)},
	{"name": "Aurora Crown",   "sub": "256 Rescues & Purges",      "accent": Color("#A78BFA"), "bg_base": Color("#0A0A1B"), "nebula_a": Color(0.12, 0.38, 0.36, 0.24), "nebula_b": Color(0.32, 0.18, 0.50, 0.24), "jar_fill": Color(0.07, 0.08, 0.17, 0.74), "rim_outer": Color(0.56, 0.48, 0.98, 0.34), "rim_inner": Color(0.64, 0.94, 0.88, 0.82), "guide": Color(0.58, 0.76, 0.96, 0.06)},
	{"name": "Quantum Void",   "sub": "Grand Mastery (46–50)",     "accent": Color("#FDE047"), "bg_base": Color("#090718"), "nebula_a": Color(0.36, 0.10, 0.48, 0.28), "nebula_b": Color(0.06, 0.38, 0.34, 0.26), "jar_fill": Color(0.08, 0.06, 0.16, 0.76), "rim_outer": Color(0.88, 0.68, 0.24, 0.38), "rim_inner": Color(1.0, 0.88, 0.42, 0.86),  "guide": Color(0.84, 0.72, 0.42, 0.07)},
]

static var _cached_stages: Array[Dictionary] = []


static func stage_count() -> int:
	if _cached_stages.is_empty():
		_cached_stages = get_all_stages()
	return _cached_stages.size()


static func get_stage(stage_index: int) -> Dictionary:
	if _cached_stages.is_empty():
		_cached_stages = get_all_stages()
	return _cached_stages[clampi(stage_index, 0, _cached_stages.size() - 1)]


static func get_theme_for_stage(stage_index: int) -> Dictionary:
	var sector := clampi(stage_index / 5, 0, SECTOR_THEMES.size() - 1)
	return SECTOR_THEMES[sector]
