/**
 * RS_Satellite_Canon.sp
 *
 * SourceMod 1.12 / build 7249 호환성 버전
 * 코드 현대화
 *
 * 아크메이지 2차 액티브: 썬더 볼트
 * - ZOOM 즉시 시전
 * - 시전자 주변 900, 특수 감염자 최대 6명, 하늘에서 번개 3회
 */

// ============================================================
// Fireball 최종 안정화 버전
// - 포물선 비행
// - Glow 스프라이트
// - 하얀 연기 꼬리 (RPG_Parent)
// - 맵 변경 후 발사 안 되는 버그 수정
// ============================================================

#define RS_FIREBALL_TICK              0.05
#define RS_FIREBALL_RADIUS RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_RADIUS)

#define RS_FIREBALL_HIT_RADIUS RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_HIT_RADIUS)
#define RS_FIREBALL_TRAIL_INTERVAL     0.15
#define RS_FIREBALL_INFERNO_DELAY     0.10
#define RS_FIREBALL_INFERNO_FIND_RADIUS 250.0
#define RS_FIREBALL_INFERNO_DURATION  3.0
#define RS_FIREBALL_IGNITE_DURATION RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_IGNITE)

// ============================================================
// 썬더 볼트 (아크메이지 2차)
// 피해: 50 + 지능 + 앰플*5 + 환생*5 + 스킬레벨*10
// 쿨타임: max(0, 180 - 스킬레벨 - 앰플)
// ============================================================

#define RS_AM2_TB_RANGE RS_Balance_Skill(RS_SK_ARCHMAGE_AM2_TB_RANGE)
#define RS_AM2_TB_MAX_TARGETS 6
#define RS_AM2_TB_HIT_COUNT RS_Balance_SkillInt(RS_SK_ARCHMAGE_AM2_TB_HIT_COUNT)
#define RS_AM2_TB_HIT_INTERVAL     0.38
#define RS_AM2_TB_MAX_LEVEL RS_Balance_SkillInt(RS_SK_ARCHMAGE_AM2_TB_MAX_LEVEL)
#define RS_AM2_TB_SKY_TRACE        860.0

char g_sAM2_TBSounds[3][64] =
{
	"rpgshop/Electrocute_SFX.wav",
	"rpgshop/Electrocute_SFX_2.wav",
	"rpgshop/Electrocute_SFX_3.wav"
};

float g_FireballVelocity[MAXPLAYERS + 1][3];
float g_FireballPosition[MAXPLAYERS + 1][3];
float g_FireballDamage[MAXPLAYERS + 1];
float g_FireballDistance[MAXPLAYERS + 1];
float g_FireballNextTrail[MAXPLAYERS + 1];
bool g_FireballActive[MAXPLAYERS + 1];
int g_FireballEntity[MAXPLAYERS + 1] = {INVALID_ENT_REFERENCE, ...};
int g_FireballSprite[MAXPLAYERS + 1] = {INVALID_ENT_REFERENCE, ...};
Handle g_FireballTimer[MAXPLAYERS + 1];
int g_AM2_TBStrike[MAXPLAYERS + 1];
bool g_bAM2_TBArmed[MAXPLAYERS + 1];
bool g_bAM2_TBFollow[MAXPLAYERS + 1];
float g_fAM2_TBCenter[MAXPLAYERS + 1][3];

stock int RS_GetOwnedEntity(int ref)
{
	if (ref == 0 || ref == INVALID_ENT_REFERENCE)
		return -1;

	int entity = EntRefToEntIndex(ref);
	if (entity <= MaxClients || entity == INVALID_ENT_REFERENCE || !IsValidEntity(entity))
		return -1;

	return entity;
}

stock void RS_SafeRemoveRef(int &ref)
{
	int entity = RS_GetOwnedEntity(ref);
	ref = INVALID_ENT_REFERENCE;
	if (entity != -1)
		RemoveEntity(entity);
}

public void RS_Satellite_Canon_Precache()
{
	PrecacheModel("models/sprites/glow01.spr", true);
	PrecacheSound("ambient/explosions/explode_1.wav", true);
	PrecacheSound("ambient/explosions/explode_2.wav", true);
	for (int i = 0; i < sizeof(g_sAM2_TBSounds); i++)
		PrecacheSound(g_sAM2_TBSounds[i], true);
	PrecacheParticle("flare_burning");
	PrecacheParticle("RPG_Parent");
	PrecacheParticle("gas_explosion_main");
	PrecacheParticle("electrical_arc_01_system");
	PrecacheParticle("storm_lightning_01_branch_01");
}

public void Fireball_ResetClient(int client)
{
	if (client < 1 || client > MaxClients)
		return;

	Fireball_Stop(client);
	for (int axis = 0; axis < 3; axis++)
	{
		g_FireballVelocity[client][axis] = 0.0;
		g_FireballPosition[client][axis] = 0.0;
	}
	g_FireballDamage[client] = 0.0;
	g_FireballDistance[client] = 0.0;
	g_FireballNextTrail[client] = 0.0;
}

void Fireball_Stop(int client)
{
	if (client < 1 || client > MaxClients)
		return;

	if (g_FireballTimer[client] != null)
	{
		KillTimer(g_FireballTimer[client]);
		g_FireballTimer[client] = null;
	}

	// ref 0 is worldspawn. EntRefToEntIndex(0) + RemoveEntity() throws
	// "Cannot remove worldspawn" and aborts the rest of Fireball().
	RS_SafeRemoveRef(g_FireballEntity[client]);
	RS_SafeRemoveRef(g_FireballSprite[client]);
	g_FireballActive[client] = false;
}

stock void RS_FireballSpawnParticle(const float pos[3], String:particleName[], float lifetime)
{
	float particlePosition[3];
	particlePosition[0] = pos[0];
	particlePosition[1] = pos[1];
	particlePosition[2] = pos[2];
	ShowParticle(particlePosition, particleName, lifetime);
}

public void Fireball(int client)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client) || !IsPlayerAlive(client) || AM1_INLv[client] <= 0)
		return;

	Fireball_ResetClient(client);
	float eyePos[3], eyeAng[3], dir[3];
	GetClientEyePosition(client, eyePos);
	GetClientEyeAngles(client, eyeAng);
	GetAngleVectors(eyeAng, dir, NULL_VECTOR, NULL_VECTOR);
	NormalizeVector(dir, dir);

	eyePos[0] += dir[0] * 50.0;
	eyePos[1] += dir[1] * 50.0;
	eyePos[2] += dir[2] * 50.0;

	float speed = 2000.0;
	g_FireballVelocity[client][0] = dir[0] * speed;
	g_FireballVelocity[client][1] = dir[1] * speed;
	g_FireballVelocity[client][2] = dir[2] * speed;

	g_FireballPosition[client] = eyePos;

	// 300 + 레벨 x 10 + 지능 x 5 + 환생 x 50 + 앰플 x 30 (RS_RPG_Skill_Details_Stats.sp)
	g_FireballDamage[client] = RS_Calc_AM1_IN_Damage(client);

	g_FireballDistance[client] = 0.0;
	g_FireballActive[client] = true;
	g_FireballNextTrail[client] = GetGameTime();

	// 투명 엔티티 + Glow
	int entity = CreateEntityByName("info_target");
	if (entity != -1)
	{
		DispatchSpawn(entity);
		TeleportEntity(entity, eyePos, NULL_VECTOR, NULL_VECTOR);
		g_FireballEntity[client] = EntIndexToEntRef(entity);

		int sprite = CreateEntityByName("env_sprite");
		if (sprite != -1)
		{
			DispatchKeyValue(sprite, "model", "models/sprites/glow01.spr");
			DispatchKeyValue(sprite, "rendercolor", "255 140 40");
			DispatchKeyValue(sprite, "renderamt", "220");
			DispatchKeyValue(sprite, "scale", "0.75");
			DispatchKeyValue(sprite, "rendermode", "9");
			DispatchKeyValue(sprite, "spawnflags", "1");
			DispatchSpawn(sprite);
			g_FireballSprite[client] = EntIndexToEntRef(sprite);

			SetVariantString("!activator");
			AcceptEntityInput(sprite, "SetParent", entity);
			TeleportEntity(sprite, view_as<float>({0.0, 0.0, 0.0}), NULL_VECTOR, NULL_VECTOR);
		}
	}

	// 시작 파티클
	RS_FireballSpawnParticle(eyePos, "flare_burning", 0.6);

	g_FireballTimer[client] = CreateTimer(RS_FIREBALL_TICK, Timer_Fireball, GetClientUserId(client), TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE);

	// 시전 중 무기 발사 방지 (애니메이션 버그 방지)
	int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
	if (weapon != -1 && IsValidEntity(weapon))
	{
		float lockTime = GetGameTime() + 1.5;		// 1.5초 동안 발사 불가
		SetEntPropFloat(weapon, Prop_Send, "m_flNextPrimaryAttack", lockTime);
		SetEntPropFloat(weapon, Prop_Send, "m_flNextSecondaryAttack", lockTime);
	}
	SetEntPropFloat(client, Prop_Send, "m_flNextAttack", GetGameTime() + 1.5);
}

public bool Fireball_TryCast(int client)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client)
		|| !IsPlayerAlive(client) || GetClientTeam(client) != TEAM_SURVIVOR)
		return false;

	if (SkillConfirm[client] != RS_SKILL_CONFIRM_FIREBALL
		|| JD[client] != 4 || AM1_INLv[client] <= 0)
		return false;

	if (g_FireballActive[client])
		return false;

	// Ready if the BL flag is set (same as 흑월식) OR the end-stamp has expired.
	// 0.0 means unused/ready. Do not call GetSkillCooldownRemaining() here:
	// that helper is client-index based in some builds, so passing a timestamp
	// made remaining time look permanently > 0 and Zoom did nothing.
	bool onCooldown = (AM1_INCoolTime[client] > GetGameTime());
	if (!AM1_INBL[client] && onCooldown)
		return false;

	AM1_INBL[client] = false;

	float cooldown = RS_Calc_AM1_IN_Cooldown(client);

	KillSkillTimer(AM1_INHandle[client]);
	float adjustedCooldown = RS_Rebirth_ModifyCooldown(client, cooldown);
	AM1_INHandle[client] = RS_CreateCooldownTimer(adjustedCooldown, AM1_INDelay, GetClientUserId(client));
	if (AM1_INHandle[client] == INVALID_HANDLE)
		AM1_INBL[client] = true;
	SetSkillCooldown(client, cooldown, AM1_INCoolTime[client]);

	Fireball(client);

	PrintToChat(client, "\x04[RS] \x04파이어볼\x03이 시전되었습니다.");
	PrintToChat(client, "\x04[RS] \x03재사용 대기시간:\x04 %.0f \x03초", adjustedCooldown);
	return true;
}

