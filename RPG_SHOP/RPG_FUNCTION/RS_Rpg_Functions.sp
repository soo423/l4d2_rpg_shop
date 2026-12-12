//직업 이름
stock void SelectJobname(int client, char[] buffer, int maxlen)
{
	switch(JD[client])
	{
		case 0:
		{
			Format(buffer, maxlen, "직업 없음");
			return;
		}
		case 1:
		{
			Format(buffer, maxlen, "마이스터 1차");
			return;
		}
		case 2:
		{
			Format(buffer, maxlen, "레인저 1차");
			return;
		}
		case 3:
		{
			Format(buffer, maxlen, "팔라딘 1차");
			return;
		}
		case 4:
		{
			Format(buffer, maxlen, "아크메이지 1차");
			return;
		}
		case 5:
		{
			Format(buffer, maxlen, "소마 1차");
			return;
		}
		case 6:
		{
			Format(buffer, maxlen, "상인 1차");
			return;
		}
		case 7:
		{
			Format(buffer, maxlen, "프리스트 1차");
			return;
		}
	}
	Format(buffer, maxlen, "직업 없음");
}

//직업 이름
stock void SelectJobname2(int client, char[] buffer, int maxlen)
{
	switch(JD2[client])
	{
		case 0:
		{
			Format(buffer, maxlen, "직업 없음");
			return;
		}
		case 1:
		{
			Format(buffer, maxlen, "마이스터 2차");
			return;
		}
		case 2:
		{
			Format(buffer, maxlen, "레인저 2차");
			return;
		}
		case 3:
		{
			Format(buffer, maxlen, "팔라딘 2차");
			return;
		}
		case 4:
		{
			Format(buffer, maxlen, "아크메이지 2차");
			return;
		}
		case 5:
		{
			Format(buffer, maxlen, "소마 2차");
			return;
		}
		case 6:
		{
			Format(buffer, maxlen, "상인 2차");
			return;
		}
		case 7:
		{
			Format(buffer, maxlen, "프리스트 2차");
			return;
		}
	}
	Format(buffer, maxlen, "직업 없음");
}

//분배 초기화
new bool:g_bRPGBonusDamageActive[MAXPLAYERS + 1];
new bool:g_bRPGBonusEntityDamageActive[2049];

bool RPG_IsBonusDamageActive(int victim)
{
	return victim >= 1 && victim <= MaxClients
		&& g_bRPGBonusDamageActive[victim];
}

bool RPG_IsBonusEntityDamageActive(int entity)
{
	return entity > MaxClients && entity < sizeof(g_bRPGBonusEntityDamageActive)
		&& g_bRPGBonusEntityDamageActive[entity];
}

stock void Reaet_All(int client)
{
	RS_Pride_ResetClient(client);
	RS_AirStrike_ResetClient(client);
	RS_MA2_OnClientDisconnect(client);
	RS_MA2_HPW_ResetClient(client);
	RS_WA2_ResetClient(client);
	RS_SwordMaster_ResetClient(client);
	Fireball_ResetClient(client);
	RS_Blessing_ResetClient(client);
	AM2_LF_OnClientDisconnect(client);
	ResetSkillCooldowns(client);
	KillSkillTimer(TC1_MAHandle[client]);
	KillSkillTimer(TC1_SAHandle[client]);
	KillSkillTimer(WA1_BSHandle[client]);
	KillSkillTimer(ResetWA1_BSHandle[client]);
	KillSkillTimer(WA1_BSHealHandle[client]);
	KillSkillTimer(WA1_BSSoundHandle[client]);
	KillSkillTimer(WA1_BSBeaconHandle[client]);
	KillSkillTimer(MA1_BTHandle[client]);
	KillSkillTimer(BS1_HSHandle[client]);
	KillSkillTimer(BS1_BHandle[client]);
	KillSkillTimer(ResetBS1_HSHandle[client]);
	KillSkillTimer(AM1_INHandle[client]);
	KillSkillTimer(AM1_BZHandle[client]);
	KillSkillTimer(PG_DBHandle[client]);
	KillSkillTimer(TC2_F18Handle[client]);
	KillSkillTimer(TC2_SMHandle[client]);
	KillSkillTimer(BS2_GSHandle[client]);

	Str[client] = 0;
	Agi[client] = 0;
	Endurance[client] = 0;
	Intelligence[client] = 0;
	StatusPoint[client] = Lv[client]*5+reincarnation[client]*5;
	SkillPoint[client] = Lv[client] + RS_Rebirth_GetSkillPointBonus(reincarnation[client]);
	RS_Rebirth_ResetPerksAndRefundCoins(client);
	
	/*모든스킬 포인트 0으로*/
	C_EP[client] = 0;
	TC1_MALv[client] = 0;
	TC1_TMLv[client] = 0;
	RG1_PRLv[client] = 0;
	RG1_ISLv[client] = 0;
	WA1_BSLv[client] = 0;
	WA1_FALv[client] = 0;
	SM_GSLv[client] = 0;
	SM_LSLv[client] = 0;
	MA1_DCLv[client] = 0;
	MA1_BTLv[client] = 0;
	MA1_PWLv[client] = 0;
	AM1_BZLv[client] = 0;
	AM1_INLv[client] = 0;
	BS1_HSLv[client] = 0;
	BS1_HLv[client] = 0;
	
	/*모든 스킬 사용 불가능으로 만들기*/
	TC1_MABL[client] = false;
	TC1_SABL[client] = false;
	WA1_BSBL[client] = false;
	MA1_BTBL[client] = false;
	AM1_BZBL[client] = false;
	AM1_BZU[client] = false;
	AM1_BZU2[client] = false;
	AM1_INBL[client] = false;
	AM1_INU[client] = false;
	AM1_INU2[client] = false;
	BS1_HSBL[client] = false;
	BS1_BBL[client] = false;
	WA1_BSActive[client] = false;
	MA1_PWBL[client] = false;
	MA1_PWActive[client] = false;
	MA1_PWEndTime[client] = 0.0;
	MA1_PWCoolTime[client] = 0.0;
	RemovePowerEnhanceGlow(client);
	PowerEnhance_ClearPersistentBeam(client);
	RemoveBioShieldGlow(client);
	KillSkillTimer(MA1_PWHandle[client]);
	KillSkillTimer(MA1_PWBuffEndHandle[client]);
	WA1_BS_StopFlameParticle(client);
	RS_ChargeShot_ResetClient(client);
	
	/*모든스킬 포인트 0으로    22222*/
	TC2_F18Lv[client] = 0;
	TC2_SMLv[client] = 0;
	RG2_CRLv[client] = 0;
	RG2_FCLv[client] = 0;
	WA2_PHMLv[client] = 0;
	WA2_DOELv[client] = 0;
	SM_GSLv[client] = 0;
	SM_LSLv[client] = 0;
	SM2_LSLv[client] = 0;
	SM2_PDLv[client] = 0;
	MA2_LSWLv[client] = 0;
	MA2_TRLv[client] = 0;
	MA2_HPWLv[client] = 0;
	BS2_GSLv[client] = 0;
	BS2_MALv[client] = 0;
	BS2_GSCT[client] = 0;
	AM2_LFLv[client] = 0;
	AM2_MALv[client] = 0;
	
	/*모든 스킬 사용 불가능으로 만들기   2222*/
	TC2_F18BL[client] = false;
	TC2_SMBL[client] = false;
	WA2_PHM[client] = false;
	AM2_LFBL[client] = false;
	BS2_GSBL[client] = false;
	BS2_GSU[client] = false;
	BS2_GSU2[client] = false;

	if(PHSU)
	{
		if(BS1_HS_Cheak[client])
		{
			PHSU = false;
			BS1_HS_Cheak[client] = false;
			PrintToChatAll("\x04[RS] %N \x03님이 전체 재분배를 하여 홀리심볼이 풀렸습니다.", client);
		}
	}
	BS1_HS_Cheak[client] = false;
	
	SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
	JD[client] = 0;
	JDG[client] = 0;
	JD2[client] = 0;
	JDG2[client] = 0;
	JDT[client] = 0;
	JDT2[client] = 0;
	JobChooseBool[client] = false;
	JobChooseBool2[client] = false;
	
	melee_speed[client] = 0.85;
	SkillPoint[client] = Lv[client] + RS_Rebirth_GetSkillPointBonus(reincarnation[client]);
	SetEntData(client, FindDataMapInfo(client, "m_iHealth"), 100, 4, true);
	RS_ResetSurvivorLaggedMovement(client);
	RebuildStatus(client);
}

