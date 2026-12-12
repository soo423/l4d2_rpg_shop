// 레인저 저격 패시브.
// 쓸만한 저격소총: 레벨 x 8 + 힘 x 0.5 + 환생 x 2
// 집중 공격: 특수 감염자 저격 3회 명중 후 6초. 일반 감염자에게는 적용되지 않는다.
// 지속 중에는 갱신되지 않는다.
// 지속 중 저격 추가 피해: 레벨 x 4 + 힘 x 레벨 / 250 + 환생 x 레벨 / 15
// 30레벨, 힘 500, 환생 0이면 발동 중 한 발당 180.
// 15레벨은 윤곽선 대상의 차지샷 직격 +레벨 x 25.

#define RS_RANGER_FOCUS_MAX_LEVEL RS_Balance_SkillInt(RS_SK_RANGER_RG1_PR_MAX_LEVEL)
#define RS_RANGER_EXPOSE_MAX_LEVEL RS_Balance_SkillInt(RS_SK_RANGER_RG2_FC_MAX_LEVEL)
#define RS_RANGER_EXPOSE_MARK_LEVEL RS_Balance_SkillInt(RS_SK_RANGER_RG2_FC_MARK_LEVEL)
#define RS_RANGER_EXPOSE_MARK_TIME RS_Balance_Skill(RS_SK_RANGER_RG2_FC_MARK_TIME)
#define RS_RANGER_EXPOSE_HITS RS_Balance_SkillInt(RS_SK_RANGER_RG2_FC_HITS)
#define RS_RANGER_EXPOSE_CHARGE_PER_LEVEL RS_Balance_SkillInt(RS_SK_RANGER_RG2_FC_CHARGE_PER_LEVEL)
#define RS_EXPOSE_MARK_COLOR (255 | (72 << 8) | (16 << 16))

int g_iExposeMarkRef[MAXPLAYERS + 1];
int g_iExposeComboCount[MAXPLAYERS + 1];
float g_flExposeMarkUntil[MAXPLAYERS + 1];
char g_sExposeProcSound[4][48] =
{
	"rpgshop/Press_the_Attack_SFX.wav",
	"rpgshop/Press_the_Attack_SFX_2.wav",
	"rpgshop/Press_the_Attack_SFX_3.wav",
	"rpgshop/Press_the_Attack_SFX_4.wav"
};
float g_flRangerHitTime[MAXPLAYERS + 1];
int g_iRangerHitTarget[MAXPLAYERS + 1];
int g_iExposeGlowRef[MAXPLAYERS + 1];
int g_iExposeGlowType[MAXPLAYERS + 1];
int g_iExposeGlowColor[MAXPLAYERS + 1];
int g_iExposeGlowRange[MAXPLAYERS + 1];
bool g_bExposeGlowSaved[MAXPLAYERS + 1];
Handle g_hExposeMarkTimer[MAXPLAYERS + 1];

stock void RS_Ranger_ResetClient(int client)
{
	if (client < 1 || client > MaxClients)
		return;

	KillSkillTimer(g_hExposeMarkTimer[client]);
	RS_Expose_ClearGlow(client);
	g_iExposeMarkRef[client] = 0;
	g_iExposeComboCount[client] = 0;
	g_flExposeMarkUntil[client] = 0.0;
	g_flRangerHitTime[client] = 0.0;
	g_iRangerHitTarget[client] = -1;
}

stock bool RS_Ranger_IsSniperWeapon(const char[] weapon)
{
	return StrEqual(weapon, "weapon_hunting_rifle", false)
		|| StrEqual(weapon, "weapon_sniper_military", false)
		|| StrEqual(weapon, "weapon_sniper_awp", false)
		|| StrEqual(weapon, "weapon_sniper_scout", false);
}

stock int RS_Focus_GetLevel(int client)
{
	if (client < 1 || client > MaxClients || JD[client] != 2)
		return 0;

	int level = RG1_PRLv[client];
	if (level < 0)
		return 0;
	if (level > RS_RANGER_FOCUS_MAX_LEVEL)
		return RS_RANGER_FOCUS_MAX_LEVEL;
	return level;
}

