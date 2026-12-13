class_name CardInfoPanel
extends PanelContainer
## Panel con título y descripción de una carta (hover en el HUD y revelado de la ruleta).

## `card` es una entrada de GameContent.CARD_DETAILS.
func setup(card: Dictionary) -> void:
	%Title.text = card["title"]
	%Desc.text = card["desc"]
