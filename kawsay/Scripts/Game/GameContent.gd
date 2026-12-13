class_name GameContent
extends RefCounted
## Datos estáticos del juego: powerups, cartas y coordenadas del atlas de tiles.

const POWERUP_ASENTAMIENTO := "asentamiento"
const POWERUP_RESTAURACION := "restauracion"
const POWERUP_BLOQUEO := "bloqueo"
const POWERUP_SOBREPOBLACION := "sobrepoblacion"
const POWERUP_TYPES: Array[String] = [POWERUP_ASENTAMIENTO, POWERUP_RESTAURACION, POWERUP_BLOQUEO, POWERUP_SOBREPOBLACION]

## Celda del atlas TilesMap.png con el icono/tile de cada powerup.
const POWERUP_ATLAS_COORDS: Dictionary = {
	POWERUP_ASENTAMIENTO: Vector2i(0, 1),
	POWERUP_RESTAURACION: Vector2i(1, 0),
	POWERUP_BLOQUEO: Vector2i(1, 1),
	POWERUP_SOBREPOBLACION: Vector2i(0, 0),
}

## Tiles que dejan los efectos de powerups sobre el tablero.
const TILE_PLAYER_BLOCKED := Vector2i(1, 1)
const TILE_LAVA_FIREBALL := Vector2i(4, 0)
const TILE_LAVA_BURNED := Vector2i(3, 2)
const TILE_LAVA_BLOCKED := Vector2i(4, 3)

const POWERUP_DETAILS: Dictionary = {
	POWERUP_ASENTAMIENTO: {
		"title": "ASENTAMIENTO",
		"player_desc": "Coloca un asentamiento a cualquier distancia en una celda libre (sin lava).\nEfecto: Animación de martillazo.",
		"volcan_desc": "Lanza una bola de fuego a una celda libre.\nEfecto: Convierte a volcán."
	},
	POWERUP_RESTAURACION: {
		"title": "RESTAURACIÓN",
		"player_desc": "Restaura una celda adyacente con lava convirtiéndola en agua.\nEfecto: Animación de lluvia.",
		"volcan_desc": "Genera fuego en una celda del jugador convirtiéndola en lava.\nEfecto: Columna de fuego."
	},
	POWERUP_BLOQUEO: {
		"title": "BLOQUEO",
		"player_desc": "Vuelve una de tus celdas invulnerable para siempre a la restauración.\nEfecto: Animación de martillazo.",
		"volcan_desc": "Vuelve una celda de lava invulnerable para siempre a la restauración.\nEfecto: Expansión de magma."
	},
	POWERUP_SOBREPOBLACION: {
		"title": "SOBREPOBLACIÓN",
		"player_desc": "Se activa con clic. Ocupa dos celdas adyacentes vacías aleatoriamente.\nEfecto: Lluvia de confeti.",
		"volcan_desc": "Lanza 3 bolas de magma a celdas del jugador convirtiéndolas en lava.\nEfecto: Explosiones múltiples."
	},
}

const CARD_DETAILS: Array[Dictionary] = [
	{
		"title": "CARTA DE COMUNIDAD",
		"desc": "Por dos fichas adyacentes aparece una tercera aleatoria en las posiciones disponibles (tanto para ti como para la lava).",
		"texture": preload("res://Sprites/Cards/comunity_card.png"),
	},
	{
		"title": "CARTA DE DOBLE RIESGO",
		"desc": "Produce que el jugador tenga dos turnos, así como que la lava tenga dos turnos.",
		"texture": preload("res://Sprites/Cards/double_card.png"),
	},
	{
		"title": "CARTA DE RESISTENCIA",
		"desc": "Otorga una probabilidad de que aparezcan powerups en el mapa.",
		"texture": preload("res://Sprites/Cards/resistance_card.png"),
	},
]
