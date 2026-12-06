extends Area3D

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body):
	if body.is_in_group("player"):
		body.monte_proximo = self

func _on_body_exited(body):
	if body.is_in_group("player") and body.monte_proximo == self:
		body.monte_proximo = null
