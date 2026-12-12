new g_iReincarnationSkillPage[MAXPLAYERS + 1];

//환생 메뉴
public Reincarntion_Special_Menu(client)
{
	new String:Infotext[64];
	new Handle:menu = CreatePanel();
	Format(Infotext, sizeof(Infotext), "환생 메뉴 | 환생 %d회",reincarnation[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "원하는 메뉴를 선택하세요.");
	DrawPanelText(menu, "--------------------------------ǂ");
	DrawPanelItem(menu, "환생 공통 스킬");
	//DrawPanelItem(menu, "환생 직업 스킬 혜택 확인");
	DrawPanelText(menu, "--------------------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");
	SendPanelToClient(menu, client, Reincarnation_MenuHandler,MENU_TIME_FOREVER);
	CloseHandle(menu);
}

//전직 메뉴 핸들러
public Reincarnation_MenuHandler(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if(GetClientTeam(client) == TEAM_SURVIVOR)
		{	
			switch(param2)
			{
				case 1://환생 공통 특전
				{
					Reincarnation_Common_Choose_MenuDraw(client);
				}
				case 2://환생 직업 스킬 혜택 확인
				{
					//Reincarnation_Job_Skill_Choose_MenuDraw(client);
				}
				case 3://뒤로
				{
					RPG_MAIN_SU_MenuDraw(client);
				}
			}
		}
	}
}
//------------------------------------------------ 구분선 ------------------------------------------------//

public Reincarnation_Common_Choose_MenuDraw(client)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client) || IsFakeClient(client))
		return;

	Panel menu = CreatePanel();
	char title[128];
	Format(
		title,
		sizeof(title),
		"환생 공통 특전: %d/%d 선택함\n환생: %d | 환생 코인: %d",
		RS_Rebirth_GetSelectedPerkCount(client),
		RS_REBIRTH_MAX_SELECTED_PERKS,
		reincarnation[client],
		reincarnationCoins[client]
	);
	SetPanelTitle(menu, title);
	DrawPanelText(menu, "--------------------------------");
	int minimumRebirth[7];
	minimumRebirth[0] = RS_REBIRTH_FIRSTAID_MIN_REBIRTH;
	minimumRebirth[1] = RS_REBIRTH_EMERGENCY_MIN_REBIRTH;
	minimumRebirth[2] = RS_REBIRTH_TIME_MIN_REBIRTH;
	minimumRebirth[3] = RS_REBIRTH_VICTORY_MIN_REBIRTH;
	minimumRebirth[4] = RS_REBIRTH_AMMO_MIN_REBIRTH;
	minimumRebirth[5] = RS_REBIRTH_COMBAT_MIN_REBIRTH;
	minimumRebirth[6] = RS_REBIRTH_LOOT_MIN_REBIRTH;
	char perkNames[][] = {
		"고효능 구급약",
		"응급 구조",
		"시간 가속",
		"승전보",
		"황혼의 탄약",
		"전투 분석",
		"도벽"
	};
	int perkFlags[] = {
		0,
		RS_REBIRTH_PERK_EMERGENCY,
		RS_REBIRTH_PERK_TIME_ACCELERATION,
		RS_REBIRTH_PERK_VICTORY,
		RS_REBIRTH_PERK_TWILIGHT_AMMO,
		RS_REBIRTH_PERK_COMBAT_ANALYSIS,
		RS_REBIRTH_PERK_LOOT
	};
	char entry[96];
	for (int i = 0; i < sizeof(minimumRebirth); i++)
	{
		if (reincarnation[client] < minimumRebirth[i])
			Format(entry, sizeof(entry), "%s [%d환생]", perkNames[i], minimumRebirth[i]);
		else if (i == 0)
			Format(entry, sizeof(entry), "%s [자동 %d%%]", perkNames[i], RS_Rebirth_GetFirstAidPercent(client));
		else if (RS_Rebirth_HasPerk(client, perkFlags[i]))
			Format(entry, sizeof(entry), "%s [선택됨]", perkNames[i]);
		else if (RS_Rebirth_GetSelectedPerkCount(client) >= RS_REBIRTH_MAX_SELECTED_PERKS)
			Format(entry, sizeof(entry), "%s [선택 한도 초과]", perkNames[i]);
		else
			Format(entry, sizeof(entry), "%s [코인 1]", perkNames[i]);
		DrawPanelItem(menu, entry);
	}
	DrawPanelText(menu, "--------------------------------");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");
	SendPanelToClient(menu, client, Reincarnation_Common_Choose_MenuHandler, MENU_TIME_FOREVER);
	delete menu;
}

