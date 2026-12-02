using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Fortnite.com/Playspaces }
using { /Fortnite.com/Game }
using { /Verse.org/Simulation }
using { /Verse.org/Verse }
using { /UnrealEngine.com/Temporary/Diagnostics }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/UI }

# Stores round info
var PlayerRoundWins : weak_map(player, int) = map{}
var PlayerLastCompletedRound : weak_map(player, int) = map{}

# Formats the leaderboard text
ScoreboardMessage<localizes>(PlayerOne : agent, PlayerOneScore : int, PlayerTwo : agent, PlayerTwoScore : int) : message =
	"BLADE BALL  |  {PlayerOne}: {PlayerOneScore}  |  {PlayerTwo}: {PlayerTwoScore}"
ScoreboardWaitingMessage<localizes>(PlayerOne : agent, PlayerOneScore : int) : message =
	"BLADE BALL  |  {PlayerOne}: {PlayerOneScore}  |  Waiting for player..."

# Match-end screen messages
MatchEndHiddenMessage<localizes>():message =
	""

MatchEndWinnerMessage<localizes>(Winner : agent, PlayerOne : agent, PlayerOneScore : int, PlayerTwo : agent, PlayerTwoScore : int) : message =
	"MATCH OVER\n{Winner} WINS!\n\nFINAL SCORE\n{PlayerOne}: {PlayerOneScore}  |  {PlayerTwo}: {PlayerTwoScore}"

MatchEndDrawMessage<localizes>(PlayerOne : agent, PlayerOneScore : int, PlayerTwo : agent, PlayerTwoScore : int) : message =
	"MATCH OVER\nDRAW!\n\nFINAL SCORE\n{PlayerOne}: {PlayerOneScore}  |  {PlayerTwo}: {PlayerTwoScore}"

CountdownHiddenMessage<localizes>():message =
	""

CountdownNumberMessage<localizes>(Count : int):message =
	"{Count}..."

