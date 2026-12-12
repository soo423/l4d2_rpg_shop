// RS_ChargeShot.sp
// Ranger "Charge Shot" skill implementation.
// Converted from l4d2_lethal_weapon.sp for inclusion by RPG_SHOP_Su_In.sp.
// Activation: (JD == 2 || JD2 == 2) && RG2_CRLv[client] >= 30

#define MOLOTOV 0
#define EXPLODE 1
#define RG2_CHARGESHOT_REQUIRED_LEVEL RS_Balance_SkillInt(RS_SK_RANGER_RG2_CS_REQUIRED_LEVEL)
#define RG2_CHARGESHOT_DAMAGE_LEVEL RS_Balance_SkillInt(RS_SK_RANGER_RG2_CS_DAMAGE_LEVEL)
#define RG2_CHARGESHOT_DAMAGE_PER_LEVEL RS_Balance_SkillInt(RS_SK_RANGER_RG2_CS_DAMAGE_PER_LEVEL)
#define RG2_CHARGESHOT_CHARGE_TIME RS_Balance_Skill(RS_SK_RANGER_RG2_CS_CHARGE_TIME)
#define RG2_CHARGESHOT_DAMAGE RS_Balance_SkillInt(RS_SK_RANGER_RG2_CS_DAMAGE_BASE)
#define RG2_CHARGESHOT_AOE_DAMAGE RS_Balance_SkillInt(RS_SK_RANGER_RG2_CS_AOE_DAMAGE)
#define RG2_CHARGESHOT_AOE_RADIUS RS_Balance_Skill(RS_SK_RANGER_RG2_CS_AOE_RADIUS)
#define RG2_CHARGESHOT_IGNITE_DURATION RS_Balance_Skill(RS_SK_RANGER_RG2_CS_IGNITE)
#define RG2_CHARGESHOT_FORCE 500.0
#define RG2_CHARGESHOT_SIMPLE_MODE 1
#define RG2_CHARGESHOT_FF 0
#define RG2_CHARGESHOT_SHOOT_ONCE 0
#define RG2_CHARGESHOT_FLASH 1
#define RG2_CHARGESHOT_SHAKE 1
#define RG2_CHARGESHOT_SHAKE_INTENSITY 50.0
#define RG2_CHARGESHOT_SHAKE_SHOOTER_ONLY 0
#define RG2_CHARGESHOT_PARTICLE 1
#define RG2_CHARGESHOT_CHARGED_SOUND 1
#define RG2_CHARGESHOT_CHARGING_SOUND 1
#define RG2_CHARGESHOT_MOVE_AND_CHARGE 1
#define RG2_CHARGESHOT_USE_AMMO 1
#define RG2_CHARGESHOT_LASER_OFFSET 36.0

#define RG2_CHARGESHOT_CHARGESOUND "ambient/spacial_loops/lights_flicker.wav"
#define RG2_CHARGESHOT_CHARGEDUPSOUND "level/startwam.wav"
#define RG2_CHARGESHOT_AWPSHOT "weapons/awp/gunfire/awp1.wav"
#define RG2_CHARGESHOT_EXPLOSIONSOUND "animation/bombing_run_01.wav"
#define RG2_CHARGESHOT_SPRITE "materials/sprites/laserbeam.vmt"

new RGCharge_Lock[MAXPLAYERS+1];
new RGCharge_Release[MAXPLAYERS+1];
new RGCharge_CurrentWeapon = -1;
new RGCharge_ClipSize = -1;
new Float:RGCharge_EndTime[MAXPLAYERS+1];
new Handle:RGCharge_Timer[MAXPLAYERS+1];
new RGCharge_Sprite = -1;
new Float:RGCharge_MyPos[3];
new Float:RGCharge_TracePos[3];
new Float:RGCharge_TracePos2[3];

// Prevent multi-event edict spam (bullet_impact + hurt fire together)
new bool:RGCharge_EffectLock[MAXPLAYERS+1];
new Float:RGCharge_LastChargeParticle[MAXPLAYERS+1];
new RGCharge_ActiveParticles = 0;
#define RG2_CHARGESHOT_MAX_PARTICLES 8
#define RG2_CHARGESHOT_CHARGE_PARTICLE_INTERVAL 1.0

stock void RS_ChargeShot_ResetClient(int client)
{
	if (client < 1 || client > MaxClients)
		return;

	KillSkillTimer(RGCharge_Timer[client]);
	RSCS_ResetChargeState(client);
}

stock void RSCS_ResetChargeState(int client)
{
	if (client < 1 || client > MaxClients)
		return;

	RGCharge_Lock[client] = 0;
	RGCharge_Release[client] = 0;
	RGCharge_EndTime[client] = GetGameTime() + RG2_CHARGESHOT_CHARGE_TIME;
	RGCharge_EffectLock[client] = false;
	RGCharge_LastChargeParticle[client] = 0.0;

	if (IsClientInGame(client))
		StopSound(client, SNDCHAN_AUTO, RG2_CHARGESHOT_CHARGESOUND);
}

