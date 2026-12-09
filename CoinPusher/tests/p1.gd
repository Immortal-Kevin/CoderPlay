extends Node3D
var board=preload("res://board.gd").new()
var tick=0
var win=0
var lost=0
func _ready():
	seed(421)
	add_child(board)
	board.seed_board()
func _process(_dt):
	board.render()
func _physics_process(_dt):
	tick+=1
	if tick==90:
		print("stable count ",board.bodies.size()," max speed ",board.bodies.values().map(func(i):return i.b.linear_velocity.length()).max())
	if tick>90: board.move_plate()
	for e in board.collect():
		if e[2]: win+=1
		else: lost+=1
	if tick==540:
		print("P1 count ",board.bodies.size()," win ",win," loss ",lost," leaks ",board.leaks," inverted frames ",board.flips)
		var good=board.center(5.6) and not board.center(-5.601) and win>0 and lost>0 and board.leaks==0 and win+lost+board.bodies.size()==308 and board.flips>0
		get_tree().quit(0 if good else 1)

