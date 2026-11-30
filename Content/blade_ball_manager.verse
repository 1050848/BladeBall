
using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Fortnite.com/Playspaces }
using { /Verse.org/Simulation }
using { /Verse.org/Verse }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/SpatialMath }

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

	@editable
	DeflectRange : float = 300.0

	var DeflectActive : logic = false
	var DeflectionRegistered : logic = false
	var TargetIndex : int = 0
	var CurrentTravelTime : float = 1.5

	TargetChangedEvent : event() = event{}

	# Spawns Ball and moves toward players when the game starts
	OnBegin<override>()<suspends>:void=
		SpawnResult := SpawnProp(BallAsset, BallSpawnPoint.GetTransform())

		DeflectButton.InteractedWithEvent.Subscribe(OnDeflect)

		set CurrentTravelTime = BallTravelTime

		if (Ball := SpawnResult(0)?):
			Print("Blade Ball spawned successfully!")

			spawn{MonitorBall(Ball)}

			loop:
				Players := GetPlayspace().GetParticipants()
				
				# Ball follows players last known position
				if (TargetPlayer := Players[TargetIndex], TargetCharacter := TargetPlayer.GetFortCharacter[]):
					race:
						MoveBallToTarget(Ball, TargetCharacter.GetTransform())
						WaitForTargetChange()
				else:
					Sleep(0.25)
		else:
			Print("Failed to spawn Blade Ball.")

	# Deflection ability
	OnDeflect(Agent : agent):void=
		if (DeflectActive = false):
			set DeflectActive = true
			set DeflectionRegistered = false
			Print("Deflection Active!")
			spawn{EndDeflectWindow()}
		else:
			Print("Deflection is already active.")
	
	EndDeflectWindow()<suspends>:void=
		Sleep(0.5)
		set DeflectActive = false
		Print("Deflection window ended.")

	MoveBallToTarget(Ball : creative_prop, TargetTransform : transform)<suspends>:void=
		Ball.MoveTo(TargetTransform, CurrentTravelTime)

	WaitForTargetChange()<suspends>:void=
		TargetChangedEvent.Await()

	MonitorBall(Ball : creative_prop)<suspends>:void=
		loop:
			Players := GetPlayspace().GetParticipants()

			# Detects if ball is actually deflected
			if (DeflectActive = true, DeflectionRegistered = false, TargetPlayer := Players[TargetIndex], TargetCharacter := TargetPlayer.GetFortCharacter[]):
				BallPosition := Ball.GetTransform().Translation
				PlayerPosition := TargetCharacter.GetTransform().Translation
				DistanceToPlayer := Distance(BallPosition, PlayerPosition)

				if (DistanceToPlayer <= DeflectRange):
					set DeflectionRegistered = true

					#Increase ball speed
					if (CurrentTravelTime > 0.3):
						NewTravelTime := CurrentTravelTime * 0.9

						if (NewTravelTime < 0.3):
							set CurrentTravelTime = 0.3
						else:
							set CurrentTravelTime = NewTravelTime

						Print("Ball speed increased!")

					# Deflects ball towards other players
					if (TargetIndex = 0):
						if (OtherPlayer := Players[1], OtherCharacter := OtherPlayer.GetFortCharacter[]):
							set TargetIndex = 1
							TargetChangedEvent.Signal()
							Print("Ball redirected toward second player!")
						else:
							Print("No second player available.")
					else:
						if (OtherPlayer := Players[0], OtherCharacter := OtherPlayer.GetFortCharacter[]):
							set TargetIndex = 0
							TargetChangedEvent.Signal()
							Print("Ball redirected toward first player!")

			Sleep(0.05)