stock void RSCS_EnsureChargeTimer(int client)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return;

	if (GetClientTeam(client) != TEAM_SURVIVOR || RGCharge_Timer[client] != INVALID_HANDLE)
		return;

	RGCharge_Timer[client] = CreateTimer(0.2, RSCS_ChargeTimer, GetClientUserId(client), TIMER_REPEAT);
}

stock void RS_ChargeShot_OnMapStart()
{
	for (int client = 1; client <= MaxClients; client++)
	{
		RGCharge_Timer[client] = INVALID_HANDLE;
		RSCS_ResetChargeState(client);
		RSCS_EnsureChargeTimer(client);
	}
}

// Ranger job + max charge shot level check
stock bool:RSCS_IsChargeShotReady(client)
{
	if (client < 1 || client > MaxClients)
		return false;
	if (!IsClientInGame(client) || IsFakeClient(client))
		return false;
	if (GetClientTeam(client) != TEAM_SURVIVOR)
		return false;
	if (JD[client] != 2 && JD2[client] != 2)
		return false;
	if (RG2_CRLv[client] < RG2_CHARGESHOT_REQUIRED_LEVEL)
		return false;
	return true;
}

// Direct hit damage: base + stats + 50 per skill level above level 30.
stock RSCS_GetDirectDamage(client)
{
	int skillBonusLevels = RG2_CRLv[client] - RG2_CHARGESHOT_DAMAGE_LEVEL;
	if (skillBonusLevels < 0)
		skillBonusLevels = 0;

	return RG2_CHARGESHOT_DAMAGE
		+ (Str[client] * RS_Balance_SkillInt(RS_SK_RANGER_RG2_CS_STR_PER))
		+ (reincarnation[client] * RS_Balance_SkillInt(RS_SK_RANGER_RG2_CS_REBIRTH_PER))
		+ (skillBonusLevels * RG2_CHARGESHOT_DAMAGE_PER_LEVEL);
}

stock void RSCS_IgniteTarget(int target)
{
	if (target <= 0 || !IsValidEntity(target))
		return;

	IgniteEntity(target, RG2_CHARGESHOT_IGNITE_DURATION);
}

// Grant special infected kill reward (mirrors Event_Player_Death, local memory only)
stock RSCS_GiveSpecialKillReward(attacker, victim)
{
	if (attacker < 1 || attacker > MaxClients || victim < 1 || victim > MaxClients)
		return;
	if (!IsClientInGame(attacker) || IsFakeClient(attacker))
		return;
	if (!IsClientInGame(victim))
		return;
	if (GetClientTeam(attacker) != TEAM_SURVIVOR || GetClientTeam(victim) != TEAM_INFECTED)
		return;

	new ZClass = GetEntProp(victim, Prop_Send, "m_zombieClass");
	new pointGain = 0;
	new expGain = 0;
	new String:zName[32];

	if (ZClass == ZC_SMOKER)
	{
		pointGain = GetConVarInt(SmoCoin);
		expGain = GetConVarInt(SmoExp);
		strcopy(zName, sizeof(zName), "스모커");
	}
	else if (ZClass == ZC_BOOMER)
	{
		pointGain = GetConVarInt(BooCoin);
		expGain = GetConVarInt(BooExp);
		strcopy(zName, sizeof(zName), "부머");
	}
	else if (ZClass == ZC_HUNTER)
	{
		pointGain = GetConVarInt(HunCoin);
		expGain = GetConVarInt(HunExp);
		strcopy(zName, sizeof(zName), "헌터");
	}
	else if (ZClass == ZC_SPITTER)
	{
		pointGain = GetConVarInt(SpiCoin);
		expGain = GetConVarInt(SpiExp);
		strcopy(zName, sizeof(zName), "스피터");
	}
	else if (ZClass == ZC_JOCKEY)
	{
		pointGain = GetConVarInt(JocCoin);
		expGain = GetConVarInt(JocExp);
		strcopy(zName, sizeof(zName), "자키");
	}
	else if (ZClass == ZC_CHARGER)
	{
		pointGain = GetConVarInt(ChaCoin);
		expGain = GetConVarInt(ChaExp);
		strcopy(zName, sizeof(zName), "차져");
	}
	else if (ZClass == ZC_TANK)
	{
		pointGain = GetConVarInt(TakCoin);
		expGain = GetConVarInt(TakExp);
		strcopy(zName, sizeof(zName), "탱크");
	}
	else
		return;

	pointGain = RS_Difficulty_GetSpecialCoinRewardForPlayer(attacker, pointGain);

	if (pointson && pointGain > 0)
	{
		coins[attacker] += pointGain;
		RS_Data_MarkDirty(attacker);
	}

	if (rpgson && expGain > 0)
		RS_Difficulty_GiveSpecialExperience(attacker, expGain);

	if (pointGain > 0 || expGain > 0)
	{
		PrintToChat(attacker, "\x04[RS] \x03%s(\x04%N\x03) 차지샷 처치: \x04%d\x03 코인 \x04%d\x03 EXP", zName, victim, pointGain, expGain);
	}
}

