Scriptname NahIDWinBridge extends Quest
{ NAH-I-D-WIN - ponte minima. A DLL faz todas as contas (poise e postura) e envia UM evento de mod
  ("NahIDWin_Stagger") so quando e preciso reagir:
   tipo 1,2,3 = stagger leve / medio / pesado  -> lanca um de tres feiticos de stagger do jogo
   tipo 4     = BleedOut (a postura quebrou)   -> toca a animacao de ajoelhado durante alguns segundos
   tipo 5     = stagger pesado + empurrao (golpe forte, criatura gigante)
   tipo 6     = parry perfeito do jogador      -> faiscas e som (do pacote de efeitos)
   tipo 7     = exaustao (estamina a zero)     -> jogador: sem atacar e sem regenerar por uns segundos; NPC: stagger pesado
  O jogador tambem usa eventos de animacao (um por balanco, golpe forte). Parry, furia e dano de vida sao feitos na DLL.
  Nao ha ciclos nem consultas repetidas. }

Spell sp1
Spell sp2
Spell sp3
Explosion exParryPerf
Explosion exParryNorm
Explosion exBlock
float lastFxAt = 0.0

Event OnInit()
	RegisterForModEvent("NahIDWin_Stagger", "OnNahStagger")
	RegisterForModEvent("NahIDWin_Load", "OnNahLoad")
	RegisterForModEvent("NahIDWin_Life", "OnNahLife")
	RegisterForModEvent("NahIDWin_BossLife", "OnNahBossLife")
	RegisterForModEvent("NahIDWin_Execute", "OnNahExecute")
	RegisterForModEvent("NahIDWin_Reflect", "OnNahReflect")
	RegisterForModEvent("NahIDWin_Dispel", "OnNahDispel")
	RegisterForModEvent("NahIDWin_Perilous", "OnNahPerilous")
	RegisterForModEvent("NahIDWin_Exhaust", "OnNahExhaust")
	RegisterForModEvent("NahIDWin_Repair", "OnNahRepair")
	RegisterForModEvent("NahIDWin_Regen", "OnNahRegen")
	RegisterForModEvent("NahIDWin_Mark", "OnNahMark")
	RegisterForModEvent("NahIDWin_Recover", "OnNahRecover")
	RegisterForModEvent("NahIDWin_Switch", "OnNahSwitch")
	RegisterForModEvent("NahIDWin_ParryFX", "OnNahParryFX")
	RegisterForSleep()
	RegisterInputs()
	RegisterForSingleUpdate(0.5)
	NahIDWinNative.ScriptReady()
	; New game: the DLL's load message can arrive before this script exists, so the load setup runs from OnUpdate (two passes).
	sInitStage = 0
	sInitAt = Utility.GetCurrentRealTime() + 6.0
EndEvent

int sInitStage = 2
float sInitAt = 0.0

; Same setup as OnNahLoad but without blocking waits.
Function LateInit()
	RegisterInputs()
	ZeroVanillaCosts()
	NahIDWinNative.Log("bridge 0.49.1: late init pass " + sInitStage)
EndFunction

; A DLL avisa quando um save e carregado: os registos de animacao perdem-se, entao registamos de novo.
Function OnNahLoad(string eventName, string strArg, float numArg, Form sender)
	; saves antigos nao tem os registos novos (OnInit so corre em jogos novos): registamos sempre
	exNotified = false
	deepIdle = false
	idleSince = Utility.GetCurrentRealTime()
	RegisterForModEvent("NahIDWin_Stagger", "OnNahStagger")
	RegisterForModEvent("NahIDWin_Life", "OnNahLife")
	RegisterForModEvent("NahIDWin_BossLife", "OnNahBossLife")
	RegisterForModEvent("NahIDWin_Execute", "OnNahExecute")
	RegisterForModEvent("NahIDWin_Reflect", "OnNahReflect")
	RegisterForModEvent("NahIDWin_Dispel", "OnNahDispel")
	RegisterForModEvent("NahIDWin_Perilous", "OnNahPerilous")
	RegisterForModEvent("NahIDWin_Exhaust", "OnNahExhaust")
	RegisterForModEvent("NahIDWin_Repair", "OnNahRepair")
	RegisterForModEvent("NahIDWin_Regen", "OnNahRegen")
	RegisterForModEvent("NahIDWin_Mark", "OnNahMark")
	RegisterForModEvent("NahIDWin_Recover", "OnNahRecover")
	RegisterForModEvent("NahIDWin_Switch", "OnNahSwitch")
	RegisterForModEvent("NahIDWin_ParryFX", "OnNahParryFX")
	RegisterForSleep()
	NahIDWinNative.SetLivesUsed(livesUsed)
	executing = false
	if speedCut > 0.0
		Game.GetPlayer().ModActorValue("SpeedMult", speedCut)
	endif
	speedCut = 0.0
	if atkCut > 0.0
		Game.GetPlayer().ModActorValue("WeaponSpeedMult", atkCut)
	endif
	atkCut = 0.0
	if ctrlHeld
		Game.EnablePlayerControls(true, true, true, true, true, true, true, true, 0)
		ctrlHeld = false
		NahIDWinNative.Log("controls: released the controls this mod had disabled before the save")
	endif
	RefreshPerf()
	exhaustedNow = false
	NahIDWinNative.ExhaustEnded()
	if NahIDWinNative.IniGetF("Exhaustion", "RepairSpeedOnLoad", 0.0) > 0.5
		; one-shot repair: set SpeedMult back to its base value, then switch the option off
		Actor plr = Game.GetPlayer()
		float baseSp = plr.GetBaseActorValue("SpeedMult")
		float curSp = plr.GetActorValue("SpeedMult")
		if Math.Abs(curSp - baseSp) > 0.5
			plr.ModActorValue("SpeedMult", baseSp - curSp)
		endif
		NahIDWinNative.IniSetF("Exhaustion", "RepairSpeedOnLoad", 0.0)
		NahIDWinNative.Log("speed repaired " + curSp + " -> " + baseSp)
	endif
	lastRegen = -1.0
	sInitStage = 2
	RegisterInputs()
	RegisterForSingleUpdate(0.5)
	NahIDWinNative.Log("bridge 0.49.1: eventos de mod e de animacao registados")
	; o Inpa reaplica os Game Settings dele ao carregar (bloqueio dos NPCs a 0.60); depois disso repomos o valor escolhido no menu
	Utility.Wait(8.0)
	ApplyNpcBlock()
EndFunction

Function ApplyNpcBlock()
	; v0.24.2: NPC block game settings are left vanilla
	ZeroVanillaCosts()
EndFunction

; v0.23: o mod passa a cobrar os custos de estamina (golpe, bash, bloqueio); os do jogo ficam a zero (os Game Settings nao ficam gravados no save)
Function ZeroVanillaCosts()
	if !NahIDWinNative.ModActive()
		return
	endif
	OwnExecution()
	if NahIDWinNative.IniGetF("Interruptores", "Stamina", 1.0) < 0.5
		return
	endif
	; v0.29.12: os Game Settings de custo e de regeneracao de estamina sao aplicados e repostos pela DLL
	OwnStamina()
EndFunction

; v0.29.3: a regeneracao de estamina e do NahIDWin (o Inpa ja nao mexe em StaminaRate nem nestes dois Game Settings).
; [Stamina] CombatRegenGMST = fCombatStaminaRegenRateMult (vanilla 0.35), RegenDelayMax = fStaminaRegenDelayMax, DamagedRegenDelay = fDamagedStaminaRegenDelay,
; PlayerStaminaRate = taxa base minima do jogador (repara saves onde o Inpa a deixou a zero). OwnRegen=0 desliga tudo isto.
Function OwnStamina()
	if NahIDWinNative.IniGetF("Stamina", "OwnRegen", 1.0) < 0.5
		return
	endif
	Actor pl = Game.GetPlayer()
	float want = NahIDWinNative.IniGetF("Stamina", "PlayerStaminaRate", 5.0)
	float have = pl.GetBaseActorValue("StaminaRate")
	if have < want
		pl.SetActorValue("StaminaRate", want)
		NahIDWinNative.Log("StaminaRate of the player " + have + " -> " + want)
	endif
