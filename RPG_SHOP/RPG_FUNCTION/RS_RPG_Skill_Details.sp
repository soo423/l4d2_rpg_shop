#if defined _RS_RPG_SKILL_DETAILS_INCLUDED
	#endinput
#endif
#define _RS_RPG_SKILL_DETAILS_INCLUDED

// 매그넘은 밀리터리 저격과 연사 간격이 비슷하다.
// 쓸만한 저격소총(레벨 x 8 + 힘 x 0.5 + 환생 x 2)과 맞추고, 전술가 지능만 약하게 더한다.
stock int RS_TacticalMagnum_GetDamage(int client)
{
	if (client < 1 || client > MaxClients || JD[client] != 1 || TC1_TMLv[client] <= 0)
		return 0;

	int level = TC1_TMLv[client];
	if (level > RS_Balance_SkillInt(RS_SK_TACTICIAN_TC1_TM_MAX_LEVEL))
		level = RS_Balance_SkillInt(RS_SK_TACTICIAN_TC1_TM_MAX_LEVEL);

	return (level * RS_Balance_SkillInt(RS_SK_TACTICIAN_TC1_TM_DAMAGE_PER_LEVEL))
		+ RoundToNearest(float(Str[client]) * RS_Balance_Skill(RS_SK_TACTICIAN_TC1_TM_STR_COEFF))
		+ (reincarnation[client] * RS_Balance_SkillInt(RS_SK_TACTICIAN_TC1_TM_REBIRTH_PER))
		+ RoundToNearest(float(Intelligence[client]) * RS_Balance_Skill(RS_SK_TACTICIAN_TC1_TM_INT_COEFF));
}

#define RS_TM_MAGNUM_CLIP RS_Balance_SkillInt(RS_SK_TACTICIAN_TC1_TM_MAGNUM_CLIP)
#define RS_TM_MAGNUM_DEFAULT_CLIP 8
#define RS_TM_RELOAD_RATE 1.4
#define RS_TM_RELOAD_WATCH 2.6

int g_iRS_TMAdjustedWeapon[MAXPLAYERS + 1];
int g_iRS_TMPrevClip[MAXPLAYERS + 1];
int g_iRS_TMWeaponHookRef[2048];
bool g_bRS_TMHooked[MAXPLAYERS + 1];
bool g_bRS_TMReloadActive[MAXPLAYERS + 1];
bool g_bRS_TMSawInReload[MAXPLAYERS + 1];
bool g_bRS_TMTookExtra[MAXPLAYERS + 1];
float g_fRS_TMReloadStart[MAXPLAYERS + 1];
float g_fRS_TMReloadEnd[MAXPLAYERS + 1];
float g_fRS_TMTopUpUntil[MAXPLAYERS + 1];

stock void RS_TacticalMagnum_ResetClient(int client)
{
	if (client < 1 || client > MaxClients)
		return;

	if (g_bRS_TMHooked[client])
	{
		SDKUnhook(client, SDKHook_PreThinkPost, RS_TacticalMagnum_PreThink);
		SDKUnhook(client, SDKHook_PostThinkPost, RS_TacticalMagnum_PostThink);
		g_bRS_TMHooked[client] = false;
	}

	g_iRS_TMAdjustedWeapon[client] = 0;
	g_iRS_TMPrevClip[client] = 0;
	g_bRS_TMReloadActive[client] = false;
	g_bRS_TMSawInReload[client] = false;
	g_bRS_TMTookExtra[client] = false;
	g_fRS_TMReloadStart[client] = 0.0;
	g_fRS_TMReloadEnd[client] = 0.0;
	g_fRS_TMTopUpUntil[client] = 0.0;
}

stock bool RS_TacticalMagnum_IsMaxed(int client)
{
	return client >= 1 && client <= MaxClients
		&& JD[client] == 1
		&& TC1_TMLv[client] >= 30;
}

stock bool RS_TacticalMagnum_IsWeapon(int weapon)
{
	if (weapon <= MaxClients || !IsValidEntity(weapon))
		return false;

	char classname[64];
	GetEntityClassname(weapon, classname, sizeof(classname));
	return StrEqual(classname, "weapon_pistol_magnum", false);
}

stock int RS_TacticalMagnum_GetViewModel(int client)
{
	int viewmodel = GetEntPropEnt(client, Prop_Send, "m_hViewModel", 0);
	if (viewmodel <= MaxClients || !IsValidEntity(viewmodel))
		viewmodel = GetEntPropEnt(client, Prop_Data, "m_hViewModel");
	if (viewmodel <= MaxClients || !IsValidEntity(viewmodel))
		return -1;
	return viewmodel;
}

stock void RS_TacticalMagnum_ApplyRate(int entity, float rate)
{
	if (entity <= MaxClients || !IsValidEntity(entity))
		return;

	if (HasEntProp(entity, Prop_Send, "m_flPlaybackRate"))
		SetEntPropFloat(entity, Prop_Send, "m_flPlaybackRate", rate);
	if (HasEntProp(entity, Prop_Data, "m_flPlaybackRate"))
		SetEntPropFloat(entity, Prop_Data, "m_flPlaybackRate", rate);
}

