public Action:RPG_SHOP_MAIN_Menu(client, args)
{
	RPG_SHOP_MAIN_MenuDraw(client);
	
	return Plugin_Handled;
}

public Action:RPG_SHOP_HELP_Menu(client, args)
{
	RPG_SHOP_HELP_MenuDraw(client);
	
	return Plugin_Handled;
}

public Action:SHOP_MAIN_Menu(client, args)
{
	if (RS_BlockIfRPGNotLoaded(client))
		return Plugin_Handled;

	if(pointson)
	{
		SHOP_MAIN_MenuDraw(client);
	}
	
	return Plugin_Handled;
}

public Action:RPG_MAIN_Menu(client, args)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return Plugin_Handled;
	if (RS_BlockIfRPGNotLoaded(client))
		return Plugin_Handled;

	if(rpgson)
	{
		if(GetClientTeam(client) == TEAM_SURVIVOR)
		{
			RPG_MAIN_SU_MenuDraw(client);
		}
		else
		{
			PrintToChat(client, "[RS] 게임에 참여하세요.");
		}
	}
	
	return Plugin_Handled;
}

public Action:RPG_SHOP_MAIN_MenuDraw(client)
{
	new Handle:menu = CreateMenu(RPG_SHOP_MAIN_MenuHandler);
	SetMenuTitle(menu, "메인 메뉴\n----------------------ǂ");
	AddMenuItem(menu, "option1", "캐릭터 메뉴");
	AddMenuItem(menu, "option2", "상점 메뉴");
	AddMenuItem(menu, "option3", "방 정보");
	AddMenuItem(menu, "option4", "도움말")
	AddMenuItem(menu, "option5", "플러그인 정보");

	SetMenuExitButton(menu, true);
	DisplayMenu(menu, client, MENU_TIME_FOREVER);
	return Plugin_Handled;
}

public Action:RPG_MAIN_SU_MenuDraw(client)
{
	new Handle:menu = CreateMenu(RPG_MAIN_SU_Handler);
	SetMenuTitle(menu, "캐릭터 메뉴 | 레벨: %d\n--------------------ǂ ", Lv[client]);
	AddMenuItem(menu, "option1", "스탯 투자");
	AddMenuItem(menu, "option2", "스킬 투자와 선택");
	AddMenuItem(menu, "option3", "전직 메뉴");
	AddMenuItem(menu, "option4", "캐릭터 정보");
	AddMenuItem(menu, "option5", "스킬 계수 확인");
	AddMenuItem(menu, "option6", "환생 혜택 메뉴");
	AddMenuItem(menu, "option7", "뒤로");

	SetMenuExitButton(menu, true);
	DisplayMenu(menu, client, MENU_TIME_FOREVER);
	return Plugin_Handled;
}

public Action:SHOP_MAIN_MenuDraw(client)
{
	new Handle:menu = CreateMenu(SHOP_MAIN_MenuHandler);
	SetMenuTitle(menu, "상점 메뉴 | 코인: %d \n--------------------ǂ", coins[client]);
	AddMenuItem(menu, "option1", "일반 상점");
	AddMenuItem(menu, "option2", "특수 상점");
	AddMenuItem(menu, "option3", "상태 회복");
	AddMenuItem(menu, "option4", "캐릭터 상점");
	AddMenuItem(menu, "option5", "뒤로");

	SetMenuExitButton(menu, true);
	DisplayMenu(menu, client, MENU_TIME_FOREVER);
	return Plugin_Handled;
}

public Action:Team_Panel_MenuDraw(client)
{
	new Handle:menu = CreateMenu(Team_Panel_MenuHandler);
	SetMenuTitle(menu, "방 정보 메뉴\n---------------ǂ");
	AddMenuItem(menu, "option1", "전체 정보");
	AddMenuItem(menu, "option2", "팀원 정보");
	AddMenuItem(menu, "option3", "뒤로");
	
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, client, MENU_TIME_FOREVER);
	return Plugin_Handled;
}

public Action:RPG_SHOP_HELP_MenuDraw(client)
{
	new Handle:menu = CreateMenu(RPG_SHOP_HELP_MenuHandler);
	SetMenuTitle(menu, "도움말 메뉴\n---------------------ǂ");
	AddMenuItem(menu, "option1", "명령어");
	AddMenuItem(menu, "option2", "플레이 방법");
	AddMenuItem(menu, "option3", "직업 정보");
	AddMenuItem(menu, "option4", "상점 메뉴");
	AddMenuItem(menu, "option6", "뒤로");
	
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, client, MENU_TIME_FOREVER);
	return Plugin_Handled;
}

