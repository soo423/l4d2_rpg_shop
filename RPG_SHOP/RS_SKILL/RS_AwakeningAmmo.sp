// 각성탄: 30초 동안 탄환을 가공 파편탄으로 바꾼다.
// 고성능 각성탄이 있으면 같은 착탄에 소형 작약이 추가된다.
#define RS_MA1_CHARGE_INTERVAL RS_Balance_Skill(RS_SK_MEISTER_MA2_HPW_CHARGE_INTERVAL)
#define RS_MA1_GLOW_COLOR (255 | (210 << 8) | (140 << 16))
#define RS_MA2_HPW_EXPLOSIVE_LEVEL 15

void CreatePowerEnhanceGlow(int client)
{
	if(client < 1 || client > MaxClients || !IsClientInGame(client))
		return;

	if(!g_bMA1_PWGlowApplied[client])
	{
		MA1_PWPrevGlowType[client] = GetEntProp(client, Prop_Send, "m_iGlowType");
		MA1_PWPrevGlowColor[client] = GetEntProp(client, Prop_Send, "m_glowColorOverride");
		MA1_PWPrevGlowRange[client] = GetEntProp(client, Prop_Send, "m_nGlowRange");
		g_bMA1_PWGlowApplied[client] = true;
	}

	SetEntProp(client, Prop_Send, "m_iGlowType", 3);
	SetEntProp(client, Prop_Send, "m_glowColorOverride", RS_MA1_GLOW_COLOR);
	SetEntProp(client, Prop_Send, "m_nGlowRange", 0);
}

void RemovePowerEnhanceGlow(int client)
{
	if(client < 1 || client > MaxClients || !g_bMA1_PWGlowApplied[client])
		return;

	if(IsClientInGame(client))
	{
		SetEntProp(client, Prop_Send, "m_iGlowType", MA1_PWPrevGlowType[client]);
		SetEntProp(client, Prop_Send, "m_glowColorOverride", MA1_PWPrevGlowColor[client]);
		SetEntProp(client, Prop_Send, "m_nGlowRange", MA1_PWPrevGlowRange[client]);
	}
	g_bMA1_PWGlowApplied[client] = false;
}

stock void RS_Awakening_Precache()
{
	PrecacheSound("weapons/fx/rics/ric1.wav", true);
	PrecacheSound("weapons/fx/rics/ric2.wav", true);
	PrecacheSound("weapons/fx/rics/ric3.wav", true);
	PrecacheSound("weapons/fx/rics/ric4.wav", true);
	PrecacheSound("weapons/fx/rics/ric5.wav", true);
	PrecacheSound("weapons/hegrenade/explode3.wav", true);
	PrecacheSound("weapons/hegrenade/explode4.wav", true);
	PrecacheSound("weapons/hegrenade/explode5.wav", true);
	PrecacheParticle("missile_hit1");
	PrecacheParticle("embers_small_01");
}

// 탄약 강화 쿨타임 종료
public Action:MA1_PWDelay(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if(client < 1 || client > MaxClients)
		return Plugin_Stop;
	MA1_PWHandle[client] = INVALID_HANDLE;

	MA1_PWBL[client] = true;
	if(IsClientInGame(client) && !IsFakeClient(client))
		PrintToChat(client, "\x04[RS] \x03각성탄\x03을 다시 사용할 수 있습니다.");
	return Plugin_Stop;
}

// 탄약 강화(각성탄) 버프 지속 시간 종료 알림
// 재사용 대기시간(MA1_PWDelay)과는 별개로, 버프가 실제로 꺼지는 시점을 정확히 알린다.
public Action:MA1_PWBuffEnd(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if(client < 1 || client > MaxClients)
		return Plugin_Stop;
	MA1_PWBuffEndHandle[client] = INVALID_HANDLE;

	RS_MA2_HPW_StopAmmoSequence(client);

	MA1_PWActive[client] = false;
	RemovePowerEnhanceGlow(client);

	if(IsClientInGame(client) && !IsFakeClient(client))
		PrintToChat(client, "\x04[RS] \x03탄약 강화: \x04각성탄\x03의 지속 시간이 종료되었습니다.");

	return Plugin_Stop;
}

