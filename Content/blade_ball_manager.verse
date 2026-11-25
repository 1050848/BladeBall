
using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }

# Controls Blade Ball gameplay
blade_ball_manager := class(creative_device):

	# Ball asset and spawn
	@editable
	BallAsset : creative_prop_asset = DefaultCreativePropAsset

	@editable
	BallSpawnPoint : creative_prop = creative_prop{}

	# Spawns Ball when the game starts
	OnBegin<override>()<suspends>:void=
		SpawnResult := SpawnProp(BallAsset, BallSpawnPoint.GetTransform())

		if (SpawnedBall := SpawnResult(0)?):
			Print("Blade Ball spawned successfully!")
		else:
			Print("Failed to spawn Blade Ball.")