EndFunction

Function SetOwnGmst(string gmstName, float v)
	float before = Game.GetGameSettingFloat(gmstName)
	RememberGmst(gmstName, before)
	if Math.Abs(before - v) > 0.0001
		Game.SetGameSettingFloat(gmstName, v)
		NahIDWinNative.Log("GMST " + gmstName + ": " + before + " -> " + v)
	endif
EndFunction

; v0.28.0: os valores originais ficam guardados para os repor se o mod for desligado no menu (nao ha reinicio do jogo).
float[] gmstOrig
string[] gmstKeys

Function ZeroGmst(string gmstName)
	float before = Game.GetGameSettingFloat(gmstName)
	if before != 0.0
		RememberGmst(gmstName, before)
	endif
	Game.SetGameSettingFloat(gmstName, 0.0)
	NahIDWinNative.Log("GMST " + gmstName + ": " + before + " -> " + Game.GetGameSettingFloat(gmstName))
EndFunction

Function RememberGmst(string n, float v)
	if !gmstOrig
		gmstOrig = new float[16]
		gmstKeys = new string[16]
	endif
	int i = 0
	while i < 16
		if gmstKeys[i] == n
			return
		endif
		if gmstKeys[i] == ""
			gmstKeys[i] = n
			gmstOrig[i] = v
			return
		endif
		i += 1
	endwhile
EndFunction

Function RestoreVanillaCosts()
	; v0.29.12: a DLL repoe os Game Settings quando o mod e desligado
EndFunction

; Interruptor unico: se o estado efectivo do mod mudar (menu), aplica ou repoe os Game Settings e a regeneracao de estamina.
bool modWas = true
Function CheckModSwitch()
	bool on = NahIDWinNative.ModActive()
	if on
		OwnExecution()	; v0.29.14: acompanha mudancas do modo de execucao feitas com o jogo aberto (o interruptor so era posto ao carregar)
	endif
	if on == modWas
		return
	endif
	modWas = on
	NahIDWinNative.Log("bridge: mod switch -> " + on)
	if on
		ZeroVanillaCosts()
	else
		RestoreVanillaCosts()
		DoRestore()
		lastRegen = -1.0
	endif
EndFunction

Function RegisterInputs()
	Actor pl = Game.GetPlayer()
	if pl
		swingMode = NahIDWinNative.IniGetF("Performance", "NativeSwing", 2.0) as int
		if swingMode == 2
			; v0.29.0: o golpe e cobrado pela DLL quando a animacao o faz de verdade: o Papyrus so recebe o evento e avisa a DLL (uma chamada)
			RegisterForAnimationEvent(pl, "weaponSwing")
			RegisterForAnimationEvent(pl, "weaponLeftSwing")
			RegisterForAnimationEvent(pl, "bashStart")
			RegisterForAnimationEvent(pl, "bashPowerStart")
			UnregisterForAnimationEvent(pl, "attackPowerStartInPlace")
			UnregisterForAnimationEvent(pl, "attackPowerStartForward")
			UnregisterForAnimationEvent(pl, "attackPowerStartBackward")
			UnregisterForAnimationEvent(pl, "attackPowerStartLeft")
			UnregisterForAnimationEvent(pl, "attackPowerStartRight")
			UnregisterForAnimationEvent(pl, "attackPowerStartDualWield")
			UnregisterForAnimationEvent(pl, "attackPowerStartForwardLeftHand")
		elseif swingMode == 1
			; NativeSwing=1: a DLL cobra no clique (v0.28); saves antigos tinham estes registos, retiram-se
			UnregisterForAnimationEvent(pl, "weaponSwing")
			UnregisterForAnimationEvent(pl, "weaponLeftSwing")
			UnregisterForAnimationEvent(pl, "bashStart")
			UnregisterForAnimationEvent(pl, "bashPowerStart")
			UnregisterForAnimationEvent(pl, "attackPowerStartInPlace")
			UnregisterForAnimationEvent(pl, "attackPowerStartForward")
			UnregisterForAnimationEvent(pl, "attackPowerStartBackward")
			UnregisterForAnimationEvent(pl, "attackPowerStartLeft")
			UnregisterForAnimationEvent(pl, "attackPowerStartRight")
			UnregisterForAnimationEvent(pl, "attackPowerStartDualWield")
			UnregisterForAnimationEvent(pl, "attackPowerStartForwardLeftHand")
		else
			RegisterForAnimationEvent(pl, "weaponSwing")
			RegisterForAnimationEvent(pl, "weaponLeftSwing")
			RegisterForAnimationEvent(pl, "bashStart")
			RegisterForAnimationEvent(pl, "bashPowerStart")
			RegisterForAnimationEvent(pl, "attackPowerStartInPlace")
			RegisterForAnimationEvent(pl, "attackPowerStartForward")
			RegisterForAnimationEvent(pl, "attackPowerStartBackward")
			RegisterForAnimationEvent(pl, "attackPowerStartLeft")
			RegisterForAnimationEvent(pl, "attackPowerStartRight")
			RegisterForAnimationEvent(pl, "attackPowerStartDualWield")
			RegisterForAnimationEvent(pl, "attackPowerStartForwardLeftHand")
		endif
		RegisterForAnimationEvent(pl, "staggerStart")
		; v0.29.11: estes eventos so geravam pilhas no Papyrus sem fazer nada (a DLL ja os ve sozinha): retiram-se, tambem nos saves antigos
		UnregisterForAnimationEvent(pl, "recoilStart")
		UnregisterForAnimationEvent(pl, "recoilLargeStart")
		UnregisterForAnimationEvent(pl, "bleedOutStart")
		UnregisterForAnimationEvent(pl, "KnockDown")
		UnregisterForAnimationEvent(pl, "ragdollStart")
		UnregisterForAnimationEvent(pl, "recoilStop")
		UnregisterForAnimationEvent(pl, "staggerStop")
		UnregisterForAnimationEvent(pl, "ragdollEnd")
		UnregisterForAnimationEvent(pl, "GetUpStart")
		UnregisterForAnimationEvent(pl, "GetUpEnd")
		ApplyRegen()
	endif
EndFunction

; Depois de um stagger o jogador fica uns segundos sem poder ser staggerado de novo (para poder bloquear ou esquivar).
; [Stagger] PlayerImmuneAfterSeconds no .ini (0 = desligado). Staggers pesados do nosso mod (poise quebrado) passam sempre.
bool sNoStagger = false

Function OnPlayerStagger()
	float win = NahIDWinNative.IniGetF("Stagger", "PlayerImmuneAfterSeconds", 1.5)
	if win <= 0.0 || sNoStagger
		return
	endif
	sNoStagger = true
	sNoStaggerEnd = Utility.GetCurrentRealTime() + win
	Game.GetPlayer().SetAnimationVariableBool("bNoStagger", true)
EndFunction

float sNoStaggerEnd = 0.0

