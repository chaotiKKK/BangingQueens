extends RefCounted
## Dauer, Aufwand und örtliche Folgen eines Hofauftrags.

const MONTHS := 2
const EFFECT_MONTHS := 6
const GUARDS := 4
const SUPPLY := 3
const ACTIONS := {
	"guard": {"name": "Grenzwache", "office": "Marschall", "cost": 4, "building": "palisade"},
	"supply": {"name": "Vorräte anlegen", "office": "Kämmerer", "cost": 3, "building": "storage"},
	"envoy": {"name": "Gesandtschaft", "office": "Kanzler", "cost": 2, "building": ""},
}
