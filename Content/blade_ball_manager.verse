
using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Fortnite.com/Playspaces }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/Diagnostics }

# Controls Blade Ball gameplay
blade_ball_manager := class(creative_device):

	@editable
	BallAsset : creative_prop_asset = DefaultCreativePropAsset

	@editable
	BallSpawnPoint : creative_prop = creative_prop{}

	@editable
	BallTravelTime : float = 1.5

	@editable
	DeflectButton : button_device = button_device{}

	var DeflectActive : logic = false

	# Spawns Ball and moves toward players when the game starts
	OnBegin<override>()<suspends>:void=
		SpawnResult := SpawnProp(BallAsset, BallSpawnPoint.GetTransform())

		DeflectButton.InteractedWithEvent.Subscribe(OnDeflect)

		if (Ball := SpawnResult(0)?):
			Print("Blade Ball spawned successfully!")

			loop:
				Players := GetPlayspace().GetPlayers()
				
				# Ball follows players last known position
				if (TargetPlayer := Players[0], TargetCharacter := TargetPlayer.GetFortCharacter[]):
					Ball.MoveTo(TargetCharacter.GetTransform(), BallTravelTime)
				else:
					Sleep(0.25)
		else:
			Print("Failed to spawn Blade Ball.")

	OnDeflect(Agent : agent):void=
		if (DeflectActive = false):
			set DeflectActive = true
			Print("Deflection Active!")
			spawn{EndDeflectWindow()}
		else:
			Print("Deflection is already active.")
	
	EndDeflectWindow()<suspends>:void=
		Sleep(0.5)
		set DeflectActive = false
		Print("Deflection window ended.")