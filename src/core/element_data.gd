class_name ElementData
extends RefCounted

## ElementData defines chemical elements, compounds, and stoichiometric energy recipes.
## All thermodynamic and elemental properties for Phase 1 simulation live here.

enum Tier {
	TIER_1_LIGHT,       # H, He, C, O (Combustion & light reactions, kW)
	TIER_2_REFINED,     # Acids, Catalysts, Hydrocarbons, Fe (Concentrated synthesis, MW)
	TIER_3_HEAVY,       # Uranium, Plutonium, Fusion reactions (Nuclear, GW)
	TIER_4_EXOTIC       # Stable superheavies, Island of Stability (Cosmic, TW)
}

# --- ELEMENT DEFINITIONS ---
const ELEMENTS: Dictionary = {
	"H": {
		"name": "Hydrogen",
		"symbol": "H",
		"atomic_number": 1,
		"tier": Tier.TIER_1_LIGHT,
		"description": "Lightest and most abundant element. Highly flammable fuel source."
	},
	"He": {
		"name": "Helium",
		"symbol": "He",
		"atomic_number": 2,
		"tier": Tier.TIER_1_LIGHT,
		"description": "Noble gas produced by nuclear fusion."
	},
	"C": {
		"name": "Carbon",
		"symbol": "C",
		"atomic_number": 6,
		"tier": Tier.TIER_1_LIGHT,
		"description": "Fundamental building block for advanced hydrocarbons and structural polymers."
	},
	"O": {
		"name": "Oxygen",
		"symbol": "O",
		"atomic_number": 8,
		"tier": Tier.TIER_1_LIGHT,
		"description": "Powerful oxidizer essential for combustion energy generation."
	},
	"S": {
		"name": "Sulfur",
		"symbol": "S",
		"atomic_number": 16,
		"tier": Tier.TIER_2_REFINED,
		"description": "Volcanic element used to synthesize high-energy industrial acids."
	},
	"Fe": {
		"name": "Iron",
		"symbol": "Fe",
		"atomic_number": 26,
		"tier": Tier.TIER_2_REFINED,
		"description": "Structural metal and catalytic agent for high-pressure chambers."
	},
	"U": {
		"name": "Uranium",
		"symbol": "U",
		"atomic_number": 92,
		"tier": Tier.TIER_3_HEAVY,
		"description": "Heavy radioactive element capable of triggering fission chain reactions."
	},
	"EX_119": {
		"name": "Astralium",
		"symbol": "AsX",
		"atomic_number": 119,
		"tier": Tier.TIER_4_EXOTIC,
		"description": "Theoretical superheavy element from the Island of Stability. Releases immense energy."
	}
}

# --- COMPOUND DEFINITIONS (REACTION PRODUCTS) ---
const COMPOUNDS: Dictionary = {
	"H2O": {
		"name": "Water",
		"formula": "H2O",
		"tier": Tier.TIER_1_LIGHT,
		"description": "Essential solvent and coolant synthesized from hydrogen and oxygen."
	},
	"CH4": {
		"name": "Methane",
		"formula": "CH4",
		"tier": Tier.TIER_1_LIGHT,
		"description": "Dense hydrocarbon fuel used in high-output combustion and alien pylons."
	},
	"CO2": {
		"name": "Carbon Dioxide",
		"formula": "CO2",
		"tier": Tier.TIER_1_LIGHT,
		"description": "Stable oxidation product of hydrocarbon combustion."
	},
	"H2SO4": {
		"name": "Sulfuric Acid",
		"formula": "H2SO4",
		"tier": Tier.TIER_2_REFINED,
		"description": "Corrosive industrial electrolyte for Tier 2 refining and Gamma Spire ignition."
	},
	"Fe2O3": {
		"name": "Iron Oxide (Thermite)",
		"formula": "Fe2O3",
		"tier": Tier.TIER_2_REFINED,
		"description": "Residue of intense thermite oxidation reactions."
	},
	"QUANTUM_CORE": {
		"name": "Quantum Core",
		"formula": "Q-Core",
		"tier": Tier.TIER_4_EXOTIC,
		"description": "Stabilized exotic lattice core capable of sustaining planetary-scale energy grids."
	}
}

