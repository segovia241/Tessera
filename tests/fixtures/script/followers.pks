script Followers_Pair {
	actorpairset(2, TRUE, TRAINER_ALLY)
	actorpairgettrid(VAR_RESULT)
	end
}

script Followers_Hold {
	actorpairsetmoveenable(FALSE)
	end
}

script Followers_Release {
	actorpairsetmoveenable(TRUE)
	end
}

script Followers_End {
	actorpairend(DIR_SOUTH)
	end
}