; Ciclo curto: regeneracao de estamina conforme o combate e fim da imunidade ao stagger.
Event OnUpdate()
	if sNoStagger && Utility.GetCurrentRealTime() >= sNoStaggerEnd
		Game.GetPlayer().SetAnimationVariableBool("bNoStagger", false)
		sNoStagger = false
	endif
	if sInitStage < 2 && Utility.GetCurrentRealTime() >= sInitAt
		sInitStage += 1
		sInitAt = Utility.GetCurrentRealTime() + 40.0
		LateInit()
	endif
	if Utility.GetCurrentRealTime() >= wdPerfNext
		wdPerfNext = Utility.GetCurrentRealTime() + 20.0
		RefreshPerf()
	endif
	if bridgeMin
		; [Safety] BridgeMinimal=1 (diagnostic): the mod's Papyrus does no per-cycle work at all
		RegisterForSingleUpdate(loopIdle)
		return
	endif
	CheckModSwitch()
	if !modWas
		; mod desligado no menu: o ciclo so vigia o interruptor
		RegisterForSingleUpdate(loopIdle)
		return
	endif
	CalmCleanup()
	; v0.29.12: a regeneracao e a exaustao sao decididas pela DLL (evento NahIDWin_Regen); o ciclo so vigia controles, imunidade e interruptor
	ControlsWatchdog()
	; v0.29.11: sem combate nem exaustao ha 20 s o ciclo passa a 10 s (repouso). Qualquer evento de combate acorda-o logo (WakeLoop).
	float nowT = Utility.GetCurrentRealTime()
	if sNoStagger || ctrlHeld
		idleSince = nowT
		deepIdle = false
		RegisterForSingleUpdate(loopCombat)
	else
		if nowT - idleSince > 20.0
			deepIdle = true
		endif
		if deepIdle
			RegisterForSingleUpdate(10.0)
		else
			RegisterForSingleUpdate(loopIdle)
		endif
	endif
EndEvent

; v0.32.0: feiticos e perk dados aos NPCs saem quando o combate do jogador acaba (6 s sem combate). So o jogador os mantem.
float calmSince = -1.0
Function CalmCleanup()
	if givenCount <= 0
		calmSince = -1.0
		return
	endif
	float t = Utility.GetCurrentRealTime()
	if Game.GetPlayer().IsInCombat()
		calmSince = -1.0
		return
	endif
	if calmSince < 0.0
		calmSince = t
	elseif t - calmSince >= 6.0
		int n = StripNpcs()
		calmSince = -1.0
		NahIDWinNative.Log("combat ended: spells and perk removed from " + n + " NPCs")
	endif
EndFunction

float idleSince = 0.0
bool deepIdle = false

Function WakeLoop()
	if deepIdle
		deepIdle = false
		idleSince = Utility.GetCurrentRealTime()
		RegisterForSingleUpdate(0.5)
	endif
EndFunction

; ---------------- v0.26: seguranca (vigia de controles), reparo e desempenho ----------------
bool ctrlHeld = false
bool bridgeMin = false
bool legacyEquip = false
int swingMode = 2
float loopCombat = 0.5
float loopIdle = 2.5
float wdNext = 0.0
float wdPerfNext = 0.0
string wdLast = ""
int wdBad = 0

Function RefreshPerf()
	bridgeMin = NahIDWinNative.IniGetF("Safety", "BridgeMinimal", 0.0) > 0.5
	float pm = NahIDWinNative.IniGetF("Performance", "Mode", 0.0)
	; the combat loop is NEVER slowed (stamina and exhaustion depend on it); only the idle loop is slower in the Light/Minimal modes
	loopCombat = 0.5
	legacyEquip = NahIDWinNative.IniGetF("Performance", "NativeEquipment", 1.0) < 0.5
	swingMode = NahIDWinNative.IniGetF("Performance", "NativeSwing", 2.0) as int
	if pm >= 1.5
		loopIdle = 5.0
	elseif pm >= 0.5
		loopIdle = 4.0
	else
		loopIdle = 2.5
	endif
EndFunction

int Function Bi(bool b)
	if b
		return 1
	endif
	return 0
EndFunction

; Regista no log (so quando muda) o estado dos controles do jogador; opcionalmente reativa-os se ficarem presos depois do combate.
Function ControlsWatchdog()
	float t = Utility.GetCurrentRealTime()
	if t < wdNext
		return
	endif
	if NahIDWinNative.IniGetF("Safety", "ControlsWatchdog", 1.0) < 0.5
		wdNext = t + 10.0
		return
	endif
	wdNext = t + 2.0
	if inCombatNow || exhaustedNow || executing || ctrlHeld
		; in combat the watchdog does nothing (saves nine engine calls and avoids false alarms)
		wdBad = 0
		return
	endif
	Actor pl = Game.GetPlayer()
	string st = "mov=" + Bi(Game.IsMovementControlsEnabled()) + " fight=" + Bi(Game.IsFightingControlsEnabled()) + " look=" + Bi(Game.IsLookingControlsEnabled()) + " menu=" + Bi(Game.IsMenuControlsEnabled()) + " activate=" + Bi(Game.IsActivateControlsEnabled()) + " journal=" + Bi(Game.IsJournalControlsEnabled()) + " sneak=" + Bi(Game.IsSneakingControlsEnabled()) + " cam=" + Bi(Game.IsCamSwitchControlsEnabled()) + " pov=" + Bi(Game.IsPOVSwitchControlsEnabled())
	; pov (switching first/third person) is often disabled by other mods on purpose: it is logged but does not count as a fault
	bool allOn = (Game.IsMovementControlsEnabled() && Game.IsFightingControlsEnabled() && Game.IsLookingControlsEnabled() && Game.IsMenuControlsEnabled() && Game.IsActivateControlsEnabled() && Game.IsJournalControlsEnabled() && Game.IsSneakingControlsEnabled() && Game.IsCamSwitchControlsEnabled())
	string full = st + " | combat=" + Bi(inCombatNow) + " menuMode=" + Bi(Utility.IsInMenuMode()) + " ourHold=" + Bi(ctrlHeld) + " bleedout=" + Bi(pl.IsBleedingOut()) + " exhausted=" + Bi(exhaustedNow)
	if full != wdLast
		wdLast = full
		if allOn
			NahIDWinNative.Log("CONTROLS OK | " + full)
		else
			NahIDWinNative.Log("CONTROLS BLOCKED | " + full)
		endif
	endif
	if allOn || inCombatNow || ctrlHeld || exhaustedNow || executing
		wdBad = 0
		return
	endif
	wdBad += 1
	if wdBad >= 5 && NahIDWinNative.IniGetF("Safety", "AutoFix", 0.0) > 0.5 && !Utility.IsInMenuMode()
		wdBad = 0
		Game.EnablePlayerControls(true, true, true, true, true, true, true, true, 0)
		NahIDWinNative.Log("CONTROLS: auto-fix re-enabled the player controls (" + st + ")")
	endif
EndFunction

; Botao do MCM "Reparar jogo / Preparar para desinstalar": devolve tudo ao normal e para os ciclos do mod.
Function OnNahRepair(string eventName, string strArg, float numArg, Form sender)
	DoRestore()
	Debug.Notification("NAH-I-D-WIN: jogo reparado / game repaired")
	; v0.31.0: devolve ao menu o relatorio do que foi realmente feito (o menu mostra-o numa janela)
	string rep
	if NahIDWinNative.GetLanguage() == 0
		rep = "NPCs limpos (feiticos e perk retirados): " + lastStripped + ". Velocidade, regeneracao, controlos e definicoes do jogo repostos. Mod desligado: ja podes salvar e desinstalar."
	else
		rep = "NPCs cleaned (spells and perk removed): " + lastStripped + ". Speed, regeneration, controls and game settings restored. Mod off: you can save and uninstall now."
	endif
	SendModEvent("NahIDWin_RepairDone", rep, lastStripped as float)
EndFunction

int lastStripped = 0