public void Fireball_OnPlayerRunCmd(int client, int &buttons, bool zoomPressed)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client)
		|| !IsPlayerAlive(client) || GetClientTeam(client) != TEAM_SURVIVOR)
		return;

	if (g_FireballActive[client])
		buttons &= ~(IN_ATTACK | IN_ATTACK2);

	// L4D2 zoom is often held/toggled, not a one-frame pulse.
	// Use the held state (same as 흑월식/다른 1차 액티브) so a click while
	// already zoomed, or a toggle that stays down, still casts.
	// 쿨타임 0 디버그 중에는 누르고 있는 동안 매 틱 발사되지 않게 상승 에지만 사용한다.
	bool castZoom = g_bRS_DebugNoCooldown ? zoomPressed : ((buttons & IN_ZOOM) != 0 || zoomPressed);
	if (castZoom)
		Fireball_TryCast(client);
}

// ------------------------------------------------------------
// 비행 타이머
// ------------------------------------------------------------
public Action Timer_Fireball(Handle timer, any userid)
{
	int client = GetClientOfUserId(userid);
	if (client <= 0 || !IsClientInGame(client) || !IsPlayerAlive(client) || !g_FireballActive[client])
	{
		if (client > 0 && client <= MaxClients)
			Fireball_Stop(client);
		return Plugin_Stop;
	}

	float oldPos[3];
	oldPos = g_FireballPosition[client];

	// 중력
	float gravity = 800.0;
	g_FireballVelocity[client][2] -= gravity * RS_FIREBALL_TICK;

	float newPos[3];
	newPos[0] = oldPos[0] + g_FireballVelocity[client][0] * RS_FIREBALL_TICK;
	newPos[1] = oldPos[1] + g_FireballVelocity[client][1] * RS_FIREBALL_TICK;
	newPos[2] = oldPos[2] + g_FireballVelocity[client][2] * RS_FIREBALL_TICK;

	// 벽/지형 충돌
	Handle trace = TR_TraceRayFilterEx(oldPos, newPos, MASK_SHOT, RayType_EndPoint, TraceFilter_FireballWorld, client);
	if (TR_DidHit(trace))
	{
		float hitPos[3];
		TR_GetEndPosition(hitPos, trace);
		delete trace;
		FireballImpact(client, hitPos);
		return Plugin_Stop;
	}
	delete trace;

	// 특수 감염자
	for (int target = 1; target <= MaxClients; target++)
	{
		if (!IsValidAliveInfected(target))
			continue;

		float targetPos[3];
		GetClientAbsOrigin(target, targetPos);
		targetPos[2] += 40.0;

		if (GetVectorDistance(newPos, targetPos, true) <= (RS_FIREBALL_HIT_RADIUS * RS_FIREBALL_HIT_RADIUS))
		{
			FireballImpact(client, newPos);
			return Plugin_Stop;
		}
	}

	// 일반 좀비
	int ent = -1;
	while ((ent = FindEntityByClassname(ent, "infected")) != -1)
	{
		if (!IsValidEntity(ent))
			continue;

		float entPos[3];
		GetEntPropVector(ent, Prop_Send, "m_vecOrigin", entPos);
		entPos[2] += 35.0;

		if (GetVectorDistance(newPos, entPos, true) <= (RS_FIREBALL_HIT_RADIUS * RS_FIREBALL_HIT_RADIUS))
		{
			FireballImpact(client, newPos);
			return Plugin_Stop;
		}
	}

	g_FireballPosition[client] = newPos;
	g_FireballDistance[client] += GetVectorDistance(oldPos, newPos);

	// 엔티티 이동 (Glow)
	int entity = RS_GetOwnedEntity(g_FireballEntity[client]);
	if (entity != -1)
		TeleportEntity(entity, newPos, NULL_VECTOR, NULL_VECTOR);

	// 비행 중 파티클은 매 틱 생성하지 않아 엔티티 생성량을 제한한다.
	float now = GetGameTime();
	if (now >= g_FireballNextTrail[client])
	{
		RS_FireballSpawnParticle(newPos, "flare_burning", RS_FIREBALL_TRAIL_INTERVAL * 2.0);
		RS_FireballSpawnParticle(newPos, "RPG_Parent", RS_FIREBALL_TRAIL_INTERVAL * 2.0);
		g_FireballNextTrail[client] = now + RS_FIREBALL_TRAIL_INTERVAL;
	}

	return Plugin_Continue;
}

public bool TraceFilter_FireballWorld(int entity, int contentsMask, any data)
{
	if (entity == data)
		return false;
	if (entity > 0 && entity <= MaxClients)
		return false;
	return true;
}

// ------------------------------------------------------------
// 충돌 처리
// ------------------------------------------------------------
public void FireballImpact(int client, float pos[3])
{
	if (client <= 0 || client > MaxClients)
		return;

	Fireball_Stop(client);

	float damage = g_FireballDamage[client];
	int damageInt = RoundToFloor(damage);
	float radiusSq = RS_FIREBALL_RADIUS * RS_FIREBALL_RADIUS;

	// ------------------------------------------------------------
	// 1. 충돌 이펙트 / 사운드
	// ------------------------------------------------------------
	RS_FireballSpawnParticle(pos, "gas_explosion_main", 3.5);
	RS_FireballSpawnParticle(pos, "RPG_Parent", 4.0);

	char sound[64];
	Format(sound, sizeof(sound), "ambient/explosions/explode_%d.wav", GetRandomInt(1, 2));
	EmitAmbientSound(sound, pos);

	// ------------------------------------------------------------
	// 2. 특수 감염자
	//
	// Fireball 전용 Inferno가 화염 영역을 만들고, 직접 피해를 받은 대상은
	// IgniteEntity로 점화 효과를 추가합니다.
	// ------------------------------------------------------------
	for (int target = 1; target <= MaxClients; target++)
	{
		if (!IsValidAliveInfected(target))
			continue;

		float targetPos[3];
		GetClientAbsOrigin(target, targetPos);

		float dx = targetPos[0] - pos[0];
		float dy = targetPos[1] - pos[1];
		float dz = targetPos[2] - pos[2];

		if ((dx * dx + dy * dy + dz * dz) > radiusSq)
			continue;

		int zombieClass = RS_GetZombieClass(target);
		if (GetClientHealth(target) <= damageInt)
			RS_GiveSpecialKillReward(client, target, zombieClass);

		IgniteEntity(target, RS_FIREBALL_IGNITE_DURATION);
		DamageEffect(target, damage);
	}

	// ------------------------------------------------------------
	// 3. 일반 감염자
	//
	// EXP는 대상마다 RS_AddCommonExpCached()를 호출하지 않고
	// hitCount로 합산한 뒤 마지막에 한 번만 지급합니다.
	// 이렇게 하면 PHSU 보너스 계산도 대상 수만큼 반복되지 않습니다.
	// ------------------------------------------------------------
	int commonHitCount = 0;
	int entity = -1;

	while ((entity = FindEntityByClassname(entity, "infected")) != -1)
	{
		if (!IsValidEntity(entity))
			continue;

		float entPos[3];
		GetEntPropVector(entity, Prop_Send, "m_vecOrigin", entPos);
		entPos[2] += 35.0;

		float dx = entPos[0] - pos[0];
		float dy = entPos[1] - pos[1];
		float dz = entPos[2] - pos[2];

		if ((dx * dx + dy * dy + dz * dz) > radiusSq)
			continue;

		IgniteEntity(entity, RS_FIREBALL_IGNITE_DURATION);
		DamageEffect(entity, damage);
		commonHitCount++;
	}

	// 일반 좀비 EXP는 한 번에 합산 처리.
	if (commonHitCount > 0)
		RS_AddCommonExpBatch(client, commonHitCount);

	// ------------------------------------------------------------
	// 4. Fireball 전용 3초 Inferno
	// ------------------------------------------------------------
	RS_FireballCreateFireZone(client, pos);
}

void RS_FireballCreateFireZone(
	int owner,
	const float pos[3],
	float duration = RS_FIREBALL_INFERNO_DURATION
)
{
	if (GetFeatureStatus(FeatureType_Native, "L4D_MolotovPrj") != FeatureStatus_Available ||
		GetFeatureStatus(FeatureType_Native, "L4D_DetonateProjectile") != FeatureStatus_Available)
	{
		LogError("[RS_Satellite_Canon] Left4DHooks Molotov/Detonate native is unavailable; fire zone was not created.");
		return;
	}

	int attacker = 0;
	if (owner >= 1 && owner <= MaxClients && IsClientInGame(owner))
		attacker = owner;

	float origin[3];
	origin[0] = pos[0];
	origin[1] = pos[1];
	origin[2] = pos[2] + 1.0;

	float angles[3] = {0.0, 0.0, 0.0};
	int projectile = L4D_MolotovPrj(attacker, origin, angles, NULL_VECTOR, NULL_VECTOR);
	if (projectile == -1 || !IsValidEntity(projectile))
	{
		LogError("[RS_Satellite_Canon] Failed to create Molotov projectile at %.1f %.1f %.1f.",
			origin[0], origin[1], origin[2]);
		return;
	}

	// 현재 존재하는 inferno를 기록해 두고, Detonate 후 새로 생성된
	// inferno만 파이어볼 전용 영역으로 인정한다.
	DataPack pack = new DataPack();
	pack.WriteCell(EntIndexToEntRef(projectile));
	pack.WriteCell(attacker);
	pack.WriteFloat(origin[0]);
	pack.WriteFloat(origin[1]);
	pack.WriteFloat(origin[2]);
	pack.WriteFloat(duration);

	int oldInfernoRefs[64];
	int oldInfernoCount = 0;
	int inferno = -1;
	while ((inferno = FindEntityByClassname(inferno, "inferno")) != -1)
	{
		if (!IsValidEntity(inferno))
			continue;

		if (oldInfernoCount < 64)
		{
			oldInfernoRefs[oldInfernoCount] = EntIndexToEntRef(inferno);
			oldInfernoCount++;
		}
	}

	pack.WriteCell(oldInfernoCount);
	for (int i = 0; i < oldInfernoCount; i++)
		pack.WriteCell(oldInfernoRefs[i]);

	CreateTimer(RS_FIREBALL_INFERNO_DELAY, Timer_FireballDetonateMolotov,
		pack, TIMER_FLAG_NO_MAPCHANGE);
}

