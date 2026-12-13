class_name PowerupTooltip
extends PanelContainer
## Tooltip con la descripción de un powerup para el jugador y para el volcán.
## El diseño está en Scene/Game/UI/powerup_tooltip.tscn.

## `details` es una entrada de GameContent.POWERUP_DETAILS.
func setup(details: Dictionary) -> void:
	%Title.text = "⚡ PODER: %s ⚡" % details["title"]
	%PlayerDesc.text = details["player_desc"]
	%VolcanDesc.text = details["volcan_desc"]