// Mark SI that already received charge-shot AOE kill reward (prevents Event_Player_Death double pay)
new bool:RGCharge_AoeRewarded[MAXPLAYERS+1];

// AOE damage: SDKHooks_TakeDamage for attribution + explicit per-target reward on lethal hits.
// Fixed AOE damage (no Str/reincarnation). No friendly fire.
// primaryTarget: direct-hit victim excluded from AOE damage and AOE reward handling.
stock RSCS_ApplyAoeDamage(client, Float:pos[3], primaryTarget = -1)
{
	new aoeDmg = RG2_CHARGESHOT_AOE_DAMAGE;
	new Float:radius = RG2_CHARGESHOT_AOE_RADIUS;
	new Float:fDmg = float(aoeDmg);

	// Special infected (players)
	for (new i = 1; i <= MaxClients; i++)
	{
		if (i == client)
			continue;
		if (!IsClientInGame(i) || !IsPlayerAlive(i))
			continue;
		if (GetClientTeam(i) == TEAM_SURVIVOR)
			continue; // no friendly fire
		if (IsPlayerGhost(i))
			continue;
		// Direct damage was applied before this AOE call.
		if (i == primaryTarget)
			continue;

		decl Float:tpos[3];
		GetClientAbsOrigin(i, tpos);
		if (GetVectorDistance(pos, tpos) > radius)
			continue;

		new hp = GetClientHealth(i);
		new bool:willKill = (hp <= aoeDmg);

		// Explicit reward BEFORE damage (death event attacker can still be invalid on some SI)
		if (willKill && !RGCharge_AoeRewarded[i])
		{
			RGCharge_AoeRewarded[i] = true;
			RSCS_GiveSpecialKillReward(client, i);
			// Clear flag shortly after so future normal kills still work
			CreateTimer(0.5, RSCS_ClearAoeRewardFlag, GetClientUserId(i));
		}

		// Proper damage with attacker attribution
		RSCS_IgniteTarget(i);
		SDKHooks_TakeDamage(i, client, client, fDmg, DMG_BLAST);
	}

	// Common infected / witch
	new maxEnt = GetMaxEntities();
	decl String:mName[64];
	decl Float:entPos[3];
	for (new i = MaxClients + 1; i < maxEnt; i++)
	{
		if (i == primaryTarget)
			continue;
		if (!IsValidEdict(i) || !IsValidEntity(i))
			continue;
		GetEdictClassname(i, mName, sizeof(mName));
		if (!StrEqual(mName, "infected", false) && !StrEqual(mName, "witch", false))
			continue;

		GetEntPropVector(i, Prop_Send, "m_vecOrigin", entPos);
		if (GetVectorDistance(pos, entPos) > radius)
			continue;

		RSCS_IgniteTarget(i);
		SDKHooks_TakeDamage(i, client, client, fDmg, DMG_BLAST);
	}
}

public Action:RSCS_ClearAoeRewardFlag(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if (client >= 1 && client <= MaxClients)
		RGCharge_AoeRewarded[client] = false;
	return Plugin_Stop;
}

RS_ChargeShot_Init()
{
	/* Initialize weapon offsets from main plugin if available */
	if (RGCharge_CurrentWeapon == -1)
	{
		if (g_ActiveWeaponOffset != 0)
			RGCharge_CurrentWeapon = g_ActiveWeaponOffset;
		else
			RGCharge_CurrentWeapon = FindSendPropInfo("CBasePlayer", "m_hActiveWeapon");
	}
	if (RGCharge_ClipSize == -1)
	{
		if (m_iClip1 != -1)
			RGCharge_ClipSize = m_iClip1;
		else
			RGCharge_ClipSize = FindSendPropInfo("CBaseCombatWeapon", "m_iClip1");
	}

	/* Initialize charge parameter */
	new i;
	RGCharge_ActiveParticles = 0;
	for (i = 1; i <= MaxClients; i++)
	{
		RGCharge_EndTime[i] = 0.0;
		RGCharge_Release[i] = 0;
		RGCharge_Lock[i] = 0;
		RGCharge_EffectLock[i] = false;
		RGCharge_LastChargeParticle[i] = 0.0;
		RGCharge_Timer[i] = INVALID_HANDLE;
	}
	for (i = 1; i <= MaxClients; i++)
	{
		if (IsClientInGame(i))
			RSCS_EnsureChargeTimer(i);
	}
}