public Action Timer_FireballDetonateMolotov(Handle timer, DataPack pack)
{
	pack.Reset();

	int projectileRef = pack.ReadCell();
	int attacker = pack.ReadCell();
	float origin[3];
	origin[0] = pack.ReadFloat();
	origin[1] = pack.ReadFloat();
	origin[2] = pack.ReadFloat();
	float duration = pack.ReadFloat();
	int oldInfernoCount = pack.ReadCell();

	int projectile = EntRefToEntIndex(projectileRef);
	if (projectile != INVALID_ENT_REFERENCE && IsValidEntity(projectile))
	{
		L4D_DetonateProjectile(projectile);
	}

	// Detonate 직후 Inferno가 생성되는 것을 한 틱 기다린다.
	DataPack findPack = new DataPack();
	findPack.WriteCell(attacker);
	findPack.WriteFloat(origin[0]);
	findPack.WriteFloat(origin[1]);
	findPack.WriteFloat(origin[2]);
	findPack.WriteFloat(duration);
	findPack.WriteCell(oldInfernoCount);

	for (int i = 0; i < oldInfernoCount; i++)
	{
		findPack.WriteCell(pack.ReadCell());
	}

	delete pack;
	CreateTimer(0.05, Timer_FireballFindInferno, findPack, TIMER_FLAG_NO_MAPCHANGE);
	return Plugin_Stop;
}

public Action Timer_FireballFindInferno(Handle timer, DataPack pack)
{
	pack.Reset();

	int attacker = pack.ReadCell();
	float origin[3];
	origin[0] = pack.ReadFloat();
	origin[1] = pack.ReadFloat();
	origin[2] = pack.ReadFloat();
	float duration = pack.ReadFloat();
	int oldInfernoCount = pack.ReadCell();

	int oldRefs[64];
	int oldCount = oldInfernoCount;
	if (oldCount > 64)
		oldCount = 64;

	for (int i = 0; i < oldCount; i++)
		oldRefs[i] = pack.ReadCell();

	delete pack;

	int bestInferno = -1;
	float bestDistSq = RS_FIREBALL_INFERNO_FIND_RADIUS * RS_FIREBALL_INFERNO_FIND_RADIUS;

	int inferno = -1;
	while ((inferno = FindEntityByClassname(inferno, "inferno")) != -1)
	{
		if (!IsValidEntity(inferno))
			continue;

		// Detonate 이전부터 존재하던 Inferno는 절대 건드리지 않는다.
		bool wasExisting = false;
		int ref = EntIndexToEntRef(inferno);
		for (int i = 0; i < oldCount; i++)
		{
			if (oldRefs[i] == ref)
			{
				wasExisting = true;
				break;
			}
		}
		if (wasExisting)
			continue;

		float infernoPos[3];
		GetEntPropVector(inferno, Prop_Send, "m_vecOrigin", infernoPos);

		float dx = infernoPos[0] - origin[0];
		float dy = infernoPos[1] - origin[1];
		float dz = infernoPos[2] - origin[2];
		float distSq = dx * dx + dy * dy + dz * dz;

		if (distSq < bestDistSq)
		{
			bestDistSq = distSq;
			bestInferno = inferno;
		}
	}

	if (bestInferno != -1 && IsValidEntity(bestInferno))
	{
		DataPack killPack = new DataPack();
		killPack.WriteCell(EntIndexToEntRef(bestInferno));
		killPack.WriteCell(attacker);
		CreateTimer(duration, Timer_FireballRemoveInferno, killPack, TIMER_FLAG_NO_MAPCHANGE);
	}

	return Plugin_Stop;
}

public Action Timer_FireballRemoveInferno(Handle timer, DataPack pack)
{
	pack.Reset();
	int infernoRef = pack.ReadCell();
	int attacker = pack.ReadCell();
	delete pack;

	int inferno = RS_GetOwnedEntity(infernoRef);
	if (inferno != -1)
		RemoveEntity(inferno);

	return Plugin_Stop;
}

public Action TraceTimer(Handle timer, any client)
{
	if (client <= 0 || !IsClientInGame(client) || !IsPlayerAlive(client))
	{
		return Plugin_Stop;
	}

	CreateRingEffect(client, 150, 150, 230, 230, 2.0, 0.5);
	CreateTimer(0.5, SatelliteTimer, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);

	return Plugin_Stop;
}

public void RS_TraceTimer_Frame(any client)
{
	TraceTimer(INVALID_HANDLE, client);
}

public Action SatelliteTimer(Handle timer, any userid)
{
	int client = GetClientOfUserId(userid);
	if (client <= 0 || !IsClientInGame(client) || !IsPlayerAlive(client))
	{
		return Plugin_Stop;
	}

	if (AM1_BZU2[client])
	{
		AM1_BZU2[client] = false;
		Blizzard(client);
	}

	if (AM1_INU2[client])
	{
		AM1_INU2[client] = false;
		Inferno(client);
	}

	/*
	 * Genesis must only start when the actual request flag is set.
	 * An old "BS2_GSCT < 7" condition could fire Genesis without a request.
	 */
	if (BS2_GSU2[client])
	{
		// 공격 이벤트에서만 전달된 1회성 Genesis 시전 요청
		BS2_GSU2[client] = false;
		BS2_GSCT[client] = 0;
		Genesis(client);
	}

	return Plugin_Stop;
}

// ============================================================
// 흑월식 (기존 Blizzard 대체)
// ------------------------------------------------------------
// - Blizzard의 장판형 구조를 제거하고 Genesis 스타일의 짧은 연속 공격
// - 7단계의 세로 월식 원반이 시전자 전방에 순차적으로 이어짐
// - 각 단계마다 중심으로 수축하는 고리 + 피해
// - 마지막 7타에서 세로 코로나가 남고, 바닥 고리가 피해 범위를 표시한 뒤 수축
// - 특수 감염자는 단계별 피해 + 짧은 속박/정지 연출
// - 일반 좀비는 단계별 피해를 주고 창 단위가 아닌 시전 단위로 EXP 합산
// - trsPos는 직접 이동시키지 않음
// ============================================================

#define RS_DARK_ECLIPSE_COUNT RS_Balance_SkillInt(RS_SK_ARCHMAGE_AM1_BZ_STRIKE_COUNT)
#define RS_DARK_ECLIPSE_DELAY            0.14
#define RS_DARK_ECLIPSE_FIRST_DISTANCE   260.0
#define RS_DARK_ECLIPSE_DISTANCE_STEP    85.0
#define RS_DARK_ECLIPSE_SIDE_OFFSET      95.0
#define RS_DARK_ECLIPSE_HIT_RADIUS RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_HIT_RADIUS)
#define RS_DARK_ECLIPSE_FINAL_RADIUS RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_FINAL_RADIUS)
#define RS_DARK_ECLIPSE_DISK_RADIUS        90.0
#define RS_DARK_ECLIPSE_DISK_STEP          10.0
#define RS_DARK_ECLIPSE_FINAL_DISK        200.0
#define RS_DARK_ECLIPSE_BEAT_LIFE          0.40
#define RS_DARK_ECLIPSE_FINAL_LIFE         1.00
#define RS_DARK_ECLIPSE_PATH_LIFE          0.60
#define RS_DARK_ECLIPSE_GROUND_DROP       90.0
#define RS_DARK_ECLIPSE_BASE_DAMAGE RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_DAMAGE_BASE)
#define RS_DARK_ECLIPSE_FINAL_MULTIPLIER RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_FINAL_MULTIPLIER)
#define RS_DARK_ECLIPSE_HEAL_PER_KILL RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_HEAL_PER_KILL)
#define RS_DARK_ECLIPSE_MAX_HEAL_RATIO RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_BZ_MAX_HEAL_RATIO)
#define RS_DARK_ECLIPSE_PULL_STRENGTH     70.0
#define RS_DARK_ECLIPSE_PULL_TIME         0.18

void RS_DarkEclipse_DrawBeam(const float start[3], const float end[3], const int color[4], float life, float width, float amplitude)
{
	TE_SetupBeamPoints(start, end,
		g_BeamSprite, g_HaloSprite,
		0, 18, life, width, width * 0.30, 1, amplitude, color, 0);
	TE_SendToAll();
}

void RS_DarkEclipse_DrawRing(const float center[3], float startRadius, float endRadius, const int color[4], float life, float width)
{
	TE_SetupBeamRingPoint(
		center,
		startRadius,
		endRadius,
		g_BeamSprite,
		g_HaloSprite,
		0, 15, life, width, 0.0,
		color, 0, 0
	);
	TE_SendToAll();
}

// 시전자를 바라보는 세로 원반. 중심은 비워서 월식의 검은 속으로 읽히게 합니다.
void RS_DarkEclipse_DrawDisk(const float center[3], const float right[3], float radius, const int color[4], float life, float width, int segments)
{
	float up[3];
	up[0] = 0.0;
	up[1] = 0.0;
	up[2] = 1.0;

	float arc = 6.2831853 / float(segments);
	for (int i = 0; i < segments; i++)
	{
		float a0 = arc * float(i);
		float a1 = a0 + arc;
		float c0 = Cosine(a0);
		float s0 = Sine(a0);
		float c1 = Cosine(a1);
		float s1 = Sine(a1);

		float p0[3];
		float p1[3];
		p0[0] = center[0] + (right[0] * c0 + up[0] * s0) * radius;
		p0[1] = center[1] + (right[1] * c0 + up[1] * s0) * radius;
		p0[2] = center[2] + (right[2] * c0 + up[2] * s0) * radius;
		p1[0] = center[0] + (right[0] * c1 + up[0] * s1) * radius;
		p1[1] = center[1] + (right[1] * c1 + up[1] * s1) * radius;
		p1[2] = center[2] + (right[2] * c1 + up[2] * s1) * radius;

		RS_DarkEclipse_DrawBeam(p0, p1, color, life, width, 0.0);
	}
}

