extends "res://scripts/turret.gd"
func hasLineofFire(target: Node) -> bool:
	return gridPosition.x == target.gridPosition.x or gridPosition.y == target.gridPosition.y;

func decideAction(playerTurret: Node):
	if hasLineofFire(playerTurret):
		#faceandShoot(playerTurret);
		pass
	else:
		#moveOneTileToward(playerTurret);
		pass

func moveOneTileToward():
	pass;
	