// 이전 번개 빔 엔티티를 정리하던 자리. 가공 파편탄은 임시 엔티티만 사용한다.
stock PowerEnhance_ClearPersistentBeam(client)
{
	if (client < 1 || client > MaxClients)
		return;
}

// 탄약 강화 액티브 중 발사: 가공 파편 + 고성능 작약
// 파편 판정은 조준 대상 하나다. 작약의 범위 검색은 0.5초마다만 한다.
stock PowerEnhance_OnWeaponFire(int client)
{
	if (client < 1 || client > MaxClients)
		return;

	if (!IsClientInGame(client) || IsFakeClient(client))
		return;

	if (!IsPlayerAlive(client))
		return;

	float now = GetGameTime();
	if (now < g_flPowerEnhanceNextFire[client])
		return;

	g_flPowerEnhanceNextFire[client] = now + POWERENHANCE_FIRE_INTERVAL;

	float eyePos[3];
	float eyeAng[3];
	float hitPos[3];
	int hitEntity = -1;

	GetClientEyePosition(client, eyePos);
	GetClientEyeAngles(client, eyeAng);

	Handle trace = TR_TraceRayFilterEx(
		eyePos,
		eyeAng,
		MASK_SHOT,
		RayType_Infinite,
		TraceRayFilter_PowerEnhance,
		client
	);

	if (trace != INVALID_HANDLE)
	{
		if (TR_DidHit(trace))
		{
			TR_GetEndPosition(hitPos, trace);
			hitEntity = TR_GetEntityIndex(trace);
		}
		else
		{
			float direction[3];
			GetAngleVectors(eyeAng, direction, NULL_VECTOR, NULL_VECTOR);
			hitPos[0] = eyePos[0] + direction[0] * 500.0;
			hitPos[1] = eyePos[1] + direction[1] * 500.0;
			hitPos[2] = eyePos[2] + direction[2] * 500.0;
		}
		CloseHandle(trace);
	}
	else
	{
		float direction[3];
		GetAngleVectors(eyeAng, direction, NULL_VECTOR, NULL_VECTOR);
		hitPos[0] = eyePos[0] + direction[0] * 500.0;
		hitPos[1] = eyePos[1] + direction[1] * 500.0;
		hitPos[2] = eyePos[2] + direction[2] * 500.0;
	}

	RS_MA1_CreateFragmentEffect(client, hitPos);
	RS_MA1_ApplyFragmentHit(client, hitEntity);

	if (now >= g_flPowerEnhanceNextCharge[client])
	{
		g_flPowerEnhanceNextCharge[client] = now + RS_MA1_CHARGE_INTERVAL;
		RS_MA1_ApplyCharge(client, hitPos);
	}
}

void RS_MA1_CreateFragmentEffect(int client, float hitPos[3])
{
	trsPos[client][0] = hitPos[0];
	trsPos[client][1] = hitPos[1];
	trsPos[client][2] = hitPos[2];

	CreateLaserEffect(client, 255, 200, 120, 220, 0.35, 0.08, 0);
	CreateSparkEffect(client, 6, 1);

	if (g_GlowSprite)
	{
		TE_SetupGlowSprite(hitPos, g_GlowSprite, 0.12, 0.6, 160);
		TE_SendToAll();
	}

	if (g_BeamSprite)
	{
		float eyeAng[3];
		float right[3];
		float up[3];
		float shard[3];
		int color[4];
		float distance = GetRandomFloat(10.0, 18.0);
		float side = GetRandomFloat(-1.0, 1.0);

		GetClientEyeAngles(client, eyeAng);
		GetAngleVectors(eyeAng, NULL_VECTOR, right, up);
		shard[0] = hitPos[0] + right[0] * side * distance + up[0] * distance * 0.35;
		shard[1] = hitPos[1] + right[1] * side * distance + up[1] * distance * 0.35;
		shard[2] = hitPos[2] + right[2] * side * distance + up[2] * distance * 0.35;
		color[0] = 255;
		color[1] = 180;
		color[2] = 80;
		color[3] = 70;
		TE_SetupBeamPoints(hitPos, shard, g_BeamSprite, 0, 0, 0, 0.05, 0.12, 0.04, 1, 0.0, color, 0);
		TE_SendToAll();
	}

	char sound[64];
	Format(sound, sizeof(sound), "weapons/fx/rics/ric%d.wav", GetRandomInt(1, 5));
	EmitAmbientSound(sound, hitPos, client, SNDLEVEL_NORMAL, SND_NOFLAGS, 0.3);
}