void RS_DarkEclipse_GetPos(const float origin[3], const float fwd[3], const float right[3], int step, float pos[3])
{
	float distance = RS_DARK_ECLIPSE_FIRST_DISTANCE
		+ (RS_DARK_ECLIPSE_DISTANCE_STEP * float(step));

	float side = 0.0;
	if (step < RS_DARK_ECLIPSE_COUNT - 1)
	{
		side = ((step % 2) == 0)
			? -RS_DARK_ECLIPSE_SIDE_OFFSET
			: RS_DARK_ECLIPSE_SIDE_OFFSET;
	}

	pos[0] = origin[0] + fwd[0] * distance + right[0] * side;
	pos[1] = origin[1] + fwd[1] * distance + right[1] * side;
	pos[2] = origin[2] + 35.0;
}

void RS_DarkEclipse_DrawStrike(const float origin[3], const float fwd[3], const float right[3], const float eclipsePos[3], int step, bool finalStrike, float hitRadius)
{
	int corona[4] = {235, 220, 255, 255};
	int limb[4] = {170, 60, 255, 255};
	int stain[4] = {60, 0, 90, 255};

	float ground[3];
	ground[0] = eclipsePos[0];
	ground[1] = eclipsePos[1];
	ground[2] = eclipsePos[2] - RS_DARK_ECLIPSE_GROUND_DROP;

	if (step > 0)
	{
		float prev[3];
		RS_DarkEclipse_GetPos(origin, fwd, right, step - 1, prev);
		RS_DarkEclipse_DrawBeam(prev, eclipsePos, corona, RS_DARK_ECLIPSE_BEAT_LIFE, 4.0, 2.0);
	}

	if (!finalStrike)
	{
		float disk = RS_DARK_ECLIPSE_DISK_RADIUS + float(step) * RS_DARK_ECLIPSE_DISK_STEP;

		RS_DarkEclipse_DrawDisk(eclipsePos, right, disk, limb, RS_DARK_ECLIPSE_BEAT_LIFE, 8.0, 8);
		RS_DarkEclipse_DrawDisk(eclipsePos, right, disk * 1.12, corona, RS_DARK_ECLIPSE_BEAT_LIFE, 3.5, 8);
		RS_DarkEclipse_DrawRing(eclipsePos, 80.0, 12.0, limb, 0.28, 6.0);
		RS_DarkEclipse_DrawRing(ground, 20.0, disk * 0.65, stain, RS_DARK_ECLIPSE_BEAT_LIFE, 14.0);

		EmitAmbientSound(SOUND_IMPACT01, eclipsePos, SOUND_FROM_WORLD, SNDLEVEL_NORMAL, SND_NOFLAGS, 0.80);
	}
	else
	{
		float disk = RS_DARK_ECLIPSE_FINAL_DISK;

		RS_DarkEclipse_DrawDisk(eclipsePos, right, disk * 0.82, limb, RS_DARK_ECLIPSE_FINAL_LIFE, 9.0, 10);
		RS_DarkEclipse_DrawDisk(eclipsePos, right, disk, corona, RS_DARK_ECLIPSE_FINAL_LIFE, 5.0, 10);
		RS_DarkEclipse_DrawRing(ground, 24.0, hitRadius, stain, RS_DARK_ECLIPSE_FINAL_LIFE, 16.0);
		RS_DarkEclipse_DrawRing(eclipsePos, hitRadius * 0.85, 16.0, corona, 0.70, 8.0);

		EmitAmbientSound(SOUND_IMPACT02, eclipsePos, SOUND_FROM_WORLD, SNDLEVEL_RAIDSIREN);
	}
}

// ------------------------------------------------------------
// 흑월식 시전
// ------------------------------------------------------------
public void Blizzard(int client)
{
	if (!RS_IsValidCaster(client) || AM1_BZLv[client] <= 0)
	{
		return;
	}

	float origin[3];
	float angles[3];
	float fwd[3];
	float right[3];

	GetClientEyePosition(client, origin);
	GetClientEyeAngles(client, angles);
	GetAngleVectors(angles, fwd, right, NULL_VECTOR);

	fwd[2] = 0.0;
	right[2] = 0.0;

	if (GetVectorLength(fwd) <= 0.001)
	{
		return;
	}

	NormalizeVector(fwd, fwd);
	NormalizeVector(right, right);

	DataPack pack = new DataPack();
	pack.WriteCell(GetClientUserId(client));

	pack.WriteFloat(origin[0]);
	pack.WriteFloat(origin[1]);
	pack.WriteFloat(origin[2]);

	pack.WriteFloat(fwd[0]);
	pack.WriteFloat(fwd[1]);
	pack.WriteFloat(fwd[2]);

	pack.WriteFloat(right[0]);
	pack.WriteFloat(right[1]);
	pack.WriteFloat(right[2]);

	pack.WriteCell(0);
	pack.WriteCell(0); // 이번 시전의 일반 좀비 누적 적중 수
	pack.WriteCell(0); // 이번 시전의 누적 처치 수

	CreateTimer(
		RS_DARK_ECLIPSE_DELAY,
		Timer_DarkEclipse,
		pack,
		TIMER_FLAG_NO_MAPCHANGE
	);

	// 1타에서 7타까지 지나갈 경로. 시전음은 타격음과 같되 더 작게 둡니다.
	float firstPos[3];
	float lastPos[3];
	RS_DarkEclipse_GetPos(origin, fwd, right, 0, firstPos);
	RS_DarkEclipse_GetPos(origin, fwd, right, RS_DARK_ECLIPSE_COUNT - 1, lastPos);

	int corona[4] = {235, 220, 255, 255};
	RS_DarkEclipse_DrawBeam(firstPos, lastPos, corona, RS_DARK_ECLIPSE_PATH_LIFE, 4.0, 1.5);
	EmitAmbientSound(SOUND_IMPACT01, origin, SOUND_FROM_WORLD, SNDLEVEL_NORMAL, SND_NOFLAGS, 0.55);

	// 시전 중 일반 공격과 겹치는 것을 줄입니다.
	int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
	float lockTime = GetGameTime()
		+ (RS_DARK_ECLIPSE_DELAY * float(RS_DARK_ECLIPSE_COUNT) + 0.25);

	if (weapon != -1 && IsValidEntity(weapon))
	{
		SetEntPropFloat(weapon, Prop_Send, "m_flNextPrimaryAttack", lockTime);
		SetEntPropFloat(weapon, Prop_Send, "m_flNextSecondaryAttack", lockTime);
	}

	SetEntPropFloat(client, Prop_Send, "m_flNextAttack", lockTime);
}

// ------------------------------------------------------------
// 흑월식 1단계
// ------------------------------------------------------------
public Action Timer_DarkEclipse(Handle timer, DataPack pack)
{
	pack.Reset();

	int client = GetClientOfUserId(pack.ReadCell());

	float origin[3];
	float fwd[3];
	float right[3];

	origin[0] = pack.ReadFloat();
	origin[1] = pack.ReadFloat();
	origin[2] = pack.ReadFloat();

	fwd[0] = pack.ReadFloat();
	fwd[1] = pack.ReadFloat();
	fwd[2] = pack.ReadFloat();

	right[0] = pack.ReadFloat();
	right[1] = pack.ReadFloat();
	right[2] = pack.ReadFloat();

	int step = pack.ReadCell();
	int commonHitsSoFar = pack.ReadCell();
	int killsSoFar = pack.ReadCell();

	delete pack;

	if (client <= 0
		|| client > MaxClients
		|| !IsClientInGame(client)
		|| !IsPlayerAlive(client))
	{
		return Plugin_Stop;
	}

	if (step >= RS_DARK_ECLIPSE_COUNT)
	{
		return Plugin_Stop;
	}

	float level = float(AM1_BZLv[client]);

	float eclipsePos[3];
	RS_DarkEclipse_GetPos(origin, fwd, right, step, eclipsePos);

	bool finalStrike = (step == RS_DARK_ECLIPSE_COUNT - 1);
	float radius = finalStrike
		? (RS_DARK_ECLIPSE_FINAL_RADIUS + level * 4.0)
		: (RS_DARK_ECLIPSE_HIT_RADIUS + level * 0.5);

	// 65 + 레벨 x 8 + 지능 x 1.5 + 환생 x 5 + 앰플 x 10, 마지막 타격 x 2.25
	float damage = RS_Calc_AM1_BZ_Damage(client, finalStrike);

	// --------------------------------------------------------
	// 세로 월식 원반. 피해 반경과 보이는 크기는 분리합니다.
	// --------------------------------------------------------
	RS_DarkEclipse_DrawStrike(origin, fwd, right, eclipsePos, step, finalStrike, radius);

	// --------------------------------------------------------
	// 피해 판정
	// --------------------------------------------------------
	int pullColor[4] = {170, 60, 255, 255};
	int commonHitCount = 0;
	for (int target = 1; target <= MaxClients; target++)
	{
		if (!IsValidAliveInfected(target))
		{
			continue;
		}

		float targetPos[3];
		GetClientEyePosition(target, targetPos);

		float dx = targetPos[0] - eclipsePos[0];
		float dy = targetPos[1] - eclipsePos[1];
		float dz = targetPos[2] - eclipsePos[2];

		if ((dx * dx + dy * dy + dz * dz) > (radius * radius))
		{
			continue;
		}

		int zombieClass = RS_GetZombieClass(target);

		if (GetClientHealth(target) <= RoundToFloor(damage))
		{
			RS_GiveSpecialKillReward(client, target, zombieClass);
			killsSoFar++;
		}

		DamageEffect(target, damage);

		if (!IsPlayerAlive(target))
		{
			continue;
		}

		// 일반 타격은 짧은 암흑 속박, 최종타는 조금 더 길게
		float holdTime = finalStrike ? 0.65 : RS_DARK_ECLIPSE_PULL_TIME;

		FreezePlayer(target, targetPos, holdTime);

		RS_DarkEclipse_DrawBeam(targetPos, eclipsePos, pullColor, finalStrike ? 0.45 : 0.22, 2.0, 1.5);
	}

	// --------------------------------------------------------
	// 일반 좀비
	// --------------------------------------------------------
	int entity = -1;

	while ((entity = FindEntityByClassname(entity, "infected")) != -1)
	{
		if (!IsValidEntity(entity))
		{
			continue;
		}

		float entPos[3];
		GetEntPropVector(entity, Prop_Send, "m_vecOrigin", entPos);
		entPos[2] += 35.0;

		float dx = entPos[0] - eclipsePos[0];
		float dy = entPos[1] - eclipsePos[1];
		float dz = entPos[2] - eclipsePos[2];

		if ((dx * dx + dy * dy + dz * dz) > (radius * radius))
		{
			continue;
		}

		int infectedHealth = GetEntProp(entity, Prop_Data, "m_iHealth");
		if (infectedHealth > 0 && float(infectedHealth) <= damage)
		{
			killsSoFar++;
		}

		DamageEffect(entity, damage);
		commonHitCount++;
	}

	commonHitsSoFar += commonHitCount;
	if (finalStrike && commonHitsSoFar > 0)
		RS_AddCommonExpBatch(client, commonHitsSoFar);

	// --------------------------------------------------------
	// 최종타: 생명력 흡수
	// --------------------------------------------------------
	if (finalStrike && killsSoFar > 0)
	{
		int maxHealth = GetEntProp(client, Prop_Data, "m_iMaxHealth");
		int healingKills = (killsSoFar > 20) ? 20 : killsSoFar;
		int heal = RoundToNearest(
			float(maxHealth) * float(healingKills) * RS_DARK_ECLIPSE_HEAL_PER_KILL
		);
		int maxHeal = RoundToFloor(float(maxHealth) * RS_DARK_ECLIPSE_MAX_HEAL_RATIO);

		if (maxHealth > 0 && heal > 0)
		{
			if (heal > maxHeal)
			{
				heal = maxHeal;
			}

			int currentHealth = GetClientHealth(client);
			int newHealth = currentHealth + heal;

			if (newHealth > maxHealth)
			{
				newHealth = maxHealth;
			}

			SetEntityHealth(client, newHealth);
		}
	}

	// --------------------------------------------------------
	// 다음 단계 예약
	// --------------------------------------------------------
	int nextStep = step + 1;

	if (nextStep < RS_DARK_ECLIPSE_COUNT)
	{
		DataPack nextPack = new DataPack();

		nextPack.WriteCell(GetClientUserId(client));

		nextPack.WriteFloat(origin[0]);
		nextPack.WriteFloat(origin[1]);
		nextPack.WriteFloat(origin[2]);

		nextPack.WriteFloat(fwd[0]);
		nextPack.WriteFloat(fwd[1]);
		nextPack.WriteFloat(fwd[2]);

		nextPack.WriteFloat(right[0]);
		nextPack.WriteFloat(right[1]);
		nextPack.WriteFloat(right[2]);

		nextPack.WriteCell(nextStep);
		nextPack.WriteCell(commonHitsSoFar);
		nextPack.WriteCell(killsSoFar);

		CreateTimer(
			RS_DARK_ECLIPSE_DELAY,
			Timer_DarkEclipse,
			nextPack,
			TIMER_FLAG_NO_MAPCHANGE
		);
	}

	return Plugin_Stop;
}
// ============================================================