RS_ChargeShot_Precache()
{
	/* Precache models */
	PrecacheModel("models/props_junk/propanecanister001a.mdl", true);
	PrecacheModel("models/props_junk/gascan001a.mdl", true);
	
	/* Precache sounds */
	PrecacheSound(RG2_CHARGESHOT_CHARGESOUND, true);
	PrecacheSound(RG2_CHARGESHOT_CHARGEDUPSOUND, true);
	PrecacheSound(RG2_CHARGESHOT_AWPSHOT, true);
	PrecacheSound(RG2_CHARGESHOT_EXPLOSIONSOUND, true);
	
	/* Precache particles */
	RSCS_PrecacheParticle("gas_explosion_main");
	RSCS_PrecacheParticle("electrical_arc_01_cp0");
	RSCS_PrecacheParticle("electrical_arc_01_system");
	
	RGCharge_Sprite = PrecacheModel(RG2_CHARGESHOT_SPRITE);
}

public Action:RS_ChargeShot_RoundEnd(Handle:event, String:event_name[], bool:dontBroadcast)
{
	for (new i = 1; i <= MaxClients; i++)
		RSCS_ResetChargeState(i);
	return Plugin_Continue;
}

public Action:RS_ChargeShot_RoundStart(Handle:event, const String:name[], bool:dontBroadcast)
{
	for (new client = 1; client <= MaxClients; client++)
	{
		RSCS_ResetChargeState(client);
		RSCS_EnsureChargeTimer(client);
	}
	return Plugin_Continue;
}

public Action:RS_ChargeShot_PlayerSpawn(Handle:event, const String:name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return Plugin_Continue;

	RSCS_ResetChargeState(client);
	RSCS_EnsureChargeTimer(client);
	return Plugin_Continue;
}

public Action:RS_ChargeShot_PlayerDeath(Handle:event, const String:name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	if (client < 1 || client > MaxClients)
		return Plugin_Continue;

	RSCS_ResetChargeState(client);
	return Plugin_Continue;
}

public Action:RS_ChargeShot_PlayerIncap(Handle:event, const String:name[], bool:dontBroadcast)
{
	/* Reset client condition */
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	if (client < 1 || client > MaxClients)
		return Plugin_Continue;
	RSCS_ResetChargeState(client);
	return Plugin_Continue;
}

// One-shot effect+AOE gate (stops bullet_impact/hurt/aoe triple spam)
stock bool:RSCS_TryConsumeShot(client)
{
	if (client < 1 || client > MaxClients)
		return false;
	if (!RGCharge_Release[client])
		return false;
	if (RGCharge_EffectLock[client])
		return false;

	RGCharge_EffectLock[client] = true;
	RGCharge_Release[client] = 0;
	CreateTimer(0.3, RSCS_ClearEffectLock, GetClientUserId(client));
	return true;
}

public Action:RSCS_ClearEffectLock(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if (client >= 1 && client <= MaxClients)
		RGCharge_EffectLock[client] = false;
	return Plugin_Stop;
}

public Action:RS_ChargeShot_BulletImpact(Handle:event, const String:name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	if (!RSCS_IsChargeShotReady(client) || !RGCharge_Release[client])
		return Plugin_Continue;

	// Give hurt events time to consume entity hits. Unclaimed world impacts have no AOE.
	CreateTimer(0.05, RSCS_DelayedBulletImpact, GetClientUserId(client));
	return Plugin_Continue;
}

public Action:RSCS_DelayedBulletImpact(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if (!RSCS_IsChargeShotReady(client))
		return Plugin_Stop;

	if (!RSCS_TryConsumeShot(client))
		return Plugin_Stop;
	return Plugin_Stop;
}