void RS_MA1_ApplyFragmentHit(int client, int hitEntity)
{
	if (hitEntity < 1 || !IsValidEntity(hitEntity))
		return;

	int chip = RS_MA1_FragmentDamage(client);
	int executeHealth = RS_MA1_FragmentExecuteHealth(client);

	if (hitEntity <= MaxClients)
	{
		if (!IsClientInGame(hitEntity) || !IsPlayerAlive(hitEntity))
			return;
		if (GetClientTeam(hitEntity) != TEAM_INFECTED || IsPlayerGhost(hitEntity))
			return;
		if (chip > 0)
		{
			SetGiveDamage(client, hitEntity, chip);
		}
		return;
	}

	if (!HasEntProp(hitEntity, Prop_Data, "m_iHealth"))
		return;

	int health = GetEntProp(hitEntity, Prop_Data, "m_iHealth");
	if (health <= 0)
		return;

	char classname[64];
	GetEntityClassname(hitEntity, classname, sizeof(classname));

	int damage = 0;
	if (StrEqual(classname, "infected", false))
	{
		damage = (health <= executeHealth) ? health : chip;
	}
	else if (StrEqual(classname, "witch", false))
	{
		damage = chip;
	}

	if (damage > 0)
	{
		RPG_ApplyEntityDamage(client, hitEntity, damage);
	}
}

void RS_MA1_ApplyCharge(int client, float pos[3])
{
	if (client < 1 || client > MaxClients || JD2[client] != 6 || MA2_HPWLv[client] <= 0)
		return;

	int damage = RS_MA2_ChargeDamage(client);
	float radius = RS_MA2_ChargeRadius(client);
	if (damage < 1 || radius <= 0.0)
		return;

	RS_MA1_CreateChargeEffect(pos, radius, MA2_HPWLv[client] >= RS_MA2_HPW_EXPLOSIVE_LEVEL);

	float radiusSquared = radius * radius;
	float targetPos[3];
	for (int target = 1; target <= MaxClients; target++)
	{
		if (!IsClientInGame(target) || !IsPlayerAlive(target)
			|| GetClientTeam(target) != TEAM_INFECTED || IsPlayerGhost(target))
			continue;

		GetClientAbsOrigin(target, targetPos);
		targetPos[2] += 36.0;
		if (GetVectorDistance(pos, targetPos, true) > radiusSquared)
			continue;

		SetGiveDamage(client, target, damage);
	}

	RS_MA1_ChargeClass(client, pos, radiusSquared, damage, "infected");
	RS_MA1_ChargeClass(client, pos, radiusSquared, damage, "witch");
}

void RS_MA1_ChargeClass(int client, float pos[3], float radiusSquared, int damage, const char[] classname)
{
	int entity = -1;
	float targetPos[3];
	while ((entity = FindEntityByClassname(entity, classname)) != -1)
	{
		if (!IsValidEntity(entity) || !HasEntProp(entity, Prop_Data, "m_iHealth"))
			continue;
		if (GetEntProp(entity, Prop_Data, "m_iHealth") <= 0)
			continue;

		GetEntPropVector(entity, Prop_Send, "m_vecOrigin", targetPos);
		targetPos[2] += 24.0;
		if (GetVectorDistance(pos, targetPos, true) > radiusSquared)
			continue;

		RPG_ApplyEntityDamage(client, entity, damage);
	}
}