CountdownGoMessage<localizes>():message =
	"GO!"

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

	@editable
	TotalRounds : int = 5


	var DeflectActiveByPlayer : [agent]logic = map{}
	var DeflectionRegistered : logic = false
	var TargetIndex : int = 0
	var CurrentTravelTime : float = 1.5
	var BallReference : ?creative_prop = false
	var FirstPlayerEliminated : logic = false
	var SecondPlayerEliminated : logic = false
	var RoundActive : logic = true
	var WinnerIndex : int = -1
	var CurrentRound : int = 1
	var ScoreboardWidgets : [player]text_block = map{}
	var MatchEndWidgets : [player]text_block = map{}
	var CountdownWidgets : [player]text_block = map{}

	TargetChangedEvent : event() = event(){}

	# Spawns Ball and moves toward players when the game starts
	OnBegin<override>()<suspends>:void=
		SpawnResult := SpawnProp(BallAsset, BallSpawnPoint.GetTransform())

		DeflectInput.PressedEvent.Subscribe(OnDeflect)
		RoundSettings.RoundBeginEvent.Subscribe(OnRoundBegin)

		# Initialize player score data
		HumanPlayers := GetPlayspace().GetPlayers()

		for (Player : HumanPlayers):
			if:
				not PlayerRoundWins[Player]
				set PlayerRoundWins[Player] = 0

			if:
				not PlayerLastCompletedRound[Player]
				set PlayerLastCompletedRound[Player] = 0

		# Create a scoreboard for each player
		for (Player : HumanPlayers):
			CreateScoreboard(Player)
			CreateMatchEndScreen(Player)
			CreateCountdownScreen(Player)

		RefreshScoreboard()

		# Determine the current round
		var HighestCompletedRound : int = 0

		for (Player : HumanPlayers):
			if (CompletedRound := PlayerLastCompletedRound[Player], CompletedRound > HighestCompletedRound):
				set HighestCompletedRound = CompletedRound

		# Reset scores after the previous five-round match
		if (HighestCompletedRound >= TotalRounds):
			for (Player : HumanPlayers):
				if (set PlayerRoundWins[Player] = 0):
					Print("Player score reset!")

				if (set PlayerLastCompletedRound[Player] = 0):
					Print("Round progress reset!")

			set HighestCompletedRound = 0

		set CurrentRound = HighestCompletedRound + 1

		Print("Starting Round {CurrentRound} of {TotalRounds}!")

		set CurrentTravelTime = BallTravelTime
		
		for (Participant : GetPlayspace().GetParticipants()):
			if (set DeflectActiveByPlayer[Participant] = false):
				Print("Player deflection initialized!")

		if (Ball := SpawnResult(0)?):
			Print("Blade Ball spawned successfully!")
			set BallReference = option{Ball}

			spawn{MonitorBall(Ball)}

			loop:
				if (RoundActive = false):
					Sleep(0.1)
				else:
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

	# Adds a win to a player
	RecordRoundWin(Agent : agent)<decides><transacts>:int=
		Player := player[Agent]
		Player.IsActive[]
		CurrentWins := PlayerRoundWins[Player]
		NewWins := CurrentWins + 1
		set PlayerRoundWins[Player] = NewWins
		NewWins

	# Records the round completed by a player
	UpdateLastCompletedRound(Agent : agent, CompletedRound : int)<decides><transacts>:void=
		Player := player[Agent]
		Player.IsActive[]
		set PlayerLastCompletedRound[Player] = CompletedRound

	# Creates the scoreboard for one player
	CreateScoreboard(Player : player):void=
		if (PlayerUI := GetPlayerUI[Player]):
			ScoreText := text_block:
				DefaultText := ScoreboardWaitingMessage(Player, 0)

			ScoreboardCanvas := canvas:
				Slots := array:
					canvas_slot:
						Anchors := anchors:
							Minimum := vector2{X := 0.5, Y := 0.05}
							Maximum := vector2{X := 0.5, Y := 0.05}
						Offsets := margin{Left := -250.0, Top := 0.0, Right := 500.0, Bottom := 40.0}
						Alignment := vector2{X := 0.5, Y := 0.0}
						SizeToContent := true
						Widget := ScoreText

			PlayerUI.AddWidget(ScoreboardCanvas)

			if (set ScoreboardWidgets[Player] = ScoreText):
				Print("Scoreboard created!")

	# Creates the match-end screen for one player
	CreateMatchEndScreen(Player : player):void=
		if (PlayerUI := GetPlayerUI[Player]):
			MatchEndText := text_block:
				DefaultText := MatchEndHiddenMessage()

			MatchEndCanvas := canvas:
				Slots := array:
					canvas_slot:
						Anchors := anchors:
							Minimum := vector2{X := 0.5, Y := 0.5}
							Maximum := vector2{X := 0.5, Y := 0.5}
						Offsets := margin{Left := -350.0, Top := -100.0, Right := 700.0, Bottom := 200.0}
						Alignment := vector2{X := 0.5, Y := 0.5}
						SizeToContent := true
						Widget := MatchEndText

			PlayerUI.AddWidget(MatchEndCanvas)

			if (set MatchEndWidgets[Player] = MatchEndText):
				Print("Match-end screen created!")

	# Creates countdown screen
	CreateCountdownScreen(Player : player):void=
		if (PlayerUI := GetPlayerUI[Player]):
			CountdownText := text_block:
				DefaultText := CountdownHiddenMessage()

			CountdownCanvas := canvas:
				Slots := array:
					canvas_slot:
						Anchors := anchors:
							Minimum := vector2{X := 0.5, Y := 0.5}
							Maximum := vector2{X := 0.5, Y := 0.5}
						Offsets := margin{Left := -150.0, Top := -50.0, Right := 300.0, Bottom := 100.0}
						Alignment := vector2{X := 0.5, Y := 0.5}
						SizeToContent := true
						Widget := CountdownText

			PlayerUI.AddWidget(CountdownCanvas)

			if (set CountdownWidgets[Player] = CountdownText):
				Print("Countdown screen created!")

	# Updates countdown text for everyone
	UpdateCountdown(Text : message):void=
		for (Player : GetPlayspace().GetPlayers()):
			if (CountdownText := CountdownWidgets[Player]):
				CountdownText.SetText(Text)

	# Runs the 3-second countdown
	RunRoundCountdown()<suspends>:void=
		UpdateCountdown(CountdownNumberMessage(3))
		Sleep(1.0)

		UpdateCountdown(CountdownNumberMessage(2))
		Sleep(1.0)

		UpdateCountdown(CountdownNumberMessage(1))
		Sleep(1.0)

		UpdateCountdown(CountdownGoMessage())
		Sleep(0.75)

		UpdateCountdown(CountdownHiddenMessage())

		set RoundActive = true
		TargetChangedEvent.Signal()
		Print("Round countdown finished!")

	# Updates every player's scoreboard
	RefreshScoreboard():void=
		Players := GetPlayspace().GetPlayers()

		for (Player : Players):
			if (ScoreText := ScoreboardWidgets[Player]):

				# Two real players are present
				if (PlayerOne := Players[0], PlayerTwo := Players[1]):
					var PlayerOneScore : int = 0
					var PlayerTwoScore : int = 0

					if (Score := PlayerRoundWins[PlayerOne]):
						set PlayerOneScore = Score

					if (Score := PlayerRoundWins[PlayerTwo]):
						set PlayerTwoScore = Score

					ScoreText.SetText(ScoreboardMessage(PlayerOne, PlayerOneScore, PlayerTwo, PlayerTwoScore))

				# Only one real player is present
				else if (PlayerOne := Players[0]):
					var PlayerOneScore : int = 0

					if (Score := PlayerRoundWins[PlayerOne]):
						set PlayerOneScore = Score

					ScoreText.SetText(ScoreboardWaitingMessage(PlayerOne, PlayerOneScore))

	# Displays the final match results
	ShowMatchEndScreen():void=
		Players := GetPlayspace().GetPlayers()

		if (PlayerOne := Players[0], PlayerTwo := Players[1]):
			var PlayerOneScore : int = 0
			var PlayerTwoScore : int = 0

			if (Score := PlayerRoundWins[PlayerOne]):
				set PlayerOneScore = Score

			if (Score := PlayerRoundWins[PlayerTwo]):
				set PlayerTwoScore = Score

			if (PlayerOneScore > PlayerTwoScore):
				for (Player : Players):
					if (MatchEndText := MatchEndWidgets[Player]):
						MatchEndText.SetText(MatchEndWinnerMessage(PlayerOne, PlayerOne, PlayerOneScore, PlayerTwo, PlayerTwoScore))

			else if (PlayerTwoScore > PlayerOneScore):
				for (Player : Players):
					if (MatchEndText := MatchEndWidgets[Player]):
						MatchEndText.SetText(MatchEndWinnerMessage(PlayerTwo, PlayerOne, PlayerOneScore, PlayerTwo, PlayerTwoScore))

			else:
				for (Player : Players):
					if (MatchEndText := MatchEndWidgets[Player]):
						MatchEndText.SetText(MatchEndDrawMessage(PlayerOne, PlayerOneScore, PlayerTwo, PlayerTwoScore))

	EndRound(Winner : int):void=
		set RoundActive = false

		if (CurrentRound >= TotalRounds):
			ShowMatchEndScreen()

		set WinnerIndex = Winner

		Players := GetPlayspace().GetParticipants()

		# Record completed round for all real players
		for (Participant : Players):
			if (UpdateLastCompletedRound[Participant, CurrentRound]):
				Print("Round progress saved!")

		if (Winner = 0, WinningAgent := Players[0]):
			if (NewScore := RecordRoundWin[WinningAgent]):
				Print("PLAYER 1 WINS!")
				Print("Player 1 Score: {NewScore}")

				if (PlayerTwo := player[Players[1]], ScoreTwo := PlayerRoundWins[PlayerTwo]):
					Print("Player 2 Score: {ScoreTwo}")

			RefreshScoreboard()

			RoundSettings.EndRound(WinningAgent)

		else if (Winner = 1, WinningAgent := Players[1]):
			if (NewScore := RecordRoundWin[WinningAgent]):
				Print("PLAYER 2 WINS!")
				Print("Player 2 Score: {NewScore}")

				if (PlayerOne := player[Players[0]], ScoreOne := PlayerRoundWins[PlayerOne]):
					Print("Player 1 Score: {ScoreOne}")
			RefreshScoreboard()

			RoundSettings.EndRound(WinningAgent)

		else:
			Print("DRAW! Both players eliminated.")

	OnRoundBegin(Args : tuple()):void=
		set RoundActive = false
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

		spawn{RunRoundCountdown()}
		Print("New round countdown started!")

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