stock void RS_TacticalMagnum_SetPlayback(int client, int weapon, float rate)
{
	RS_TacticalMagnum_ApplyRate(RS_TacticalMagnum_GetViewModel(client), rate);
	RS_TacticalMagnum_ApplyRate(weapon, rate);
}

stock bool RS_TacticalMagnum_InReload(int weapon)
{
	if (HasEntProp(weapon, Prop_Data, "m_bInReload"))
		return GetEntProp(weapon, Prop_Data, "m_bInReload") != 0;
	if (HasEntProp(weapon, Prop_Send, "m_bInReload"))
		return GetEntProp(weapon, Prop_Send, "m_bInReload") != 0;
	return false;
}

stock void RS_TacticalMagnum_EnsureHook(int client)
{
	if (g_bRS_TMHooked[client])
		return;

	SDKHook(client, SDKHook_PreThinkPost, RS_TacticalMagnum_PreThink);
	SDKHook(client, SDKHook_PostThinkPost, RS_TacticalMagnum_PostThink);
	g_bRS_TMHooked[client] = true;
}

stock void RS_TacticalMagnum_EnsureWeaponHook(int weapon)
{
	if (weapon <= 0 || weapon >= sizeof(g_iRS_TMWeaponHookRef))
		return;

	int ref = EntIndexToEntRef(weapon);
	if (g_iRS_TMWeaponHookRef[weapon] == ref)
		return;

	SDKHook(weapon, SDKHook_ReloadPost, RS_TacticalMagnum_ReloadPost);
	g_iRS_TMWeaponHookRef[weapon] = ref;
}

stock void RS_TacticalMagnum_BeginReload(int client, int weapon)
{
	float now = GetGameTime();
	if (g_bRS_TMReloadActive[client] && (now - g_fRS_TMReloadStart[client]) < 0.25)
		return;

	g_bRS_TMReloadActive[client] = true;
	g_fRS_TMReloadStart[client] = now;
	g_fRS_TMReloadEnd[client] = 0.0;
	g_fRS_TMTopUpUntil[client] = now + 4.0;
	g_bRS_TMTookExtra[client] = false;
	RS_TacticalMagnum_EnsureHook(client);
	RS_TacticalMagnum_ScaleReloadTimer(client, weapon);
	RS_TacticalMagnum_SetPlayback(client, weapon, RS_TM_RELOAD_RATE);
}

stock void RS_TacticalMagnum_SetAttackTime(int client, int weapon, float endTime)
{
	if (g_iNextPAttO > 0)
		SetEntDataFloat(weapon, g_iNextPAttO, endTime, true);

	if (HasEntProp(weapon, Prop_Send, "m_flNextSecondaryAttack"))
		SetEntPropFloat(weapon, Prop_Send, "m_flNextSecondaryAttack", endTime);
	if (HasEntProp(weapon, Prop_Send, "m_flTimeWeaponIdle"))
		SetEntPropFloat(weapon, Prop_Send, "m_flTimeWeaponIdle", endTime);
	if (HasEntProp(client, Prop_Send, "m_flNextAttack"))
	{
		float playerNext = GetEntPropFloat(client, Prop_Send, "m_flNextAttack");
		if (playerNext > endTime)
			SetEntPropFloat(client, Prop_Send, "m_flNextAttack", endTime);
	}
}

stock void RS_TacticalMagnum_ScaleReloadTimer(int client, int weapon)
{
	if (g_iNextPAttO <= 0)
		return;

	float now = GetGameTime();
	float remain = GetEntDataFloat(weapon, g_iNextPAttO) - now;
	if (remain <= 0.35)
		return;

	g_fRS_TMReloadEnd[client] = now + (remain / RS_TM_RELOAD_RATE);
	RS_TacticalMagnum_SetAttackTime(client, weapon, g_fRS_TMReloadEnd[client]);
}

public void RS_TacticalMagnum_ReloadPost(int weapon, bool bSuccessful)
{
	if (!bSuccessful || !RS_TacticalMagnum_IsWeapon(weapon))
		return;

	int client = GetEntPropEnt(weapon, Prop_Send, "m_hOwnerEntity");
	if (!RS_TacticalMagnum_IsMaxed(client) || !IsClientInGame(client) || IsFakeClient(client))
		return;

	RS_TacticalMagnum_BeginReload(client, weapon);
}

public void RS_TacticalMagnum_WeaponReload(Event event, const char[] name, bool dontBroadcast)
{
	int client = GetClientOfUserId(event.GetInt("userid"));
	if (!RS_TacticalMagnum_IsMaxed(client) || !IsClientInGame(client) || IsFakeClient(client))
		return;

	int weapon = GetEntDataEnt2(client, g_ActiveWeaponOffset);
	if (!RS_TacticalMagnum_IsWeapon(weapon))
		return;

	RS_TacticalMagnum_EnsureWeaponHook(weapon);
	RS_TacticalMagnum_BeginReload(client, weapon);
}

public void RS_TacticalMagnum_PreThink(int client)
{
	RS_TacticalMagnum_Process(client);
}

public void RS_TacticalMagnum_PostThink(int client)
{
	RS_TacticalMagnum_Process(client);
}