stock int RS_Expose_GetLevel(int client)
{
	if (client < 1 || client > MaxClients || JD2[client] != 2)
		return 0;

	int level = RG2_FCLv[client];
	if (level < 0)
		return 0;
	if (level > RS_RANGER_EXPOSE_MAX_LEVEL)
		return RS_RANGER_EXPOSE_MAX_LEVEL;
	return level;
}

stock int RS_Expose_GetLegacyStrength(int client)
{
	int level = RG2_FCLv[client];
	if (level < 0)
		level = 0;
	if (level > RS_RANGER_EXPOSE_MAX_LEVEL)
		level = RS_RANGER_EXPOSE_MAX_LEVEL;
	return level * 3;
}

stock int RS_Focus_GetDamage(int client)
{
	int level = RS_Focus_GetLevel(client);
	if (level <= 0)
		return 0;

	return (level * RS_Balance_SkillInt(RS_SK_RANGER_RG1_PR_DAMAGE_PER_LEVEL))
		+ RoundToNearest(float(Str[client]) * RS_Balance_Skill(RS_SK_RANGER_RG1_PR_STR_COEFF))
		+ (reincarnation[client] * RS_Balance_SkillInt(RS_SK_RANGER_RG1_PR_REBIRTH_PER));
}

stock int RS_Expose_GetDamage(int client)
{
	int level = RS_Expose_GetLevel(client);
	if (level <= 0)
		return 0;

	return (level * RS_Balance_SkillInt(RS_SK_RANGER_RG2_FC_DAMAGE_PER_LEVEL))
		+ RoundToNearest(float(Str[client]) * float(level) / RS_Balance_Skill(RS_SK_RANGER_RG2_FC_STR_DIVISOR))
		+ RoundToNearest(float(reincarnation[client]) * float(level) / RS_Balance_Skill(RS_SK_RANGER_RG2_FC_REBIRTH_DIVISOR));
}

stock bool RS_Expose_IsWindowActive(int client)
{
	return client >= 1 && client <= MaxClients
		&& GetGameTime() < g_flExposeMarkUntil[client];
}

stock bool RS_Expose_IsLivingTarget(int target)
{
	if (target <= 0 || !IsValidEntity(target))
		return false;
	if (target <= MaxClients)
		return IsClientInGame(target) && IsPlayerAlive(target) && GetClientHealth(target) > 0;
	if (!HasEntProp(target, Prop_Data, "m_iHealth"))
		return true;
	return GetEntProp(target, Prop_Data, "m_iHealth") > 0;
}

stock void RS_Ranger_Precache()
{
	for (int i = 0; i < sizeof(g_sExposeProcSound); i++)
		PrecacheSound(g_sExposeProcSound[i], true);
}

stock void RS_Expose_PlayProcSound(int client)
{
	int soundIndex = GetRandomInt(0, sizeof(g_sExposeProcSound) - 1);
	EmitSoundToAll(g_sExposeProcSound[soundIndex], client, SNDCHAN_AUTO, SNDLEVEL_NORMAL);
}

stock bool RS_Expose_IsSpecialInfected(int target)
{
	return target >= 1 && target <= MaxClients
		&& IsClientInGame(target)
		&& GetClientTeam(target) == TEAM_INFECTED;
}

stock void RS_Expose_ShowOutline(int client, int target)
{
	if (!RS_Expose_IsLivingTarget(target) || !RS_Expose_IsSpecialInfected(target))
		return;

	int previous = EntRefToEntIndex(g_iExposeMarkRef[client]);
	bool changed = previous != target;
	g_iExposeMarkRef[client] = EntIndexToEntRef(target);
	RS_Expose_ApplyGlow(client, target);
	if (changed)
		RS_Expose_DrawArrow(target);

	if (g_hExposeMarkTimer[client] == INVALID_HANDLE)
	{
		g_hExposeMarkTimer[client] = CreateTimer(
			0.1,
			RS_Expose_MarkTimer,
			GetClientUserId(client),
			TIMER_REPEAT
		);
	}
}

