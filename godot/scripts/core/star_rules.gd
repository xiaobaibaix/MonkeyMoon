## VERTICAL SLICE - NOT FOR PRODUCTION
## Validation Question: Can a player learn drag -> snap -> load window -> break ->
## restore -> win -> stars in three small levels with only touch intent?
## Date: 2026-12-21

class_name StarRules
extends RefCounted
## Minimal #11 star arithmetic. Settlement/record copying is owned by AttemptRuntime.
## 3 stars: used<=optimal; 2: used<=optimal+1; else 1; any decoy caps at 2.

const STAR_2_MARGIN := 1
const DECOY_CAP_STARS := 2


static func stars_for(used: int, optimal: int, decoy_used: int) -> int:
	var stars := 3
	if used > optimal:
		stars = 2 if used <= optimal + STAR_2_MARGIN else 1
	if decoy_used >= 1:
		stars = mini(stars, DECOY_CAP_STARS)
	return stars
