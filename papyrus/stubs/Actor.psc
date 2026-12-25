Scriptname Actor extends ObjectReference Hidden
; Arquivo de apoio SO PARA COMPILAR. Nao e distribuido. O jogo usa o script real.
bool Function IsDead() native
Function PushActorAway(Actor akActorToPush, float aiKnockbackForce) native
int Function GetEquippedItemType(int aiHand) native
Form Function GetWornForm(int aiSlotMask) native
float Function GetActorValueMax(string asValueName) native
float Function GetBaseActorValue(string asValueName) native
Form Function GetEquippedObject(int aiSlot) native
float Function GetActorValue(string asValueName) native
Function SetActorValue(string asValueName, float afValue) native
Function DamageActorValue(string asValueName, float afDamage) native
Function RestoreActorValue(string asValueName, float afAmount) native
bool Function IsInKillMove() native
bool Function HasSpell(Form akForm) native
bool Function AddSpell(Spell akSpell, bool abVerbose = true) native
int Function GetFactionReaction(Actor akOther) native
bool Function RemoveSpell(Spell akSpell) native
bool Function DispelSpell(Spell akSpell) native
ObjectReference Function GetFurnitureReference() native
int Function GetSleepState() native
Function ResetHealthAndLimbs() native
Function StopCombatAlarm() native
ActorBase Function GetActorBase() native
Function StartCombat(Actor akTarget) native
bool Function IsBleedingOut() native
Function Kill(Actor akKiller = None) native
bool Function IsGhost() native
Function ModActorValue(string asValueName, float afAmount) native
bool Function IsInCombat() native
bool Function PlayIdleWithTarget(Idle akIdle, ObjectReference akTarget) native
Function AddPerk(Perk akPerk) native
Function RemovePerk(Perk akPerk) native

Function SetNoBleedoutRecovery(bool abAllowed) native
Function EndDeferredKill() native
Function SetGhost(bool abIsGhost) native
Function SetDontMove(bool abDontMove) native
bool Function PlayIdle(Idle akIdle) native