public Action:RS_ChargeShot_InfectedHurt(Handle:event, const String:name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "attacker"));
	if (!RSCS_IsChargeShotReady(client) || !RGCharge_Release[client])
		return Plugin_Continue;

	decl Float:TargetPosition[3];
	new target = GetEventInt(event, "entityid");
	if (target <= 0 || !IsValidEntity(target))
		target = GetClientAimTarget(client, false);
	if (target < 0)
		return Plugin_Continue;
	if (!RSCS_TryConsumeShot(client))
		return Plugin_Continue;

	RSCS_GetEntityAbsOrigin(target, TargetPosition);
	decl String:classname[64];
	GetEdictClassname(target, classname, sizeof(classname));

	/* Direct damage to common infected */
	new damage = RSCS_GetDirectDamage(client) + RS_Expose_GetChargeBonus(client, target);
	RSCS_IgniteTarget(target);
	SDKHooks_TakeDamage(target, client, client, float(damage), DMG_BULLET);

	if (StrEqual(classname, "infected", false))
	{
		PrintToChat(client, "\x04[RS] \x03차지샷 명중 피해: \x04%d", damage);
		return Plugin_Continue;
	}

	EmitSoundToAll(RG2_CHARGESHOT_EXPLOSIONSOUND, target);
	RSCS_ExplodeMain(TargetPosition);
	RSCS_ApplyAoeDamage(client, TargetPosition, target);

	// PrintCenterText(client, ":: 차지샷 피해량: %d (광역 %d) ::", damage, RG2_CHARGESHOT_AOE_DAMAGE);
	PrintToChat(client, "\x04[RS] \x03차지샷을 적중한 피해량: \x04%d\x03 / 광역: \x04%d", damage, RG2_CHARGESHOT_AOE_DAMAGE);
	return Plugin_Continue;
}

public Action:RS_ChargeShot_PlayerHurt(Handle:event, const String:name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "attacker"));
	new target = GetClientOfUserId(GetEventInt(event, "userid"));
	new dtype = GetEventInt(event, "type");

	if (!RSCS_IsChargeShotReady(client) || !RGCharge_Release[client] || dtype == 268435464)
		return Plugin_Continue;

	// No friendly fire
	if (target > 0 && IsClientInGame(target) && GetClientTeam(target) == TEAM_SURVIVOR)
		return Plugin_Continue;

	if (!RSCS_TryConsumeShot(client))
		return Plugin_Continue;

	new damage = RSCS_GetDirectDamage(client) + RS_Expose_GetChargeBonus(client, target);

	decl Float:TargetPosition[3];
	GetClientAbsOrigin(target, TargetPosition);

	EmitSoundToAll(RG2_CHARGESHOT_EXPLOSIONSOUND, target);
	RSCS_ExplodeMain(TargetPosition);

	if (GetClientTeam(client) != GetClientTeam(target))
	{
		RSCS_IgniteTarget(target);
		SDKHooks_TakeDamage(target, client, client, float(damage), DMG_BULLET);
	}

	RSCS_ApplyAoeDamage(client, TargetPosition, target);

	// PrintCenterText(client, ":: 차지샷 피해량: %d (광역 %d) ::", damage, RG2_CHARGESHOT_AOE_DAMAGE);
	PrintToChat(client, "\x04[RS] \x03차지샷을 적중한 피해량: \x04%d\x03 / 광역: \x04%d", damage, RG2_CHARGESHOT_AOE_DAMAGE);
	//PrintToChat(client, "\x04[RS] \x03직격 대상은 폭발 피해가 중복 적용되지 않습니다.");
	return Plugin_Continue;
}

public Action:RS_ChargeShot_WeaponFire(Handle:event, const String:name[], bool:dontBroadcast)
{
	new client = GetClientOfUserId(GetEventInt(event, "userid"));
	if (client < 1 || client > MaxClients)
		return Plugin_Continue;

	RGCharge_EndTime[client] = GetGameTime() + RG2_CHARGESHOT_CHARGE_TIME;
	
	if (RSCS_IsChargeShotReady(client) && RGCharge_Release[client])
	{
		if (RG2_CHARGESHOT_FLASH)
			RSCS_ScreenFade(client, 200, 200, 255, 255, 100, 1);

		if (RG2_CHARGESHOT_SHAKE)
			RSCS_ScreenShake(client);

		RSCS_GetTracePosition(client);
		RSCS_CreateLaserEffect(client, 0, 0, 200, 230, 2.0, 1.00);

		EmitSoundToAll(
			RG2_CHARGESHOT_AWPSHOT, client,
			SNDCHAN_AUTO, SNDLEVEL_NORMAL, SND_NOFLAGS, SNDVOL_NORMAL,
			125, -1, NULL_VECTOR, NULL_VECTOR, true, 0.0);
		
		/* Reset client condition */
		CreateTimer(0.2, RSCS_ReleaseTimer, GetClientUserId(client));
		if (RG2_CHARGESHOT_SHOOT_ONCE)
		{
			RGCharge_Lock[client] = 1;
			PrintHintText(client, "Lethal Weapon can only be fired once per round");
		}
		else
		{
			// Enable shooting more than once per round again
			RGCharge_Lock[client] = 0;
		}
	}
	return Plugin_Continue;
}