; v0.30.0: devolve ao normal tudo o que o Papyrus do mod mexeu (velocidade, regeneracao, controlos, Game Settings). Usado ao desligar o mod e no botao de reparar.
Function DoRestore()
	Actor pl = Game.GetPlayer()
	if exhaustedNow
		NahIDWinNative.ExhaustEnded()
		exhaustedNow = false
	endif
	if speedCut > 0.0
		pl.ModActorValue("SpeedMult", speedCut)
		speedCut = 0.0
	endif
	if atkCut > 0.0
		pl.ModActorValue("WeaponSpeedMult", atkCut)
		atkCut = 0.0
	endif
	float baseSp = pl.GetBaseActorValue("SpeedMult")
	float curSp = pl.GetActorValue("SpeedMult")
	if Math.Abs(curSp - baseSp) > 0.5
		pl.ModActorValue("SpeedMult", baseSp - curSp)
	endif
	pl.SetActorValue("StaminaRateMult", 100.0)
	pl.SetAnimationVariableBool("bNoStagger", false)
	sNoStagger = false
	Game.EnablePlayerControls(true, true, true, true, true, true, true, true, 0)
	ctrlHeld = false
	Game.SetGameSettingFloat("fStaminaAttackWeaponBase", 20.0)
	Game.SetGameSettingFloat("fStaminaAttackWeaponMult", 1.0)
	; v0.32.0: limpeza geral do jogador (o que o Inpa fazia no botao de limpar, mas em silencio): nada de essencial, bleedout ou morte adiada presos no save
	pl.GetActorBase().SetEssential(false)
	pl.SetNoBleedoutRecovery(false)
	pl.EndDeferredKill()
	lastStripped = StripNpcs()
	NahIDWinNative.Log("REPAIR: speed, attack speed, stamina regen, GMSTs and controls restored; NPCs cleaned: " + lastStripped)
EndFunction

; ---------------- vidas extra do jogador ----------------
int livesUsed = 0
bool sleptInBed = false
bool executing = false
float execSince = 0.0

; v0.29.12: se uma espera foi cortada (carregar save, erro) a guarda nao fica presa para sempre
bool Function ExecBusy()
	if executing && Utility.GetCurrentRealTime() - execSince > 12.0
		executing = false
	endif
	return executing
EndFunction

; A DLL avisa quando uma vida extra foi gasta (numArg = quantas ja gastas): ouro, aviso e brilho.
; Marca/desmarca "essencial" (como o SkyTweak): o jogo so faz o bleedout verdadeiro se a flag ja la estiver.
; v0.29.16: a flag essencial e escrita diretamente pela DLL (sem evento nem Papyrus)

; Boss gastou a vida extra: o jogo fez o bleedout; espera, repoe a vida, tira a flag e volta a lutar.
; v0.29.5: as execucoes so as decide a DLL (golpe que acerta, vida restante). Os dois interruptores do Inpa ficam sempre a 0 fora da nossa execucao:
; assim o Inpa nunca lanca execucoes por conta propria (o gatilho de ataque forte em furtivo, que nao espera por acertar, fica desligado).
Function OwnExecution()
	GlobalVariable gk = Game.GetFormFromFile(0x0011AADE, "NahIDWin.esp") as GlobalVariable
	if gk && !executing && gk.GetValue() != BaseKillmove()
		gk.SetValue(BaseKillmove())
	endif
	; v0.29.19: modo 5 = Inpa original: o interruptor furtivo segue o menu; nos outros modos fica sempre a 0
	float sneakWant = 0.0
	int xm = ExecModeNow()
	if xm == 5
		sneakWant = NahIDWinNative.IniGetF("Execution", "SneakMode", 0.0)
	endif
	GlobalVariable gs = Game.GetFormFromFile(0x008854C8, "NahIDWin.esp") as GlobalVariable
	if gs && gs.GetValue() != sneakWant
		gs.SetValue(sneakWant)
	endif
EndFunction

; v0.29.14: valor de repouso do interruptor zzzSekiro_killmove. As animacoes de execucao do VioLens (VL_KillmovesRoot*) so passam as condicoes
; do motor com esse global entre 1 e 2 E com o efeito poisebreak no alvo; a 0 o jogo nunca as escolhia (era isso que bloqueava a execucao vanilla).
; Com 1 o Inpa trata o golpe como "VioLens + dano de morte": o poisebreak imobiliza o alvo e o perk dele da o golpe letal no proximo golpe do jogador.
; Modos 1 (vanilla/VioLens) e 3 (ambos): 1. Os outros: 0.
; v0.35.0: estilo de execucao do menu (0 vanilla/VioLens, 1 + animacao de script, 2 Kokusen) -> modo interno 1/3/4 (o mesmo da DLL)
int Function ExecModeNow()
	float st = NahIDWinNative.IniGetF("Execution", "Style", -1.0)
	if st >= -0.5
		int si = st as int
		if si <= 0
			return 1
		elseif si == 1
			return 3
		elseif si == 2
			return 4
		endif
		return 1
	endif
	int m = NahIDWinNative.IniGetF("Execution", "Mode", 1.0) as int
	if m <= 0
		return 1
	elseif m == 2
		return 3
	elseif m >= 5
		return 1
	endif
	return m
EndFunction

float Function BaseKillmove()
	int m = ExecModeNow()
	if m == 5
		return NahIDWinNative.IniGetF("Execution", "InpaMode", 1.0)
	endif
	if m == 1 || m == 3
		return 1.0
	endif
	return 0.0
EndFunction

Actor Function GetExecutor()
	Actor a = Game.GetForm(NahIDWinNative.ExecAttacker()) as Actor
	if !a
		a = Game.GetPlayer()
	endif
	return a
EndFunction

; Execucao: o jogador (ou um seguidor) acertou um alvo com a postura quebrada. A DLL diz que tipo:
;  "script" = animacao de script do Inpa (a vida que resta nao cabe nos 30%, ou e gigante/chefe/dragao; o pacote privado faz o script dar 30% de dano);
;  "kokusen" = execucao letal pareada (a vida que resta cabe nos 30%). O modo Vanilla/VioLens letal nao passa por aqui.
Function OnNahExecute(string eventName, string strArg, float numArg, Form sender)
	Actor v = sender as Actor
	if !v || v.IsDead()
		return
	endif
	Actor ex = GetExecutor()
	if strArg == "kokusen"
		DoKokusen(v, ex)
	elseif strArg == "script"
		DoScriptExec(v, ex)
	endif
EndFunction

; Animacao de script do Inpa (feitico "ALL": sem a lista de racas excluidas). O jogo deixa o feitico comecar so com zzzSekiro_killmove = 3,
; por isso o valor e posto a 3 durante a execucao e volta a 0.
Function DoScriptExec(Actor v, Actor ex)
	if ExecBusy()
		return
	endif
	if v.IsInKillMove() || ex.IsInKillMove()
		return
	endif
	GlobalVariable gk = Game.GetFormFromFile(0x0011AADE, "NahIDWin.esp") as GlobalVariable
	Spell sp = Game.GetFormFromFile(0x007C9FB9, "NahIDWin.esp") as Spell
	if !gk || !sp
		return
	endif
	executing = true
	execSince = Utility.GetCurrentRealTime()
	gk.SetValue(3.0)
	sp.Cast(v, ex)
	Utility.Wait(5.0)
	gk.SetValue(BaseKillmove())
	executing = false
EndFunction

