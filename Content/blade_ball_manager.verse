
using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Fortnite.com/Playspaces }
using { /Fortnite.com/Game }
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
	DeflectInput : input_trigger_device = input_trigger_device{}

	@editable
	RoundSettings : round_settings_device = round_settings_device{}

	@editable
	DeflectRange : float = 300.0

	@editable
	HitRange : float = 100.0

	var DeflectActiveByPlayer : [agent]logic = map{}
	var DeflectionRegistered : logic = false
	var TargetIndex : int = 0
	var CurrentTravelTime : float = 1.5
	var BallReference : ?creative_prop = false

	var FirstPlayerEliminated : logic = false
	var SecondPlayerEliminated : logic = false
	var RoundActive : logic = true
	var WinnerIndex : int = -1

	TargetChangedEvent : event() = event(){}

	# Spawns Ball and moves toward players when the game starts
	OnBegin<override>()<suspends>:void=
		SpawnResult := SpawnProp(BallAsset, BallSpawnPoint.GetTransform())

		DeflectInput.PressedEvent.Subscribe(OnDeflect)
		RoundSettings.RoundBeginEvent.Subscribe(OnRoundBegin)

		set CurrentTravelTime = BallTravelTime
		
		for (Participant : GetPlayspace().GetParticipants()):
			if (set DeflectActiveByPlayer[Participant] = false):
				Print("Player deflection initialized!")

		if (Ball := SpawnResult(0)?):
			Print("Blade Ball spawned successfully!")
			set BallReference = option{Ball}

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
		if (DeflectActive := DeflectActiveByPlayer[Agent], DeflectActive = false):
			if (set DeflectActiveByPlayer[Agent] = true):
				Print("Deflection Active!")
				spawn{EndDeflectWindow(Agent)}
		else:
			Print("Deflection is already active.")
	
	EndDeflectWindow(Agent : agent)<suspends>:void=
		Sleep(0.5)
		
		if (set DeflectActiveByPlayer[Agent] = false):
			Print("Deflection window ended.")

	MoveBallToTarget(Ball : creative_prop, TargetTransform : transform)<suspends>:void=
		Ball.MoveTo(TargetTransform, CurrentTravelTime)

	WaitForTargetChange()<suspends>:void=
		TargetChangedEvent.Await()

	EndRound(Winner : int):void=
		set RoundActive = false
		set WinnerIndex = Winner

		Players := GetPlayspace().GetParticipants()

		if (Winner = 0, WinningAgent := Players[0]):
			Print("PLAYER 1 WINS!")
			RoundSettings.EndRound(WinningAgent)
		else if (Winner = 1, WinningAgent := Players[1]):
			Print("PLAYER 2 WINS!")
			RoundSettings.EndRound(WinningAgent)
		else:
			Print("DRAW! Both players eliminated.")

	OnRoundBegin(Args : tuple()):void=
		set RoundActive = true
		set FirstPlayerEliminated = false
		set SecondPlayerEliminated = false
		set DeflectionRegistered = false
		set TargetIndex = 0
		set CurrentTravelTime = BallTravelTime
		set WinnerIndex = -1

		for (Participant : GetPlayspace().GetParticipants()):
			if (set DeflectActiveByPlayer[Participant] = false):
				Print("Player deflection reset!")

		if (Ball := BallReference?):
			if (Ball.TeleportTo[BallSpawnPoint.GetTransform()]):
				Print("Ball reset to spawn point!")

		TargetChangedEvent.Signal()
		Print("New round started!")

	MonitorBall(Ball : creative_prop)<suspends>:void=
		loop:
			if (RoundActive = false):
				Sleep(0.1)
			else:
				loop:
					Players := GetPlayspace().GetParticipants()

					if (RoundActive = false):
						break

					if (TargetPlayer := Players[TargetIndex], TargetCharacter := TargetPlayer.GetFortCharacter[]):
						BallPosition := Ball.GetTransform().Translation
						PlayerPosition := TargetCharacter.GetTransform().Translation
						DistanceToPlayer := Distance(BallPosition, PlayerPosition)

						if (TargetDeflectActive := DeflectActiveByPlayer[TargetPlayer]):

							# Successful Deflection
							if (TargetDeflectActive = true, DeflectionRegistered = false, DistanceToPlayer <= DeflectRange):
								set DeflectionRegistered = true

								if (CurrentTravelTime > 0.3):
									NewTravelTime := CurrentTravelTime * 0.9

									if (NewTravelTime < 0.3):
										set CurrentTravelTime = 0.3
									else:
										set CurrentTravelTime = NewTravelTime

									Print("Ball speed increased!")

								# Avoid eliminated targets
								if (TargetIndex = 0):
									if (SecondPlayerEliminated = false, OtherPlayer := Players[1], OtherCharacter := OtherPlayer.GetFortCharacter[]):
										set TargetIndex = 1
										set DeflectionRegistered = false
										TargetChangedEvent.Signal()
										Print("Ball redirected toward second player!")
									else:
										Print("No remaining target.")
								else:
									if (FirstPlayerEliminated = false, OtherPlayer := Players[0], OtherCharacter := OtherPlayer.GetFortCharacter[]):
										set TargetIndex = 0
										set DeflectionRegistered = false
										TargetChangedEvent.Signal()
										Print("Ball redirected toward first player!")
									else:
										Print("No remaining target.")

							# Eliminate player when the ball hits
							else if (TargetDeflectActive = false, DistanceToPlayer <= HitRange):
								set DeflectionRegistered = true

								if (TargetIndex = 0):
									set FirstPlayerEliminated = true
									TargetCharacter.Damage(5000.0)
									Print("First player eliminated!")

									if (SecondPlayerEliminated = false):
										EndRound(1)
									else:
										EndRound(-1)

								else:
									set SecondPlayerEliminated = true
									TargetCharacter.Damage(5000.0)
									Print("Second player eliminated!")

									if (FirstPlayerEliminated = false):
										EndRound(0)
									else:
										EndRound(-1)

					Sleep(0.05)