// 특수 감염자 저격 3회 명중 시 6초간 발동한다. 발동 중에는 남은 시간을 갱신하지 않는다.
stock int RS_Expose_HandleHit(int client, int target)
{
	if (RS_Expose_GetLevel(client) <= 0
		|| !RS_Expose_IsSpecialInfected(target)
		|| !RS_Expose_IsLivingTarget(target))
		return 0;

	if (RS_Expose_IsWindowActive(client))
	{
		RS_Expose_ShowOutline(client, target);
		return RS_Expose_GetDamage(client);
	}

	g_iExposeComboCount[client]++;
	if (g_iExposeComboCount[client] < RS_RANGER_EXPOSE_HITS)
		return 0;

	g_iExposeComboCount[client] = 0;
	g_flExposeMarkUntil[client] = GetGameTime() + RS_RANGER_EXPOSE_MARK_TIME;
	RS_Expose_ShowOutline(client, target);
	RS_Expose_PlayProcSound(client);
	return RS_Expose_GetDamage(client);
}

stock int RS_Expose_FindOtherGlow(int entity, int exceptClient)
{
	for (int client = 1; client <= MaxClients; client++)
	{
		if (client == exceptClient)
			continue;
		if (EntRefToEntIndex(g_iExposeGlowRef[client]) == entity)
			return client;
	}
	return -1;
}

stock void RS_Expose_ClearGlow(int client)
{
	int entity = EntRefToEntIndex(g_iExposeGlowRef[client]);
	bool restore = g_bExposeGlowSaved[client];
	int glowType = g_iExposeGlowType[client];
	int glowColor = g_iExposeGlowColor[client];
	int glowRange = g_iExposeGlowRange[client];

	g_iExposeGlowRef[client] = 0;
	g_bExposeGlowSaved[client] = false;
	if (entity == INVALID_ENT_REFERENCE || !IsValidEntity(entity))
		return;

	int other = RS_Expose_FindOtherGlow(entity, client);
	if (other != -1)
	{
		if (restore && !g_bExposeGlowSaved[other])
		{
			g_iExposeGlowType[other] = glowType;
			g_iExposeGlowColor[other] = glowColor;
			g_iExposeGlowRange[other] = glowRange;
			g_bExposeGlowSaved[other] = true;
		}
		return;
	}

	if (!restore || !HasEntProp(entity, Prop_Send, "m_iGlowType"))
		return;

	SetEntProp(entity, Prop_Send, "m_iGlowType", glowType);
	SetEntProp(entity, Prop_Send, "m_glowColorOverride", glowColor);
	SetEntProp(entity, Prop_Send, "m_nGlowRange", glowRange);
}

stock void RS_Expose_ApplyGlow(int client, int target)
{
	if (EntRefToEntIndex(g_iExposeGlowRef[client]) == target)
		return;
	if (!IsValidEntity(target) || !HasEntProp(target, Prop_Send, "m_iGlowType"))
		return;

	RS_Expose_ClearGlow(client);
	if (RS_Expose_FindOtherGlow(target, client) == -1)
	{
		g_iExposeGlowType[client] = GetEntProp(target, Prop_Send, "m_iGlowType");
		g_iExposeGlowColor[client] = GetEntProp(target, Prop_Send, "m_glowColorOverride");
		g_iExposeGlowRange[client] = GetEntProp(target, Prop_Send, "m_nGlowRange");
		g_bExposeGlowSaved[client] = true;
	}

	g_iExposeGlowRef[client] = EntIndexToEntRef(target);
	SetEntProp(target, Prop_Send, "m_iGlowType", 3);
	SetEntProp(target, Prop_Send, "m_glowColorOverride", RS_EXPOSE_MARK_COLOR);
	SetEntProp(target, Prop_Send, "m_nGlowRange", 0);
	if (HasEntProp(target, Prop_Send, "m_nGlowRangeMin"))
		SetEntProp(target, Prop_Send, "m_nGlowRangeMin", 0);
}