public Action:RSCS_ReleaseTimer(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return Plugin_Stop;

	/* Set ammo after using */
	if (RG2_CHARGESHOT_USE_AMMO && RGCharge_CurrentWeapon != -1 && RGCharge_ClipSize != -1)
	{
		new Weapon = GetEntDataEnt2(client, RGCharge_CurrentWeapon);
		if (Weapon > 0 && IsValidEntity(Weapon))
		{
			new iAmmo = FindDataMapInfo(client, "m_iAmmo");
			if (iAmmo != -1)
			{
				SetEntData(Weapon, RGCharge_ClipSize, 0);
				SetEntData(client, iAmmo+8,  RoundToFloor(GetEntData(client, iAmmo+8)  / 2.0));
				SetEntData(client, iAmmo+36, RoundToFloor(GetEntData(client, iAmmo+36) / 2.0));
				SetEntData(client, iAmmo+40, RoundToFloor(GetEntData(client, iAmmo+40) / 2.0));
			}
		}
	}

	/* Reset flags */
	RGCharge_Release[client] = 0;
	RGCharge_EndTime[client] = GetGameTime() + RG2_CHARGESHOT_CHARGE_TIME;
	return Plugin_Stop;
}

public Action:RSCS_ChargeTimer(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return Plugin_Stop;

	if (RG2_CHARGESHOT_SHOOT_ONCE < 1)
		RGCharge_Lock[client] = 0;

	StopSound(client, SNDCHAN_AUTO, RG2_CHARGESHOT_CHARGESOUND);

	if (!IsPlayerAlive(client))
	{
		RSCS_ResetChargeState(client);
		return Plugin_Continue;
	}

	if (!RSCS_IsChargeShotReady(client) || RGCharge_Lock[client])
		return Plugin_Continue;

	new Float:now = GetGameTime();
	new Float:ct = RG2_CHARGESHOT_CHARGE_TIME;
	new buttons = GetClientButtons(client);

	if (RGCharge_CurrentWeapon == -1 || RGCharge_ClipSize == -1)
		return Plugin_Continue;

	new WeaponClass = GetEntDataEnt2(client, RGCharge_CurrentWeapon);
	if (WeaponClass <= 0 || !IsValidEntity(WeaponClass))
	{
		RGCharge_Release[client] = 0;
		RGCharge_EndTime[client] = now + ct;
		return Plugin_Continue;
	}

	new String:weapon[32];
	GetClientWeapon(client, weapon, 32);

	/* Allowed weapons: Hunting Rifle, Military, Scout, AWP */
	if (!(StrEqual(weapon, "weapon_sniper_military") ||
		StrEqual(weapon, "weapon_sniper_awp") ||
		StrEqual(weapon, "weapon_sniper_scout") ||
		StrEqual(weapon, "weapon_hunting_rifle")))
	{
		StopSound(client, SNDCHAN_AUTO, RG2_CHARGESHOT_CHARGESOUND);
		RGCharge_Release[client] = 0;
		RGCharge_EndTime[client] = now + ct;
		return Plugin_Continue;
	}

	/* Reload interrupts charge */
	if (buttons & IN_RELOAD)
	{
		StopSound(client, SNDCHAN_AUTO, RG2_CHARGESHOT_CHARGESOUND);
		RGCharge_Release[client] = 0;
		RGCharge_EndTime[client] = now + ct;
		PrintCenterText(client, "장전으로 차지샷이 중단되었습니다.");
		return Plugin_Continue;
	}

	new inCharge;
	if (RG2_CHARGESHOT_MOVE_AND_CHARGE < 1)
	{
		inCharge = ((GetEntityFlags(client) & FL_DUCKING) &&
					(GetEntityFlags(client) & FL_ONGROUND) &&
					!(buttons & IN_FORWARD) &&
					!(buttons & IN_MOVERIGHT) &&
					!(buttons & IN_MOVELEFT) &&
					!(buttons & IN_BACK) &&
					!(buttons & IN_ATTACK) &&
					!(buttons & IN_ATTACK2));
	}
	else
	{
		inCharge = ((GetEntityFlags(client) & FL_DUCKING) &&
					(GetEntityFlags(client) & FL_ONGROUND) &&
					!(buttons & IN_ATTACK) &&
					!(buttons & IN_ATTACK2));
	}

	/* If in charging, display charge bar */
	if (inCharge && GetEntData(WeaponClass, RGCharge_ClipSize) > 0)
	{
		if (RGCharge_EndTime[client] <= now)
		{
			/* Charge complete */
			PrintCenterText(client, "***************** 충전 완료 *****************");
			if (RGCharge_Release[client] != 1)
			{
				decl Float:pos[3];
				GetClientAbsOrigin(client, pos);
				if (RG2_CHARGESHOT_CHARGED_SOUND)
					EmitSoundToAll(RG2_CHARGESHOT_CHARGEDUPSOUND, client);
				if (RG2_CHARGESHOT_PARTICLE)
					RSCS_ShowParticle(pos, "electrical_arc_01_system", 1.5);
			}
			RGCharge_Release[client] = 1;
		}
		else
		{
			/* Charging progress (0~100%) */
			new i, j;
			new String:ChargeBar[50];
			new String:Gauge1[2] = "#";
			new String:Gauge2[2] = " ";
			new Float:elapsed = ct - (RGCharge_EndTime[client] - now);
			if (elapsed < 0.0) elapsed = 0.0;
			new Float:GaugeNum = (elapsed / ct) * 50.0;
			RGCharge_Release[client] = 0;
			if (GaugeNum > 50.0)
				GaugeNum = 50.0;

			for (i = 0; i < RoundToFloor(GaugeNum); i++)
				ChargeBar[i] = Gauge1[0];
			for (j = i; j < 50; j++)
				ChargeBar[j] = Gauge2[0];

			if (GaugeNum >= 15.0)
			{
				if (RG2_CHARGESHOT_PARTICLE && (now - RGCharge_LastChargeParticle[client]) >= RG2_CHARGESHOT_CHARGE_PARTICLE_INTERVAL)
				{
					RGCharge_LastChargeParticle[client] = now;
					decl Float:pos[3];
					GetClientAbsOrigin(client, pos);
					pos[2] += 45.0;
					RSCS_ShowParticle(pos, "electrical_arc_01_cp0", 1.5);
				}
				if (RG2_CHARGESHOT_CHARGING_SOUND)
					EmitSoundToAll(RG2_CHARGESHOT_CHARGESOUND, client);
			}
			PrintCenterText(client, "           << 충전 중 >>\n0%% %s %3.0f%%", ChargeBar, GaugeNum * 2.0);
		}
	}
	else
	{
		/* Not matching condition - reset charge */
		StopSound(client, SNDCHAN_AUTO, RG2_CHARGESHOT_CHARGESOUND);
		RGCharge_Release[client] = 0;
		RGCharge_EndTime[client] = now + ct;
	}
	return Plugin_Continue;
}

