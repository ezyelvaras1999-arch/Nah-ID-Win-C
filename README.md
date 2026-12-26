# NAH-I-D-WIN (NahIDWin)

> **v0.50.0** - sem Inpa: ESP novo (sem scripts/feiticos zzz), marca de execucao feita pela DLL (Variable09), patch do killmove novo, Parry for All (sons e faiscas), parry e bloqueio reactivo dos NPC pela DLL, passivas do Kocho por arma, Deflect por segundo, janela de bash ajustavel, correcoes de NPC preso. Ver `LEIA-ME_0.50.0.txt`.

> **v0.49.4** - gancho do AddTarget nas 3 tabelas MagicTarget (Actor/Character/Player) com log de diagnostico; Perilous quebra a guarda (poise a zero, stagger grande, `[Perilous] GuardBreak`); poise maximo do jogador 5.0 -> 2.5 e cooldown do stagger leve 1800 -> 1200 ms.

> **v0.49.3** - faiscas na posicao exacta do no da arma/escudo (WEAPON/SHIELD); Deflect tambem bloqueia gritos, doencas e habilidades hostis (`[Magic] DeflectAllTypes`, so se devolvem feiticos/poderes). Inclui a 0.49.2:

> **v0.49.2** - corrigida a linha de log do OnHit (27 campos, 26 valores: falhava em todos os golpes e saltava o stagger); Deflect so pela DLL no caminho do Inpa (efeito recusado, magia devolvida por Cast, custo proporcional); faiscas so da DLL (removido o caminho Papyrus que as punha nos pes); tools/check_printf.py.

> **v0.49.1** - parry normal sem stagger por omissao; parry por bash (contra-golpe, janela 250 ms, custo devolvido se acertar); faiscas a frente do jogador a altura do peito; Deflect: modo Papyrus tambem dissipa o efeito, diagnostico ADD-TARGET CALLED; perfeito limitado a 400 ms (ini antigo de 1000 ms volta a 150); ganchos de motor opcionais [Engine] CostHook/RegenHook (desligados).

> **v0.49.0** - bloqueio/parry so contam se o grafo aceitou o bloqueio (acabou o parry com magia na mao); janela de parry 1,2 s (max 2 s) e perfeita 150 ms; Deflect reescrito (efeito nao entra com a defesa levantada, efeitos anteriores dissipados, dano refletido 20-50% que pode matar, custo de magicka por dano total); stagger: limite NoFall opcional, NPC sem atacar durante toda a quebra, contador de eventos poise aceites/recusados; Perilous para todos os NPC por evento; botao de ataque lido do input do jogo; versao unica; patch Nemesis fundido (POISE + stglck + SBF).

> v0.31.0 - desligar/reparar/desinstalar retiram de verdade os feiticos e o perk dados aos NPCs (o SPID ja nao e preciso); janela de confirmacao e relatorio no botao Reparar; execucao Vanilla/VioLens ligada a postura quebrada; tecla E executa o alvo de postura quebrada. Ver LEIA-ME_0.31.0.txt.
> v0.30.0 - interruptor ON/OFF unico (a DLL liga/desliga tudo na hora; reparar tambem), menu so com o interruptor quando desligado, efeitos so depois de o save assentar, estamina de NPC por evento de animacao, regeneracao de criaturas/gigantes segurada pela DLL, vigia de recuperacao do bleedout, execucao vanilla/VioLens sem tocar no golpe letal. Ver LEIA-ME_0.30.0.txt.

> v0.29.19 - o menu volta a aplicar todas as abas ao carregar o save; estamina de NPC: criaturas e gigantes num grupo (25%/45%) com pausa de regeneracao, golpe forte x2.0 e bash x1.5 para NPC com arma; modo de execucao 'Inpa original' com as 5 modalidades + furtivo; impeto (momentum). Ver LEIA-ME_0.29.19.txt.

> v0.29.18 - poise quebrado: stagger do tamanho do ataque (V2 = medio, golpe forte = grande, gigante = maximo) e o NPC nao ataca nem bloqueia durante 3 s (sem congelar); BleedOut com a variavel IsBleedingOut; custo de golpe dos NPC 14%; armas 2H mais baratas. Ver LEIA-ME_0.29.18.txt.

> v0.29.16 - stagger por eventos poise_* (Behavior=1), poise por classe/raca, reducao de dano pelo poise, poise quebrado preso, M2 re-armado apos stagger, power attack 1.15/1.40/1.70, limpeza de Papyrus (essencial direto na DLL). Ver LEIA-ME_0.29.16.txt.

Sekiro-style **Poise + Posture + Stamina** combat for Skyrim **Legendary Edition** (1.9.32.0, SKSE 1.7.3).
An SKSE plugin does the calculations; a small Papyrus bridge and a SkyUI menu handle what needs scripts.
Designed to run on top of Inpa Sekiro Combat LE (parry, block, execution, difficulty); the Inpa files are not part of this repository.

