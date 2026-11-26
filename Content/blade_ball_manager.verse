
using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Fortnite.com/Playspaces }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }

# Controls Blade Ball gameplay
blade_ball_manager := class(creative_device):

	# Ball asset and spawn
	@editable
	BallAsset : creative_prop_asset = DefaultCreativePropAsset

	@editable
	BallSpawnPoint : creative_prop = creative_prop{}

	# Spawns Ball and moves toward players when the game starts
	OnBegin<override>()<suspends>:void=
		SpawnResult := SpawnProp(BallAsset, BallSpawnPoint.GetTransform())

		if (Ball := SpawnResult(0)?):
			Print("Blade Ball spawned successfully!")

			loop:
				Players := GetPlayspace().GetPlayers()
				
				if (TargetPlayer := Players[0], TargetCharacter := TargetPlayer.GetFortCharacter[]):
					Ball.MoveTo(TargetCharacter.GetTransform(), 0.25)
				else:
					Sleep(0.25)
		else:
			Print("Failed to spawn Blade Ball.")