public Reincarnation_Common_Choose_MenuHandler(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if(GetClientTeam(client) == TEAM_SURVIVOR)
		{	
			switch(param2)
			{
				case 1://고효능 의료약
				{
					Reincarnation_Common_Skill_1(client);
				}
				case 2: Reincarnation_Common_Skill_2(client);
				case 3: Reincarnation_Common_Skill_3(client);
				case 4: Reincarnation_Common_Skill_4(client);
				case 5: Reincarnation_Common_Skill_5(client);
				case 6: Reincarnation_Common_Skill_6(client);
				case 7: Reincarnation_Common_Skill_7(client);
				case 8://뒤로
				{
					Reincarntion_Special_Menu(client);
				}
				case 9://닫기
				{
					return;
				}
			}
		}
	}
}

//------------------------------------------------ 구분선 ------------------------------------------------//
// 환생 공통 특전 상세 페이지
//------------------------------------------------ 구분선 ------------------------------------------------//

public Reincarnation_Common_Skill_1(int client) { Reincarnation_Common_Skill_Show(client, 1); }
public Reincarnation_Common_Skill_2(int client) { Reincarnation_Common_Skill_Show(client, 2); }
public Reincarnation_Common_Skill_3(int client) { Reincarnation_Common_Skill_Show(client, 3); }
public Reincarnation_Common_Skill_4(int client) { Reincarnation_Common_Skill_Show(client, 4); }
public Reincarnation_Common_Skill_5(int client) { Reincarnation_Common_Skill_Show(client, 5); }
public Reincarnation_Common_Skill_6(int client) { Reincarnation_Common_Skill_Show(client, 6); }
public Reincarnation_Common_Skill_7(int client) { Reincarnation_Common_Skill_Show(client, 7); }

stock void Reincarnation_Common_Skill_Show(int client, int skill)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client) || IsFakeClient(client))
		return;

	Panel menu = CreatePanel();
	char line[128];
	char title[64];
	char description1[128];
	char description2[128];
	char description3[128];
	int minimumRebirth;
	int perk;
	bool automatic = false;

	switch (skill)
	{
		case 1:
		{
			strcopy(title, sizeof(title), "고효능 구급약");
			Format(description1, sizeof(description1), "진통제/아드레날린 사용 시 최대 체력의 %d%% 추가로 회복", RS_Rebirth_GetFirstAidPercent(client));
			strcopy(description2, sizeof(description2), "환생 1회당 1% 증가, 최대 20%");
			strcopy(description3, sizeof(description3), "환생에 따라 자동으로 적용");
			minimumRebirth = RS_REBIRTH_FIRSTAID_MIN_REBIRTH;
			automatic = true;
		}
		case 2:
		{
			strcopy(title, sizeof(title), "응급 구조");
			Format(description1, sizeof(description1), "쓰러질 때 최대 체력의 30%%를 회복함(맵당 1회 제한)");
			Format(description2, sizeof(description2), "아군을 구조하면 대상 최대 체력의 3%% 추가 회복");
			minimumRebirth = RS_REBIRTH_EMERGENCY_MIN_REBIRTH;
			perk = RS_REBIRTH_PERK_EMERGENCY;
		}
		case 3:
		{
			strcopy(title, sizeof(title), "시간 가속");
			strcopy(description1, sizeof(description1), "액티브 스킬의 재사용 대기시간 20% 감소");
			strcopy(description2, sizeof(description2), "특전 선택 후 모든 액티브 스킬에 적용");
			minimumRebirth = RS_REBIRTH_TIME_MIN_REBIRTH;
			perk = RS_REBIRTH_PERK_TIME_ACCELERATION;
		}
		case 4:
		{
			strcopy(title, sizeof(title), "승전보");
			strcopy(description1, sizeof(description1), "탱크 처치 관여 시 최대 체력의 12%를 회복하며");
			Format(description2, sizeof(description2), "코인 %d을 추가로 획득.", RS_REBIRTH_VICTORY_BONUS_COINS);
			minimumRebirth = RS_REBIRTH_VICTORY_MIN_REBIRTH;
			perk = RS_REBIRTH_PERK_VICTORY;
		}
		case 5:
		{
			strcopy(title, sizeof(title), "황혼의 탄약");
			strcopy(description1, sizeof(description1), "예비 탄약 최대량이 20% 증가");
			strcopy(description2, sizeof(description2), "M60 탄창은 200발로 설정");
			minimumRebirth = RS_REBIRTH_AMMO_MIN_REBIRTH;
			perk = RS_REBIRTH_PERK_TWILIGHT_AMMO;
		}
		case 6:
		{
			strcopy(title, sizeof(title), "전투 분석");
			strcopy(description1, sizeof(description1), "특수 감염자에게 주는 피해 5% 증가");
			strcopy(description2, sizeof(description2), "공격 시 자동으로 적용");
			minimumRebirth = RS_REBIRTH_COMBAT_MIN_REBIRTH;
			perk = RS_REBIRTH_PERK_COMBAT_ANALYSIS;
		}
		case 7:
		{
			strcopy(title, sizeof(title), "도벽");
			strcopy(description1, sizeof(description1), "특수 감염자 처치 시 20% 확률로 보상 1개 획득함");
			strcopy(description2, sizeof(description2), "아이템(투척물, 치료 아이템)을 무작위로 하나 지급");
			strcopy(description3, sizeof(description3), "또는 경험치 10~120 또는 코인 1~10 획득");
			minimumRebirth = RS_REBIRTH_LOOT_MIN_REBIRTH;
			perk = RS_REBIRTH_PERK_LOOT;
		}
		default:
		{
			delete menu;
			return;
		}
	}

	SetPanelTitle(menu, title);
	DrawPanelText(menu, "--------------------------------");
	Format(line, sizeof(line), "환생: %d | 환생 코인: %d", reincarnation[client], reincarnationCoins[client]);
	DrawPanelText(menu, line);
	DrawPanelText(menu, description1);
	DrawPanelText(menu, description2);
	DrawPanelText(menu, "--------------------------------");

	if (reincarnation[client] < minimumRebirth)
		Format(line, sizeof(line), "[잠김] %d환생 필요", minimumRebirth);
	else if (automatic)
		strcopy(line, sizeof(line), "배우기 (환생에 따라 자동 적용)");
	else if (RS_Rebirth_HasPerk(client, perk))
		strcopy(line, sizeof(line), "[선택됨]");
	else
		strcopy(line, sizeof(line), "배우기 (환생 코인 1)");
	DrawPanelItem(menu, line);
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");
	g_iReincarnationSkillPage[client] = skill;
	SendPanelToClient(menu, client, Reincarnation_Common_Skill_DetailHandler, MENU_TIME_FOREVER);
	delete menu;
}