public RSCS_ExplodeMain(Float:pos[3])
{
	/* Lightweight effects only — NO prop_physics (causes ED_Alloc crashes) */
	if (RG2_CHARGESHOT_PARTICLE)
	{
		// Max 1 particle per explosion
		RSCS_ShowParticle(pos, "gas_explosion_main", 2.0);
	}

	// Sound-only secondary feedback (no entity)
	EmitSoundToAll(RG2_CHARGESHOT_EXPLOSIONSOUND, SOUND_FROM_WORLD, SNDCHAN_AUTO, SNDLEVEL_NORMAL, SND_NOFLAGS, SNDVOL_NORMAL, 100, -1, pos);
}

stock RSCS_ShowParticle(Float:pos[3], String:particlename[], Float:time)
{
	/* Cap concurrent particle edicts to prevent ED_Alloc */
	if (RGCharge_ActiveParticles >= RG2_CHARGESHOT_MAX_PARTICLES)
		return;

	new particle = CreateEntityByName("info_particle_system");
	if (particle > MaxClients && IsValidEdict(particle))
	{
		TeleportEntity(particle, pos, NULL_VECTOR, NULL_VECTOR);
		DispatchKeyValue(particle, "effect_name", particlename);
		DispatchKeyValue(particle, "targetname", "rg2_cs_particle");
		DispatchSpawn(particle);
		ActivateEntity(particle);
		AcceptEntityInput(particle, "start");
		RGCharge_ActiveParticles++;
		// Short lifetime — particles do not need 5s entity lifetime
		if (time > 2.5)
			time = 2.5;
		CreateTimer(time, RSCS_DeleteParticles, EntIndexToEntRef(particle));
	}
}

stock RSCS_PrecacheParticle(String:particlename[])
{
	/* Precache without leaving permanent edicts */
	new particle = CreateEntityByName("info_particle_system");
	if (particle > MaxClients && IsValidEdict(particle))
	{
		DispatchKeyValue(particle, "effect_name", particlename);
		DispatchKeyValue(particle, "targetname", "rg2_cs_precache");
		DispatchSpawn(particle);
		ActivateEntity(particle);
		AcceptEntityInput(particle, "start");
		AcceptEntityInput(particle, "Kill");
	}
}

public Action:RSCS_DeleteParticles(Handle:timer, any:ref)
{
	new particle = EntRefToEntIndex(ref);
	if (particle > MaxClients && IsValidEntity(particle))
	{
		decl String:classname[64];
		GetEdictClassname(particle, classname, sizeof(classname));
		if (StrEqual(classname, "info_particle_system", false))
		{
			AcceptEntityInput(particle, "Kill");
		}
	}
	if (RGCharge_ActiveParticles > 0)
		RGCharge_ActiveParticles--;
	return Plugin_Stop;
}

