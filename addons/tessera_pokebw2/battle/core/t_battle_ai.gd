class_name TBattleAI
extends RefCounted
## A computer player. `choose` gets this side's request and returns a choice in Showdown's syntax, or
## "" for a wait request. A session calls it on its worker thread, so it must not touch nodes.


func choose(request: TBattleRequest) -> String:
	return "" if request.is_wait() else "default"