Config: `Data/SKSE/Plugins/NahIDWin.ini`. Log: `Documents/My Games/Skyrim/SKSE/NahIDWin.log`.
Optional: TrueHUD LE for the poise bar.

## 0.50.2
- Effect styles (menu, Parry tab, applies at once; `[Effects] Style`): 0 = Inpa Sekiro (every original sound and spark, played by the DLL at the moments the original mod played them: parry/block by weapon class, poise break, deathblow, mikiri on a parried Perilous, combat alert, resurrection), 1 = New (Parry for All), 2 = Action (reserved, uses New).
- NahIDWin.esp now carries a second, untouched copy of the Inpa sounds/explosions with new FormIDs (0x7F00xx / 0x7F01xx) and no scripts (`tools/build_slim_esp.py`). The private package carries the Inpa assets.
- Perilous: only power attacks (`attackPowerStart`), one roll per attack (the second roll in the poll loop is gone), one Perilous active at a time, symbol/glow spells last 2 s (were 30 s).
- Parry sync: the parry window starts when the game accepts `blockStart` (not at the button); no 120 ms grace; any interruption (stagger, recoil, knockdown, ragdoll, get-up, bleedout) closes the accepted-block state and the window; if the game refuses `blockStart` while the button is held (attack still running) the DLL re-sends it every ~45 ms (max 10) and after `attackStop`/`bashStop`.
- Dagger perfect parry now uses the perfect sound set. New style: a normal block keeps the game's own sound.
- Log: `SYNC: ...`, `inpa sound ...`, `KOCHO passive fired: ...`, `effects style`.

## 0.50.1
- Fix: duplicate `OnAnimationEvent` in the Papyrus bridge (the 0.50.0 one hid the swing-cost handler: normal/power swings were not charged). Merged into one handler.
- Restored what the removed Inpa player script silently set on every load: NPC combat AI game settings (block/bash/power-attack chances). Now applied by the DLL (`[CombatAI] Manage=1`), originals saved and restored when the mod is off.
- Kocho passives no longer take menu space (ini keys kept).
- Two bounded diagnostic lines: `kill mark` and `NPC blocked hit ... no parry`.

## Combat model

**Classes.** Every attacker and defender has a class from 1 to 4.
- Attack: 1 light weapon, 2 medium, 3 heavy, 4 power attack / shield bash / giant.
- Defense: player by total weight of worn body, head, hands and feet pieces (under 8 = 1, under 28 = 2, above = 3); NPCs by armor rating (40 / 100 limits).
- Poise damage is multiplied by `1.5 ^ (attack class - defense class)`. A normal hit one class above counts as the same class.

**Poise** (fast bar). Poise is lost per hit. Tiers by the fraction left before the hit:
- above 50%: stable, no stagger from normal hits of the same or one class above;
- 50% to 25%: light stagger;
- below 25%: medium stagger.
Max poise grows with mass and armor class.

**Staggerlock.** Poise reaching 0 locks the victim in stagger (3.5 s NPC, 1.75 s player by default). Posture damage is multiplied meanwhile and poise refills at the end. The game's own hit reactions are suppressed, so only the mod decides staggers.

**Posture** (slow bar). Hits fill it, it empties on its own. Full posture = BleedOut (kneeling, defenseless; execution window). Blocked hits add little posture and never stagger.

**Parry.** A window opens when block is pressed. A parry blocks all damage, adds posture to the attacker and staggers it, and returns posture, poise and stamina to the defender.

**Magic deflect.** After parrying a spell, holding block returns the spell. It costs magicka per point of damage and returns part of the damage as health, poise and posture damage to the caster.

**NPC guard.** NPC AI and block animations are vanilla (the mod no longer suppresses block events). A guard breaks through stamina (NPCs pay a percentage of their own max stamina), poise and posture; the difficulty preset sets how fast (Easy much sooner than Hard).

**Player stagger.** While the player's poise is above 50% (`[Poise] PlayerStaggerFloor`) no hit staggers. Below that, the vanilla stagger (and Scriptfree Behavior Staggerlock) take over. A poise or posture break gives a backward stumble (`PlayerHeavyMagnitude`), never a knockdown or bleedout; the player only bleeds out when dying. Max poise = armor + mass + character level; poise lost per hit = weapon + attacker level, reduced for creatures (`CreatureDamageMult`) and giants (`GiantDamageMult`). After a poise break the player's poise restarts from 0 and regenerates 3 s after the last hit.

**NPC stagger.** The mod no longer suppresses or blocks NPC reactions and gives NPCs no stagger immunity: vanilla stagger passes through, the mod adds its light/medium stagger by tier and a single heavy stagger on a poise break (SBS keeps the lock).