; v0.29.5 Kokusen: execucao letal com animacao pareada (como o Valhalla): o executor toca um idle de killmove do jogo com a vitima como alvo.
; Idle escolhido pela arma e pelas costas. Se este executor/arma nao tem idle (criatura, punhos), toca a animacao de script (30% de dano, que mata
; porque a vida que resta cabe neles). Se o idle existe e nao arranca, nao acontece nada: sem morte directa.
Idle Function PickKokusenIdle(Actor v, Actor ex)
	Keyword npcKw = Game.GetFormFromFile(0x00013794, "Skyrim.esm") as Keyword
	if !npcKw || !v.HasKeyword(npcKw)
		return None
	endif
	int id = 0
	int rt = ex.GetEquippedItemType(1)
	float ang = v.GetHeadingAngle(ex)
	if ang < 0.0
		ang = 0.0 - ang
	endif
	if rt >= 1 && rt <= 4
		if ang > 110.0
			id = 0x000F465A	; pa_1HMKillMoveBackStab
		else
			int r = Utility.RandomInt(0, 5)
			if r == 0
				id = 0x000F469A	; ShortA
			elseif r == 1
				id = 0x000F469B
			elseif r == 2
				id = 0x000F469C
			elseif r == 3
				id = 0x000F469D
			elseif r == 4
				id = 0x000F469E	; BleedOutKill
			else
				id = 0x000F465D	; DecapBleedOut
			endif
		endif
	elseif rt == 5 || rt == 6
		id = 0x000F4680	; pa_2HMKillMoveDecapSlash
	endif
	if id == 0
		return None
	endif
	return Game.GetFormFromFile(id, "Skyrim.esm") as Idle
EndFunction

Function DoKokusen(Actor v, Actor ex)
	if ExecBusy()
		return
	endif
	if v.IsInKillMove() || ex.IsInKillMove()
		return
	endif
	Idle ik = PickKokusenIdle(v, ex)
	if !ik
		DoScriptExec(v, ex)
		return
	endif
	executing = true
	execSince = Utility.GetCurrentRealTime()
	ex.PlayIdleWithTarget(ik, v)
	Utility.Wait(4.0)
	executing = false
EndFunction

; Deflect: o feitico que acertou o jogador e relancado no conjurador.
Function OnNahReflect(string eventName, string strArg, float numArg, Form sender)
	Actor c = sender as Actor
	if !c || c.IsDead()
		return
	endif
	Spell sp = Game.GetForm(strArg as int) as Spell
	if sp
		sp.Cast(Game.GetPlayer(), c)
	endif
EndFunction

; v0.49.1: Deflect - efeito hostil que ja tinha acertado antes de levantares a defesa: dissipa-o do jogador.
Function OnNahDispel(string eventName, string strArg, float numArg, Form sender)
	Spell sp = Game.GetForm(strArg as int) as Spell
	if sp
		Game.GetPlayer().DispelSpell(sp)
	endif
EndFunction

; Ataque perigoso: aviso visual (simbolo + brilho do Inpa) e som no atacante.
; v0.28.0 (Etapa C): a DLL cobrou o golpe, a estamina chegou a zero e a exaustao comecou: aqui so se preparam os efeitos
Function OnNahExhaust(string eventName, string strArg, float numArg, Form sender)
	WakeLoop()
	if NahIDWinNative.ModActive()
		DoExhaustPlayer()
	endif
EndFunction

Function OnNahPerilous(string eventName, string strArg, float numArg, Form sender)
	Actor a = sender as Actor
	if !a || a.IsDead()
		return
	endif
	Spell symbol = Game.GetFormFromFile(0x00000843, "NahIDWin.esp") as Spell
	Spell glow = Game.GetFormFromFile(0x00000841, "NahIDWin.esp") as Spell
	if symbol
		symbol.Cast(a, a)
	endif
	if glow
		glow.Cast(a, a)
	endif
	Sound mk = Game.GetFormFromFile(0x00006E76, "NahIDWin.esp") as Sound
	if mk
		mk.Play(a)
	endif
EndFunction

Function OnNahBossLife(string eventName, string strArg, float numArg, Form sender)
	Actor b = sender as Actor
	if !b
		return
	endif
	float secs = numArg
	if secs < 3.0
		secs = 3.0
	endif
	NahIDWinNative.Log("boss life: bleedout for " + secs + " s")
	Utility.Wait(secs)
	if b.IsDead()
		return
	endif
	NahIDWinNative.BossRecover(b)
	ActorBase ab = b.GetActorBase()
	if ab
		ab.SetEssential(false)
	endif
	b.StartCombat(Game.GetPlayer())
	NahIDWinNative.Log("boss life: restored, back to combat")
EndFunction

Function OnNahLife(string eventName, string strArg, float numArg, Form sender)
	livesUsed = numArg as int
	Actor pl = Game.GetPlayer()
	float pct = NahIDWinNative.IniGetF("Lives", "GoldLossPercent", 25.0)
	Form gold = Game.GetForm(0x0000000F)
	int lost = 0
	if gold && pct > 0.0
		int have = pl.GetItemCount(gold)
		lost = ((have as float) * pct / 100.0) as int
		if lost > 0
			pl.RemoveItem(gold, lost, true, None)
		endif
	endif
	if NahIDWinNative.GetLanguage() == 0
		Debug.Notification("Vida extra usada (" + livesUsed + " gasta(s)). Ouro perdido: " + lost)
	else
		Debug.Notification("Extra life used (" + livesUsed + " spent). Gold lost: " + lost)
	endif
	; Metodo do SkyTweak: o jogo fez o bleedout verdadeiro (jogador essencial). Espera, acaba o combate e repoe a vida.
	if NahIDWinNative.LifeMethod() == 1
		float secs = NahIDWinNative.GetBleedSeconds()
		if secs < 5.0
			secs = 5.0
		endif
		NahIDWinNative.Log("extra life: bleedout (game) for " + secs + " s")
		; Igual ao SkyTweak: acaba o alarme de combate logo no inicio do bleedout, espera, repoe a vida.
		pl.StopCombatAlarm()
		Utility.Wait(0.7)
		bool engineBO = pl.IsBleedingOut()
		NahIDWinNative.Log("extra life: engine bleedout=" + engineBO)
		if !engineBO
			; rede de seguranca: o jogo nao fez o bleedout (marca essencial ignorada) -> animacao nossa, com invulnerabilidade da DLL
			ctrlHeld = true
			Game.DisablePlayerControls(true, true, false, false, false, false, false, false, 0)
			int pid = pl.GetFormID()
			int tries = 0
			bool ok = false
			while tries < 6 && !ok
				NahIDWinNative.OwnAnim(600)
				Debug.SendAnimationEvent(pl, "BleedoutStart")
				Utility.Wait(0.25)
				ok = NahIDWinNative.BleedAccepted(pid)
				tries += 1
			endwhile
			NahIDWinNative.Log("extra life: fallback animation accepted=" + ok + " after " + tries + " tries")
		endif
		Utility.Wait(secs - 0.7)
		if !engineBO
			NahIDWinNative.OwnAnim(1500)
			Debug.SendAnimationEvent(pl, "BleedoutStop")
			Game.EnablePlayerControls(true, true, true, true, true, true, true, true, 0)
			ctrlHeld = false
		endif
		pl.ResetHealthAndLimbs()
		NahIDWinNative.LifeRecover()
		NahIDWinNative.Log("extra life: health restored, standing up")
	endif
	Spell glow = Game.GetFormFromFile(0x00000841, "NahIDWin.esp") as Spell
	if glow
		glow.Cast(pl, pl)
		Utility.Wait(3.0)
		pl.DispelSpell(glow)
	endif
EndFunction

; Dormir numa cama enche as vidas extra outra vez (esperar nao conta).
Event OnSleepStart(float afSleepStartTime, float afDesiredSleepEndTime)
	Actor pl = Game.GetPlayer()
	sleptInBed = (pl.GetFurnitureReference() != None) && (pl.GetSleepState() >= 2)
EndEvent

Event OnSleepStop(bool abInterrupted)
	if sleptInBed && !abInterrupted && livesUsed > 0
		livesUsed = 0
		NahIDWinNative.SetLivesUsed(0)
		if NahIDWinNative.GetLanguage() == 0
			Debug.Notification("Vidas extra recuperadas.")
		else
			Debug.Notification("Extra lives restored.")
		endif
	endif
	sleptInBed = false
EndEvent