public void Inferno(int client)
{
	// 기존 Inferno 호출부와의 호환을 유지합니다.
	// 이제 Inferno는 Fireball 발사 함수로 동작합니다.
	Fireball(client);
}

// ============================================================
// Genesis
// - 7개 레이저/7개 링 외형 유지
// - embers_small_01 파티클 제거
// - 동일 대상의 다중 레이저 피해를 1회의 DamageEffect()로 합산
// - 거리 계산은 제곱거리로 처리하여 SquareRoot 제거
// - 디버그 채팅 제거
// ============================================================
public void Genesis(int client)
{
	if (!RS_IsValidCaster(client) || JD2[client] != 7 || BS2_GSLv[client] <= 0)
	{
		BS2_GSCT[client] = 0;
		return;
	}

	const int EFFECT_COUNT = 7;
	const int FRONT_COUNT = 4;
	const int BACK_COUNT = 3;
	const float FRONT_DISTANCE = 200.0;
	const float BACK_DISTANCE = 100.0;
	const float FRONT_SPACING = 150.0;
	const float BACK_SPACING = 100.0;

	float damageRadius = 200.0 + (30.0 * float(BS2_GSLv[client]));
	float damageRadiusSq = damageRadius * damageRadius;

	float center[3];
	center[0] = trsPos[client][0];
	center[1] = trsPos[client][1];
	center[2] = trsPos[client][2];

	float eyeAngles[3];
	GetClientEyeAngles(client, eyeAngles);

	float fwd[3];
	float right[3];
	GetAngleVectors(eyeAngles, fwd, right, NULL_VECTOR);
	fwd[2] = 0.0;
	right[2] = 0.0;
	NormalizeVector(fwd, fwd);
	NormalizeVector(right, right);

	float laserPos[EFFECT_COUNT][3];
	float frontOffsets[FRONT_COUNT];
	frontOffsets[0] = -1.5 * FRONT_SPACING;
	frontOffsets[1] = -0.5 * FRONT_SPACING;
	frontOffsets[2] = 0.5 * FRONT_SPACING;
	frontOffsets[3] = 1.5 * FRONT_SPACING;

	float backOffsets[BACK_COUNT];
	backOffsets[0] = -1.0 * BACK_SPACING;
	backOffsets[1] = 0.0;
	backOffsets[2] = 1.0 * BACK_SPACING;

	for (int i = 0; i < FRONT_COUNT; i++)
	{
		laserPos[i][0] = center[0] + (fwd[0] * FRONT_DISTANCE) + (right[0] * frontOffsets[i]);
		laserPos[i][1] = center[1] + (fwd[1] * FRONT_DISTANCE) + (right[1] * frontOffsets[i]);
		laserPos[i][2] = center[2];
	}

	for (int i = 0; i < BACK_COUNT; i++)
	{
		int index = FRONT_COUNT + i;
		laserPos[index][0] = center[0] - (fwd[0] * BACK_DISTANCE) + (right[0] * backOffsets[i]);
		laserPos[index][1] = center[1] - (fwd[1] * BACK_DISTANCE) + (right[1] * backOffsets[i]);
		laserPos[index][2] = center[2];
	}

	EmitAmbientSound(SOUND_IMPACT02, center);
	// 외형 유지: 7개 레이저와 7개 링은 그대로 사용합니다.
	// 무거운 info_particle_system(embers_small_01)은 제거합니다.
	int gold[4] = {247, 245, 116, 255};
	int white[4] = {255, 255, 255, 100};
	for (int i = 0; i < EFFECT_COUNT; i++)
	{
		trsPos[client][0] = laserPos[i][0];
		trsPos[client][1] = laserPos[i][1];
		trsPos[client][2] = laserPos[i][2];

		CreateLaserEffect(client, gold[0], gold[1], gold[2], gold[3], 10.0, 2.0, 1);
		CreateLaserEffect(client, white[0], white[1], white[2], white[3], 10.0, 2.0, 1);
	}

	// (레벨 x 25 + 앰플 x 10 + 환생 x 10) x (1 + 지능/5 x 1%)
	float damage = RS_Calc_BS2_GS_Damage(client);

	// 특수 감염자: 레이저 적중 수를 먼저 계산하고 DamageEffect는 대상당 1회만 호출합니다.
	// 결과 피해량은 기존의 '레이저당 1회 피해'와 동일합니다.
	for (int target = 1; target <= MaxClients; target++)
	{
		if (!IsValidAliveInfected(target))
			continue;

		float targetPos[3];
		GetClientEyePosition(target, targetPos);

		int hitCount = 0;
		for (int i = 0; i < EFFECT_COUNT; i++)
		{
			float dx = targetPos[0] - laserPos[i][0];
			float dy = targetPos[1] - laserPos[i][1];
			float dz = targetPos[2] - laserPos[i][2];
			if ((dx * dx + dy * dy + dz * dz) < damageRadiusSq)
				hitCount++;
		}

		if (hitCount <= 0)
			continue;

		trsPos[client][0] = targetPos[0];
		trsPos[client][1] = targetPos[1];
		trsPos[client][2] = targetPos[2];
		CreateSparkEffect(client, 300, 5);

		int zombieClass = RS_GetZombieClass(target);
		float totalDamage = damage * float(hitCount);
		if (GetClientHealth(target) <= RoundToFloor(totalDamage))
			RS_GiveSpecialKillReward(client, target, zombieClass);

		DamageEffect(target, totalDamage);
	}

	// 일반 감염자도 동일하게 7회 피해를 1회 호출로 합칩니다.
	int commonHitCount = 0;
	bool finalHitConfirmed = false;
	int entity = -1;
	while ((entity = FindEntityByClassname(entity, "infected")) != -1)
	{
		if (!IsValidEntity(entity))
			continue;

		float entPos[3];
		GetEntPropVector(entity, Prop_Send, "m_vecOrigin", entPos);
		entPos[2] += 50.0;

		int hitCount = 0;
		for (int i = 0; i < EFFECT_COUNT; i++)
		{
			float dx = entPos[0] - laserPos[i][0];
			float dy = entPos[1] - laserPos[i][1];
			float dz = entPos[2] - laserPos[i][2];
			if ((dx * dx + dy * dy + dz * dz) < damageRadiusSq)
				hitCount++;
		}

		if (hitCount <= 0)
			continue;

		trsPos[client][0] = entPos[0];
		trsPos[client][1] = entPos[1];
		trsPos[client][2] = entPos[2];
		CreateSparkEffect(client, 300, 5);

		DamageEffect(entity, damage * float(hitCount));
		commonHitCount++;
	}

	if (commonHitCount > 0)
	{
		RS_AddCommonExpBatch(client, commonHitCount);
	}

	BS2_GSCT[client] = 0;
}

stock bool RS_IsValidCaster(int client)
{
	return (client >= 1 && client <= MaxClients && IsClientInGame(client) && IsPlayerAlive(client));
}

stock bool IsValidAliveInfected(int client)
{
	return (client >= 1 && client <= MaxClients && IsClientInGame(client) && IsPlayerAlive(client)
		&& GetClientTeam(client) == TEAM_INFECTED && !IsPlayerGhost(client));
}

stock int RS_GetZombieClass(int client)
{
	if (!IsClientInGame(client))
		return 0;

	if (g_iZombieClassOffset != -1)
		return GetEntData(client, g_iZombieClassOffset);

	return GetEntProp(client, Prop_Send, "m_zombieClass");
}

