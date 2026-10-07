class_name TowerGathering
extends Marker3D

# Where one circle of the roster stands about the Tower while they are not marching: a spot on
# one of its floors (the floor read off the marker's height) and the ids of the Characters who
# gather there, each seated on the free post of solid floor nearest it and turned toward it. The
# circles are placeholders, Roberto's to move or change in the editor; anyone on the roster in
# no circle waits on the ground floor (Tower.settle_folk()).

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var members: Array[StringName] = []