stock int RS_TacticalMagnum_FillClip(int client, int weapon, bool grantFullMagazine)
{
	int clip = GetEntProp(weapon, Prop_Send, "m_iClip1");
	if (clip < 0 || clip >= RS_TM_MAGNUM_CLIP)
		return 0;

	int need = RS_TM_MAGNUM_CLIP - clip;
	int ammoType = GetEntProp(weapon, Prop_Send, "m_iPrimaryAmmoType");
	int reserve = 0;
	int ammoBase = -1;
	bool reserveFromData = false;
	if (ammoType >= 0)
	{
		reserve = GetEntProp(client, Prop_Send, "m_iAmmo", _, ammoType);
		if (reserve <= 0)
		{
			ammoBase = FindDataMapInfo(client, "m_iAmmo");
			if (ammoBase != -1)
			{
				reserve = GetEntData(client, ammoBase + (ammoType * 4), 4);
				reserveFromData = reserve > 0;
			}
		}
	}

	int fromReserve = need;
	if (fromReserve > reserve)
		fromReserve = reserve;

	int grant = fromReserve;
	if (grantFullMagazine && clip == RS_TM_MAGNUM_DEFAULT_CLIP && grant < need)
		grant = need;
	if (grant <= 0)
		return 0;

	RS_TacticalMagnum_SetClip(weapon, clip + grant);
	if (fromReserve > 0 && ammoType >= 0)
	{
		int left = reserve - fromReserve;
		SetEntProp(client, Prop_Send, "m_iAmmo", left, _, ammoType);
		if (reserveFromData && ammoBase != -1)
			SetEntData(client, ammoBase + (ammoType * 4), left, 4, true);
	}
	return grant;
}

stock void RS_TacticalMagnum_SetClip(int weapon, int clip)
{
	SetEntProp(weapon, Prop_Send, "m_iClip1", clip);
	if (HasEntProp(weapon, Prop_Data, "m_iClip1"))
		SetEntProp(weapon, Prop_Data, "m_iClip1", clip);
}

stock void RS_TacticalMagnum_OnGameFrame(int client)
{
	RS_TacticalMagnum_Process(client);
}

stock void RS_TacticalMagnum_Process(int client)
{
	if (!RS_TacticalMagnum_IsMaxed(client) || !IsClientInGame(client) || !IsPlayerAlive(client) || IsFakeClient(client))
	{
		g_bRS_TMReloadActive[client] = false;
		g_bRS_TMSawInReload[client] = false;
		return;
	}

	RS_TacticalMagnum_EnsureHook(client);

	int weapon = GetEntDataEnt2(client, g_ActiveWeaponOffset);
	if (!RS_TacticalMagnum_IsWeapon(weapon))
	{
		g_bRS_TMReloadActive[client] = false;
		g_bRS_TMSawInReload[client] = false;
		return;
	}

	RS_TacticalMagnum_EnsureWeaponHook(weapon);

	int clip = GetEntProp(weapon, Prop_Send, "m_iClip1");
	bool inReload = RS_TacticalMagnum_InReload(weapon);
	float now = GetGameTime();

	if (g_iRS_TMAdjustedWeapon[client] != weapon)
	{
		if (clip == RS_TM_MAGNUM_DEFAULT_CLIP)
			RS_TacticalMagnum_FillClip(client, weapon, true);
		g_iRS_TMAdjustedWeapon[client] = weapon;
		g_iRS_TMPrevClip[client] = GetEntProp(weapon, Prop_Send, "m_iClip1");
		g_bRS_TMSawInReload[client] = false;
		g_bRS_TMTookExtra[client] = g_iRS_TMPrevClip[client] >= RS_TM_MAGNUM_CLIP;
		g_fRS_TMTopUpUntil[client] = 0.0;
		clip = g_iRS_TMPrevClip[client];
	}

	bool sawReload = g_bRS_TMSawInReload[client];
	if (inReload && !sawReload && !g_bRS_TMReloadActive[client])
		RS_TacticalMagnum_BeginReload(client, weapon);

	if (g_bRS_TMReloadActive[client])
	{
		if (g_fRS_TMReloadEnd[client] <= 0.0)
			RS_TacticalMagnum_ScaleReloadTimer(client, weapon);
		else if (g_iNextPAttO > 0 && GetEntDataFloat(weapon, g_iNextPAttO) > g_fRS_TMReloadEnd[client] + 0.05)
			RS_TacticalMagnum_SetAttackTime(client, weapon, g_fRS_TMReloadEnd[client]);

		RS_TacticalMagnum_SetPlayback(client, weapon, RS_TM_RELOAD_RATE);
	}

	if (inReload)
		g_bRS_TMSawInReload[client] = true;

	// 게임이 장전을 끝내면 탄창을 8로 덮어쓴다. 예비 탄약이 있으면 10까지 올리고,
	// 그 뒤에 다시 8로 되돌리면 이미 뺀 2발은 다시 빼지 않고 탄창만 복구한다.
	int prevClip = g_iRS_TMPrevClip[client];
	bool justFilled = prevClip < RS_TM_MAGNUM_DEFAULT_CLIP;
	bool reloadWindow = now < g_fRS_TMTopUpUntil[client]
		&& (justFilled || now > g_fRS_TMReloadStart[client] + 0.4);
	bool shot = prevClip == clip + 1;
	if (clip == RS_TM_MAGNUM_DEFAULT_CLIP && !shot)
	{
		if (!g_bRS_TMTookExtra[client] && reloadWindow)
		{
			int added = RS_TacticalMagnum_FillClip(client, weapon, true);
			if (added > 0)
			{
				g_bRS_TMTookExtra[client] = true;
				clip += added;
			}
		}
		else if (g_bRS_TMTookExtra[client] && prevClip >= RS_TM_MAGNUM_CLIP)
		{
			RS_TacticalMagnum_SetClip(weapon, RS_TM_MAGNUM_CLIP);
			clip = RS_TM_MAGNUM_CLIP;
		}
	}

	if (!inReload)
		g_bRS_TMSawInReload[client] = false;

	g_iRS_TMPrevClip[client] = clip;

	if (!g_bRS_TMReloadActive[client])
		return;

	bool reloadEnded = (sawReload || g_bRS_TMSawInReload[client]) && !inReload;
	bool finished = now > g_fRS_TMReloadStart[client] + RS_TM_RELOAD_WATCH;
	if (reloadEnded && now > g_fRS_TMReloadStart[client] + 0.05)
		finished = true;

	if (finished)
	{
		g_bRS_TMReloadActive[client] = false;
		RS_TacticalMagnum_SetPlayback(client, weapon, 1.0);
	}
}