void RS_MA1_CreateChargeEffect(float pos[3], float radius, bool explosive)
{
	float visualRadius = radius * 0.35;
	if (visualRadius < 16.0)
		visualRadius = 16.0;
	if (visualRadius > 36.0)
		visualRadius = 36.0;

	int color[4];
	color[0] = 255;
	color[1] = 170;
	color[2] = 70;
	color[3] = explosive ? 90 : 60;
	if (g_BeamSprite && g_HaloSprite)
	{
		TE_SetupBeamRingPoint(pos, 4.0, visualRadius,
			g_BeamSprite, g_HaloSprite, 0, 6, 0.08, 0.35, 0.0, color, 0, 0);
		TE_SendToAll();
	}

	TE_SetupSparks(pos, NULL_VECTOR, 1, 1);
	TE_SendToAll();

	char explode[64];
	Format(explode, sizeof(explode), "weapons/hegrenade/explode%d.wav", GetRandomInt(3, 5));
	EmitAmbientSound(explode, pos, SOUND_FROM_WORLD, SNDLEVEL_NORMAL, SND_NOFLAGS, 0.15);
}

public bool:TraceRayFilter_PowerEnhance(entity, contentsMask, any:data)
{
	if(entity == data)
		return false;
	return true;
}

stock int RS_MA1_FragmentDamage(int client)
{
	int intelligence = 0;
	if (client >= 1 && client <= MaxClients)
		intelligence = Intelligence[client];
	if (intelligence < 0)
		intelligence = 0;
	return intelligence * 2;
}

stock int RS_MA1_FragmentExecuteHealth(int client)
{
	int intelligence = 0;
	if (client >= 1 && client <= MaxClients)
		intelligence = Intelligence[client];
	if (intelligence < 0)
		intelligence = 0;
	return 40 + intelligence;
}

stock int RS_MA2_ChargeLevel(int client)
{
	int level = 0;
	if (client >= 1 && client <= MaxClients)
		level = MA2_HPWLv[client];
	if (level < 0)
		level = 0;
	if (level > RS_Balance_SkillInt(RS_SK_MEISTER_MA2_HPW_MAX_LEVEL))
		level = RS_Balance_SkillInt(RS_SK_MEISTER_MA2_HPW_MAX_LEVEL);
	return level;
}

stock int RS_MA2_ChargeDamage(int client)
{
	int intelligence = 0;
	if (client >= 1 && client <= MaxClients)
		intelligence = Intelligence[client];
	if (intelligence < 0)
		intelligence = 0;
	return RS_Balance_SkillInt(RS_SK_MEISTER_MA2_HPW_DAMAGE_BASE)
		+ (RS_MA2_ChargeLevel(client) * RS_Balance_SkillInt(RS_SK_MEISTER_MA2_HPW_DAMAGE_PER_LEVEL))
		+ intelligence;
}

stock float RS_MA2_ChargeRadius(int client)
{
	float radius = RS_Balance_Skill(RS_SK_MEISTER_MA2_HPW_RADIUS_BASE) + float(RS_MA2_ChargeLevel(client));
	float radiusMax = RS_Balance_Skill(RS_SK_MEISTER_MA2_HPW_RADIUS_MAX);
	if (radius > radiusMax)
		radius = radiusMax;
	return radius;
}


// ============================================================
// 마이스터 1차(JD==6) 탄약 강화(AmmoUP) ↔ 탄약 강화(MA1_PWLv) 연동
// - 패시브: max(MA1_PWLv, AmmoUP) 티어 추가 피해 (상시)
// - 액티브: 30초간 가공 파편탄. 고성능 각성탄은 0.5초마다 작약을 추가
// ============================================================
stock GetMerchantAmmoLevel(client)
{
	if(client < 1 || client > MaxClients)
		return 0;
	if(JD[client] != 6)
		return 0;

	new lv = MA1_PWLv[client];
	if(AmmoUP[client] > lv)
		lv = AmmoUP[client];
	return lv;
}

// 탄약 강화 액티브 버프 중인지
stock bool:IsPowerEnhanceActive(client)
{
	if(client < 1 || client > MaxClients)
		return false;
	if(!MA1_PWActive[client])
		return false;
	if(GetGameTime() >= MA1_PWEndTime[client])
	{
		MA1_PWActive[client] = false;
		return false;
	}
	return true;
}

