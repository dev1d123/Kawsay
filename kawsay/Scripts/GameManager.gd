class_name GameManager
extends RefCounted
## Reglas de turno: colocar fichas, detectar victoria/empate y alternar jugadores.

signal piece_placed(coord: Vector2i, player_id: int)
signal turn_changed(player_id: int)
## player_id = 0 significa empate.
signal game_won(player_id: int)
signal invalid_move(coord: Vector2i)

const DRAW := 0

var board: BoardBase
var current_player: int = 1
var game_over: bool = false
var win_conditions: Array[WinCondition]

func _init(new_board: BoardBase, conditions: Array[WinCondition]) -> void:
	board = new_board
	win_conditions = conditions

## Jugada normal (respeta las reglas de adyacencia) del jugador en turno.
func play_at(coord: Vector2i) -> bool:
	if game_over:
		return false
	if not board.can_place_at(coord):
		invalid_move.emit(coord)
		return false

	board.place_piece(coord, current_player)
	piece_placed.emit(coord, current_player)
	end_turn(current_player)
	return true

## Coloca o reemplaza una ficha sin validar adyacencia (efecto de powerups).
## No termina el turno: llamar a end_turn() después.
func force_piece(coord: Vector2i, player_id: int) -> void:
	board.set_piece(coord, player_id)
	piece_placed.emit(coord, player_id)

## Comprueba victoria/empate tras la acción de player_id y, si sigue la partida, pasa el turno.
func end_turn(player_id: int) -> void:
	if game_over:
		return
	if board.check_win_conditions(player_id, win_conditions):
		_finish(player_id)
	elif not board.has_valid_moves():
		_finish(DRAW)
	else:
		current_player = 2 if player_id == 1 else 1
		turn_changed.emit(current_player)

func _finish(winner_id: int) -> void:
	game_over = true
	game_won.emit(winner_id)

func reset() -> void:
	board.reset()
	current_player = 1
	game_over = false