int g_iRSRpgSkillDetailsMenu[MAXPLAYERS + 1];
int g_iRSRpgSkillDetailsSelection[MAXPLAYERS + 1];
bool g_bRSRpgSkillDetailsConfirmed[MAXPLAYERS + 1];

stock bool RS_RPG_SkillDetails_Intercept(int client, int menuId, int selection)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return false;

	if (g_bRSRpgSkillDetailsConfirmed[client])
	{
		bool isConfirmedSelection =
			g_iRSRpgSkillDetailsMenu[client] == menuId
			&& g_iRSRpgSkillDetailsSelection[client] == selection;
		g_bRSRpgSkillDetailsConfirmed[client] = false;
		if (isConfirmedSelection)
			return false;
	}

	char skillName[64];
	char skillType[16];
	char description[1024];
	int maxLevel;
	bool learnable;
	if (!RS_RPG_SkillDetails_GetInfo(client, menuId, selection, skillName, sizeof(skillName),
		skillType, sizeof(skillType), description, sizeof(description), maxLevel, learnable))
	{
		return false;
	}

	g_iRSRpgSkillDetailsMenu[client] = menuId;
	g_iRSRpgSkillDetailsSelection[client] = selection;
	RS_RPG_SkillDetails_Show(client, skillName, skillType, description, maxLevel, learnable);
	return true;
}