public RPG_SHOP_MAIN_MenuHandler(Handle:menu, MenuAction:action, client, itemNum)
{
	if (action == MenuAction_Select) 
	{
		switch (itemNum)
		{
			case 0: // RPG 메뉴열기
			{
				FakeClientCommand(client, "rpg");
			}
			case 1: // SHOP 메뉴열기
			{
				FakeClientCommand(client, "shop");
			}
			case 2: // 방 정보
			{
				Team_Panel_MenuDraw(client);
			}
			case 3: // 도움말
			{
				FakeClientCommand(client, "rshelp");
			}
			case 4: // 상세 정보
			{
				Teampanel_IN(client);
			}
		}	
	}
}

public RPG_SHOP_HELP_MenuHandler(Handle:menu, MenuAction:action, client, itemNum)
{
	if (action == MenuAction_Select) 
	{
		switch (itemNum)
		{
			case 0: // 서버에서 사용할 수 있는 명령어
			{
				RPG_Help_Window_2(client);
			}
			case 1: // 플레이 방법
			{
				RPG_Help_Window_1(client);
			}
			case 2: // 직업 정보
			{
				FakeClientCommand(client, "rshelp");
				PrintToChatAll("\x04직업 정보는 준비 중입니다.");
			}
			case 3: // 상점 메뉴
			{
				RPG_Help_Window_7(client);
			}
			case 4: // 돌아가기
			{
				RPG_SHOP_MAIN_MenuDraw(client);
			}
		}	
	}
}

public RPG_MAIN_SU_Handler(Handle:menu, MenuAction:action, client, itemNum)
{
	if (action == MenuAction_Select) 
	{
		switch (itemNum)
		{
			case 0: // 스텟 투자
			{
				Status_Choose_SU_MenuDraw(client);
			}
			case 1: // 스킬 투자/선택
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			case 2: // 전직 메뉴
			{
				JD_Choose_1st_MenuDraw(client);
			}
			case 3: // 캐릭터 정보
			{
				RPG_Info_SU_1(client);
			}
			case 4: // 캐릭터 정보
			{
				RS_SkillCalculation_Show(client);
			}
			case 5: // 환생 혜택 메뉴
			{
				Reincarntion_Special_Menu(client);
			}
			case 6: // 
			{
				RPG_SHOP_MAIN_MenuDraw(client);
			}
		}
	}
}

public SHOP_MAIN_MenuHandler(Handle:menu, MenuAction:action, client, itemNum)
{
	if (action == MenuAction_Select) 
	{
        	switch (itemNum)
		{
			case 0: //일반 메뉴
			{
				FakeClientCommand(client, "normalmenu");
			}
			case 1: //특수 메뉴
			{
				FakeClientCommand(client, "specialmenu");
			}
			case 2: //상태 회복
			{
				if (GetClientTeam(client) == TEAM_SURVIVOR)
				{
					if (!IsPlayerAlive(client))
					{
						PrintToChat(client,"\x04[RS]\x03 부활은 특수 상점에서 구매하세요.");
					}
					else if (!IsPlayerIncap(client))
					{
						PrintToChat(client,"\x04[RS]\x03 쓰러져있지 않으면 구매할 수 없습니다.");
					}
					else
					{
						buyitem[client] = 5;
						FakeClientCommand(client, "pointsconfirm");
					}
				}
			}
			case 3: //RPG관련메뉴
			{
				FakeClientCommand(client, "rpgshopmenu");
			}
			case 4: //뒤로
			{
				RPG_SHOP_MAIN_MenuDraw(client);
			}
		}
	}
}

public Team_Panel_MenuHandler(Handle:menu, MenuAction:action, client, itemNum)
{
	if(action == MenuAction_Select) 
	{
		switch(itemNum)
		{
			case 0: // 전체 정보
			{
				Teampanel(client);
			}
			case 1: // 생존자 정보
			{
				Teampanel_SU(client);
			}
			case 2:
			{
				RPG_SHOP_MAIN_MenuDraw(client);
			}
		}
	}
}

/* AMXX-Studio Notes - DO NOT MODIFY BELOW HERE
*{\\ rtf1\\ ansi\\ deff0{\\ fonttbl{\\ f0\\ fnil\\ fcharset129 Tahoma;}}\n\\ viewkind4\\ uc1\\ pard\\ lang1042\\ f0\\ fs16 \n\\ par }
*/