stock void RS_Expose_Beam(const float start[3], const float end[3], float width, float endWidth)
{
	if (!g_BeamSprite)
		return;

	int color[4];
	color[0] = 255;
	color[1] = 72;
	color[2] = 16;
	color[3] = 230;
	TE_SetupBeamPoints(start, end, g_BeamSprite, 0, 0, 0, 0.15, width, endWidth, 1, 0.0, color, 0);
	TE_SendToAll();
}

// 머리 위에 아래를 가리키는 레이저 화살표. 사방에서 보이도록 날개를 네 방향으로 둔다.
stock void RS_Expose_DrawArrow(int target)
{
	if (!RS_Expose_IsSpecialInfected(target) || !g_BeamSprite)
		return;

	float head[3];
	GetClientEyePosition(target, head);

	float tip[3];
	float top[3];
	tip[0] = head[0];
	tip[1] = head[1];
	tip[2] = head[2] + 14.0;
	top[0] = head[0];
	top[1] = head[1];
	top[2] = head[2] + 46.0;
	RS_Expose_Beam(top, tip, 2.2, 2.2);

	float wingZ = head[2] + 32.0;
	float span = 14.0;
	float wing[3];
	wing[2] = wingZ;

	wing[0] = head[0] + span;
	wing[1] = head[1];
	RS_Expose_Beam(wing, tip, 2.4, 0.3);

	wing[0] = head[0] - span;
	RS_Expose_Beam(wing, tip, 2.4, 0.3);

	wing[0] = head[0];
	wing[1] = head[1] + span;
	RS_Expose_Beam(wing, tip, 2.4, 0.3);

	wing[1] = head[1] - span;
	RS_Expose_Beam(wing, tip, 2.4, 0.3);
}

public Action RS_Expose_MarkTimer(Handle timer, any userid)
{
	int client = GetClientOfUserId(userid);
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return Plugin_Stop;

	if (!RS_Expose_IsWindowActive(client))
	{
		RS_Expose_ClearGlow(client);
		g_iExposeMarkRef[client] = 0;
		g_hExposeMarkTimer[client] = INVALID_HANDLE;
		return Plugin_Stop;
	}

	int target = EntRefToEntIndex(g_iExposeMarkRef[client]);
	if (!RS_Expose_IsLivingTarget(target))
	{
		if (target >= 1 && target <= MaxClients)
			RS_Expose_OnVictimDeath(target, true);
		else
			RS_Expose_ClearGlow(client);
		g_iExposeMarkRef[client] = 0;
		return Plugin_Continue;
	}

	RS_Expose_DrawArrow(target);
	return Plugin_Continue;
}

stock void RS_Expose_ForceGlowOff(int entity)
{
	if (entity <= 0 || !IsValidEntity(entity) || !HasEntProp(entity, Prop_Send, "m_iGlowType"))
		return;

	SetEntProp(entity, Prop_Send, "m_iGlowType", 0);
	SetEntProp(entity, Prop_Send, "m_glowColorOverride", 0);
	SetEntProp(entity, Prop_Send, "m_nGlowRange", 1);
}