stock bool RS_RPG_SkillDetails_GetInfo(
	int client,
	int menuId,
	int selection,
	char[] skillName,
	int skillNameLength,
	char[] skillType,
	int skillTypeLength,
	char[] description,
	int descriptionLength,
	int &maxLevel,
	bool &learnable)
{
	maxLevel = 0;
	learnable = true;

	switch (menuId)
	{
		case RS_RPG_SKILL_DETAILS_TC1:
		{
			switch (selection)
			{
				case 1:
				{
					strcopy(skillName, skillNameLength, "탄약 제작");
					strcopy(skillType, skillTypeLength, "액티브");
					strcopy(description, descriptionLength,
						"탄약을 제작합니다.\n유탄 발사기에는 사용할 수 없습니다.");
					maxLevel = 50;
				}
				case 2:
				{
					strcopy(skillName, skillNameLength, "전술 매그넘");
					strcopy(skillType, skillTypeLength, "패시브");
					strcopy(description, descriptionLength,
						"매그넘 권총의 피해가 증가합니다.\n최대 레벨: 탄창 10발, 재장전 속도 증가");
					maxLevel = 30;
				}
				default: return false;
			}
		}
		case RS_RPG_SKILL_DETAILS_RG1:
		{
			switch (selection)
			{
				case 1:
				{
					strcopy(skillName, skillNameLength, "쓸만한 저격소총");
					strcopy(skillType, skillTypeLength, "패시브");
					strcopy(description, descriptionLength,
						"저격 소총 명중마다 추가 피해를 줍니다.\n레벨 30: 일반은 초록, 특수는 빨강으로 표시");
					maxLevel = 30;
				}
				case 2:
				{
					strcopy(skillName, skillNameLength, "무한 밀치기");
					strcopy(skillType, skillTypeLength, "패시브");
					strcopy(description, descriptionLength, "재사용 대기시간을 무시하고 계속 밀칩니다.\n최대 레벨에서만 사용 가능");
					maxLevel = 10;
				}
				default: return false;
			}
		}
		case RS_RPG_SKILL_DETAILS_WA1:
		{
			switch (selection)
			{
				case 1:
				{
					strcopy(skillName, skillNameLength, "용맹한 기운");
					strcopy(skillType, skillTypeLength, "액티브");
					strcopy(description, descriptionLength,
						"일정 시간 체력을 회복하고 받는 피해가 감소합니다.");
					maxLevel = 40;
				}
				case 2:
				{
					strcopy(skillName, skillNameLength, "화염 오로라");
					strcopy(skillType, skillTypeLength, "패시브");
					strcopy(description, descriptionLength, "용맹한 기운 범위의 감염자에게 화염 피해를 줍니다.\n레벨 30에서만 작동합니다.");
					maxLevel = 30;
				}
				default: return false;
			}
		}
		case RS_RPG_SKILL_DETAILS_AM1:
		{
			switch (selection)
			{
				case 1:
				{
					strcopy(skillName, skillNameLength, "흑월식");
					strcopy(skillType, skillTypeLength, "액티브");
					strcopy(description, descriptionLength,
						"전방을 7번 연속 공격합니다.\n적을 처치하면 체력을 회복합니다.");
					maxLevel = 40;
				}
				case 2:
				{
					strcopy(skillName, skillNameLength, "파이어볼");
					strcopy(skillType, skillTypeLength, "액티브");
					strcopy(description, descriptionLength,
						"전방에 파이어볼을 발사합니다.");
					maxLevel = 40;
				}
				default: return false;
			}
		}
		case RS_RPG_SKILL_DETAILS_SM1:
		{
			switch (selection)
			{
				case 1:
				{
					strcopy(skillName, skillNameLength, "치명적 속도");
					strcopy(skillType, skillTypeLength, "패시브");
					strcopy(description, descriptionLength,
						"근접 공격이 빨라지고 치명타가 발생합니다.");
					maxLevel = 30;
				}
				case 2:
				{
					strcopy(skillName, skillNameLength, "피바라기");
					strcopy(skillType, skillTypeLength, "패시브");
					strcopy(description, descriptionLength,
						"근접 공격이나 처치 시 체력을 회복합니다.");
					maxLevel = 30;
				}
				default: return false;
			}
		}
		case RS_RPG_SKILL_DETAILS_MA1:
		{
			switch (selection)
			{
				case 1:
				{
					strcopy(skillName, skillNameLength, "마이스터 할인");
					strcopy(skillType, skillTypeLength, "패시브");
					strcopy(description, descriptionLength,
						"상점 아이템을 할인받습니다.\n캐릭터 상점은 제외됩니다.");
					maxLevel = 20;
				}
				case 2:
				{
					strcopy(skillName, skillNameLength, "탄약 강화");
					strcopy(skillType, skillTypeLength, "패시브");
					strcopy(description, descriptionLength,
						"탄약 피해가 증가합니다.\n최대 레벨에서 각성탄을 사용할 수 있습니다.");
					maxLevel = 40;
				}
				default: return false;
			}
		}
		case RS_RPG_SKILL_DETAILS_BS1:
		{
			switch (selection)
			{

				case 1:
				{
					strcopy(skillName, skillNameLength, "홀리심볼");
					strcopy(skillType, skillTypeLength, "액티브");
					strcopy(description, descriptionLength,
						"팀원에게 추가 경험치를 줍니다.\n한 번에 한 명만 유지할 수 있습니다.");
					maxLevel = 30;
				}
				case 2:
				{
					strcopy(skillName, skillNameLength, "축복");
					strcopy(skillType, skillTypeLength, "액티브");
					strcopy(description, descriptionLength, "범위 안의 아군을 회복합니다.");
					maxLevel = 30;
				}
				default: return false;
			}
		}
		case RS_RPG_SKILL_DETAILS_TC2:
		{
			switch (selection)
			{
				case 1:
				{
					strcopy(skillName, skillNameLength, "F-18 공습");
					strcopy(skillType, skillTypeLength, "액티브");
					strcopy(description, descriptionLength,
						"플레어를 놓으면 그 지점을 공습합니다.\n레벨 10부터 사용하며, 시전 중 표식을 한 번 다시 찍을 수 있습니다.");
					maxLevel = 30;
				}
				case 2:
				{
					strcopy(skillName, skillNameLength, "감시 포탑");
					strcopy(skillType, skillTypeLength, "액티브");
					strcopy(description, descriptionLength,
						"가까운 적을 자동으로 사격합니다.\n제압 중인 특수 감염자를 우선합니다.\n레벨 30부터 설치할 수 있습니다.");
					maxLevel = 50;
				}
				default: return false;
			}
		}
		case RS_RPG_SKILL_DETAILS_RG2:
		{
			switch (selection)
			{
				case 1:
				{
					strcopy(skillName, skillNameLength, "차지샷");
					strcopy(skillType, skillTypeLength, "액티브");
					strcopy(description, descriptionLength,
						"저격총을 들고 앉아 충전한 뒤 사격합니다.\n충전 사격은 추가 탄약을 소비합니다.\n레벨 30부터 사용할 수 있습니다.");
					maxLevel = 50;
				}
				case 2:
				{
					strcopy(skillName, skillNameLength, "집중 공격");
					strcopy(skillType, skillTypeLength, "패시브");
					strcopy(description, descriptionLength,
						"특수 감염자에게 저격 3회 명중 후 약점을 드러냅니다.\n발동 중에는 남은 시간이 갱신되지 않습니다.");
					maxLevel = 30;
				}
				default: return false;
			}
		}
		case RS_RPG_SKILL_DETAILS_WA2:
		{
			switch (selection)
			{
				case 1:
				{
					strcopy(skillName, skillNameLength, "피닉스 빔");
					strcopy(skillType, skillTypeLength, "액티브");
					strcopy(description, descriptionLength,
						"근접 공격 시 전방으로 투사체를 발사합니다.\n명중하면 주변 적에게 화염 피해를 줍니다.");
					maxLevel = 40;
				}
				case 2:
				{
					strcopy(skillName, skillNameLength, "태양의 검");
					strcopy(skillType, skillTypeLength, "패시브");
					maxLevel = 40;
					if (WA2_DOELv[client] >= 20)
					{
						strcopy(description, descriptionLength,
							"최대 체력이 증가합니다.\n눈부신 구원: 흑백 화면에서 맵당 1회 발동합니다.");
					}
					else
					{
						strcopy(description, descriptionLength,
							"레벨 10부터 최대 체력이 증가합니다.\n눈부신 구원은 레벨 20부터 흑백 화면에서 발동합니다.");
					}
				}
				default: return false;
			}
		}
		case RS_RPG_SKILL_DETAILS_AM2:
		{
			switch (selection)
			{
				case 1:
				{
					strcopy(skillName, skillNameLength, "썬더 볼트");
					strcopy(skillType, skillTypeLength, "액티브");
					strcopy(description, descriptionLength,
						"ZOOM으로 준비한 뒤 시전합니다.\n공격키는 조준 위치, ZOOM은 자신의 주변입니다.");
					maxLevel = 40;
				}
				case 2:
				{
					strcopy(skillName, skillNameLength, "매직 앰플리피케이션");
					strcopy(skillType, skillTypeLength, "패시브");
					strcopy(description, descriptionLength,
						"흑월식, 파이어볼, 썬더 볼트의 피해가 증가합니다.");
					maxLevel = 30;
				}
				default: return false;
			}
		}
		case RS_RPG_SKILL_DETAILS_SM2:
		{
			switch (selection)
			{
				case 1:
				{
					strcopy(skillName, skillNameLength, "번개검");
					strcopy(skillType, skillTypeLength, "패시브");
					strcopy(description, descriptionLength,
						"근접 명중 시 번개가 주변 적에게 연쇄됩니다.");
					maxLevel = 30;
				}
				case 2:
				{
					strcopy(skillName, skillNameLength, "소드마스터의 긍지");
					strcopy(skillType, skillTypeLength, "패시브");
					maxLevel = 30;
					strcopy(description, descriptionLength,
						"근접 피해와 공격 속도가 증가합니다.\n레벨 30에서 기력 시스템이 해금됩니다.");
				}
				default: return false;
			}
		}
		case RS_RPG_SKILL_DETAILS_MA2:
		{
			switch (selection)
			{
				case 1:
				{
					strcopy(skillName, skillNameLength, "확산탄");
					strcopy(skillType, skillTypeLength, "액티브");
					strcopy(description, descriptionLength,
						"지정한 위치부터 바깥으로 퍼지는 화염 포격을 합니다.\n레벨 15에 잔열, 레벨 30에 마지막 파동이 추가됩니다.");
					maxLevel = 30;
				}
				case 2:
				{
					strcopy(skillName, skillNameLength, "고성능 각성탄");
					strcopy(skillType, skillTypeLength, "패시브");
					strcopy(description, descriptionLength,
						"각성탄 중 작약이 반복해서 터집니다.\n15레벨 미만은 소이탄, 이상은 폭발탄을 한 번 장전합니다.\n탄약 강화 40레벨이 필요합니다.");
					maxLevel = 30;
					learnable = JD2[client] == 6
						&& MA1_PWLv[client] >= 40
						&& MA2_HPWLv[client] < maxLevel;
				}
				default: return false;
			}
		}
		case RS_RPG_SKILL_DETAILS_BS2:
		{
			switch (selection)
			{
				case 1:
				{
					strcopy(skillName, skillNameLength, "제네시스");
					strcopy(skillType, skillTypeLength, "액티브");
					strcopy(description, descriptionLength,
						"지정한 위치에 광선을 여러 발 발사합니다.");
					maxLevel = 30;
				}
				case 2:
				{
					strcopy(skillName, skillNameLength, "매직 앰플리피케이션");
					strcopy(skillType, skillTypeLength, "패시브");
					maxLevel = 30;
					strcopy(description, descriptionLength,
						"제네시스 피해와 홀리심볼 경험치가 증가합니다.\n최대 레벨에서 축복이 강화됩니다.");
				}
				default: return false;
			}
		}
		default: return false;
	}

	return true;
}

