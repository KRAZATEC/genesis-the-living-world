extends RefCounted

const PRESETS := ["Balanced Basin", "Resource Scarcity", "Climate Shift", "Arid Plateau", "Cold Forest"]
const SPEEDS := ["1×", "2×", "5×", "10×"]
const QUALITY := ["Low", "Medium", "High"]
const COUNTS := ["Grazers", "Hunters", "Scavengers"]

var seed_text := "101"
var counts := ["160", "15", "25"]
var preset := 0
var quality := 1
var speed := 0

func validate() -> String:
	if not decimal(seed_text):
		return "Use a seed from 0 to 9223372036854775807, digits only."
	if preset not in range(PRESETS.size()) or quality not in range(QUALITY.size()) or speed not in range(SPEEDS.size()):
		return "Choose a listed preset, quality and speed."
	if counts.size() != 3:
		return "Expected three population counts."
	var total := 0
	for s: String in counts:
		if not decimal(s) or s.to_int() > 300:
			return "Each count must be a whole number from 0 to 300."
		total += s.to_int()
	if total < 150 or total > 300:
		return "Total population must be 150–300. Current total: %d." % total
	return ""

static func decimal(s: String) -> bool:
	return s.length() in range(1, 20) and s.is_valid_int() and s.to_int() >= 0 and str(s.to_int()) == s