; 0 = sem peca ou roupa, 0.5 = leve, 1.0 = pesada
float Function PieceScore(Actor pl, int mask)
	Armor ar = pl.GetWornForm(mask) as Armor
	if !ar
		return 0.0
	endif
	int wc = ar.GetWeightClass()
	if wc == 1
		return 1.0
	elseif wc == 0
		return 0.5
	endif
	return 0.0
EndFunction

; Regeneracao de estamina do jogador conforme a armadura (100 = normal).
float lastRegen = -1.0
bool inCombatNow = false
Function ApplyRegen()
	Actor pl = Game.GetPlayer()
	inCombatNow = pl.IsInCombat()
	if !legacyEquip
		; v0.28.0: a DLL le o equipamento (peso, classe de defesa, escudo) sozinha; aqui so ha 2 chamadas ao jogo
		float rr = NahIDWinNative.GetCombatRegen(inCombatNow)
		if rr >= 0.0 && Math.Abs(rr - lastRegen) > 1.0
			lastRegen = rr
			pl.SetActorValue("StaminaRateMult", rr)
		endif
		return
	endif
	; NativeEquipment=0: caminho antigo, o Papyrus le o equipamento
	NahIDWinNative.SetLeftType(pl.GetEquippedItemType(0))
	float ww = 0.0
	int slotMasks = 0
	Form wf
	wf = pl.GetWornForm(4)
	if wf
		ww += wf.GetWeight()
	endif
	wf = pl.GetWornForm(1)
	if wf
		ww += wf.GetWeight()
	endif
	wf = pl.GetWornForm(8)
	if wf
		ww += wf.GetWeight()
	endif
	wf = pl.GetWornForm(128)
	if wf
		ww += wf.GetWeight()
	endif
	NahIDWinNative.SetWornWeight(ww)
	; classe de defesa por peca: corpo .45, cabeca/maos/pes .15, escudo .10; armadura leve vale .5, pesada 1, roupa 0
	float sc = PieceScore(pl, 4) * 0.45 + PieceScore(pl, 1) * 0.15 + PieceScore(pl, 8) * 0.15 + PieceScore(pl, 128) * 0.15 + PieceScore(pl, 512) * 0.10
	NahIDWinNative.SetWornScore(sc)
	float r = NahIDWinNative.GetCombatRegen(inCombatNow)
	if r >= 0.0 && Math.Abs(r - lastRegen) > 1.0
		lastRegen = r
		pl.SetActorValue("StaminaRateMult", r)
	endif
EndFunction

; Cada golpe do jogador gasta estamina (mesmo sem acertar). O custo depende da arma, do tipo de golpe e da armadura.
Event OnAnimationEvent(ObjectReference akSource, string asEventName)
	if bridgeMin || !modWas
		return
	endif
	WakeLoop()
	Actor pl = Game.GetPlayer()
	; v0.29.2: sem registos de diagnostico no Papyrus (a DLL ja regista estes eventos)
	if asEventName == "recoilStop" || asEventName == "staggerStop" || asEventName == "ragdollEnd" || asEventName == "GetUpStart" || asEventName == "GetUpEnd"
		return
	endif
	if asEventName == "staggerStart" || asEventName == "recoilStart" || asEventName == "recoilLargeStart" || asEventName == "bleedOutStart" || asEventName == "KnockDown" || asEventName == "ragdollStart"
		if asEventName == "staggerStart"
			OnPlayerStagger()
		endif
		return
	endif
	if swingMode == 1
		; NativeSwing=1: os golpes sao cobrados pela DLL no clique (nenhuma chamada ao jogo aqui)
		return
	elseif swingMode == 2
		; NativeSwing=2: so avisa a DLL, que le a arma e cobra (uma unica chamada, sem ler nada do jogo)
		if asEventName == "weaponSwing"
			NahIDWinNative.SwingEvent(0)
		elseif asEventName == "weaponLeftSwing"
			NahIDWinNative.SwingEvent(1)
		elseif asEventName == "bashStart" || asEventName == "bashPowerStart"
			NahIDWinNative.SwingEvent(2)
		endif
		return
	endif
	int mode = 0
	if asEventName == "bashStart" || asEventName == "bashPowerStart"
		mode = 2
	elseif asEventName != "weaponSwing" && asEventName != "weaponLeftSwing"
		mode = 1
	endif
	int hand = 1
	if asEventName == "weaponLeftSwing"
		hand = 0
	endif
	float wgt = 0.0
	Form wo
	if mode == 2
		wo = pl.GetEquippedObject(0)
	else
		wo = pl.GetEquippedObject(hand)
	endif
	if wo
		wgt = wo.GetWeight()
	endif
	float cost = NahIDWinNative.GetSwingCost(mode, pl.GetEquippedItemType(hand), wgt)
	if cost > 0.0
		pl.DamageActorValue("Stamina", cost)
		if pl.GetActorValue("Stamina") <= 0.0
			if NahIDWinNative.TryExhaust()
				DoExhaustPlayer()
			endif
		endif
	endif
	if exhaustedNow
		NahIDWinNative.SelfPoise(mode == 1)
	endif
	ApplyRegen()
EndEvent

; Exhaustion (player): no stamina regen for a few seconds (no speed penalties since 0.26.1). Non-blocking: the end is checked from OnUpdate.
Function DoExhaustPlayer()
	Actor pl = Game.GetPlayer()
	if exNotified
		return
	endif
	exNotified = true
	exhaustedNow = true
	lastRegen = 0.0
	pl.SetActorValue("StaminaRateMult", 0.0)
	if NahIDWinNative.GetLanguage() == 1
		Debug.Notification("NAH-I-D-WIN: EXAUSTO!")
	else
		Debug.Notification("NAH-I-D-WIN: EXHAUSTED!")
	endif
EndFunction

; v0.29.12: a DLL calcula a regeneracao do jogador (armadura, combate, poise, estamina baixa, exaustao) e so avisa quando o valor muda.
; strArg = "x" enquanto o jogador esta exausto.
Function OnNahRegen(string eventName, string strArg, float numArg, Form sender)
	if !modWas
		return
	endif
	exhaustedNow = (strArg == "x")
	if !exhaustedNow
		exNotified = false
	endif
	if Math.Abs(numArg - lastRegen) > 0.5
		lastRegen = numArg
		Game.GetPlayer().SetActorValue("StaminaRateMult", numArg)
	endif
EndFunction

; v0.29.9: uma unica chamada a DLL por ciclo enquanto exausto. A DLL decide o fim (tempo, estamina alvo, parou de bater),
; da a estamina de recuperacao e limpa o estado; aqui so se repoe a regeneracao.
Function CheckExhaust()
	if !exhaustedNow
		return
	endif
	if NahIDWinNative.ExhaustTick() == 1
		EndExhaust()
	endif
EndFunction

Function EndExhaust()
	exhaustedNow = false
	lastRegen = -1.0
	ApplyRegen()
EndFunction
bool exhaustedNow = false
bool exNotified = false
; speedCut/atkCut: no longer applied (0.26.1); kept only so that old saves restore the values they had cut
float speedCut = 0.0
float atkCut = 0.0

; sender = a vitima. numArg = sequencia * 8 + tipo (1..6). strArg = form id do agressor (decimal, pode ser negativo).
; v0.29.18: poise quebrado marca o alvo para execucao (feitico poisebreak do Inpa). Nao mexe em velocidade nem em animacao.
; v0.30.0: a DLL avisa que o NPC devia ja estar de pe (o script que o levantava perdeu-se). Uma vez, sem esperas.
Function OnNahRecover(string eventName, string strArg, float numArg, Form sender)
	Actor a = sender as Actor
	if !a || a.IsDead() || a == Game.GetPlayer() || a.IsInKillMove()
		return
	endif
	NahIDWinNative.OwnAnim(800)
	a.SetAnimationVariableBool("IsBleedingOut", false)
	Debug.SendAnimationEvent(a, "BleedoutStop")