stock int RS_RPG_SkillDetails_GetCurrentLevel(int client, int menuId, int selection)
{
	switch (menuId)
	{
		case RS_RPG_SKILL_DETAILS_TC1:
		{
			switch (selection)
			{
				case 1: return TC1_MALv[client];
				case 2: return TC1_TMLv[client];
			}
		}
		case RS_RPG_SKILL_DETAILS_RG1:
		{
			switch (selection)
			{
				case 1: return RG1_PRLv[client];
				case 2: return RG1_ISLv[client];
			}
		}
		case RS_RPG_SKILL_DETAILS_WA1:
		{
			switch (selection)
			{
				case 1: return WA1_BSLv[client];
				case 2: return WA1_FALv[client];
			}
		}
		case RS_RPG_SKILL_DETAILS_AM1:
		{
			switch (selection)
			{
				case 1: return AM1_BZLv[client];
				case 2: return AM1_INLv[client];
			}
		}
		case RS_RPG_SKILL_DETAILS_SM1:
		{
			switch (selection)
			{
				case 1: return SM_GSLv[client];
				case 2: return SM_LSLv[client];
			}
		}
		case RS_RPG_SKILL_DETAILS_MA1:
		{
			switch (selection)
			{
				case 1: return MA1_DCLv[client];
				case 2: return MA1_PWLv[client];
			}
		}
		case RS_RPG_SKILL_DETAILS_BS1:
		{
			switch (selection)
			{
				case 1: return BS1_HSLv[client];
				case 2: return BS1_HLv[client];
			}
		}
		case RS_RPG_SKILL_DETAILS_TC2:
		{
			switch (selection)
			{
				case 1: return TC2_F18Lv[client];
				case 2: return TC2_SMLv[client];
			}
		}
		case RS_RPG_SKILL_DETAILS_RG2:
		{
			switch (selection)
			{
				case 1: return RG2_CRLv[client];
				case 2: return RG2_FCLv[client];
			}
		}
		case RS_RPG_SKILL_DETAILS_WA2:
		{
			switch (selection)
			{
				case 1: return WA2_PHMLv[client];
				case 2: return WA2_DOELv[client];
			}
		}
		case RS_RPG_SKILL_DETAILS_AM2:
		{
			switch (selection)
			{
				case 1: return AM2_LFLv[client];
				case 2: return AM2_MALv[client];
			}
		}
		case RS_RPG_SKILL_DETAILS_SM2:
		{
			switch (selection)
			{
				case 1: return SM2_LSLv[client];
				case 2: return SM2_PDLv[client];
			}
		}
		case RS_RPG_SKILL_DETAILS_MA2:
		{
			switch (selection)
			{
				case 1: return MA2_LSWLv[client];
				case 2: return MA2_HPWLv[client];
			}
		}
		case RS_RPG_SKILL_DETAILS_BS2:
		{
			switch (selection)
			{
				case 1: return BS2_GSLv[client];
				case 2: return BS2_MALv[client];
			}
		}
	}

	return 0;
}