UpEpat(client)
{
	AttachParticleV2(client, "achieved");
	AttachParticleV2(client, "mini_fireworks");
}

// 레벨업 요구 경험치 계산
// 1~70레벨 요구량: 350 * 1.05^(레벨 - 1)
// 70레벨 요구량까지는 5% 지수 곡선을 사용하고,
// 70레벨 이후(71레벨부터 다음 레벨업)는 직전 요구량에서 6% 증가시킨다.
public SetLevelUpExp()
{
	new maxLevelValue = GetConVarInt(maxlevel);
	if (maxLevelValue <= 0)
		return;

	LvUpExp[0] = 250; // 1레벨 요구량

	for (new i = 1; i < maxLevelValue; i++)
	{
		if (i < 70)
		{
			// 배열 인덱스 69가 70레벨의 요구 경험치에 해당한다.
			LvUpExp[i] = RoundToNearest(250.0 * Pow(1.05, float(i)));
		}
		else
		{
			// 70레벨 요구량을 기준으로 이후 레벨은 매 레벨 6% 증가.
			LvUpExp[i] = RoundToNearest(float(LvUpExp[i - 1]) * 1.06);
		}
	}
}

SetEndReflect(client, health, endurance)
{
	if(!IsClientInGame(client)) return;
	
	if(health > endurance)
	{
		SetEntityHealth(client, health - endurance);
	}
	else
	{
		SetEntityHealth(client, 0);
	}
}

SetEndurance(client, health, endurance)
{
	if(!IsClientInGame(client)) return;
	
	SetEntityHealth(client, health + endurance);
}

SetGiveDamage(attacker, client, damage)
{
	if(attacker < 1 || attacker > MaxClients || !IsClientInGame(attacker)
		|| client < 1 || client > MaxClients || !IsClientInGame(client)
		|| !IsPlayerAlive(client) || GetClientHealth(client) <= 0 || damage <= 0)
		return;

	g_bRPGBonusDamageActive[client] = true;
	SDKHooks_TakeDamage(client, attacker, attacker, float(damage), DMG_GENERIC);
	g_bRPGBonusDamageActive[client] = false;
}

void RPG_ApplyEntityDamage(int attacker, int entity, int damage)
{
	if(attacker < 1 || attacker > MaxClients || !IsClientInGame(attacker)
		|| damage <= 0 || entity <= MaxClients
		|| entity >= sizeof(g_bRPGBonusEntityDamageActive) || !IsValidEntity(entity)
		|| !HasEntProp(entity, Prop_Data, "m_iHealth"))
	{
		return;
	}

	if(GetEntProp(entity, Prop_Data, "m_iHealth") <= 0)
		return;

	g_bRPGBonusEntityDamageActive[entity] = true;
	SDKHooks_TakeDamage(entity, attacker, attacker, float(damage), DMG_GENERIC);
	g_bRPGBonusEntityDamageActive[entity] = false;
}