// Deprecated: prop break spam caused ED_Alloc: no free edicts
stock RSCS_LittleFlower(Float:pos[3], type)
{
	// Intentionally empty — do not create prop_physics entities
}

public Action:RSCS_GetEntityAbsOrigin(entity,Float:origin[3])
{
	/* Get target posision */
	decl Float:mins[3], Float:maxs[3];
	GetEntPropVector(entity,Prop_Send,"m_vecOrigin",origin);
	GetEntPropVector(entity,Prop_Send,"m_vecMins",mins);
	GetEntPropVector(entity,Prop_Send,"m_vecMaxs",maxs);
	
	origin[0] += (mins[0] + maxs[0]) * 0.5;
	origin[1] += (mins[1] + maxs[1]) * 0.5;
	origin[2] += (mins[2] + maxs[2]) * 0.5;
}

RSCS_Smash(client, target, Float:power, Float:powHor, Float:powVec)
{
	/* RSCS_Smash target */
	// Check so that we don't "smash" other Survivors (only if "l4d2_lw_ff" is 0)
	if (RG2_CHARGESHOT_FF || GetClientTeam(target) != 2)
	{
		decl Float:HeadingVector[3], Float:AimVector[3];
		GetClientEyeAngles(client, HeadingVector);
	
		AimVector[0] = FloatMul(Cosine(DegToRad(HeadingVector[1])) ,power * powHor);
		AimVector[1] = FloatMul(Sine(DegToRad(HeadingVector[1])) ,power * powHor);
	
		decl Float:current[3];
		GetEntPropVector(target, Prop_Data, "m_vecVelocity", current);
	
		decl Float:resulting[3];
		resulting[0] = FloatAdd(current[0], AimVector[0]);	
		resulting[1] = FloatAdd(current[1], AimVector[1]);
		resulting[2] = power * powVec;
	
		TeleportEntity(target, NULL_VECTOR, NULL_VECTOR, resulting);
	}
}

stock RSCS_ScreenFade(target, red, green, blue, alpha, duration, type)
{
	new Handle:msg = StartMessageOne("Fade", target);
	BfWriteShort(msg, 500);
	BfWriteShort(msg, duration);
	if (type == 0)
	{
		BfWriteShort(msg, (0x0002 | 0x0008));
	}
	else
	{
		BfWriteShort(msg, (0x0001 | 0x0010));
	}
	BfWriteByte(msg, red);
	BfWriteByte(msg, green);
	BfWriteByte(msg, blue);
	BfWriteByte(msg, alpha);
	EndMessage();
}

stock RSCS_ScreenShake(target)
{
	new Handle:msg;
	if (RG2_CHARGESHOT_SHAKE_SHOOTER_ONLY)
	{
		msg = StartMessageAll("Shake");
	}
	else
	{
		msg = StartMessageOne("Shake", target);
	}
	BfWriteByte(msg, 0);
 	BfWriteFloat(msg, RG2_CHARGESHOT_SHAKE_INTENSITY);
 	BfWriteFloat(msg, 10.0);
 	BfWriteFloat(msg, 3.0);
	EndMessage();
}

stock RSCS_GetTracePosition(client)
{
	decl Float:myAng[3];
	GetClientEyePosition(client, RGCharge_MyPos);
	GetClientEyeAngles(client, myAng);
	new Handle:trace = TR_TraceRayFilterEx(RGCharge_MyPos, myAng, CONTENTS_SOLID|CONTENTS_MOVEABLE, RayType_Infinite, RSCS_TraceEntityFilterPlayer, client);
	if(TR_DidHit(trace))
		TR_GetEndPosition(RGCharge_TracePos, trace);
	CloseHandle(trace);
	for(new i = 0; i < 3; i++)
		RGCharge_TracePos2[i] = RGCharge_TracePos[i];
}

public bool:RSCS_TraceEntityFilterPlayer(entity, contentsMask)
{
	return entity > GetMaxClients() || !entity;
}

stock RSCS_CreateLaserEffect(client, colRed, colGre, colBlu, alpha, Float:width, Float:duration)
{
	decl Float:tmpVec[3];
	SubtractVectors(RGCharge_MyPos, RGCharge_TracePos, tmpVec);
	NormalizeVector(tmpVec, tmpVec);
	ScaleVector(tmpVec, RG2_CHARGESHOT_LASER_OFFSET);
	SubtractVectors(RGCharge_MyPos, tmpVec, RGCharge_TracePos);
	
	decl color[4];
	color[0] = colRed; 
	color[1] = colGre;
	color[2] = colBlu;
	color[3] = alpha;
	TE_SetupBeamPoints(RGCharge_MyPos, RGCharge_TracePos2, RGCharge_Sprite, 0, 0, 0, duration, width, width, 1, 0.0, color, 0);
	TE_SendToAll();
}