stock void RS_RPG_SkillDetails_Show(
	int client,
	const char[] skillName,
	const char[] skillType,
	const char[] description,
	int maxLevel,
	bool learnable)
{
	char line[512];
	char descriptionLines[16][256];
	Handle panel = CreatePanel();
	FormatEx(line, sizeof(line), "스킬 메뉴 | 스킬 포인트: %d", SkillPoint[client]);
	SetPanelTitle(panel, line);
	DrawPanelText(panel, "--------------------------------");
	FormatEx(line, sizeof(line), "%s - %s [%d/%d]", skillName, skillType,
		RS_RPG_SkillDetails_GetCurrentLevel(client, g_iRSRpgSkillDetailsMenu[client],
			g_iRSRpgSkillDetailsSelection[client]),
		maxLevel);
	DrawPanelText(panel, line);
	DrawPanelText(panel, " ");
	int descriptionLineCount = ExplodeString(
		description,
		"\n",
		descriptionLines,
		sizeof(descriptionLines),
		sizeof(descriptionLines[])
	);
	for (int i = 0; i < descriptionLineCount; i++)
		DrawPanelText(panel, descriptionLines[i]);
	// 현재 피해 / 최종 재사용 대기시간 (RS_RPG_Skill_Details_Stats.sp)
	RS_RPG_SkillDetails_DrawStats(panel, client, g_iRSRpgSkillDetailsMenu[client],
		g_iRSRpgSkillDetailsSelection[client]);
	DrawPanelText(panel, " ");
	DrawPanelText(panel, "필요 스킬 포인트: 1");
	DrawPanelText(panel, "--------------------------------");
	if (learnable)
	{
		DrawPanelItem(panel, "레벨 업");
		DrawPanelItem(panel, "뒤로");
		DrawPanelItem(panel, "닫기");
	}
	else
	{
		DrawPanelText(panel, "현재 습득할 수 없는 스킬입니다.");
		DrawPanelItem(panel, "뒤로");
		DrawPanelItem(panel, "닫기");
	}
	SendPanelToClient(panel, client, RS_RPG_SkillDetails_MenuHandler, MENU_TIME_FOREVER);
	CloseHandle(panel);
}

public int RS_RPG_SkillDetails_MenuHandler(Handle menu, MenuAction action, int client, int selection)
{
	if (action != MenuAction_Select || client < 1 || client > MaxClients || !IsClientInGame(client))
		return 0;

	int menuId = g_iRSRpgSkillDetailsMenu[client];
	int skillSelection = g_iRSRpgSkillDetailsSelection[client];
	char skillName[64];
	char skillType[16];
	char description[1024];
	int maxLevel;
	bool learnable;
	if (!RS_RPG_SkillDetails_GetInfo(client, menuId, skillSelection, skillName, sizeof(skillName),
		skillType, sizeof(skillType), description, sizeof(description), maxLevel, learnable))
	{
		EmitSoundToClient(client, "buttons/blip2.wav");
		PrintToChat(client, "\x04[RS]\x03 스킬 상세 정보를 불러오지 못했습니다.");
		return 0;
	}

	if (learnable && selection == 1)
	{
		g_bRSRpgSkillDetailsConfirmed[client] = true;
		RS_RPG_SkillDetails_DispatchLearn(client, menuId, skillSelection);
		if (!RS_RPG_SkillDetails_GetInfo(client, menuId, skillSelection, skillName, sizeof(skillName),
			skillType, sizeof(skillType), description, sizeof(description), maxLevel, learnable))
		{
			EmitSoundToClient(client, "buttons/blip2.wav");
			PrintToChat(client, "\x04[RS]\x03 스킬 상세 정보를 불러오지 못했습니다.");
			return 0;
		}
		RS_RPG_SkillDetails_Show(client, skillName, skillType, description, maxLevel, learnable);
		return 0;
	}

	int backSelection = learnable ? 2 : 1;
	if (selection == backSelection)
	{
		RS_RPG_SkillDetails_DrawSkillMenu(client, menuId);
	}
	else if (selection == backSelection + 1)
	{
		g_bRSRpgSkillDetailsConfirmed[client] = false;
	}
	return 0;
}