EndFunction

; v0.30.0: o estado ligado/desligado mudou (a DLL ja parou tudo do seu lado): aplica ou repoe o que e do Papyrus, na hora.
Function OnNahSwitch(string eventName, string strArg, float numArg, Form sender)
	CheckModSwitch()
EndFunction

Function OnNahMark(string eventName, string strArg, float numArg, Form sender)
	Actor a = sender as Actor
	if !a || a.IsDead() || a == Game.GetPlayer() || a.IsInKillMove()
		return
	endif
	Spell pb = Game.GetFormFromFile(0x0075FAAD, "NahIDWin.esp") as Spell
	if pb
		pb.Cast(Game.GetPlayer(), a)
	endif
EndFunction

Function OnNahStagger(string eventName, string strArg, float numArg, Form sender)
	WakeLoop()
	int packed = numArg as int
	int kind = packed % 8
	Actor victim = sender as Actor
	if victim
		if kind == 4
			Actor aggr = None
			int aid = strArg as int
			if aid != 0
				aggr = Game.GetForm(aid) as Actor
			endif
			DoBleedOut(victim, packed, aggr)
			return
		endif
		if kind == 6
			DoParryFX(victim)
			NahIDWinNative.Ack(packed)
			return
		endif
		if kind == 7
			if victim == Game.GetPlayer()
				NahIDWinNative.Ack(packed)
				DoExhaustPlayer()
				return
			endif
			; NPC sem estamina: stagger pesado
		endif
		if (kind == 1 || kind == 2 || kind == 3 || kind == 5 || kind == 7) && !(victim == Game.GetPlayer() && kind == 3)
			if NahIDWinNative.IniGetF("Stagger", "Model", 1.0) >= 0.5
				; v0.29.3: modelo Maxsu. A DLL calcula magnitude e direccao; o grafo escolhe a animacao (MSL pequeno/medio/grande/enorme, frente/tras)
				float mg = NahIDWinNative.StaggerMag(packed)
				if mg >= 0.0
					DoModelStagger(victim, mg, NahIDWinNative.StaggerDir(packed), packed, kind)
					return
				endif
			endif
		endif
		if victim == Game.GetPlayer() && kind == 3
			; player heavy stagger: the vanilla backward stumble (like a giant or a shout), no knockdown and no bleedout
			victim.SetAnimationVariableBool("bNoStagger", false)
			victim.SetAnimationVariableFloat("StaggerMagnitude", NahIDWinNative.IniGetF("Stagger", "PlayerHeavyMagnitude", 1.0))
			if NahIDWinNative.IniGetF("Stagger", "Model", 1.0) >= 0.5
				float pd = NahIDWinNative.StaggerDir(packed)
				if pd >= 0.0
					victim.SetAnimationVariableFloat("staggerDirection", pd)
				endif
			endif
			NahIDWinNative.OwnAnim(700)
			Debug.SendAnimationEvent(victim, "StaggerStart")
			NahIDWinNative.Ack(packed)
			return
		endif
		if victim == Game.GetPlayer() && sNoStagger && kind >= 2
			; stagger do nosso mod (poise quebrado etc.) tem de passar mesmo durante a janela de imunidade
			victim.SetAnimationVariableBool("bNoStagger", false)
		endif
		int tierSpell = kind
		if kind == 5 || kind == 7
			tierSpell = 3
		endif
		Spell sp = GetSpellForTier(tierSpell)
		if sp
			Actor attacker = None
			int attackerId = strArg as int
			if attackerId != 0
				attacker = Game.GetForm(attackerId) as Actor
			endif
			if attacker && attacker != victim
				sp.Cast(attacker, victim)
			else
				sp.Cast(victim, victim)
			endif
		endif
	endif
	NahIDWinNative.Ack(packed)
EndFunction

; v0.29.3: stagger pelo grafo de animacao (o mesmo que o motor faz): magnitude + direccao + staggerStart. Sem feiticos e sem empurrao
; (o empurrao do golpe forte lancava os Draugr para longe e deixava-os presos na animacao).
Function DoModelStagger(Actor victim, float mag, float dir, int packed, int kind)
	if victim.IsDead() || victim.IsInKillMove()
		NahIDWinNative.Ack(packed)
		return
	endif
	Actor pl = Game.GetPlayer()
	if victim != pl || kind >= 2
		victim.SetAnimationVariableBool("bNoStagger", false)
	endif
	victim.SetAnimationVariableFloat("StaggerMagnitude", mag)
	if dir >= 0.0
		victim.SetAnimationVariableFloat("staggerDirection", dir)
	endif
	if victim == pl
		NahIDWinNative.OwnAnim(700)
	endif
	Debug.SendAnimationEvent(victim, "staggerStart")
	NahIDWinNative.Ack(packed)
EndFunction

; Faiscas e som do parry: formas proprias do NahIDWin.esp (os ficheiros .nif/.wav vem do pacote de efeitos).
Function OnNahParryFX(string eventName, string strArg, float numArg, Form sender)
	Actor victim = sender as Actor
	if !victim
		victim = Game.GetPlayer()
	endif
	float nowT = Utility.GetCurrentRealTime()
	if (nowT - lastFxAt) < 0.08 && strArg != "perfect"
		return
	endif
	lastFxAt = nowT
	Explosion ex = None
	if strArg == "perfect"
		if !exParryPerf
			exParryPerf = Game.GetFormFromFile(0x00F39874, "NahIDWin.esp") as Explosion
		endif
		ex = exParryPerf
	elseif strArg == "block"
		if !exBlock
			exBlock = Game.GetFormFromFile(0x00579A83, "NahIDWin.esp") as Explosion
		endif
		ex = exBlock
	else
		if !exParryNorm
			exParryNorm = Game.GetFormFromFile(0x0014D503, "NahIDWin.esp") as Explosion
		endif
		ex = exParryNorm
	endif
	if ex
		; v0.49.1: a DLL manda a posicao das faiscas (a frente do jogador, a altura do peito) empacotada em numArg: dx+128 | (dy+128)*256 | dz*65536
		int pk = numArg as int
		ObjectReference mk = None
		if pk >= 6881280
			Form xm = Game.GetForm(0x0000003B)
			if xm
				mk = victim.PlaceAtMe(xm)
			endif
		endif
		if mk
			float fx = ((pk % 256) - 128) as float
			float fy = (((pk / 256) % 256) - 128) as float
			float fz = (pk / 65536) as float
			mk.MoveTo(victim, fx, fy, fz, false)
			mk.PlaceAtMe(ex)
			mk.Delete()
		else
			victim.PlaceAtMe(ex)
		endif
	endif
EndFunction

Function DoParryFX(Actor victim)
	float nowT = Utility.GetCurrentRealTime()
	if (nowT - lastFxAt) >= 0.25
		lastFxAt = nowT
		if !exParryNorm
			exParryNorm = Game.GetFormFromFile(0x0014D503, "NahIDWin.esp") as Explosion
		endif
		if exParryNorm
			victim.PlaceAtMe(exParryNorm)
		endif
	endif
	; v0.26.4: with [Parry] NativeSound=1 (Mode 0) the DLL plays the parry sound itself: do not play it twice
	if NahIDWinNative.IniGetF("Parry", "NativeSound", 1.0) >= 0.5
		if victim == Game.GetPlayer() && NahIDWinNative.IniGetF("Parry", "BlockReactEvents", 1.0) < 0.5
			Debug.SendAnimationEvent(victim, "blockHitStart")
		endif
		return
	endif
	int left = victim.GetEquippedItemType(0)
	int right = victim.GetEquippedItemType(1)
	Sound snd
	if left == 10
		snd = Game.GetFormFromFile(0x00000811, "NahIDWin.esp") as Sound
	elseif right == 0
		snd = Game.GetFormFromFile(0x00000812, "NahIDWin.esp") as Sound
	elseif right == 2
		snd = Game.GetFormFromFile(0x00000813, "NahIDWin.esp") as Sound
	elseif right == 4 || right == 6
		snd = Game.GetFormFromFile(0x00000814, "NahIDWin.esp") as Sound
	else
		snd = Game.GetFormFromFile(0x00000815, "NahIDWin.esp") as Sound
	endif
	if snd
		snd.Play(victim)
	endif
	; jogador: animacao de impacto no bloqueio (o script do Inpa que a tocava nao responde)
	if victim == Game.GetPlayer()
		Debug.SendAnimationEvent(victim, "blockHitStart")
	endif