stock void RS_AddCommonExpBatch(int client, int hitCount)
{
	if (!rpgson || hitCount <= 0)
		return;
	if (RS_Debug_IsXpLocked(client))
		return;

	int exp = GetConVarInt(ComExp);
	exp = RS_Difficulty_GetPersonalReward(client, exp);

	// 기존 Fireball 로직과 동일하게 첫 일반 좀비의 EXP만 선차감합니다.
	// 이후 전체 적중 수만큼 EXP를 한 번에 합산합니다.
	if (rpgson)
		EXP[client] -= exp;

	int totalExp = exp * hitCount;
	EXP[client] += totalExp;

	int holySymbolBonusPercent = RS_Difficulty_GetHolySymbolBonusPercent(client);
	if (holySymbolBonusPercent > 0)
	{
		// Keep per-target rounding consistent with the single-target reward path.
		float bonusPerHit = float(exp) * float(holySymbolBonusPercent) / 100.0;
		int bonusTotal = RoundToNearest(bonusPerHit) * hitCount;
		EXP[client] += bonusTotal;
	}

	RS_TryLevelUp(client);
	RS_Data_MarkDirty(client);
}

stock void RS_AddCommonExpCached(int client, int exp)
{
	if (!rpgson)
	{
		return;
	}
	exp = RS_Difficulty_GetPersonalReward(client, exp);
	RS_Difficulty_AddExperience(client, exp);
}

stock void RS_AddCommonExp(int client)
{
	if (!rpgson)
	{
		return;
	}

	int exp = GetConVarInt(ComExp);
	exp = RS_Difficulty_GetPersonalReward(client, exp);
	RS_Difficulty_AddExperience(client, exp);
}

stock void RS_AddSpecialExp(int client, int zombieClass)
{
	if (!rpgson)
	{
		return;
	}

	int exp = 0;
	switch (zombieClass)
	{
		case 1: exp = GetConVarInt(SmoExp);
		case 2: exp = GetConVarInt(BooExp);
		case 3: exp = GetConVarInt(HunExp);
		case 4: exp = GetConVarInt(SpiExp);
		case 5: exp = GetConVarInt(JocExp);
		case 6: exp = GetConVarInt(ChaExp);
		case 8: exp = GetConVarInt(TakExp);
		default: return;
	}

	RS_Difficulty_GiveSpecialExperience(client, exp);
}

stock void RS_GiveSpecialKillReward(int client, int target, int zombieClass)
{
	if (!pointson && !rpgson)
	{
		return;
	}

	int point = 0;
	int exp = 0;
	char className[16];

	switch (zombieClass)
	{
		case 1:
		{
			point = GetConVarInt(SmoCoin);
			exp = GetConVarInt(SmoExp);
			strcopy(className, sizeof(className), "스모커");
		}
		case 2:
		{
			point = GetConVarInt(BooCoin);
			exp = GetConVarInt(BooExp);
			strcopy(className, sizeof(className), "부머");
		}
		case 3:
		{
			point = GetConVarInt(HunCoin);
			exp = GetConVarInt(HunExp);
			strcopy(className, sizeof(className), "헌터");
		}
		case 4:
		{
			point = GetConVarInt(SpiCoin);
			exp = GetConVarInt(SpiExp);
			strcopy(className, sizeof(className), "스피터");
		}
		case 5:
		{
			point = GetConVarInt(JocCoin);
			exp = GetConVarInt(JocExp);
			strcopy(className, sizeof(className), "자키");
		}
		case 6:
		{
			point = GetConVarInt(ChaCoin);
			exp = GetConVarInt(ChaExp);
			strcopy(className, sizeof(className), "차져");
		}
		case 8:
		{
			point = GetConVarInt(TakCoin);
			exp = GetConVarInt(TakExp);
			strcopy(className, sizeof(className), "탱크");
		}
		default:
		{
			return;
		}
	}

	point = RS_Difficulty_GetSpecialCoinRewardForPlayer(client, point);

	if (pointson)
	{
		coins[client] += point;
		RS_Data_MarkDirty(client);
		PrintToChat(client, "\x04[RS] \x03%s(\x04%N\x03)처치: \x04%d\x03 코인 \x04%d\x03 EXP 획득",
			className, target, point, RS_Difficulty_GetSpecialRewardForPlayer(client, exp));
	}

	RS_AddSpecialExp(client, zombieClass);
}


// ============================================================
// 썬더 볼트
// ZOOM을 누르면 시전자 주변에 자기장을 만들고,
// 범위 900 안의 특수 감염자 최대 6명에게 하늘에서 번개를 3회 떨어뜨린다.
// ============================================================

stock int AM2_TB_GetLevel(int client)
{
	int level = AM2_LFLv[client];
	if (level < 0)
		level = 0;
	else if (level > RS_AM2_TB_MAX_LEVEL)
		level = RS_AM2_TB_MAX_LEVEL;

	return level;
}

stock float AM2_TB_GetDamage(int client)
{
	return RS_Balance_Skill(RS_SK_ARCHMAGE_AM2_TB_DAMAGE_BASE)
		+ float(Intelligence[client])
		+ (float(AM2_MALv[client]) * RS_Balance_Skill(RS_SK_ARCHMAGE_AM2_TB_DAMAGE_PER_AMP))
		+ (float(reincarnation[client]) * RS_Balance_Skill(RS_SK_ARCHMAGE_AM2_TB_DAMAGE_PER_REBIRTH))
		+ (float(AM2_TB_GetLevel(client)) * RS_Balance_Skill(RS_SK_ARCHMAGE_AM2_TB_DAMAGE_PER_LEVEL));
}

stock float AM2_TB_GetCooldown(int client)
{
	float cooldown = RS_Balance_Skill(RS_SK_ARCHMAGE_AM2_TB_COOLDOWN_BASE)
		- float(AM2_TB_GetLevel(client)) - float(AM2_MALv[client]);
	if (cooldown < 0.0)
		cooldown = 0.0;

	return cooldown;
}

void AM2_TB_RefundOverflow(int client)
{
	if (client < 1 || client > MaxClients || AM2_LFLv[client] <= RS_AM2_TB_MAX_LEVEL)
		return;

	int refund = AM2_LFLv[client] - RS_AM2_TB_MAX_LEVEL;
	AM2_LFLv[client] = RS_AM2_TB_MAX_LEVEL;
	SkillPoint[client] += refund;
	RS_Data_MarkDirty(client);
	PrintToChat(client, "\x04[RS] \x03썬더 볼트 최대 레벨이 40으로 바뀌어 스킬 포인트 \x04%d\x03를 반환했습니다.", refund);
}

void AM2_TB_StopStrikes(int client)
{
	if (client < 1 || client > MaxClients)
		return;

	g_AM2_TBStrike[client] = 0;
	g_bAM2_TBArmed[client] = false;
	g_bAM2_TBFollow[client] = false;
	KillSkillTimer(AM2_LFFieldHandle[client]);
}

void AM2_LF_OnMapStart()
{
	for (int client = 1; client <= MaxClients; client++)
	{
		AM2_LFHandle[client] = INVALID_HANDLE;
		AM2_LFFieldHandle[client] = INVALID_HANDLE;
		g_AM2_TBStrike[client] = 0;
		g_bAM2_TBArmed[client] = false;
		g_bAM2_TBFollow[client] = false;
		AM2_LFEndTime[client] = 0.0;
		AM2_LFNextDamageTime[client] = 0.0;
		AM2_LFBL[client] = false;
		AM2_LFCoolTime[client] = 0.0;
	}
}

void AM2_LF_OnRoundStart()
{
	for (int client = 1; client <= MaxClients; client++)
		AM2_TB_StopStrikes(client);
}

void AM2_LF_OnClientDisconnect(int client)
{
	if (client < 1 || client > MaxClients)
		return;

	AM2_TB_StopStrikes(client);
	KillSkillTimer(AM2_LFHandle[client]);
	AM2_LFBL[client] = false;
	AM2_LFCoolTime[client] = 0.0;
}

void AM2_LF_OnPlayerDeath(int client)
{
	AM2_TB_StopStrikes(client);
}

void AM2_TB_DrawBeam(const float start[3], const float end[3], const int color[4], float life, float width, float amplitude)
{
	TE_SetupBeamPoints(start, end,
		g_BeamSprite, g_HaloSprite,
		0, 18, life, width, width * 0.30, 1, amplitude, color, 0);
	TE_SendToAll();
}

void AM2_TB_GetSkyOrigin(const float ground[3], float sky[3])
{
	float start[3];
	start[0] = ground[0] + GetRandomFloat(-55.0, 55.0);
	start[1] = ground[1] + GetRandomFloat(-55.0, 55.0);
	start[2] = ground[2] + 72.0;

	float end[3];
	end[0] = start[0];
	end[1] = start[1];
	end[2] = start[2] + RS_AM2_TB_SKY_TRACE;

	sky[0] = end[0];
	sky[1] = end[1];
	sky[2] = end[2];

	Handle trace = TR_TraceRayFilterEx(start, end, MASK_SOLID, RayType_EndPoint, TraceEntityFilterPlayer, 0);
	if (trace != INVALID_HANDLE)
	{
		if (TR_DidHit(trace))
		{
			TR_GetEndPosition(sky, trace);
			sky[2] -= 16.0;
			if (sky[2] < start[2] + 220.0)
				sky[2] = start[2] + 220.0;
		}

		CloseHandle(trace);
	}
}

void AM2_TB_BoltSide(const float start[3], const float end[3], float &sideX, float &sideY)
{
	float dirX = end[0] - start[0];
	float dirY = end[1] - start[1];
	float horiz = SquareRoot(dirX * dirX + dirY * dirY);
	if (horiz < 1.0)
	{
		sideX = 1.0;
		sideY = 0.0;
		return;
	}

	sideX = -dirY / horiz;
	sideY = dirX / horiz;
}