stock void RS_RPG_SkillDetails_DrawSkillMenu(int client, int menuId)
{
	switch (menuId)
	{
		case RS_RPG_SKILL_DETAILS_TC1: Skill_Choose_Engineer_MenuDraw(client);
		case RS_RPG_SKILL_DETAILS_RG1: Skill_Choose_Sniper_MenuDraw(client);
		case RS_RPG_SKILL_DETAILS_WA1: Skill_Choose_Bionic_MenuDraw(client);
		case RS_RPG_SKILL_DETAILS_AM1: Skill_Choose_Wizard_MenuDraw(client);
		case RS_RPG_SKILL_DETAILS_SM1: Skill_Choose_SM_MenuDraw(client);
		case RS_RPG_SKILL_DETAILS_MA1: Skill_Choose_MA1_MenuDraw(client);
		case RS_RPG_SKILL_DETAILS_BS1: Skill_Choose_PR_MenuDraw(client);
		case RS_RPG_SKILL_DETAILS_TC2: Skill_Choose_TC2_MenuDraw(client);
		case RS_RPG_SKILL_DETAILS_RG2: Skill_Choose_RG2_MenuDraw(client);
		case RS_RPG_SKILL_DETAILS_WA2: Skill_Choose_BN2_MenuDraw(client);
		case RS_RPG_SKILL_DETAILS_AM2: Skill_Choose_MG_MenuDraw(client);
		case RS_RPG_SKILL_DETAILS_SM2: Skill_Choose_SM2_MenuDraw(client);
		case RS_RPG_SKILL_DETAILS_MA2: Skill_Choose_MA2_MenuDraw(client);
		case RS_RPG_SKILL_DETAILS_BS2: Skill_Choose_BS2_MenuDraw(client);
	}
}

stock void RS_RPG_SkillDetails_DispatchLearn(int client, int menuId, int skillSelection)
{
	switch (menuId)
	{
		case RS_RPG_SKILL_DETAILS_TC1: Skill_Choose_Engineer_MenuFunc(INVALID_HANDLE, MenuAction_Select, client, skillSelection);
		case RS_RPG_SKILL_DETAILS_RG1: Skill_Choose_Sniper_MenuFunc(INVALID_HANDLE, MenuAction_Select, client, skillSelection);
		case RS_RPG_SKILL_DETAILS_WA1: Skill_Choose_Bionic_MenuFunc(INVALID_HANDLE, MenuAction_Select, client, skillSelection);
		case RS_RPG_SKILL_DETAILS_AM1: Skill_Choose_Wizard_MenuFunc(INVALID_HANDLE, MenuAction_Select, client, skillSelection);
		case RS_RPG_SKILL_DETAILS_SM1: Skill_Choose_SM_MenuFunc(INVALID_HANDLE, MenuAction_Select, client, skillSelection);
		case RS_RPG_SKILL_DETAILS_MA1: JobSkillMA1_ChooseMenuFunc(INVALID_HANDLE, MenuAction_Select, client, skillSelection);
		case RS_RPG_SKILL_DETAILS_BS1: Skill_Choose_PR_MenuFunc(INVALID_HANDLE, MenuAction_Select, client, skillSelection);
		case RS_RPG_SKILL_DETAILS_TC2: Skill_Choose_TC2_MenuFunc(INVALID_HANDLE, MenuAction_Select, client, skillSelection);
		case RS_RPG_SKILL_DETAILS_RG2: Skill_Choose_RG2_MenuFunc(INVALID_HANDLE, MenuAction_Select, client, skillSelection);
		case RS_RPG_SKILL_DETAILS_WA2: Skill_Choose_BN2_MenuFunc(INVALID_HANDLE, MenuAction_Select, client, skillSelection);
		case RS_RPG_SKILL_DETAILS_AM2: Skill_Choose_MG_MenuFunc(INVALID_HANDLE, MenuAction_Select, client, skillSelection);
		case RS_RPG_SKILL_DETAILS_SM2: Skill_Choose_SM2_MenuFunc(INVALID_HANDLE, MenuAction_Select, client, skillSelection);
		case RS_RPG_SKILL_DETAILS_MA2: Skill_Choose_MA2_MenuFunc(INVALID_HANDLE, MenuAction_Select, client, skillSelection);
		case RS_RPG_SKILL_DETAILS_BS2: Skill_Choose_BS2_MenuFunc(INVALID_HANDLE, MenuAction_Select, client, skillSelection);
	}
}