# --- REACTION RECIPES (Inputs -> Outputs + Energy Joules) ---
const RECIPES: Dictionary = {
	"combustion_water": {
		"id": "combustion_water",
		"name": "Water Synthesis (Exothermic)",
		"tier": Tier.TIER_1_LIGHT,
		"inputs": { "H": 2.0, "O": 1.0 },
		"outputs": { "H2O": 1.0 },
		"energy_joules": 286000.0,  # ~286 kJ per mol equivalent
		"duration_sec": 1.0,
		"description": "2H + O -> H2O + 286 kJ energy"
	},
	"hydrocarbon_methane": {
		"id": "hydrocarbon_methane",
		"name": "Methane Synthesis",
		"tier": Tier.TIER_1_LIGHT,
		"inputs": { "C": 1.0, "H": 4.0 },
		"outputs": { "CH4": 1.0 },
		"energy_joules": 890000.0,  # ~890 kJ
		"duration_sec": 2.0,
		"description": "C + 4H -> CH4 + 890 kJ energy"
	},
	"methane_combustion": {
		"id": "methane_combustion",
		"name": "Methane Combustion",
		"tier": Tier.TIER_1_LIGHT,
		"inputs": { "CH4": 1.0, "O": 2.0 },
		"outputs": { "CO2": 1.0, "H2O": 2.0 },
		"energy_joules": 1450000.0, # 1.45 MJ
		"duration_sec": 1.8,
		"description": "CH4 + 2O -> CO2 + 2H2O + 1.45 MJ energy"
	},
	"sulfuric_acid": {
		"id": "sulfuric_acid",
		"name": "Sulfuric Acid Refining",
		"tier": Tier.TIER_2_REFINED,
		"inputs": { "S": 1.0, "O": 2.0, "H2O": 1.0 },
		"outputs": { "H2SO4": 1.0 },
		"energy_joules": 3200000.0, # 3.2 MJ
		"duration_sec": 2.5,
		"description": "S + 2O + H2O -> H2SO4 + 3.20 MJ energy"
	},
	"thermite_ignition": {
		"id": "thermite_ignition",
		"name": "Thermite Ignition",
		"tier": Tier.TIER_2_REFINED,
		"inputs": { "Fe": 2.0, "O": 3.0 },
		"outputs": { "Fe2O3": 1.0 },
		"energy_joules": 6500000.0, # 6.5 MJ
		"duration_sec": 3.0,
		"description": "2Fe + 3O -> Fe2O3 + 6.50 MJ energy"
	},
	"hydrogen_fusion": {
		"id": "hydrogen_fusion",
		"name": "Proton-Proton Fusion",
		"tier": Tier.TIER_3_HEAVY,
		"inputs": { "H": 4.0 },
		"outputs": { "He": 1.0 },
		"energy_joules": 25000000.0, # 25 MJ
		"duration_sec": 3.0,
		"description": "4H -> He + 25 MJ thermonuclear energy"
	},
	"helium_breeder": {
		"id": "helium_breeder",
		"name": "Helium-Iron Breeder",
		"tier": Tier.TIER_3_HEAVY,
		"inputs": { "He": 2.0, "Fe": 1.0 },
		"outputs": { "U": 1.0 },
		"energy_joules": 120000000.0, # 120 MJ
		"duration_sec": 6.0,
		"description": "2He + Fe -> U + 120 MJ breeder synthesis"
	},
	"uranium_fission": {
		"id": "uranium_fission",
		"name": "Uranium Fission Reaction",
		"tier": Tier.TIER_3_HEAVY,
		"inputs": { "U": 1.0 },
		"outputs": {},
		"energy_joules": 500000000.0, # 500 MJ
		"duration_sec": 5.0,
		"description": "Induced fission releasing massive subatomic energy"
	},
	"astral_annihilation": {
		"id": "astral_annihilation",
		"name": "Superheavy Element Stabilization",
		"tier": Tier.TIER_4_EXOTIC,
		"inputs": { "EX_119": 1.0, "He": 2.0 },
		"outputs": {},
		"energy_joules": 10000000000.0, # 10 GJ (Gigajoules)
		"duration_sec": 4.0,
		"description": "Cosmic lattice reaction producing planetary-scale terawatts"
	},
	"zero_point_catalysis": {
		"id": "zero_point_catalysis",
		"name": "Zero-Point Catalysis",
		"tier": Tier.TIER_4_EXOTIC,
		"inputs": { "EX_119": 2.0, "H2SO4": 1.0, "CH4": 2.0 },
		"outputs": { "QUANTUM_CORE": 1.0 },
		"energy_joules": 85000000000.0, # 85 GJ
		"duration_sec": 6.0,
		"description": "2AsX + H2SO4 + 2CH4 -> Quantum Core + 85 GJ energy"
	}
}

static func get_element(id: String) -> Dictionary:
	return ELEMENTS.get(id, {})

static func get_compound(id: String) -> Dictionary:
	return COMPOUNDS.get(id, {})

static func get_substance_name(id: String) -> String:
	if ELEMENTS.has(id):
		return str(ELEMENTS[id].get("name", id))
	if COMPOUNDS.has(id):
		return str(COMPOUNDS[id].get("name", id))
	return id

static func get_substance_color(id: String) -> Color:
	match id:
		"H": return Color(0.25, 0.9, 1.0)
		"He": return Color(0.65, 0.95, 1.0)
		"C": return Color(0.75, 0.75, 0.78)
		"O": return Color(0.2, 0.55, 1.0)
		"S": return Color(0.95, 0.85, 0.2)
		"Fe": return Color(0.85, 0.48, 0.28)
		"U": return Color(0.35, 1.0, 0.25)
		"EX_119": return Color(0.9, 0.3, 1.0)
		"H2O": return Color(0.3, 0.72, 1.0)
		"CH4": return Color(0.98, 0.62, 0.25)
		"CO2": return Color(0.68, 0.72, 0.78)
		"H2SO4": return Color(0.9, 0.95, 0.22)
		"Fe2O3": return Color(0.82, 0.36, 0.22)
		"QUANTUM_CORE": return Color(1.0, 0.45, 0.95)
	return Color(0.9, 0.85, 0.5)

static func get_recipe(id: String) -> Dictionary:
	return RECIPES.get(id, {})

static func get_all_recipes() -> Array:
	return RECIPES.values()