public int Reincarnation_Common_Skill_DetailHandler(Handle menu, MenuAction action, int client, int item)
{
	if (action != MenuAction_Select || client < 1 || client > MaxClients || !IsClientInGame(client)
		|| GetClientTeam(client) != TEAM_SURVIVOR)
		return 0;

	int skill = g_iReincarnationSkillPage[client];
	if (skill < 1 || skill > 7)
		return 0;

	if (item == 1)
	{
		if (skill == 1)
		{
			if (reincarnation[client] < RS_REBIRTH_FIRSTAID_MIN_REBIRTH)
				PrintToChat(client, "\x04[RS] \x03고효능 구급약은 %d환생부터 자동 적용됩니다.", RS_REBIRTH_FIRSTAID_MIN_REBIRTH);
			else
				PrintToChat(client, "\x04[RS] \x03고효능 구급약은 환생 횟수에 따라 자동으로 적용됩니다.");
		}
		else
		{
			int perks[] = {
				RS_REBIRTH_PERK_EMERGENCY,
				RS_REBIRTH_PERK_TIME_ACCELERATION,
				RS_REBIRTH_PERK_VICTORY,
				RS_REBIRTH_PERK_TWILIGHT_AMMO,
				RS_REBIRTH_PERK_COMBAT_ANALYSIS,
				RS_REBIRTH_PERK_LOOT
			};
			int requirements[6];
			requirements[0] = RS_REBIRTH_EMERGENCY_MIN_REBIRTH;
			requirements[1] = RS_REBIRTH_TIME_MIN_REBIRTH;
			requirements[2] = RS_REBIRTH_VICTORY_MIN_REBIRTH;
			requirements[3] = RS_REBIRTH_AMMO_MIN_REBIRTH;
			requirements[4] = RS_REBIRTH_COMBAT_MIN_REBIRTH;
			requirements[5] = RS_REBIRTH_LOOT_MIN_REBIRTH;
			int perkIndex = skill - 2;
			if (reincarnation[client] < requirements[perkIndex])
				PrintToChat(client, "\x04[RS] \x03이 특전은 %d환생부터 배울 수 있습니다.", requirements[perkIndex]);
			else if (RS_Rebirth_HasPerk(client, perks[perkIndex]))
				PrintToChat(client, "\x04[RS] \x03이미 선택한 특전입니다.");
			else
				RS_Rebirth_BuyPerk(client, perks[perkIndex], requirements[perkIndex]);
		}
		Reincarnation_Common_Skill_Show(client, skill);
	}
	else if (item == 2)
	{
		Reincarnation_Common_Choose_MenuDraw(client);
	}
	return 0;
}