void AM2_TB_DrawLightning(
	const float start[3],
	const float end[3],
	int segments,
	float reach,
	float outerWidth,
	float coreWidth,
	float life,
	int branches)
{
	if (segments < 2)
		segments = 2;
	if (segments > 7)
		segments = 7;

	float points[8][3];
	points[0][0] = start[0];
	points[0][1] = start[1];
	points[0][2] = start[2];
	points[segments][0] = end[0];
	points[segments][1] = end[1];
	points[segments][2] = end[2];

	float sideX;
	float sideY;
	AM2_TB_BoltSide(start, end, sideX, sideY);

	for (int i = 1; i < segments; i++)
	{
		float t = float(i) / float(segments);
		float envelope = Sine(t * 3.14159265);
		float kick = reach * envelope;
		float mag = GetRandomFloat(-kick, kick);

		points[i][0] = start[0] + (end[0] - start[0]) * t + sideX * mag;
		points[i][1] = start[1] + (end[1] - start[1]) * t + sideY * mag;
		points[i][2] = start[2] + (end[2] - start[2]) * t + GetRandomFloat(-kick * 0.20, kick * 0.12);
	}

	int outer[4] = {70, 170, 255, 235};
	int core[4] = {235, 250, 255, 255};
	for (int i = 0; i < segments; i++)
	{
		AM2_TB_DrawBeam(points[i], points[i + 1], outer, life, outerWidth, reach * 0.22);
		AM2_TB_DrawBeam(points[i], points[i + 1], core, life * 0.8, coreWidth, reach * 0.08);
	}

	for (int branch = 0; branch < branches; branch++)
	{
		int at = GetRandomInt(1, segments - 1);
		float side = (branch % 2 == 0) ? 1.0 : -1.0;
		float kick = reach * GetRandomFloat(0.7, 1.45);
		float fork[3];
		fork[0] = points[at][0] + sideX * kick * side;
		fork[1] = points[at][1] + sideY * kick * side;
		fork[2] = points[at][2] - GetRandomFloat(reach * 0.35, reach * 1.15);
		AM2_TB_DrawLightning(points[at], fork, 2, reach * 0.40, outerWidth * 0.55, coreWidth * 0.8, life * 0.75, 0);
	}
}

void AM2_TB_DrawShock(const float pos[3], bool thin)
{
	int arcs = thin ? 2 : 4;
	float span = thin ? 16.0 : 34.0;
	float width = thin ? 0.7 : 1.3;
	int color[4] = {190, 235, 255, 220};

	float body[3];
	body[0] = pos[0];
	body[1] = pos[1];
	body[2] = pos[2] + (thin ? 34.0 : 46.0);

	for (int i = 0; i < arcs; i++)
	{
		float from[3];
		float to[3];
		float mid[3];
		from[0] = body[0] + GetRandomFloat(-span, span);
		from[1] = body[1] + GetRandomFloat(-span, span);
		from[2] = body[2] + GetRandomFloat(-12.0, 26.0);
		to[0] = body[0] + GetRandomFloat(-span, span);
		to[1] = body[1] + GetRandomFloat(-span, span);
		to[2] = body[2] + GetRandomFloat(-18.0, 20.0);
		mid[0] = (from[0] + to[0]) * 0.5 + GetRandomFloat(-8.0, 8.0);
		mid[1] = (from[1] + to[1]) * 0.5 + GetRandomFloat(-8.0, 8.0);
		mid[2] = (from[2] + to[2]) * 0.5 + GetRandomFloat(6.0, 18.0);
		AM2_TB_DrawBeam(from, mid, color, 0.12, width, 9.0);
		AM2_TB_DrawBeam(mid, to, color, 0.12, width * 0.7, 6.0);
	}
}

void AM2_TB_SpawnLightningBranch(const float pos[3], float duration)
{
	int particle = CreateEntityByName("info_particle_system");
	if (particle == -1 || !IsValidEntity(particle))
		return;

	float angles[3];
	angles[0] = 0.0;
	angles[1] = GetRandomFloat(0.0, 360.0);
	angles[2] = 0.0;

	DispatchKeyValue(particle, "effect_name", "storm_lightning_01_branch_01");
	DispatchSpawn(particle);
	ActivateEntity(particle);
	TeleportEntity(particle, pos, angles, NULL_VECTOR);
	AcceptEntityInput(particle, "Start");

	CreateTimer(duration, AM2_TB_RemoveParticle, EntIndexToEntRef(particle), TIMER_FLAG_NO_MAPCHANGE);
}

public Action AM2_TB_RemoveParticle(Handle timer, any ref)
{
	int particle = EntRefToEntIndex(ref);
	if (particle != INVALID_ENT_REFERENCE && particle > MaxClients && IsValidEntity(particle))
		AcceptEntityInput(particle, "Kill");

	return Plugin_Stop;
}

void AM2_TB_SpawnBoltParticles(const float sky[3], const float hit[3])
{
	AM2_TB_SpawnLightningBranch(hit, 0.70);

	float mid[3];
	float high[3];
	for (int axis = 0; axis < 3; axis++)
	{
		mid[axis] = hit[axis] + (sky[axis] - hit[axis]) * 0.28;
		high[axis] = hit[axis] + (sky[axis] - hit[axis]) * 0.55;
	}

	AM2_TB_SpawnLightningBranch(mid, 0.55);
	AM2_TB_SpawnLightningBranch(high, 0.45);
}

void AM2_TB_DrawSkyBolt(const float sky[3], const float hit[3])
{
	AM2_TB_DrawLightning(sky, hit, 6, 84.0, 4.8, 1.5, 0.28, 2);
	AM2_TB_SpawnBoltParticles(sky, hit);
}

void AM2_TB_PlayImpact(const float pos[3])
{
	float body[3];
	body[0] = pos[0];
	body[1] = pos[1];
	body[2] = pos[2] + 40.0;

	int cyan[4] = {0, 220, 255, 235};
	int skyBlue[4] = {135, 206, 250, 210};
	int blue[4] = {40, 110, 255, 200};

	TE_SetupBeamRingPoint(body, 18.0, 120.0,
		g_BeamSprite, g_HaloSprite,
		0, 20, 0.32, 9.0, 0.8, cyan, 150, 0);
	TE_SendToAll();

	TE_SetupBeamRingPoint(body, 10.0, 56.0,
		g_BeamSprite, g_HaloSprite,
		0, 16, 0.24, 5.0, 0.3, skyBlue, 110, 0);
	TE_SendToAll();

	TE_SetupBeamRingPoint(body, 6.0, 28.0,
		g_BeamSprite, g_HaloSprite,
		0, 12, 0.18, 3.0, 0.0, blue, 80, 0);
	TE_SendToAll();

	TE_SetupGlowSprite(body, g_GlowSprite, 0.42, 2.4, 235);
	TE_SendToAll();

	float sparkDir[3];
	sparkDir[0] = GetRandomFloat(-1.0, 1.0);
	sparkDir[1] = GetRandomFloat(-1.0, 1.0);
	sparkDir[2] = GetRandomFloat(0.2, 1.0);
	TE_SetupSparks(body, sparkDir, 90, 5);
	TE_SendToAll();

	Create_Particle("electrical_arc_01_system", body, 0.45);
}

void AM2_TB_PlayField(const float origin[3], int strikeIndex)
{
	float center[3];
	center[0] = origin[0];
	center[1] = origin[1];
	center[2] = origin[2] + 10.0;

	int skyBlue[4] = {135, 206, 250, 220};
	int cyan[4] = {0, 210, 255, 235};
	int blue[4] = {30, 90, 255, 210};

	float pulse = 140.0 + float(strikeIndex) * 55.0;
	TE_SetupBeamRingPoint(center, 24.0, pulse,
		g_BeamSprite, g_HaloSprite,
		0, 18, 0.38, 11.0, 1.0, cyan, 170, 0);
	TE_SendToAll();

	TE_SetupBeamRingPoint(center, pulse * 0.35, pulse * 1.45,
		g_BeamSprite, g_HaloSprite,
		0, 12, 0.42, 7.0, 0.5, skyBlue, 120, 0);
	TE_SendToAll();

	TE_SetupBeamRingPoint(center, 8.0, 72.0,
		g_BeamSprite, g_HaloSprite,
		0, 22, 0.28, 4.5, 0.0, blue, 100, 0);
	TE_SendToAll();

	float pillarTop[3];
	pillarTop[0] = center[0];
	pillarTop[1] = center[1];
	pillarTop[2] = center[2] + 260.0;

	AM2_TB_DrawLightning(pillarTop, center, 4, 40.0, 3.2, 1.1, 0.22, 1);
	AM2_TB_SpawnLightningBranch(center, 0.55);

	TE_SetupGlowSprite(center, g_GlowSprite, 0.36, 1.8, 190);
	TE_SendToAll();
}

void AM2_TB_CollectTargets(const float center[3], int targets[RS_AM2_TB_MAX_TARGETS], int &count)
{
	count = 0;
	float bestDist[RS_AM2_TB_MAX_TARGETS];
	float rangeSq = RS_AM2_TB_RANGE * RS_AM2_TB_RANGE;
	int maxTargets = RS_Balance_SkillInt(RS_SK_ARCHMAGE_AM2_TB_MAX_TARGETS);
	if (maxTargets > RS_AM2_TB_MAX_TARGETS)
		maxTargets = RS_AM2_TB_MAX_TARGETS;
	if (maxTargets < 1)
		maxTargets = 1;

	for (int i = 0; i < maxTargets; i++)
	{
		targets[i] = -1;
		bestDist[i] = rangeSq;
	}

	for (int target = 1; target <= MaxClients; target++)
	{
		if (!IsValidAliveInfected(target))
			continue;

		float pos[3];
		GetClientAbsOrigin(target, pos);

		float dx = pos[0] - center[0];
		float dy = pos[1] - center[1];
		float dz = pos[2] - center[2];
		float distSq = dx * dx + dy * dy + dz * dz;
		if (distSq > rangeSq)
			continue;

		int slot = -1;
		for (int i = 0; i < maxTargets; i++)
		{
			if (targets[i] == -1 || distSq < bestDist[i])
			{
				slot = i;
				break;
			}
		}

		if (slot == -1)
			continue;

		for (int i = maxTargets - 1; i > slot; i--)
		{
			targets[i] = targets[i - 1];
			bestDist[i] = bestDist[i - 1];
		}

		targets[slot] = target;
		bestDist[slot] = distSq;
		if (count < maxTargets)
			count++;
	}
}