stock void RS_Expose_OnVictimDeath(int victim, bool scheduleFollowup = true)
{
	if (victim < 1 || victim > MaxClients)
		return;

	bool marked = false;
	for (int client = 1; client <= MaxClients; client++)
	{
		bool ownsMark = EntRefToEntIndex(g_iExposeMarkRef[client]) == victim;
		bool ownsGlow = EntRefToEntIndex(g_iExposeGlowRef[client]) == victim;
		if (!ownsMark && !ownsGlow)
			continue;

		marked = true;
		g_iExposeMarkRef[client] = 0;
		g_iExposeGlowRef[client] = 0;
		g_bExposeGlowSaved[client] = false;
	}

	if (!marked && scheduleFollowup)
		return;

	RS_Expose_ForceGlowOff(victim);
	if (victim <= MaxClients && IsClientInGame(victim) && HasEntProp(victim, Prop_Send, "m_hRagdoll"))
	{
		int ragdoll = GetEntPropEnt(victim, Prop_Send, "m_hRagdoll");
		RS_Expose_ForceGlowOff(ragdoll);
	}

	if (!scheduleFollowup || !marked || !IsClientInGame(victim))
		return;

	CreateTimer(0.0, RS_Expose_DeathGlowTimer, GetClientUserId(victim));
	CreateTimer(0.1, RS_Expose_DeathGlowTimer, GetClientUserId(victim));
}

public Action RS_Expose_DeathGlowTimer(Handle timer, any userid)
{
	int victim = GetClientOfUserId(userid);
	if (victim > 0)
		RS_Expose_OnVictimDeath(victim, false);
	return Plugin_Stop;
}

stock bool RS_Expose_IsMarked(int client, int target)
{
	if (client < 1 || client > MaxClients || target <= 0)
		return false;
	if (GetGameTime() >= g_flExposeMarkUntil[client])
		return false;

	return EntRefToEntIndex(g_iExposeMarkRef[client]) == target;
}

stock int RS_Expose_GetChargeBonus(int client, int target)
{
	int level = RS_Expose_GetLevel(client);
	if (level < RS_RANGER_EXPOSE_MARK_LEVEL || !RS_Expose_IsMarked(client, target))
		return 0;

	return level * RS_RANGER_EXPOSE_CHARGE_PER_LEVEL;
}

// 같은 프레임에 차지샷 추가 피해가 저격 보너스를 한 번 더 받지 않게 한다.
stock int RS_Ranger_OnSniperHit(int attacker, int victim, bool commonInfected)
{
	if (attacker < 1 || attacker > MaxClients || victim <= 0)
		return 0;

	float now = GetGameTime();
	if (g_flRangerHitTime[attacker] == now && g_iRangerHitTarget[attacker] == victim)
		return 0;

	g_flRangerHitTime[attacker] = now;
	g_iRangerHitTarget[attacker] = victim;

	int focusDamage = RS_Focus_GetDamage(attacker);
	int exposeDamage = RS_Expose_HandleHit(attacker, victim);
	if (focusDamage <= 0 && exposeDamage <= 0)
		return 0;

	if (RS_Focus_GetLevel(attacker) >= RS_RANGER_FOCUS_MAX_LEVEL)
	{
		GetTracePosition(attacker);
		if (commonInfected)
		{
			CreateLaserEffect(attacker, 0, 255, 0, 200, 0.1, 0.5, 0);
			CreateSparkEffect(attacker, 50, 1);
		}
		else
		{
			CreateLaserEffect(attacker, 255, 0, 0, 230, 0.3, 0.5, 0);
			CreateSparkEffect(attacker, 50, 3);
		}
	}

	return focusDamage + exposeDamage;
}

// 저장 파일의 health 키는 더 이상 체력으로 쓰지 않는다.
// 1이면 예전에 힘 강화가 Str에 넣어 둔 값을 이미 되돌린 상태다.
stock void RS_Ranger_MigrateLegacyStrength(int client)
{
	if (client < 1 || client > MaxClients)
		return;
	if (g_iRangerLegacyStrRefunded[client] == 1)
		return;

	int refund = RS_Expose_GetLegacyStrength(client);
	if (refund > Str[client])
		refund = Str[client];

	g_iRangerLegacyStrRefunded[client] = 1;
	if (refund > 0)
	{
		Str[client] -= refund;
		if (IsClientInGame(client))
		{
			PrintToChat(client,
				"\x04[RS]\x03 집중 공격 개편으로 힘 강화가 올려 둔 힘 \x04%d\x03을 되돌렸습니다.",
				refund);
		}
	}

	RS_Data_MarkDirty(client);
}
