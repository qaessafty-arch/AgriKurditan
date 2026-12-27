class_name HudSigns
## Which sign stands for what on the HUD's buttons.

## Layout id -> Icons name. The buttons carry no text (Stage 2): the icon
## names the action, and changes with it (WORD_ICONS, PROMPT_ICONS).
const ICONS := {"sprint": "sprint", "crouch": "crouch", "dodge": "dodge", "blink": "blink", "jump": "jump",
	"attack": "strike", "power": "pulse", "guard": "guard", "lock": "lock", "power2": "spark",
	"ult": "toll", "titan": "titan", "pause": "pause", "pack": "pack", "item": "potion", "interact": "interact", "shoot": "shoot", "swap": "swap", "reload": "reload"}
## A button's action word (its accessible name) -> the icon that shows it.
const WORD_ICONS := {"JUMP": "jump", "FLY": "fly", "RISE": "rise", "DIVE": "dive", "LEAP": "leap",
	"BREACH": "breach", "DODGE": "dodge", "STRIKE": "strike", "PUNCH": "punch", "STOMP": "stomp",
	"BOULDER": "boulder", "TITAN": "titan", "HOLD": "titan", "REVERT": "revert", "GAIT": "ride", "GALLOP": "sprint", "BRAKE": "brake",
	"LIGHTS": "lamp", "HANDBRAKE": "handbrake", "GO": "gas", "FLAP": "rise", "GLIDE": "fly", "BOOST": "sprint", "LAND": "leap",
	"CLIMB": "rise", "RUN": "sprint", "GO ROUND": "rise"}
## The first word of an interaction prompt -> its icon (the hand otherwise).
const PROMPT_ICONS := {"talk": "talk", "speak": "talk", "listen": "talk", "ask": "talk",
	"open": "open", "enter": "open", "read": "read", "examine": "read", "study": "read",
	"ride": "ride", "mount": "ride", "offer": "offer", "feed": "offer", "give": "offer",
	"travel": "waystone", "return": "waystone", "leave": "waystone"}


## The Icons name for a power id (the spark for an unknown or empty one).
static func power_icon(power_id: String) -> String:
	if power_id == "pulse":
		return "pulse"
	if power_id == "afterbell_toll":
		return "toll"
	return power_id if Icons.has(power_id) else "spark"


## The icon for an interaction prompt, from its first word.
static func prompt_icon(prompt: String) -> String:
	var first := prompt.strip_edges().get_slice(" ", 0).to_lower()
	return PROMPT_ICONS.get(first, "interact")