**Exhaustion (stamina 0).** It no longer prevents blocking or attacking. There is no speed penalty any more (removed in 0.26.1), the block absorbs less (`BlockedDamageMult`, an approximation), the exhausted player deals less damage (`AttackDamageMult`) and less poise/posture (`AttackPoiseMult`), stamina does not regenerate while he keeps attacking, and every swing costs him poise (`SelfPoiseLightPercent` / `SelfPoiseHeavyPercent` of max: Easy 20/25, Normal 25/30, Hard 35/50); at 0 poise he stumbles back (auto-stagger).

**Broken posture (player).** No bleedout and no knockdown: he stumbles back and stays exposed for `PlayerBrokenSeconds` (damage x `PlayerBrokenDamageMult`, stamina 0, cannot block).

**Guard break.** Running out of stamina while blocking breaks the poise and starts the stagger lock, where posture damage is multiplied (`[StaggerLock] PostureMult`). It no longer adds posture by itself (`GuardBreakPosturePercent=0`).

**Rage / Supreme Rage.** Rage (G) trades health for damage reduction, damage bonus and stagger immunity. NPCs use it when posture is high and poise low. Supreme Rage (H) adds a fire aura with a long cooldown.

**Bosses, giants, perilous attacks.** High-level unique NPCs get two lives and more poise/posture; giants and dragons get more poise/posture. Boss and giant attacks may be perilous: they ignore blocking and must be dodged or parried.

**Extra lives.** The player gains extra lives at levels 30 and 60.

## Stamina

Stamina is linked to poise and posture.

- **Swing cost** (paid when the weapon swings, hit or miss): `(base + weapon weight x per-weight) x weapon type multiplier`. Power attacks multiply the cost; a shield bash uses the shield weight. The game's own attack and block costs are zeroed. NPCs pay the same.
- **Block cost:** `damage x factor x 1.5^(attack class - armor class)`, shield x0.6. Stamina at 0 while blocking = guard break: poise 0, staggerlock, posture +%.
- **Low stamina zone** (below 25%): slower regen and more poise damage taken.
- **Poise-linked regen:** poise below 50% / 25% slows stamina regen; during staggerlock there is none.
- **Armor class** slows regen per class above 1.
- **Exhaustion:** stamina 0 from swinging = no stamina regen and reduced movement speed for at least the minimum time; it ends when stamina reaches the target % or at the maximum time.
- **Parry** returns a fraction of max stamina (the Inpa parry script applies it; the plugin caps the total).

Presets (Hard = strictest):

| Setting | Easy | Normal | Hard |
|---|---|---|---|
| Swing base + per weight | 4 + 0.6 | 5 + 0.75 | 6 + 0.9 |
| Power attack cost | x1.3 | x1.5 | x2.2 |
| Shield bash cost | x1.2 | x1.35 | x1.5 |
| Block cost factor | 0.20 | 0.28 | 0.35 |
| Guard break posture | +15% | +20% | +25% |
| Exhaustion min / max / target | 2 s / 6 s / 30% | 3 s / 7 s / 35% | 4 s / 8 s / 40% |
| Regen during exhaustion | x0.8 | x0.7 | x0.6 |
| Parry returns stamina | 50% | 30% | 15% |
| Armor class regen penalty | -5% | -8% | -10% |
| Low zone regen / poise damage | x0.8 / x1.1 | x0.7 / x1.2 | x0.6 / x1.25 |
| Regen at poise < 50% / < 25% | x0.85 / x0.7 | x0.8 / x0.6 | x0.75 / x0.5 |

## Safety, repair and performance (v0.26)

- `[Safety] ControlsWatchdog=1` logs the player's control state (movement, fighting, menu, activate...) whenever it changes (`CONTROLS OK` / `CONTROLS BLOCKED`), to find which mod blocks saving/menus after a fight. `AutoFix=1` re-enables stuck controls after combat.
- The extra-life/bleedout fallback no longer disables the menu or activate controls, and a save load releases any controls the mod had disabled.
- MCM button *Repair game / prepare to uninstall*: restores speed, attack speed, stamina regen, GMSTs and controls. Press it, save, then you can remove the mod. The DLL writes nothing to the save; only the ESP scripts remain (use a save cleaner such as ReSaver if you want them gone).
- `[Performance] Mode`: 0 normal, 1 light (debug log off, slower loops), 2 minimal (also no own HUD widget).

## Armor class per piece and hitch log (v0.25.2)

The player's defense class now comes from each worn piece (`[Classes] WornMode=1`): body 45%, head/hands/feet 15% each, shield 10%; light armor counts 0.5, heavy 1.0, clothing 0. Score >= `WornScoreMid` is class 2, >= `WornScoreHeavy` class 3 (NPCs still use their armor rating). `WornMode=0` returns to the old total-weight rule.

