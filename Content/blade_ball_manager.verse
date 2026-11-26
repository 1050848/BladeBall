
using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Fortnite.com/Playspaces }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }

# Controls Blade Ball gameplay
blade_ball_manager := class(creative_device):

	# Ball asset, spawn, and speed
	@editable
	BallAsset : creative_prop_asset = DefaultCreativePropAsset

	@editable
	BallSpawnPoint : creative_prop = creative_prop{}

	@editable
	BallTravelTime : float = 1.5

	# Spawns Ball and moves toward players when the game starts
	OnBegin<override>()<suspends>:void=
		SpawnResult := SpawnProp(BallAsset, BallSpawnPoint.GetTransform())

		if (Ball := SpawnResult(0)?):
			Print("Blade Ball spawned successfully!")

			loop:
				Players := GetPlayspace().GetPlayers()
				
				# Ball follows players last known position
				if (TargetPlayer := Players[0], TargetCharacter := TargetPlayer.GetFortCharacter[]):
					Print("Ball launched toward player!")
					Ball.MoveTo(TargetCharacter.GetTransform(), BallTravelTime)
				else:
					Sleep(0.25)
		else:
			Print("Failed to spawn Blade Ball.")