void AM2_TB_DoStrike(int client)
{
	if (!RS_IsValidCaster(client) || GetClientTeam(client) != TEAM_SURVIVOR)
		return;

	float origin[3];
	if (g_bAM2_TBFollow[client])
		GetClientAbsOrigin(client, origin);
	else
	{
		origin[0] = g_fAM2_TBCenter[client][0];
		origin[1] = g_fAM2_TBCenter[client][1];
		origin[2] = g_fAM2_TBCenter[client][2];
	}

	int strikeIndex = g_AM2_TBStrike[client];
	AM2_TB_PlayField(origin, strikeIndex);

	int targets[RS_AM2_TB_MAX_TARGETS];
	int count;
	AM2_TB_CollectTargets(origin, targets, count);

	float damage = AM2_TB_GetDamage(client);
	float rangeSq = RS_AM2_TB_RANGE * RS_AM2_TB_RANGE;

	for (int i = 0; i < count; i++)
	{
		int target = targets[i];
		if (!IsValidAliveInfected(target))
			continue;

		float pos[3];
		GetClientAbsOrigin(target, pos);

		float hit[3];
		hit[0] = pos[0];
		hit[1] = pos[1];
		hit[2] = pos[2] + 52.0;

		float sky[3];
		AM2_TB_GetSkyOrigin(pos, sky);
		AM2_TB_DrawSkyBolt(sky, hit);
		AM2_TB_DrawShock(pos, false);
		AM2_TB_PlayImpact(pos);

		SDKHooks_TakeDamage(target, client, client, damage, DMG_SHOCK);
	}

	int commonHits = AM2_TB_DamageCommons(client, origin, rangeSq, damage);
	if (count <= 0 && commonHits <= 0 && strikeIndex == 1)
		PrintToChat(client, "\x04[RS] \x03범위 안에 적이 없습니다.");

	int soundIndex = GetRandomInt(0, sizeof(g_sAM2_TBSounds) - 1);
	EmitSoundToAll(g_sAM2_TBSounds[soundIndex], client);
	if (count > 0 && IsClientInGame(targets[0]))
	{
		soundIndex = GetRandomInt(0, sizeof(g_sAM2_TBSounds) - 1);
		EmitSoundToAll(g_sAM2_TBSounds[soundIndex], targets[0]);
	}
}

int AM2_TB_DamageCommons(int client, const float origin[3], float rangeSq, float damage)
{
	int commonHits = 0;
	int entity = -1;

	while ((entity = FindEntityByClassname(entity, "infected")) != -1)
	{
		if (!IsValidEntity(entity) || GetEntProp(entity, Prop_Data, "m_iHealth") <= 0)
			continue;

		float pos[3];
		GetEntPropVector(entity, Prop_Send, "m_vecOrigin", pos);

		float dx = pos[0] - origin[0];
		float dy = pos[1] - origin[1];
		float dz = pos[2] - origin[2];
		if ((dx * dx + dy * dy + dz * dz) > rangeSq)
			continue;

		float hit[3];
		hit[0] = pos[0];
		hit[1] = pos[1];
		hit[2] = pos[2] + 36.0;

		float sky[3];
		AM2_TB_GetSkyOrigin(pos, sky);
		AM2_TB_DrawLightning(sky, hit, 4, 46.0, 1.7, 0.65, 0.16, 1);
		AM2_TB_DrawShock(pos, true);
		AM2_TB_SpawnLightningBranch(hit, 0.40);

		SDKHooks_TakeDamage(entity, client, client, damage, DMG_SHOCK);
		commonHits++;
	}

	return commonHits;
}

public Action AM2_TB_StrikeTimer(Handle timer, any userid)
{
	int client = GetClientOfUserId(userid);
	if (client < 1 || client > MaxClients || !IsClientInGame(client) || !IsPlayerAlive(client))
	{
		if (client > 0 && client <= MaxClients)
		{
			AM2_LFFieldHandle[client] = INVALID_HANDLE;
			g_AM2_TBStrike[client] = 0;
		}

		return Plugin_Stop;
	}

	if (AM2_LFFieldHandle[client] != timer || g_AM2_TBStrike[client] <= 0)
	{
		AM2_LFFieldHandle[client] = INVALID_HANDLE;
		g_AM2_TBStrike[client] = 0;
		return Plugin_Stop;
	}

	g_AM2_TBStrike[client]++;
	if (g_AM2_TBStrike[client] > RS_AM2_TB_HIT_COUNT)
	{
		AM2_LFFieldHandle[client] = INVALID_HANDLE;
		g_AM2_TBStrike[client] = 0;
		return Plugin_Stop;
	}

	AM2_TB_DoStrike(client);

	if (g_AM2_TBStrike[client] >= RS_AM2_TB_HIT_COUNT)
	{
		AM2_LFFieldHandle[client] = INVALID_HANDLE;
		g_AM2_TBStrike[client] = 0;
		return Plugin_Stop;
	}

	return Plugin_Continue;
}

void AM2_TB_BeginStrikes(int client, const float center[3], bool followCaster)
{
	g_bAM2_TBArmed[client] = false;
	g_bAM2_TBFollow[client] = followCaster;
	g_fAM2_TBCenter[client][0] = center[0];
	g_fAM2_TBCenter[client][1] = center[1];
	g_fAM2_TBCenter[client][2] = center[2];

	g_AM2_TBStrike[client] = 1;
	AM2_TB_DoStrike(client);

	if (!IsClientInGame(client) || !IsPlayerAlive(client))
	{
		g_AM2_TBStrike[client] = 0;
		g_bAM2_TBFollow[client] = false;
		return;
	}

	KillSkillTimer(AM2_LFFieldHandle[client]);
	AM2_LFFieldHandle[client] = CreateTimer(
		RS_AM2_TB_HIT_INTERVAL,
		AM2_TB_StrikeTimer,
		GetClientUserId(client),
		TIMER_REPEAT | TIMER_FLAG_NO_MAPCHANGE
	);

	if (followCaster)
		PrintToChat(client, "\x04[RS] \x04썬더 볼트\x03가 자신의 주변에 시전되었습니다.");
	else
		PrintToChat(client, "\x04[RS] \x04썬더 볼트\x03가 조준 위치에 시전되었습니다.");
}

void AM2_TB_Arm(int client)
{
	if (JD2[client] != 4
		|| SkillConfirm[client] != RS_SKILL_CONFIRM_LIGHTNING_FIELD
		|| AM2_LFLv[client] <= 0)
	{
		return;
	}

	AM2_TB_RefundOverflow(client);

	if (g_AM2_TBStrike[client] > 0 && AM2_LFFieldHandle[client] != INVALID_HANDLE)
		return;

	if (g_AM2_TBStrike[client] > 0)
		g_AM2_TBStrike[client] = 0;

	bool onCooldown = (AM2_LFCoolTime[client] > GetGameTime());
	if (!AM2_LFBL[client] && onCooldown)
	{
		PrintToChat(client, "\x04[RS] \x03썬더 볼트 재사용 대기시간: \x04%.0f\x03초", AM2_LFCoolTime[client] - GetGameTime());
		return;
	}

	AM2_LFBL[client] = false;
	g_bAM2_TBArmed[client] = true;

	float cooldown = AM2_TB_GetCooldown(client);
	float adjustedCooldown = RS_Rebirth_ModifyCooldown(client, cooldown);
	KillSkillTimer(AM2_LFHandle[client]);

	if (adjustedCooldown > 0.0)
		AM2_LFHandle[client] = CreateTimer(adjustedCooldown, AM2_LFDelay, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);
	else
		AM2_LFBL[client] = true;

	SetSkillCooldown(client, cooldown, AM2_LFCoolTime[client]);

	PrintToChat(client, "\x04[RS] \x03공격키를 누르면 조준 위치에 \x04썬더 볼트\x03가 시전됩니다.");
	PrintToChat(client, "\x04[RS] \x03ZOOM을 다시 누르면 자신의 주변에 시전됩니다.");
	PrintToChat(client, "\x04[RS] \x03재사용 대기시간:\x04 %.0f \x03초", adjustedCooldown);
}

void AM2_TB_OnWeaponFire(int client)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client) || !IsPlayerAlive(client))
		return;

	if (!g_bAM2_TBArmed[client] || g_AM2_TBStrike[client] > 0)
		return;

	if (GetClientTeam(client) != TEAM_SURVIVOR
		|| JD2[client] != 4
		|| SkillConfirm[client] != RS_SKILL_CONFIRM_LIGHTNING_FIELD
		|| AM2_LFLv[client] <= 0)
	{
		return;
	}

	GetTracePosition(client);
	EmitAmbientSound(SOUND_TRACING, trsPos[client], client);
	CreateLaserEffect(client, 0, 210, 255, 230, 0.45, 0.2, 0);
	CreateSparkEffect(client, 80, 4);

	float center[3];
	center[0] = trsPos[client][0];
	center[1] = trsPos[client][1];
	center[2] = trsPos[client][2];
	AM2_TB_BeginStrikes(client, center, false);
}

void AM2_LF_OnRunCmd(int client, int buttons, bool zoomPressed)
{
	if (!zoomPressed || client < 1 || client > MaxClients || !IsClientInGame(client)
		|| !IsPlayerAlive(client) || GetClientTeam(client) != TEAM_SURVIVOR)
	{
		return;
	}

	if ((buttons & IN_ZOOM) == 0)
		return;

	if (g_bAM2_TBArmed[client])
	{
		if (g_AM2_TBStrike[client] > 0)
			return;

		float origin[3];
		GetClientAbsOrigin(client, origin);
		AM2_TB_BeginStrikes(client, origin, true);
		return;
	}

	AM2_TB_Arm(client);
}

public void MoveTracePosition(int client, int min, int max)
{
	if (!RS_IsValidCaster(client))
	{
		return;
	}

	int point = GetRandomInt(1, 4);
	float xOffset = float(GetRandomInt(min, max));
	float yOffset = float(GetRandomInt(min, max));

	switch (point)
	{
		case 1:
		{
			trsPos[client][0] -= xOffset;
			trsPos[client][1] += yOffset;
		}
		case 2:
		{
			trsPos[client][0] += xOffset;
			trsPos[client][1] += yOffset;
		}
		case 3:
		{
			trsPos[client][0] -= xOffset;
			trsPos[client][1] -= yOffset;
		}
		case 4:
		{
			trsPos[client][0] += xOffset;
			trsPos[client][1] -= yOffset;
		}
	}
}