With `[Diagnostics] HitchMs=120` the log shows `HITCH:` lines when the game thread stalls during combat or the OnHit handler takes 15 ms or more, with the last mod action before it.

## Execution (v0.25.1)

v0.29.14: Vanilla/VioLens modes (1 and 3) use the Inpa poisebreak path: the killmove global rests at 1 (the VioLens killmove idles need it at 1-2 plus the poisebreak effect on the target); the mod no longer raises damage on posture break.


Executions only trigger on a melee weapon hit (never arrows) from at most `[Execution] Range` game units away, on a target in bleedout, with `Chance` % (power attacks: `PowerAttackChance` %). Rejected attempts are logged ("execution not requested ... too far / chance / ranged weapon").

## Guard break (v0.25.1)

While the guard is broken the victim takes `[GuardBreak] DamageMult` extra health damage, and one hit can add at most `[StaggerLock] PostureCapPercent` of the posture bar, so a guard break no longer breaks posture instantly.

## Behavior events (experimental, v0.25)

With `[Stagger] Behavior=1` the DLL sends POISE-compatible animation events instead of the vanilla stagger: light hit -> `poise_small_start`, medium -> `poise_med_start`, poise break -> `poise_large_start`, posture/guard break -> `poise_largest_start`. A `_fwd` suffix is added when the hit came from behind. This requires a Nemesis behavior mod that implements these states (e.g. POISE's Nemesis part). Default is 0 (vanilla stagger, no extra mod needed).

## Menu (SkyUI)

Five tabs: **General & System**, **Stamina**, **Poise & Posture**, **Stagger & Behaviors**, **Special & HUD**.
- Each tab (except General) has a mode: **Preset** (Easy / Normal / Hard) or **Manual**. In Preset mode the individual rows are hidden; in Manual mode the preset selector is greyed and every value can be edited.
- Manual values are stored separately, so switching to a preset does not lose them.
- The **master preset** in General & System sets all tabs to one preset.
- Changes are applied when the menu closes. In Special & HUD, presets only cover the Special part (rage, supreme, bosses, perilous); the HUD is always manual.
- General & System also holds the Inpa options (parry timer, magic reflect, melee resist, execution, difficulty, resistances), extra lives and the on/off switch for the whole mod.

## Troubleshooting

- Movement speed stuck low: set `[Exhaustion] RepairSpeedOnLoad=1`, load a save; the speed is reset once and the key returns to 0. Console alternative: `player.getav speedmult`, then `player.modav speedmult <missing amount>`.

## License

GPL-3.0 (see `nahidwin/LICENSE`). Build base and addresses from FreeClimb LE / SoftTarget LE. Stagger spell records follow "SGC Stagger on hit". References: doodlum "Poise" (SE), TrueHUD LE API (Mhacks79, based on Ersh's TrueHUD).

## v0.26.2 - diagnostic switches, ini cache, DLL-owns-block experiment

* **INI is read once and cached**; the MCM no longer reloads the whole .ini after every key it writes (it wrote ~200 keys when the menu closed or a save loaded, which made the FPS drop). Writes that do not change the value are skipped, and the DLL reloads the file once, within about 2 s.
* **`[Debug]` switches** (all 0 by default): `DisableHealthHook`, `DisableNotifyHook`, `DisableBlockStamina`, `DisableParryWindow`. Turn them off one at a time to find which function breaks the block. The two hooks need a game restart.
* **`[Safety] BridgeMinimal=1`**: the mod's Papyrus stops all cycle work and per-swing handling (diagnostic only).
* **`[Inpa] Mode=0` (experimental)**: the DLL owns the parry window, the parry effects and the damage hook; Inpa's player spells and master switch are turned off at game load. `Mode=1` hands everything back to Inpa.
* The CI now builds on `windows-2022` instead of `windows-latest`, so the compiler does not change by itself.


## v0.26.3
- Root cause of the broken Inpa block/parry: the Inpa scripts (scripts/zzzSekiro_*.pex) were missing from the package. Copy them from the original Inpa mod (private package only).
- Mode 0 (DLL parry): blocked hits on the player send blockHitStart / blockHitStop (see [Parry] BlockReact*). Logged as BLOCK-REACT.
- Log text of PARRY now names the real source; BLOCK-LAG blockStop metric fixed.

## v0.26.4
- Mode 0: the DLL plays the parry/block sound natively (TESV.exe 1.9.32 audio functions at 0xB9A5D0 / B9D1A0 / B9A0F0 / B9A2E0 / B99ED0, bytes checked at start; falls back off if they do not match). Papyrus DoParryFX no longer plays the sound (and no longer sends blockHitStart) in that case.
- Log line BLOCK OWNER says who owns the block (Mode 0 DLL / Mode 1 Inpa).

## v0.29.3 - Kokusen, Maxsu stagger model, stamina owned by this mod

- **Kokusen** (`[Execution] Mode=4`, MCM "Execution mode"): the melee blow that fills the target's posture is already the Kokusen (anticipated), and if that blow is missed (range, chance) any melee blow during the broken-posture window is one. Fatal impact with the Inpa killmove animation (`[Kokusen] Animation=1`; 0 = lethal blow, the game picks the animation). Giants, bosses and dragons take `BigDamagePercent`. Modes 0-3 are unchanged.
- **Maxsu stagger model** (`[Stagger] Model=1`, default): no spells and no push. The DLL computes the level (`[Behavior]` LightAnim / MediumAnim / PoiseBreakAnim / KnockbackAnim / ExhaustAnim, 1-4 -> magnitude 0.26 / 0.51 / 0.76 / 1.0) and the direction (0 front, 0.5 behind); the bridge sets the graph variables `StaggerMagnitude` and `staggerDirection` and sends `staggerStart`, as the engine does. With Maxsu Modern Staggerlock + Stagger Lock Behaviour installed the graph picks the MSL animations (small / medium / large / largest, backward / forward). This replaces the push that froze Draugr.
- **Stamina owned by this mod**: `OwnStamina()` sets `fCombatStaminaRegenRateMult`, `fStaminaRegenDelayMax`, `fDamagedStaminaRegenDelay` from `[Stamina]` (also written by the menu) and repairs a player `StaminaRate` left at 0. The private Inpa pack (v0.12.0) stops the Inpa scripts from writing `StaminaRate` and those two Game Settings, and disables the Inpa menu, so only the NahIDWin menu is left.

## v0.29.2 - execution mode menu, creature stamina, softer giants, lighter Papyrus

- **Execution is now optional and OFF by default** (`[Execution] Mode`, MCM "Execution mode"): 1 = vanilla/VioLens (your hit on a posture-broken target becomes lethal and the game picks the animation), 2 = only the Inpa script animation, 3 = both. The DLL "guarantee" timer of 0.29.1 is removed: nothing happens without a hit from you, nothing at a distance. Giants, bosses and dragons take `BigDamagePercent` (50%) of max health when you hit them.
- **Creature stamina**: attacks without a weapon cost 6% (normal) / 20% (power) of the max stamina, computed in the DLL.
- **Giants**: poise multiplier 1.3 / 1.5 / 1.75 (Easy / Normal / Hard), was 1.5 / 1.75 / 2.0. Regeneration unchanged.
- **Papyrus**: removed the diagnostic logging on stagger events and the 14-step execution watch loop.

## v0.29.1 - poise lock + protection, swing poise only when stamina is short, reliable execution, NPC stamina scan

- **Swing poise cost** (exhaustion): a swing only costs poise when the stamina could not pay for it. Having stamina while still "exhausted" no longer drains poise.
- **Poise break stagger** tier lowered (`PoiseBreakAnim=2`, player and NPCs).
- **Stagger lock**: poise stays at 0 during the lock; when it ends it refills completely (player and NPCs) and is protected from poise damage for `ProtectSecondsNpc/Player` (2.0 s).
- **Execution**: chance now 100%. The Inpa execution animation is still used; the DLL arms a guarantee (`GuaranteeMs`, 3500 ms, never past the bleedout) and kills the victim if the animation did not. Giants, bosses and dragons take `BigDamagePercent` (50%) of max health instead of dying.
- **NPC stamina**: hostile enemies near the player are scanned once per second (`NpcScanMs`) and join the swing-cost control even before landing a hit; the real equipped weapon is read at each swing; creatures without a weapon pay the default cost.

## v0.29.0 - giants by difficulty, regen by armor class, swing cost from the animation, faster execution

- **Swing cost follows the animation.** `[Performance] NativeSwing=2` (default): the real swing event (`weaponSwing`, `weaponLeftSwing`, `bashStart`) reaches Papyrus, which only calls the DLL once; the DLL reads the weapon, charges the stamina and decides exhaustion. Fast clicking no longer charges more than the swings that happen. `1` = charge on the click (0.28 behaviour), `0` = old Papyrus way.
- **Giants/huge creatures by difficulty** (`[BigCreatures]`, set by the menu presets): max poise/posture x1.5 / 1.75 / 2.0, regeneration speed x0.40 / 0.55 / 0.75, attack class normal 2 / 2 / 3 and power 3 / 3 / 4 (before: always class 4).
- **Combat stamina regeneration by armor class** (`[Stamina] CombatRegenClass1..3`): Normal 190 / 175 / 160 %, Easy +15, Hard -15. Replaces CombatRegenPercent and the class penalty while in combat.
- **Execution** is requested the same way but Papyrus no longer waits up to 1.2 s for Inpa's own (which could make ours arrive when the target had already stood up). `[Execution] Range` default is 150.
- Diagnostics: `killmove*` / `pairedStart` animation events of the player are logged, to study the vanilla execution.

## v0.28.2 - diagnostics for the exhausted-hit kneel; Inpa stamina rules off for NPCs too

- The log version text now says 0.28.2 (0.28.1 still said 0.28.0).
- With `[Performance] diag`, the log also shows the player's `bleed*`, `stagger*`, `ragdoll*`, `knock*`, `getup*` animation events with `exhausted=0/1`, to find out what makes the player kneel when hit with no stamina.
- Private Inpa scripts (not in this repository): the Inpa rule "stamina < 10 on a hit = posture break" is now also off for NPCs and allies (`npc_main`, `npcally_main`, `player_parry2`), as it already was for the player.

## v0.28.0 - lighter Papyrus, one master switch, Inpa's own deflect

- **One master switch.** With Inpa (Mode 1) the on/off switch is the global `zzzSekiro_MCM_turn` of the save, the same one the menu shows. A new save with the menu showing "off" now really does nothing: no stamina costs, no regen changes, no poise/posture. `[General] Enabled` only applies in Mode 0. Turning the mod off in the menu restores the game settings the mod had zeroed.
- **Lighter Papyrus.** `[Performance] NativeEquipment=1`: the DLL reads the worn armor itself; the 0.5 s loop and each swing no longer do ~15 engine calls. The log summary now shows Papyrus latency per event type.
- **Swing cost in the DLL (stage C).** `[Performance] NativeSwing=1`: the DLL charges the stamina of each swing (weapon weight/type read natively), starts exhaustion and the exhausted self-poise, with no Papyrus per swing. Same formulas as before; the cost is charged when the attack starts. 0 = old Papyrus way.
- **Deflect (v0.49.2).** DLL only, Inpa's order: defence raised and accepted by the game -> `AddTarget` refuses to create the hostile effect (no poison/fire/frost) -> the spell is cast back from the player at the caster (Papyrus `Cast`, 0.5 s per caster). Needs 10 magicka; spells/powers/lesser powers are blocked and cast back; shouts, diseases and abilities are only blocked (`DeflectAllTypes`); magicka cost proportional to the spell.
- **Diagnostics.** The log shows `MOD SWITCH` and `INPA-CTL` lines (changes of `zzzSekiro_control`, with a warning if it stays at 1 after the window).
- The `.psc` files changed: recompile the `.pex`.

## v0.27.0 - precomputed tables (stage A)
- Weapon table: poise base, stagger factor and attack class of every weapon are computed once when the game data loads (and again only when the .ini changes). A hit does one binary search instead of a form lookup plus arithmetic. Weapons created in game (e.g. enchanted) use the same function on the spot, so results never differ.
- Stat cache: mass, unarmed damage, max health, armor, level and boss flag of each actor are read once and reused for 1 s; current health and life state are always read live.
- Keys: `[Performance] StatCache` and `TableCache` (both 1; 0 restores the old behaviour). With diagnostics on, the SUMMARY line `SUMMARY cache:` shows hits and misses.
- No rules or values changed.

## v0.29.4 - Kokusen with paired animation, stagger direction fix

- Stagger: the "hit from behind" direction was sent as 0.5, which the Stagger Lock Behaviour maps to no animation. It is now `[Stagger] BehindDirection` (default 0.3), and the Papyrus side also sets the Maxsu integer variables `msl_staggerLevel` (1-4) and `msl_staggerDirection` (0 falls backward, 1 forward).
- The DLL logs a WARNING at start-up if `modernstaggerlock_behavior.hkx` is not found while `[Stagger] Model=1`.
- Kokusen (Mode 4): humanoids play a vanilla paired killmove through `Actor.PlayIdleWithTarget` (Skyrim.esm idles chosen by weapon: 1H short/bleed-out/decap, backstab when the player is behind the victim, 2H decap slash). Creatures, fists or a failed idle fall back to the Inpa script animation, then to a direct kill. If the victim survives the animation it is killed.
- New compile-only stubs: `Idle.psc`, `Keyword.psc`, plus `PlayIdleWithTarget`, `HasKeyword`, `SetAnimationVariableInt`, `GetHeadingAngle`, `RandomInt`. The workflow file map lists the two new stubs.

## v0.29.13 - native player stagger, armor-only regeneration

- The player's heavy stagger (poise break, self poise break) is now native like the NPC one; before it depended on a Papyrus event that never completed in the 0.29.12 log (player kind 3 events were never answered).
- The v0.29.11 stagger-event gate was removed (it could drop staggers silently).
- Regeneration is reduced only by armor class: table 100/90/80 (CombatRegenClass1-3), game combat multiplier 1.0, no regen delays (0/0). Removed: poise factor, low-stamina factor, pause after a swing, block factor, staggerlock pause. The exhaustion pause itself is unchanged.

## v0.29.12 - stamina owned by the DLL

- Player stamina regeneration and the end of exhaustion are decided by the DLL every 250 ms. The Papyrus loop no longer reads or calculates anything for stamina: the DLL sends one `NahIDWin_Regen` event only when the value changes, and Papyrus writes `StaminaRateMult` (the only write the DLL cannot do without guessing an actor-value id).
- The stamina game settings (vanilla attack/bash/block costs set to 0, `fCombatStaminaRegenRateMult`, `fStaminaRegenDelayMax`, `fDamagedStaminaRegenDelay`) are applied and restored by the DLL (log lines `stamina: ...`).
- Faster default regeneration: combat GMST 0.35 -> 0.5, regen delay max 5.0 -> 2.5 s, damaged delay 0.5 -> 0.25 s, pause after a swing 600 -> 250 ms, softer low-stamina and low-poise factors.
- `SuppressVanilla` is 1 again (player's vanilla stagger only when his poise allows it) but never while the block button is held.
- Papyrus: the busy guard of executions heals itself after 12 s.
- Bounded diagnostics (15 lines each): `KILLMOVE-EVENT` (the engine tried a killmove) and `LETHAL-SEEN` (what the mod did to a lethal blow by the player).

## v0.29.11 - lighter Papyrus

- The DLL stops sending light/medium/heavy stagger events while the script has more than 6 unanswered (one probe every 2 s). Posture break, knock and exhaustion events are never dropped.
- 10 do-nothing animation event registrations removed (also unregistered on old saves).
- The Papyrus loop sleeps (10 s) after 20 s without combat or exhaustion, and wakes on any combat event.
- At most 3 NPC rage glows wait at the same time.
- Start-up log line `execution: mode=...` shows the execution settings.

## v0.29.10 - lethal blows marked as fatal for the engine

- Why the Vanilla/VioLens executions never played with melee weapons: the engine decides the killmove from the hit it flagged as fatal (bit `0x20` of the HitData flags, seen on every killing blow in the Core M0 logs). Raising the damage later, in the health function, was too late: the victim died but no killmove was chosen. (Bows and spells use another path, which is why they worked.)
- New hit hook at `006E4770` (same function and bytes the Core M0 hooked; bytes are verified and nothing is installed otherwise). While a victim's posture is broken and the player hits it, the HitData reaches the engine marked fatal, so the engine picks the vanilla/VioLens killmove by its own conditions. No script, no 30 rule.
- `[Execution] LethalAt`: 0 (default) = the posture break opens the window and the next player hit is the execution; 1 = the breaking hit itself (the flag is then set late, in the health function).
- `[Execution] FatalFlag=0` turns the hook off. At most 15 diagnostic lines (`fatal flag (early/late)`) per session.
- Incompatible with another mod hooking the same function (for example the NahIDWinCore probe): the second one aborts and logs why.

## v0.29.9 - executions without the 30 rule, parry stagger option, DLL-applied defences, lighter exhaustion

- `NoFallBlockEngine` removed: the engine's own `staggerStart` is no longer filtered on giants/Draugr/Falmer/ice wraiths (the filter was why Draugr had no stagger). Their forced staggers stay capped at `NoFallMaxLevel`.
- The menu row `Stagger > Model` is now a plain "Use Stagger Lock Behaviour (SLB)" toggle (SLB leaves no detectable file). The start-up warning about the Maxsu behavior is gone.
- `[Stagger] SuppressVanilla` defaults to 0: the player's own vanilla stagger is never swallowed (swallowing it left the block locked after some hits).
- New menu option `Parry > AttackerStagger` (Parry stagger): off = a parry causes no stagger, the enemy keeps attacking and each parry adds posture until it breaks.
- Lethal executions (Vanilla/VioLens/Kokusen) have no 30% health rule: with posture broken the next hit is lethal and the game/VioLens plays its killmove. The script animation (30% damage) exists only in modes 2 and 3. `KillBigCreatures` now means what its label says (1 = giants/bosses/dragons are executed too; default 0). The menu shows whether `VioLens.esp` is loaded (native `ModLoaded`).
- `[Resist]` (MaxResistance, MaxArmorRating, ShieldBlockBase, WeaponBlockBase, BlockMax): the DLL applies these game settings at load and whenever the .ini changes, and logs one line per change. New menu slider `Block: max damage absorbed` (fBlockMax, game 0.8) - shield base 1.0 only blocks everything with this at 1.00.
- Exhaustion: the exit decision, the stamina bonus and the state reset moved into the DLL (`ExhaustTick`): the Papyrus cycle makes one call instead of about eight game/ini calls; no Papyrus log on exhaustion start.

## v0.29.8 - back to the Stagger Lock Behaviour, no falls for giants/Draugr/Falmer/ice wraiths

- The Maxsu behavior cannot work on LE here: the 0.29.7 log proved `msl_staggerLevel` is not reachable by name from the actor graph (the base behavior does not declare it), so no script or DLL could select its levels. The mod goes back to the Stagger Lock Behaviour (graph floats `staggerMagnitude` / `staggerDirection`). The native graph-variable self-test, the `msl_` writes and the engine-stagger conversion were removed.
- Giants (race mass), Draugr, Falmer and ice wraiths (race name) never fall: their forced stagger (hit, poise break, knockback, exhaustion) is capped at `[Stagger] NoFallMaxLevel` (default 2 = medium) and, with `NoFallBlockEngine=1`, the engine's own `staggerStart` on them is filtered. Posture break still kneels (bleedout).

## v0.29.7 - Maxsu level set before the stagger event

- Cause of "only one stagger animation": the Maxsu behavior picks the animation from the integer graph variables `msl_staggerLevel` (1-4) and `msl_staggerDirection`, which nobody wrote for NPC hits and light/medium hits (they went through the plain `staggerStart`), so the graph always played level 1, backwards. Now every hit stagger (light, medium, heavy; NPC and player) goes through `SendStaggerEvent`, which computes level and direction and, with the native write verified, sets them in the same frame before the event.
- The start-up self-test was redone: the three 2-argument functions of the holder table are the Set Bool/Int/Float wrappers (there is no reader among them), so the type is deduced from which one the graph accepts for a float variable (`staggerDirection`, written with its default 1.0) and for the integer `msl_staggerLevel` (written with its default 1). The log shows one line per candidate and, if the integer variable is not reachable by name, says so. Extra byte dumps of the inner functions and slots 10-13 are written once, to identify the reader in a later version.
- The execution log line now shows the victim's health and the limit for the lethal animation (30% of max health): with more health the script animation is the planned result (v0.29.5 rule).

## v0.29.6 - native stagger variables (no Papyrus latency), several fixes

- New in the DLL: the graph variables `msl_staggerLevel` (1-4) and `msl_staggerDirection` (0 back / 1 front) are written through the game's own `IAnimationGraphManagerHolder` table, in the same frame as the `staggerStart` event. No fixed address is used: the functions are found by their code shape (checked against the bytes in the log) and only used after a write-and-read-back self-test on the player (one log line at start-up, `graph variables: verified ...` or `could not be verified`). If it cannot be verified the old script path is used as before.
- Staggers started by the engine (`staggerStart` not sent by the mod) are converted too: the DLL reads the `staggerMagnitude` / `staggerDirection` the engine set and writes the Maxsu level/direction before the graph sees the event, so every hit reaction picks the right animation (no more always "small, backwards").
- NPC freed during the script execution: when poise and posture broke on the same hit the stagger kind was overwritten (4 -> 3), so the NPC was not held. Fixed.
- Stamina: the "combat regeneration" slider now scales the per-class table (150 = the table as is), it was ignored before. The Inpa stamina rows (game settings) are removed from the MCM.
- MCM: the "behavior events (POISE)" toggle is gone and the DLL ignores `[Stagger] Behavior` (those events belong to a Nemesis pack that is not shipped).
- The patched `modernstaggerlock_behavior.hkx` experiments are NOT part of the mod: keep the original Maxsu behavior.

## v0.29.5 - executions by remaining health, one trigger

- The only trigger is a blow of the player (or a follower) that hits the target: the blow that fills the posture (anticipated, now for every execution mode) or any melee blow while the posture stays broken. No distance limit (`[Execution] Range=0`).
- Remaining health <= 30% of max health: lethal execution (Vanilla/VioLens lethal blow, or Kokusen paired animation). More health, and always giants/bosses/dragons: the Inpa script animation with 30% damage (private pack v0.13.0 patches `zzzsekiro_script_execution`: Hitframe damage = 30% of base health instead of a kill). Mode 2 always uses the script animation.
- Kokusen: paired idle through `PlayIdleWithTarget`; with no paired idle for the weapon/target the script animation plays; a paired idle that fails to start does nothing. No direct kill anywhere.
- The Inpa switches `zzzSekiro_killmove` and `zzzSekiro_killmove_sneak` are forced to 0 by `OwnExecution()` (the script animation sets killmove to 3 for its own cast). This disables the Inpa sneak trigger, which starts the animation on a power attack without waiting for a hit. The MCM rows "Shinobi Execution", "Sneak Execution" and the sneak damage slider, and their first-run defaults (3 and 2), are gone.
- `ExecBigDamage` and `BigDamagePercent` are removed. New native `ExecAttacker()` so followers can be the executor.

