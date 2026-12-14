class_name WeaponData
## Armas PROVISIONALES para probar los controles (Fase 2).
## No son el diseño final: el arsenal real se decidirá en la Fase 4.

const WEAPONS := [
	{
		"name": "Pistola",
		"automatic": false,
		"fire_rate": 6.0,
		"pellets": 1,
		"spread_deg": 0.0,
		"color": Color(1.0, 0.82, 0.2),
		"shape": [Vector2(-0.8, -0.35), Vector2(0.8, -0.35), Vector2(0.8, -0.05), Vector2(-0.1, -0.05),
			Vector2(-0.25, 0.6), Vector2(-0.65, 0.6), Vector2(-0.55, -0.05), Vector2(-0.8, -0.05)],
	},
	{
		"name": "Escopeta",
		"automatic": false,
		"fire_rate": 1.6,
		"pellets": 8,
		"spread_deg": 5.0,
		"color": Color(1.0, 0.45, 0.15),
		"shape": [Vector2(-1.0, -0.1), Vector2(-0.45, -0.25), Vector2(1.0, -0.25), Vector2(1.0, -0.05),
			Vector2(-0.2, -0.05), Vector2(-0.2, 0.12), Vector2(-0.45, 0.05), Vector2(-1.0, 0.3)],
	},
	{
		"name": "Fusil",
		"automatic": true,
		"fire_rate": 12.0,
		"pellets": 1,
		"spread_deg": 1.0,
		"color": Color(0.25, 0.9, 1.0),
		"shape": [Vector2(-1.0, -0.15), Vector2(-0.5, -0.2), Vector2(0.9, -0.2), Vector2(0.9, -0.05),
			Vector2(0.3, -0.05), Vector2(0.25, 0.4), Vector2(0.05, 0.4), Vector2(0.1, -0.05),
			Vector2(-0.2, -0.05), Vector2(-0.35, 0.3), Vector2(-0.55, 0.3), Vector2(-0.5, 0.05),
			Vector2(-1.0, 0.2)],
	},
	{
		"name": "Lanzador",
		"automatic": false,
		"fire_rate": 1.2,
		"pellets": 1,
		"spread_deg": 0.0,
		"color": Color(1.0, 0.3, 0.85),
		"shape": [Vector2(-0.95, -0.35), Vector2(0.85, -0.35), Vector2(1.0, -0.2), Vector2(1.0, 0.1),
			Vector2(0.85, 0.2), Vector2(0.0, 0.2), Vector2(-0.1, 0.6), Vector2(-0.35, 0.6),
			Vector2(-0.3, 0.2), Vector2(-0.95, 0.2)],
	},
]


static func count() -> int:
	return WEAPONS.size()


static func get_weapon(i: int) -> Dictionary:
	return WEAPONS[clampi(i, 0, WEAPONS.size() - 1)]