EndFunction

; BleedOut: ajoelhado e indefeso. O jogador perde o controlo durante esse tempo.
Function DoBleedOut(Actor victim, int packed, Actor aggressor)
	NahIDWinNative.Ack(packed)
	float secs = NahIDWinNative.GetBleedSeconds()
	bool isPlayer = (victim == Game.GetPlayer())
	if isPlayer
		ctrlHeld = true
		Game.DisablePlayerControls(true, true, false, false, false, false, false, false, 0)
	endif
	NahIDWinNative.Log("bleedout start " + secs)
	; NPC com o Inpa fundido: postura quebrada = o "poisebreak" do Inpa (stagger grande, som e janela de execucao com animacao do jogo base).
	; Sem o Inpa (ou no jogador) fica a animacao de ajoelhado de sempre.
	Spell pb = None
	if !isPlayer
		pb = Game.GetFormFromFile(0x0075FAAD, "NahIDWin.esp") as Spell
	endif
	if pb
		NahIDWinNative.OwnAnim(700)
		DoInpaPostureBreak(victim, aggressor, pb)
	else
		; Repete o pedido de BleedoutStart ate o grafo de animacao o aceitar (a DLL diz se aceitou).
		int vid = victim.GetFormID()
		int tries = 0
		bool ok = false
		while tries < 6 && !ok
			NahIDWinNative.OwnAnim(600)
			; v0.29.17 (como o Valhalla Combat): a variavel do grafo liga ANTES do evento
			victim.SetAnimationVariableBool("IsBleedingOut", true)
			Debug.SendAnimationEvent(victim, "BleedoutStart")
			Utility.Wait(0.25)
			ok = NahIDWinNative.BleedAccepted(vid)
			tries += 1
		endwhile
		NahIDWinNative.Log("bleedout animation accepted=" + ok + " after " + tries + " tries")
		if !ok
			victim.PushActorAway(victim, 0.0)
		endif
	endif
	Utility.Wait(secs)
	if !victim.IsDead() && (!pb || !victim.IsInKillMove())
		NahIDWinNative.OwnAnim(1500)
		victim.SetAnimationVariableBool("IsBleedingOut", false)
		Debug.SendAnimationEvent(victim, "BleedoutStop")
	endif
	if isPlayer
		Game.EnablePlayerControls(true, true, true, true, true, true, true, true, 0)
		ctrlHeld = false
	endif
	NahIDWinNative.BleedDone(packed)
EndFunction

Spell Function GetSpellForTier(int tier)
	if tier <= 1
		if !sp1
			sp1 = Game.GetFormFromFile(0x00000801, "NahIDWin.esp") as Spell
		endif
		return sp1
	elseif tier == 2
		if !sp2
			sp2 = Game.GetFormFromFile(0x00000802, "NahIDWin.esp") as Spell
		endif
		return sp2
	endif
	if !sp3
		sp3 = Game.GetFormFromFile(0x00000803, "NahIDWin.esp") as Spell
	endif
	return sp3
EndFunction

; Igual ao que o Inpa faz quando o poise do inimigo quebra, mas disparado pela NOSSA postura e sem mexer na estamina do alvo.
Function DoInpaPostureBreak(Actor victim, Actor aggressor, Spell pb)
	OwnExecution()	; o poisebreak le o interruptor no instante em que comeca: tem de estar no valor do modo
	; v0.29.14: mesmo caminho do deathblow_kill do Inpa (zzzSekiro_npc_main): para o ataque/bloqueio/recuo do alvo e poe-no em BLEEDOUT (ajoelhado, indefeso);
	; e nesse estado que o motor deixa tocar a execucao vanilla/VioLens no golpe seguinte. So se o grafo recusar o bleedout e que se usa o stagger grande.
	NahIDWinNative.OwnAnim(1500)
	Debug.SendAnimationEvent(victim, "AttackStop")
	Debug.SendAnimationEvent(victim, "blockStop")
	Debug.SendAnimationEvent(victim, "recoilStop")
	Debug.SendAnimationEvent(victim, "staggerStop")
	if !victim.IsDead() && !victim.IsInKillMove()
		; v0.29.17 (Valhalla Combat): variavel IsBleedingOut ligada antes do BleedoutStart; sem ela o grafo aceita o evento mas o NPC continua a bloquear/atacar
		victim.SetAnimationVariableBool("IsBleedingOut", true)
		Debug.SendAnimationEvent(victim, "BleedoutStart")
	endif
	Utility.Wait(0.1)
	bool ok = NahIDWinNative.BleedAccepted(victim.GetFormID())
	if !ok && !victim.IsDead() && !victim.IsInKillMove()
		victim.SetAnimationVariableBool("bNoStagger", false)
		victim.SetAnimationVariableFloat("StaggerMagnitude", 10.0)
		Debug.SendAnimationEvent(victim, "StaggerStart")
	endif
	Actor caster = aggressor
	if !caster
		caster = Game.GetPlayer()
	endif
	if caster == Game.GetPlayer()
		Sound mk = Game.GetFormFromFile(0x00006E76, "NahIDWin.esp") as Sound
		if mk
			mk.Play(caster)
		endif
	endif
	pb.Cast(caster, victim)
	victim.SetAnimationVariableBool("isBlocking", false)
	NahIDWinNative.Log("posture break -> Inpa poisebreak cast on " + victim + " (bleedout accepted=" + ok + ")")
EndFunction

; v0.31.0: lista de NPCs a quem o mod deu feiticos e perk (fica no save). Ao desligar, reparar ou desinstalar, tudo isto sai de todos eles.
Actor[] givenNpcs
int givenPos = 0
int givenCount = 0

Function NoteGiven(Actor a)
	if !givenNpcs
		givenNpcs = new Actor[128]
		givenPos = 0
	endif
	int i = 0
	while i < 128
		if givenNpcs[i] == a
			return
		endif
		i += 1
	endwhile
	givenNpcs[givenPos] = a
	givenCount += 1
	givenPos += 1
	if givenPos >= 128
		givenPos = 0
	endif
EndFunction

; Devolve quantos NPCs ficaram limpos.
int Function StripNpcs()
	if !givenNpcs
		return 0
	endif
	Spell s1 = Game.GetFormFromFile(0x00908EDF, "NahIDWin.esp") as Spell
	Spell s2 = Game.GetFormFromFile(0x000048BF, "NahIDWin.esp") as Spell
	Perk pk = Game.GetFormFromFile(0x00E92761, "NahIDWin.esp") as Perk
	int n = 0
	int i = 0
	while i < 128
		Actor a = givenNpcs[i]
		if a
			if s1
				a.DispelSpell(s1)
				a.RemoveSpell(s1)
			endif
			if s2
				a.DispelSpell(s2)
				a.RemoveSpell(s2)
			endif
			if pk
				a.RemovePerk(pk)
			endif
			givenNpcs[i] = None
			n += 1
		endif
		i += 1
	endwhile
	givenPos = 0
	givenCount = 0
	return n
EndFunction