stock GetAmmoEffectTier(level)
{
	if(level < 1)
		return 0;
	int tierLevels = RS_Balance_SkillInt(RS_SK_MEISTER_MA1_PW_TIER_LEVELS);
	if (tierLevels < 1)
		tierLevels = 1;
	new tier = level / tierLevels;
	if(tier < 1)
		tier = 1;
	int tierMax = RS_Balance_SkillInt(RS_SK_MEISTER_MA1_PW_TIER_MAX);
	if(tier > tierMax)
		tier = tierMax;
	return tier;
}

stock Float:GetAmmoDamageMul(tier)
{
	if(tier < 1)
		return 0.0;
	int tierMax = RS_Balance_SkillInt(RS_SK_MEISTER_MA1_PW_TIER_MAX);
	if(tier > tierMax)
		tier = tierMax;
	return float(tier) * RS_Balance_Skill(RS_SK_MEISTER_MA1_PW_TIER_DAMAGE);
}

stock PlayAmmoUPFireEffect(client, tier)
{
	if(client < 1 || client > MaxClients || tier < 1)
		return;

	GetTracePosition(client);

	// 40레벨(티어 8) 이상: 빨강~흰색(강화) 중 무작위
	new effectTier = tier;
	if(tier >= 8)
	{
		effectTier = GetRandomInt(1, 8);
	}

	if(effectTier == 1)
	{
		CreateLaserEffect(client, 255, 0, 0, 255, 0.5, 0.5, 0);
		CreateSparkEffect(client, 50, 5);
	}
	else if(effectTier == 2)
	{
		CreateLaserEffect(client, 255, 100, 0, 255, 0.5, 0.5, 0);
		CreateSparkEffect(client, 50, 5);
	}
	else if(effectTier == 3)
	{
		CreateLaserEffect(client, 255, 255, 0, 255, 0.5, 0.5, 0);
		CreateSparkEffect(client, 50, 5);
	}
	else if(effectTier == 4)
	{
		CreateLaserEffect(client, 0, 255, 0, 255, 0.5, 0.5, 0);
		CreateSparkEffect(client, 50, 5);
	}
	else if(effectTier == 5)
	{
		CreateLaserEffect(client, 0, 0, 255, 255, 0.5, 0.5, 0);
		CreateSparkEffect(client, 50, 5);
	}
	else if(effectTier == 6)
	{
		CreateLaserEffect(client, 255, 0, 255, 255, 0.5, 0.5, 0);
		CreateSparkEffect(client, 50, 5);
	}
	else if(effectTier == 7)
	{
		CreateLaserEffect(client, 255, 255, 255, 255, 0.5, 0.5, 0);
		CreateSparkEffect(client, 100, 5);
	}
	else
	{
		CreateLaserEffect(client, 255, 255, 255, 255, 1.0, 0.5, 0);
		CreateSparkEffect(client, 500, 10);
	}
}

//사용 가능한 무기
stock bool:IsAmmoUPWeapon(const String:weaponname[])
{
	return (
		StrEqual(weaponname, "weapon_autoshotgun", false) ||
		StrEqual(weaponname, "weapon_rifle", false) ||
		StrEqual(weaponname, "weapon_rifle_ak47", false) ||
		StrEqual(weaponname, "weapon_rifle_desert", false) ||
		StrEqual(weaponname, "weapon_rifle_sg552", false) ||
		StrEqual(weaponname, "weapon_smg", false) ||
		StrEqual(weaponname, "weapon_smg_silenced", false) ||
		StrEqual(weaponname, "weapon_smg_mp5", false) ||
		StrEqual(weaponname, "weapon_pumpshotgun", false) ||
		StrEqual(weaponname, "weapon_shotgun_chrome", false) ||
		StrEqual(weaponname, "weapon_shotgun_spas", false) ||
		StrEqual(weaponname, "weapon_hunting_rifle", false) ||
		StrEqual(weaponname, "weapon_sniper_military", false) ||
		StrEqual(weaponname, "weapon_sniper_awp", false) ||
		StrEqual(weaponname, "weapon_sniper_scout", false) ||
		StrEqual(weaponname, "weapon_rifle_m60", false) ||
		StrEqual(weaponname, "weapon_grenade_launcher", false) ||
		StrEqual(weaponname, "weapon_pistol_magnum", false) ||
		StrEqual(weaponname, "weapon_pistol", false)
	);
}
