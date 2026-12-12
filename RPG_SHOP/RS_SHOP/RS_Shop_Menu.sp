// 확인창, 잔액 확인, 차감이 모두 RS_Shop_ItemPrice 를 본다.
// 가격 숫자와 공식은 balance.cfg 이고, 이 함수는 구매 번호만 공식에 넣는다.

// 음수 기본가는 그 상품을 상점에서 막는다. 예전 ConVar < 0 검사와 같다.
stock int RS_Shop_GateValue(int item)
{
	switch (item)
	{
		case 48: return RS_Balance_Get(RS_BAL_REBIRTH_BASE);
		case 49: return RS_Balance_Get(RS_BAL_JUMP_PRICE);
		case 50: return RS_Balance_Get(RS_BAL_AMMOUP_BASE);
		case 51: return RS_Balance_Get(RS_BAL_LVUP_BASE);
		case 52: return RS_Balance_Get(RS_BAL_RESET_PRICE);
		case 54: return RS_Balance_Get(RS_BAL_SKILL_RESET);
		case 55: return RS_Balance_Get(RS_BAL_PERK_RESET);
		case 56: return RS_Balance_Get(RS_BAL_RCOIN_SKILL_COST);
		case 57: return RS_Balance_Get(RS_BAL_RCOIN_STAT_COST);
		default:
		{
			if (item >= 0 && item < RS_BAL_ITEM_COUNT)
				return RS_Balance_Get(item);
		}
	}
	return 0;
}

stock bool RS_Shop_IsPriceDisabled(int item)
{
	return RS_Shop_GateValue(item) < 0;
}

// 할인 전 가격. 공식 상품은 이미 계산된 값이다.
stock int RS_Shop_RawPrice(int client, int item)
{
	switch (item)
	{
		case 48: return RS_Balance_ReincarnationPrice(reincarnation[client]);
		case 49: return RS_Balance_Get(RS_BAL_JUMP_PRICE);
		case 50: return RS_Balance_AmmoUpPrice(AmmoUP[client]);
		case 51: return RS_Balance_LevelUpPrice(Lv[client]);
		case 52: return RS_Balance_Get(RS_BAL_RESET_PRICE);
		case 54: return RS_Balance_Get(RS_BAL_SKILL_RESET);
		case 55: return RS_Balance_Get(RS_BAL_PERK_RESET);
		case 56: return RS_Balance_Get(RS_BAL_RCOIN_SKILL_COST);
		case 57: return RS_Balance_Get(RS_BAL_RCOIN_STAT_COST);
		default:
		{
			if (item >= 0 && item < RS_BAL_ITEM_COUNT)
				return RS_Balance_Get(item);
		}
	}
	return 0;
}

// 표시, 잔액 확인, 차감이 공유하는 최종 가격.
stock int RS_Shop_ItemPrice(int client, int item)
{
	int raw = RS_Shop_RawPrice(client, item);
	if (RS_Balance_ItemUsesDiscount(item))
		return RS_Balance_DiscountedPrice(client, raw);
	return raw;
}

// 예전 호출이 넘기던 ConVar를 구매 번호로 바꾼 뒤 같은 최종 가격을 돌려준다.
stock int RS_Shop_ConVarPrice(int client, Handle:cvarCoins)
{
	int item = RS_Balance_ItemFromCvar(cvarCoins);
	if (item < 0)
		return 0;
	return RS_Shop_ItemPrice(client, item);
}

stock int RS_Shop_LevelUpPrice(int client)
{
	return RS_Balance_LevelUpPrice(Lv[client]);
}

// 캐릭터 상점에서 탄약 강화 구매를 뺐다. 이 가격 함수는 더 이상 호출되지 않는다.
stock int RS_Shop_AmmoUpPrice(int client)
{
	return RS_Balance_AmmoUpPrice(AmmoUP[client]);
}

stock int RS_Shop_ReincarnationPrice(int client)
{
	return RS_Balance_ReincarnationPrice(reincarnation[client]);
}

stock bool RS_Shop_ItemUsesDiscount(int item)
{
	return RS_Balance_ItemUsesDiscount(item);
}

stock int RS_Shop_DiscountPercent(int client, int item)
{
	return RS_Balance_DiscountPercent(client, item);
}

stock bool RS_Shop_TryCharge(int client, int price)
{
	if (client < 1 || client > MaxClients)
		return false;
	if (RS_Debug_IsFreeShop(client))
		return true;
	if (price < 0)
		price = 0;
	if (coins[client] < price)
		return false;

	coins[client] -= price;
	RS_Data_MarkDirty(client);
	return true;
}

stock ChargeCoins(client, Handle:cvarCoins)
{
	RS_Shop_TryCharge(client, RS_Shop_ConVarPrice(client, cvarCoins));
}

public Action:SHOP_Normal_Menu(client, args)
{
	if (RS_BlockIfRPGNotLoaded(client))
		return Plugin_Handled;

	if(pointson)
	{
		if(GetClientTeam(client) == TEAM_SURVIVOR)
		{
			Shop_Normal_SU_MenuDraw(client);
		}
		else
		{
			PrintToChat(client, "\x04[RS]\x03 게임에 참여하세요.");
		}
	}
	
	return Plugin_Handled;
}

public Action:SHOP_Special_Menu(client, args)
{
	if (RS_BlockIfRPGNotLoaded(client))
		return Plugin_Handled;

	if(pointson)
	{
		if(GetClientTeam(client) == TEAM_SURVIVOR)
		{
			Shop_Special_SU_MenuDraw(client);
		}

		else
		{
			PrintToChat(client, "\x04[RS]\x03 게임에 참여하세요.");
		}
	}
	
	return Plugin_Handled;
}

public Action:SHOP_Ability_Menu(client, args)
{
	if (RS_BlockIfRPGNotLoaded(client))
		return Plugin_Handled;

	if(pointson)
	{
		if(GetClientTeam(client) == TEAM_SURVIVOR)
		{
			Shop_Ability_SU_MenuDraw(client);
		}

		else
		{
			PrintToChat(client, "\x04[RS]\x03 게임에 참여하세요.");
		}
	}
	
	return Plugin_Handled;
}


public Action:SHOP_Rpg_Menu(client, args)
{
	if (RS_BlockIfRPGNotLoaded(client))
		return Plugin_Handled;

	if(pointson)
	{
		if(GetClientTeam(client) == TEAM_SURVIVOR)
		{
			Shop_Rpg_SU_MenuDraw(client);
		}
		else
		{
			PrintToChat(client, "\x04[RS]\x03 게임에 참여하세요.");
		}
	}
	
	return Plugin_Handled;
}

public Action:CoinsConfirm(client,args)
{
	if (RS_BlockIfRPGNotLoaded(client))
		return Plugin_Handled;

	if(pointson)
	{
		CoinsConfirmFunc(client);
	}
	
	return Plugin_Handled;
}
///////////////////
/// 일 반 메 뉴 ///
///////////////////
public Action:Shop_Normal_SU_MenuDraw(clientId)
{
	new Handle:menu = CreateMenu(Shop_Normal_SU_Handler);
	SetMenuTitle(menu, "일반 상점 | 코인: %d\n--------------------ǂ", coins[clientId]);
	AddMenuItem(menu, "option1", "치료 관련");
	AddMenuItem(menu, "option2", "라이플");
	AddMenuItem(menu, "option3", "기관단총");
	AddMenuItem(menu, "option4", "저격총");
	AddMenuItem(menu, "option5", "샷건 / 권총");
	AddMenuItem(menu, "option6", "폭발 / 팩 / 투척물");
	AddMenuItem(menu, "option7", "근접무기");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);

	return Plugin_Handled;
}

public Action:SHOP_Normal_1_MenuDraw(clientId)
{
	new Handle:menu = CreateMenu(SHOP_Normal_1_Handler);
	SetMenuTitle(menu, "치료 관련 | 코인: %d\n--------------------ǂ", coins[clientId]);
	AddMenuItem(menu, "option1", "아드레날린");
	AddMenuItem(menu, "option2", "진통제");
	AddMenuItem(menu, "option3", "메디킷");
	AddMenuItem(menu, "option4", "전기충격기");
	AddMenuItem(menu, "option5", "뒤로");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);
	return Plugin_Handled;
}

public Action:SHOP_Normal_2_MenuDraw(clientId)
{
	new Handle:menu = CreateMenu(SHOP_Normal_2_Handler);
	SetMenuTitle(menu, "소총 | 코인: %d\n--------------------ǂ", coins[clientId]);
	AddMenuItem(menu, "option1", "AK-47 ");
	AddMenuItem(menu, "option2", "M16 라이플");
	AddMenuItem(menu, "option3", "SCAR 라이플");
	AddMenuItem(menu, "option4", "SG552");
	AddMenuItem(menu, "option5", "M60 기관총");
	AddMenuItem(menu, "option6", "뒤로");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);
	return Plugin_Handled;
}

public Action:SHOP_Normal_3_MenuDraw(clientId)
{
	new Handle:menu = CreateMenu(SHOP_Normal_3_Handler);
	SetMenuTitle(menu, "기관단총 | 코인: %d\n--------------------ǂ", coins[clientId]);
	AddMenuItem(menu, "option1", "Silenced 기관단총");
	AddMenuItem(menu, "option2", "MP5 기관단총");
	AddMenuItem(menu, "option3", "SMG 기관단총");
	AddMenuItem(menu, "option4", "뒤로");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);
	return Plugin_Handled;
}

public Action:SHOP_Normal_4_MenuDraw(clientId)
{
	new Handle:menu = CreateMenu(SHOP_Normal_4_Handler);
	SetMenuTitle(menu, "저격총 | 코인: %d\n--------------------ǂ", coins[clientId]);
	AddMenuItem(menu, "option1", "Hunting 저격총");
	AddMenuItem(menu, "option2", "AWP 저격총");
	AddMenuItem(menu, "option3", "Military 저격총");
	AddMenuItem(menu, "option4", "Scout 저격총");
	AddMenuItem(menu, "option5", "뒤로");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);
	return Plugin_Handled;
}

public Action:SHOP_Normal_5_MenuDraw(clientId)
{
	new Handle:menu = CreateMenu(SHOP_Normal_5_Handler);
	SetMenuTitle(menu, "샷건/권총 | 코인: %d\n--------------------ǂ", coins[clientId]);
	AddMenuItem(menu, "option1", "Pump 샷건");
	AddMenuItem(menu, "option2", "Auto 샷건");
	AddMenuItem(menu, "option3", "Spas 샷건");
	AddMenuItem(menu, "option4", "Chrome 샷건");
	AddMenuItem(menu, "option5", "P250&Glock 권총");
	AddMenuItem(menu, "option6", "매그넘 권총");
	AddMenuItem(menu, "option7", "뒤로");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);
	return Plugin_Handled;
}

public Action:SHOP_Normal_6_MenuDraw(clientId)
{
	new Handle:menu = CreateMenu(SHOP_Normal_6_Handler);
	SetMenuTitle(menu, "폭발/팩/투척물 | 코인: %d\n--------------------ǂ", coins[clientId]);
	AddMenuItem(menu, "option1", "소이탄 상자");
	AddMenuItem(menu, "option2", "폭발탄 상자");
	AddMenuItem(menu, "option3", "폭죽 상자");
	AddMenuItem(menu, "option4", "파이프 폭탄");
	AddMenuItem(menu, "option5", "화염병");
	AddMenuItem(menu, "option6", "담즙병");
	AddMenuItem(menu, "option7", "뒤로");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);
	return Plugin_Handled;
}

public Action:SHOP_Normal_7_MenuDraw(clientId)
{
	new Handle:menu = CreateMenu(SHOP_Normal_7_Handler);
	SetMenuTitle(menu, "근접 무기 | 코인: %d\n--------------------ǂ", coins[clientId]);
	AddMenuItem(menu, "option1", "카타나");
	AddMenuItem(menu, "option2", "카스칼");
	AddMenuItem(menu, "option3", "전기톱");
	AddMenuItem(menu, "option4", "통파");
	AddMenuItem(menu, "option5", "정글도");
	AddMenuItem(menu, "option6", "골프채");
	AddMenuItem(menu, "option7", "크로우바");
	AddMenuItem(menu, "option8", "도끼");
	AddMenuItem(menu, "option9", "일렉기타");
	AddMenuItem(menu, "option10", "프라이팬");
	AddMenuItem(menu, "option11", "크리켓 방망이");
	AddMenuItem(menu, "option12", "야구 방망이");
	AddMenuItem(menu, "option13", "삽");
	AddMenuItem(menu, "option14", "쇠스랑");
	AddMenuItem(menu, "option15", "뒤로");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);

	return Plugin_Handled;
}

////////////////////
///  특 수 메 뉴  ///
///////////////////
public Action:Shop_Special_SU_MenuDraw(clientId)
{
	new Handle:menu = CreateMenu(Shop_Special_SU_Handler);
	SetMenuTitle(menu, "특수 상점 | 코인: %d\n--------------------ǂ", coins[clientId]);
	AddMenuItem(menu, "option1", "탄약 충전");
	AddMenuItem(menu, "option2", "레이저 사이트");
	AddMenuItem(menu, "option3", "동료근처 부활");
	AddMenuItem(menu, "option4", "자살");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);

	return Plugin_Handled;
}

public Action:Shop_Ability_SU_MenuDraw(clientId)
{
	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	Format(Infotext, sizeof(Infotext), "능력 강화 | 코인: %d\n--------------------ǂ", coins[clientId]);
	SetPanelTitle(menu, Infotext);
	Format(Infotext, sizeof(Infotext), "점프 강화 (%d/%d)", Jump[clientId], RS_Balance_JumpLimit());
	DrawPanelItem(menu, Infotext);
	DrawPanelText(menu, "점프 횟수를 증가시킵니다.");
	Format(Infotext, sizeof(Infotext), "가능한 점프수: %d", Jump[clientId]+1);
	DrawPanelText(menu, Infotext);
	DrawPanelItem(menu, "뒤로");
	SendPanelToClient(menu, clientId, Shop_Ability_SUHandler, MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Action:Shop_Rpg_SU_MenuDraw(clientId)
{
	new Handle:menu = CreateMenu(Shop_Rpg_SUHandler);
	SetMenuTitle(menu, "캐릭터 상점 | 코인: %d\n--------------------ǂ", coins[clientId]);
	AddMenuItem(menu, "option1", "환생");
	new String:levelUpLabel[64];
	Format(levelUpLabel, sizeof(levelUpLabel), "레벨 업[%d 제한]", GetConVarInt(maxlevel));
	AddMenuItem(menu, "option2", levelUpLabel);
	AddMenuItem(menu, "option3", "전체 재분배");
	AddMenuItem(menu, "option4", "능력 강화")
	AddMenuItem(menu, "option5", "환생 특전 초기화");
	AddMenuItem(menu, "option6", "환생 코인 상점");
	AddMenuItem(menu, "option7", "뒤로");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);
    
	return Plugin_Handled;
}

public Action:RebirthCoinShopMenuDraw(clientId)
{
	new Handle:menu = CreateMenu(RebirthCoinShopHandler);
	SetMenuTitle(menu, "환생 코인 상점 | 환생 코인: %d\n--------------------ǂ", reincarnationCoins[clientId]);
	new String:skillLabel[96];
	new String:statLabel[96];
	Format(skillLabel, sizeof(skillLabel), "스킬 포인트 %d개 구매 (환생 코인 %d개)", RS_Balance_RebirthSkillAmount(), RS_Shop_ItemPrice(clientId, 56));
	Format(statLabel, sizeof(statLabel), "스탯 포인트 %d개 구매 (환생 코인 %d개)", RS_Balance_RebirthStatAmount(), RS_Shop_ItemPrice(clientId, 57));
	AddMenuItem(menu, "option1", skillLabel);
	AddMenuItem(menu, "option2", statLabel);
	AddMenuItem(menu, "option3", "뒤로");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);

	return Plugin_Handled;
}

public RebirthCoinShopHandler(Handle:menu, MenuAction:action, client, itemNum)
{
	if (action == MenuAction_Select)
	{
		switch (itemNum)
		{
			case 0:
			{
				buyitem[client] = 56;
				ReincarnationsConfirmFunc(client);
			}
			case 1:
			{
				buyitem[client] = 57;
				ReincarnationsConfirmFunc(client);
			}
			case 2:
			{
				Shop_Rpg_SU_MenuDraw(client);
			}
		}
	}
}


public ReincarnationMenuDraw(client)
{
	new String:Infotext[64];
	new Handle:menu = CreatePanel();
	Format(Infotext, sizeof(Infotext), "환생 | 코인: %d ",coins[client]);
	SetPanelTitle(menu, Infotext);
	Format(Infotext, sizeof(Infotext), "-----------------------------------------");
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), "환생 시 캐릭터 정보를 처음으로 되돌립니다.");
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), " ");
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), "1. 스킬이 환생의 영향을 받음");
	DrawPanelText(menu, Infotext);
	if (reincarnation[client] < GetConVarInt(maxreincarnation))
		Format(Infotext, sizeof(Infotext), "2. 스탯 포인트 %d개 지급", 5*(reincarnation[client]+1));
	else
		strcopy(Infotext, sizeof(Infotext), "2. 스탯 포인트 보너스 최대치! (500개)");
	DrawPanelText(menu, Infotext);
	new nextRebirth = reincarnation[client] + 1;
	new skillPointReward = RS_Rebirth_GetSkillPointBonus(nextRebirth) - RS_Rebirth_GetSkillPointBonus(reincarnation[client]);
	if (skillPointReward > 0)
		Format(Infotext, sizeof(Infotext), "3. 스킬 포인트 +%d개 지급", skillPointReward);
	else if (reincarnation[client] >= 100)
		strcopy(Infotext, sizeof(Infotext), "3.  스킬 포인트 보너스 최대치! (50개)");
	else
		Format(Infotext, sizeof(Infotext), "3. 스킬 포인트 10개 지급: %d회 환생 시", ((reincarnation[client] / 20) + 1) * 20);
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), " ");
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), "4. 10환생마다 환생 코인 +1개 (최대 10개)");
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), " ");
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), "레벨 %d 부터 환생할 수 있습니다.", RS_Balance_ReincarnationRequiredLevel());
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), " ");
	DrawPanelText(menu, Infotext);
	DrawPanelItem(menu, "환생");
	DrawPanelItem(menu, "뒤로");	
	SendPanelToClient(menu, client, ReincarnationMenuFunc, MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public ALLResetMenuDraw(client)
{
	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	Format(Infotext, sizeof(Infotext), "전체 재분배 | 코인: %d",coins[client]);
	SetPanelTitle(menu, Infotext);
	Format(Infotext, sizeof(Infotext), "-----------------------------------------");
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), "캐릭터의 직업을 [직업 없음]으로 돌아갑니다.");
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), " ");
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), "재분배 후 스탯/스킬 포인트/환생 코인");
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), "스탯 포인트 : %d개", 5*Lv[client] + reincarnation[client]*5);
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), "스킬 포인트 : %d개", Lv[client] + RS_Rebirth_GetSkillPointBonus(reincarnation[client]));
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), "환생 코인 : %d개", reincarnation[client]/10);
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), " ");
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), "조건: %d 레벨 이상, 1차 직업 필요", RS_Balance_ResetRequiredLevel());
	DrawPanelText(menu, Infotext);
	Format(Infotext, sizeof(Infotext), " ");
	DrawPanelText(menu, Infotext);
	DrawPanelItem(menu, "초기화하기");
	DrawPanelItem(menu, "뒤로");	
	SendPanelToClient(menu, client, ALLResetFunc, MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Shop_Rpg_SUHandler(Handle:menu, MenuAction:action, client, itemNum)
{
	if(action == MenuAction_Select)
	{
		switch(itemNum)
		{
			case 0:
			{
				ReincarnationMenuDraw(client);
			}
			case 1:
			{
				if(RS_Shop_IsPriceDisabled(51))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 51;
					CoinLvupConfirmFunc(client);
				}
			}
			case 2:
			{
				ALLResetMenuDraw(client);
			}
			case 3:
			{
				FakeClientCommand(client, "abilitymenu");
			}
			case 4:
			{
				RS_Rebirth_ShowResetConfirmation(client);
			}
			case 5:
			{
				RebirthCoinShopMenuDraw(client);
			}
			case 6://뒤로
			{
				SHOP_MAIN_MenuDraw(client);
			}
		}
	}
}
		
public Shop_Ability_SUHandler(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		switch(param2)
		{
			case 1:
			{
				if (RS_Shop_IsPriceDisabled(49))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 49;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 2://뒤로
			{
				Shop_Rpg_SU_MenuDraw(client);
			}
		}
	}	
}


public CoinsConfirmHandler(Handle:menu, MenuAction:action, client, itemNum)
{
	if (action == MenuAction_Select)
	{   
		if (itemNum == 0)
		{
			RepeatBuy(client, 0);
		}
	}
}

public ReincarnationsConfirmHandler(Handle:menu, MenuAction:action, client, itemNum)
{
	if (action == MenuAction_Select)
	{   
		if (itemNum == 0)
		{
			RepeatBuy(client, 0);
		}
	}
}

public Shop_Normal_SU_Handler(Handle:menu, MenuAction:action, client, param2)
{
	if(action == MenuAction_Select)
	{
		switch(param2)
		{
			case 0:
			{
				SHOP_Normal_1_MenuDraw(client);
			}
			case 1:
			{
				SHOP_Normal_2_MenuDraw(client);
			}
			case 2:
			{
				SHOP_Normal_3_MenuDraw(client);
			}
			case 3:
			{
				SHOP_Normal_4_MenuDraw(client);
			}
			case 4:
			{
				SHOP_Normal_5_MenuDraw(client);
			}
			case 5:
			{
				SHOP_Normal_6_MenuDraw(client);
			}
			case 6:
			{
				SHOP_Normal_7_MenuDraw(client);
			}
		}
	}
}
//치료관련
public SHOP_Normal_1_Handler(Handle:menu, MenuAction:action, client, itemNum)
{
	if(action == MenuAction_Select)
	{
		switch(itemNum)
		{
			case 0:
			{
				if(RS_Shop_IsPriceDisabled(0))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 0;
					CoinsConfirmFunc(client);
				}
			}
			case 1:
			{
				if(RS_Shop_IsPriceDisabled(1))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 1;
					CoinsConfirmFunc(client);
				}
			}
			case 2:
			{
				if(RS_Shop_IsPriceDisabled(2))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 2;
					CoinsConfirmFunc(client);
				}
			}
			case 3:
			{
				if(RS_Shop_IsPriceDisabled(3))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 3;
					CoinsConfirmFunc(client);
				}
			}
			case 4:
			{
				Shop_Normal_SU_MenuDraw(client);
			}
		}
	}
}
//AR
public SHOP_Normal_2_Handler(Handle:menu, MenuAction:action, client, itemNum)
{
	if(action == MenuAction_Select)
	{
		switch(itemNum)
		{
			case 0:
			{
				if(RS_Shop_IsPriceDisabled(6))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 6;
					CoinsConfirmFunc(client);
				}
			}
			case 1:
			{
				if(RS_Shop_IsPriceDisabled(7))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 7;
					CoinsConfirmFunc(client);
				}
			}
			case 2:
			{
				if(RS_Shop_IsPriceDisabled(8))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 8;
					CoinsConfirmFunc(client);
				}
			}
			case 3:
			{
				if(RS_Shop_IsPriceDisabled(9))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 9;
					CoinsConfirmFunc(client);
				}
			}
			case 4:
			{
				if(RS_Shop_IsPriceDisabled(13))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 13;
					CoinsConfirmFunc(client);
				}
			}
			case 5:
			{
				Shop_Normal_SU_MenuDraw(client);
			}
		}
	}
}
//기관단총
public SHOP_Normal_3_Handler(Handle:menu, MenuAction:action, client, itemNum)
{
	if(action == MenuAction_Select)
	{
		switch(itemNum)
		{
			case 0:
			{
				if(RS_Shop_IsPriceDisabled(10))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 10;
					CoinsConfirmFunc(client);
				}
			}
			case 1:
			{
				if(RS_Shop_IsPriceDisabled(11))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 11;
					CoinsConfirmFunc(client);
				}
			}
			case 2:
			{
				if(RS_Shop_IsPriceDisabled(12))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 12;
					CoinsConfirmFunc(client);
				}
			}
			case 3:
			{
				Shop_Normal_SU_MenuDraw(client);
			}
		}
	}
}
//저격총
public SHOP_Normal_4_Handler(Handle:menu, MenuAction:action, client, itemNum)
{
	if(action == MenuAction_Select)
	{
		switch(itemNum)
		{
			case 0:
			{
				if(RS_Shop_IsPriceDisabled(14))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 14;
					CoinsConfirmFunc(client);
				}
			}
			case 1:
			{
				if(RS_Shop_IsPriceDisabled(15))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 15;
					CoinsConfirmFunc(client);
				}
			}
			case 2:
			{
				if(RS_Shop_IsPriceDisabled(16))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 16;
					CoinsConfirmFunc(client);
				}
			}
			case 3:
			{
				if(RS_Shop_IsPriceDisabled(17))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 17;
					CoinsConfirmFunc(client);
				}
			}
			case 4:
			{
				Shop_Normal_SU_MenuDraw(client);
			}
		}
	}
}
//샷건/권총
public SHOP_Normal_5_Handler(Handle:menu, MenuAction:action, client, itemNum)
{
	if(action == MenuAction_Select)
	{
		switch(itemNum)
		{
			case 0:
			{
				if(RS_Shop_IsPriceDisabled(21))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 21;
					CoinsConfirmFunc(client);
				}
			}
			case 1:
			{
				if(RS_Shop_IsPriceDisabled(22))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 22;
					CoinsConfirmFunc(client);
				}
			}
			case 2:
			{
				if(RS_Shop_IsPriceDisabled(23))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 23;
					CoinsConfirmFunc(client);
				}
			}
			case 3:
			{
				if(RS_Shop_IsPriceDisabled(24))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 24;
					CoinsConfirmFunc(client);
				}
			}
			case 4:
			{
				if(RS_Shop_IsPriceDisabled(25))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 25;
					CoinsConfirmFunc(client);
				}
			}
			case 5:		
			{
				if(RS_Shop_IsPriceDisabled(26))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 26;
					CoinsConfirmFunc(client);
				}
			}
			case 6:
			{
				Shop_Normal_SU_MenuDraw(client);
			}
		}
	}
}
// 6번 폭발/팩/투척류
public SHOP_Normal_6_Handler(Handle:menu, MenuAction:action, client, itemNum)
{
	if(action == MenuAction_Select)
	{
		switch(itemNum)
		{
			case 0:
			{
				if(RS_Shop_IsPriceDisabled(28))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 28;
					CoinsConfirmFunc(client);
				}
			}
			case 1:
			{
				if(RS_Shop_IsPriceDisabled(27))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 27;
					CoinsConfirmFunc(client);
				}
			}
			case 2:
			{
				if(RS_Shop_IsPriceDisabled(29))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 29;
					FireworkConfirmFunc(client);
				}
			}
			case 3:
			{
				if(RS_Shop_IsPriceDisabled(18))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 18;
					PipebombConfirmFunc(client);
				}
			}
			case 4:
			{
				if(RS_Shop_IsPriceDisabled(19))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 19;
					MolotovConfirmFunc(client);
				}
			}
			case 5:		
			{
				if(RS_Shop_IsPriceDisabled(20))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 20;
					JarConfirmFunc(client);
				}
			}
			case 6:
			{
				Shop_Normal_SU_MenuDraw(client);
			}
		}
	}
}
///7번 근접무기 
public SHOP_Normal_7_Handler(Handle:menu, MenuAction:action, client, itemNum)
{
	if(action == MenuAction_Select)
	{
		switch(itemNum)
		{
			case 0: //카타나
			{
				if (RS_Shop_IsPriceDisabled(30))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 30;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 1: //카스칼
			{
				if (RS_Shop_IsPriceDisabled(31))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 31;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 2: //전기톱
			{
				if (RS_Shop_IsPriceDisabled(32))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 32;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 3: //통파
			{
				if (RS_Shop_IsPriceDisabled(33))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 33;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 4: //정글도
			{
				if (RS_Shop_IsPriceDisabled(34))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 34;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 5: //골프채
			{
				if (RS_Shop_IsPriceDisabled(35))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 35;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 6: //크로우바
			{
				if (RS_Shop_IsPriceDisabled(36))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 36;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 7: //도끼
			{
				if (RS_Shop_IsPriceDisabled(37))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 37;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 8: //일렉기타
			{
				if (RS_Shop_IsPriceDisabled(38))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 38;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 9: //프라이팬
			{
				if (RS_Shop_IsPriceDisabled(39))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 39;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 10: //크리켓방망이
			{
				if (RS_Shop_IsPriceDisabled(40))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 40;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 11: //야구방망이
			{
				if (RS_Shop_IsPriceDisabled(41))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 41;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 12: //삽
			{
				if (RS_Shop_IsPriceDisabled(42))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 42;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 13: //쇠스랑
			{
				if (RS_Shop_IsPriceDisabled(43))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 43;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 14:
			{
				Shop_Normal_SU_MenuDraw(client);
			}
		}
	}
}

public Shop_Special_SU_Handler(Handle:menu, MenuAction:action, client, itemNum)
{
	if ( action == MenuAction_Select ) 
	{
		switch (itemNum)
		{
			case 0: //탄약구매
			{
				if (RS_Shop_IsPriceDisabled(47))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 47;
					AmmoResupplyConfirmFunc(client);
				}
			}
			case 1: //laser
			{
				if (RS_Shop_IsPriceDisabled(44))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 44;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 2: //동료근처 부활
			{
				if (RS_Shop_IsPriceDisabled(45))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 45;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
			case 3: //자살
			{
				if (RS_Shop_IsPriceDisabled(46))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 46;
					FakeClientCommand(client, "pointsconfirm");
				}
			}
		}
	}
}

public ReincarnationMenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		switch(param2)
		{
			case 1://환생
			{
				if(RS_Shop_IsPriceDisabled(48))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 48;
					ReincarnationsConfirmFunc(client);
				}	
			}
			case 2: // 캐릭터 상점으로 돌아가기
			{
				Shop_Rpg_SU_MenuDraw(client);
			}
		}
	}	
}


public ALLResetFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		switch(param2)
		{
			case 1://전체 초기화
			{
				if(RS_Shop_IsPriceDisabled(52))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					buyitem[client] = 52;
					CoinsConfirmFunc(client);
				}
			}
			case 2: // 캐릭터 상점으로 돌아가기
			{
				Shop_Rpg_SU_MenuDraw(client);
			}
		}
	}	
}

public Action:HealIncap(client, args)
{
	{
		if (GetClientTeam(client) == TEAM_SURVIVOR)
		{
			if (!IsPlayerAlive(client))
			{
				PrintToChat(client,"\x04[RS]\x03 부활은 특수메뉴에서 구입하시길 바랍니다.");
			}
			else if (!IsPlayerIncap(client))
			{
				PrintToChat(client,"\x04[RS]\x03 무력화된 상태에서만 살 수 있는 아이템입니다.");
			}
			else
			{
				buyitem[client] = 5;
				FakeClientCommand(client, "rebuy");
			}
		}
	}
}

public Action:RepeatBuy(client, args)
{
	if(IsFakeClient(client) || !IsClientInGame(client))
		return Plugin_Handled;
	if (RS_BlockIfRPGNotLoaded(client))
		return Plugin_Handled;
		
	switch(buyitem[client])
	{
		case 0: //아드레날린
		{
			if (coins[client] >= RS_Shop_ConVarPrice(client, points_health_adrenaline))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "adrenaline");

					ChargeCoins(client, points_health_adrenaline);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 1: //진통제
		{
			if (coins[client] >= RS_Shop_ConVarPrice(client, points_health_pills))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "pain_pills");

					ChargeCoins(client, points_health_pills);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 2: //메드킷
		{
			if (coins[client] >= RS_Shop_ConVarPrice(client, points_health_medkit))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "first_aid_kit");

					ChargeCoins(client, points_health_medkit);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 3: //전기충격기
		{
			if (coins[client] >= RS_Shop_ConVarPrice(client, points_health_defib))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "defibrillator");

					ChargeCoins(client, points_health_defib);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 4: //회복 .생존자.
		{
			if (coins[client] >= RS_Shop_ConVarPrice(client, points_health_heal))
			{
				if (IsPlayerIncap(client))
				{
					PrintToChat(client,"\x04[RS]\x03 무력화된 상태에서는 이 아이템을 살 수 없습니다.");
				}
				else if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					SetPlayerHealth(client);

					ChargeCoins(client, points_health_heal);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 5: //무력화상태 회복
		{
			if (coins[client] >= RS_Shop_ConVarPrice(client, points_health_incapheal))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else if (!IsPlayerIncap(client))
				{
					PrintToChat(client,"\x04[RS]\x03 무력화된 상태에서만 살 수 있는 아이템입니다.");
				}
				else
				{
					CheatCommand(client, "give", "health");
					SetEntProp(client,Prop_Send,"m_iHealth", 30);

					ChargeCoins(client, points_health_incapheal);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 6: //AK47
		{
			if (coins[client] >= RS_Shop_ConVarPrice(client, points_rifle_ak47))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "rifle_ak47");

					ChargeCoins(client, points_rifle_ak47);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 7: //M16
		{
			if (coins[client] >= RS_Shop_ConVarPrice(client, points_rifle_m16))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "rifle");

					ChargeCoins(client, points_rifle_m16);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 8: // desert
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_rifle_desert))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "rifle_desert");

					ChargeCoins(client, points_rifle_desert);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 9: // SG552
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_rifle_sg552))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "rifle_sg552");

					ChargeCoins(client, points_rifle_sg552);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 10: // Silenced
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_smg_silenced))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "smg_silenced");

					ChargeCoins(client, points_smg_silenced);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 11: // MP5기관단총
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_smg_mp5))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "smg_mp5");

					ChargeCoins(client, points_smg_mp5);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 12: // 기관단총 
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_smg_smg))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "smg");

					ChargeCoins(client, points_smg_smg);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 13: // M60머신건
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_smg_m60))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "rifle_m60");

					ChargeCoins(client, points_smg_m60);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 14: // Hunting저격총 
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_snp_hunting))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "hunting_rifle");

					ChargeCoins(client, points_snp_hunting);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 15: // AWP저격총
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_snp_awp))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "sniper_awp");

					ChargeCoins(client, points_snp_awp);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 16: // AWP저격총
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_snp_military))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "sniper_military");

					ChargeCoins(client, points_snp_military);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 17: // Scout저격총
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_snp_scout))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "sniper_scout");

					ChargeCoins(client, points_snp_scout);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 18: // 파이프폭탄
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_hup_pipebomb))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else if(pipebombbuyremain[client] < RS_Balance_ThrowableLimit())
				{
					CheatCommand(client, "give", "pipe_bomb");

					ChargeCoins(client, points_hup_pipebomb);
					pipebombbuyremain[client] += 1;
				}
				else
				{
					PrintToChat(client,"\x04[RS]\x03 라운드 구매 횟수를 전부 사용했습니다.");
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 19: // 화염병
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_hup_molotov))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else if(molotovbuyremain[client] < RS_Balance_ThrowableLimit())
				{
					CheatCommand(client, "give", "molotov");

					ChargeCoins(client, points_hup_molotov);
					molotovbuyremain[client] += 1;
				}
				else
				{
					PrintToChat(client,"\x04[RS]\x03 라운드 구매 횟수를 전부 사용했습니다.");
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 20: // 부머토사물
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_hup_vomitjar))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else if(bilebuyremain[client] < RS_Balance_ThrowableLimit())
				{
					CheatCommand(client, "give", "vomitjar");

					ChargeCoins(client, points_hup_vomitjar);
					bilebuyremain[client] += 1;
				}
				else
				{
					PrintToChat(client,"\x04[RS]\x03 라운드 구매 횟수를 전부 사용했습니다.");
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 21: // 샷건
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_shot_shotgun))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "pumpshotgun");

					ChargeCoins(client, points_shot_shotgun);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 22: // Auto 삿건
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_shot_auto))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "autoshotgun");

					ChargeCoins(client, points_shot_auto);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		
		case 23: // SPAS 자동 샷건
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_shot_spas))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "shotgun_spas");

					ChargeCoins(client, points_shot_spas);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 24: // Chrome샷건
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_shot_chrome))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "shotgun_chrome");

					ChargeCoins(client, points_shot_chrome);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 25: // 권총
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_pistol_pistol))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "pistol");

					ChargeCoins(client, points_pistol_pistol);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 26: // 데저트이글
		{
			if(coins[client] >= RS_Shop_ConVarPrice(client, points_pistol_magnum))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "pistol_magnum");

					ChargeCoins(client, points_pistol_magnum);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 27: //explosive ammo
		{
		   if (coins[client] >= RS_Shop_ConVarPrice(client, points_expl_explosive))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					//Give the player explosive ammo
					CheatCommand(client, "give", "upgradepack_explosive");
					ChargeCoins(client, points_expl_explosive);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 28: //incendiary ammo pack
		{
			if (coins[client] >= RS_Shop_ConVarPrice(client, points_expl_incendiary))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "upgradepack_incendiary");
					
					ChargeCoins(client, points_expl_incendiary);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 29: //firework crate
		{
		   if (coins[client] >= RS_Shop_ConVarPrice(client, points_expl_firework))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else if(fireworkbuyremain[client] < RS_Balance_ThrowableLimit())
				{
					//Give the player a firework crate
					CheatCommand(client, "give", "fireworkcrate");
					ChargeCoins(client, points_expl_firework);
					fireworkbuyremain[client] += 1;
				}
				else
				{
					PrintToChat(client,"\x04[RS]\x03 라운드 구매 횟수를 전부 사용했습니다.");
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 30: //katana
		{
		   if (coins[client] >= RS_Shop_ConVarPrice(client, points_melee_katana))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					//Give the player katana
					CheatCommand(client, "give", "katana");
					ChargeCoins(client, points_melee_katana);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 31: //카스칼
		{
			if (coins[client] >= RS_Shop_ConVarPrice(client, points_melee_knife))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "knife");
					ChargeCoins(client, points_melee_knife);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}	
		case 32: //chainsaw
		{
		   if (coins[client] >= RS_Shop_ConVarPrice(client, points_melee_chainsaw))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					//Give the player chainsaw
					CheatCommand(client, "give", "chainsaw");
					ChargeCoins(client, points_melee_chainsaw);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 33: //tonfa
		{
		   if (coins[client] >= RS_Shop_ConVarPrice(client, points_melee_tonfa))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					//Give the player tonfa
					CheatCommand(client, "give", "tonfa");
					ChargeCoins(client, points_melee_tonfa);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 34: //machete
		{
		   if (coins[client] >= RS_Shop_ConVarPrice(client, points_melee_machete))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					//Give the player machete
					CheatCommand(client, "give", "machete");
					ChargeCoins(client, points_melee_machete);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 35: //골프채
		{
			if (coins[client] >= RS_Shop_ConVarPrice(client, points_melee_golfclub))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "golfclub");
					ChargeCoins(client, points_melee_golfclub);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}	
		case 36: //crowbar
		{
		   if (coins[client] >= RS_Shop_ConVarPrice(client, points_melee_crowbar))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "crowbar");
					ChargeCoins(client, points_melee_crowbar);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 37: //fireaxe
		{
		   if (coins[client] >= RS_Shop_ConVarPrice(client, points_melee_fireaxe))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "fireaxe");
					ChargeCoins(client, points_melee_fireaxe);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 38: //electric_guitar
		{
		   if (coins[client] >= RS_Shop_ConVarPrice(client, points_melee_electric_guitar))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "electric_guitar");
					ChargeCoins(client, points_melee_electric_guitar);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 39: //frying_pan
		{
		   if (coins[client] >= RS_Shop_ConVarPrice(client, points_melee_frying_pan))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "frying_pan");
					ChargeCoins(client, points_melee_frying_pan);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 40: //cricket_bat
		{
		   if (coins[client] >= RS_Shop_ConVarPrice(client, points_melee_cricket_bat))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "cricket_bat");
					
					ChargeCoins(client, points_melee_cricket_bat);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 41: //baseball_bat
		{
		   if (coins[client] >= RS_Shop_ConVarPrice(client, points_melee_baseball_bat))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "baseball_bat");
					
					ChargeCoins(client, points_melee_baseball_bat);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 42: //shovel
		{
		   if (coins[client] >= RS_Shop_ConVarPrice(client, points_melee_shovel))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "shovel");
					
					ChargeCoins(client, points_melee_shovel);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 43: //pitchfork
		{
		   if (coins[client] >= RS_Shop_ConVarPrice(client, points_melee_pitchfork))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "give", "pitchfork");
					
					ChargeCoins(client, points_melee_pitchfork);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 44: //laser
		{
			if (coins[client] >= RS_Shop_ConVarPrice(client, laserpoints))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					//Give the player laser sight
					new iWeapon = GetPlayerWeaponSlot(client, 0);
					if (IsValidEdict(iWeapon))
					{
						CheatCommand(client, "upgrade_add", "LASER_SIGHT");
						ChargeCoins(client, laserpoints);
					}
					else
					{
						PrintToChat(client,"\x04[RS]\x03 주무기가 필요합니다.");
					}
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}		
		case 45: //동료근처부활
		{
			if (coins[client] >= RS_Shop_ConVarPrice(client, respawnbesidememberpoints))
			{
				if (IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽은 상태에서만 살 수 있습니다.");
				}
				else
				{
					GetClientAbsOrigin(client, Respawn_Origin[client]);
					if (CreateTimer(0.5, WaitForRespawnLoc, GetClientUserId(client)) == INVALID_HANDLE)
						PrintToChat(client, "\x04[RS]\x03 부활을 시작하지 못했습니다.");
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 46: //생존자용 자살
		{
			if (coins[client] >= RS_Shop_ConVarPrice(client, suicidepoints))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else
				{
					CheatCommand(client, "kill");
					PrintToChatAll("\x04[RS]\x05 %N\x03님이 자살을 구매하셨습니다.", client);
					ChargeCoins(client, suicidepoints);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 47: //탄약 구매
		{
			if (coins[client] >= RS_Shop_ConVarPrice(client, ammobuy))
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
					return;
				}

				decl String:weaponname[64];
				GetClientWeapon(client, weaponname, sizeof(weaponname));

				if(StrEqual(weaponname, "weapon_rifle_m60", false) || StrEqual(weaponname, "weapon_grenade_launcher", false))
				{
					PrintToChat(client,"\x04[RS]\x03 해당 무기는 탄약을 구매할 수 없습니다.");
					return;
				}

				new iWeapon = GetPlayerWeaponSlot(client, 0);
				new ammoLimit = RS_Balance_AmmoBuyLimit();

				if (IsValidEdict(iWeapon) && ammobuyremain[client] < ammoLimit)
				{
					CheatCommand(client, "give", "ammo");
					PrintToChat(client,"\x04[RS]\x03 탄약 구매 총 사용 횟수: %d회/%d회", ammobuyremain[client]+1, ammoLimit);

					ChargeCoins(client, ammobuy);
					ammobuyremain[client] += 1;
				}
				else if(ammobuyremain[client] >= ammoLimit)
				{
					PrintToChat(client,"\x04[RS]\x03 탄약 구매 횟수를 전부 사용했습니다.");
				}
				else
				{
					PrintToChat(client,"\x04[RS]\x03 주무기가 필요합니다.");
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 48: //환생
		{
			new price = RS_Shop_ReincarnationPrice(client);
			if (coins[client] >= price)
			{
				if(Lv[client] < RS_Balance_ReincarnationRequiredLevel())
				{
					PrintToChat(client, "\x04[RS]\x03 현재 레벨이 낮아 환생을 할 수 없습니다.");
					return;
				}
				else
				{
					if(reincarnation[client] < GetConVarInt(maxreincarnation))
					{
						if (!RS_Shop_TryCharge(client, price))
						{
							PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
							return;
						}

						int oldReincarnation = reincarnation[client];
						Reaet_All(client);
						reincarnation[client] = oldReincarnation + 1;
						Lv[client] = 1;
						EXP[client] =  0;
						StatusPoint[client] = reincarnation[client]*5;
						SkillPoint[client] = Lv[client] + RS_Rebirth_GetSkillPointBonus(reincarnation[client]);
						reincarnationCoins[client] = RS_Rebirth_GetEarnedCoinLimit(client);
						SetEntData(client, FindDataMapInfo(client, "m_iHealth"), RPG_CalculateMaxHealth(client), 4, true);
						SetEntData(client, FindDataMapInfo(client, "m_iMaxHealth"), RPG_CalculateMaxHealth(client), 4, true);
						RS_Data_MarkDirty(client);
						RS_Rebirth_SaveClient(client);
						PrintToChatAll("\x04[RS] \x05%N\x03님이 환생했습니다!", client);
						PrintToChat(client, "\x04[RS] \x03환생 보상이 지급되었습니다.");
						if (reincarnation[client] % 10 == 0) //10회차마다 1개씩 지급
							PrintToChat(client, "\x04[RS] \x03환생 코인 +1 (보유 %d/10)", reincarnationCoins[client]);
						if (reincarnation[client] % 20 == 0) //20회차마다 1개씩 지급
							PrintToChat(client, "\x04[RS] \x03스킬 포인트 +10 (총 환생 보너스 %d개)", RS_Rebirth_GetSkillPointBonus(reincarnation[client]));
						AttachParticleV2(client, "fireworks_01");
					}
					else
					{
						PrintToChat(client, "\x04[RS]\x03 이미 최대치에 도달했습니다.");
					}
				}
			}	
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 49: //점프 강화
		{
			new price = RS_Shop_ItemPrice(client, 49);
			if (coins[client] >= price)
			{
				if (!IsPlayerAlive(client))
				{
					PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				}
				else if(Lv[client] < RS_Balance_JumpRequiredLevel())
				{
					PrintToChat(client, "\x04[RS]\x05 %d \x03레벨부터 이 작업을 수행할 수 있습니다.", RS_Balance_JumpRequiredLevel());
				}
				else if(Jump[client] < RS_Balance_JumpLimit())
				{
					if (RS_Shop_TryCharge(client, price))
					{
						Jump[client] += 1;
						PrintToChat(client,"\x04[RS] 점프 강화\x03가 \x04%d\x03 레벨이 되었습니다.", Jump[client]);
					}
				}
				else
				{
					PrintToChat(client,"\x04[RS] \x03더 이상 \x04점프 강화\x03를 할 수 없습니다.");
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 51: //레벨업
		{
			new maxLevelValue = GetConVarInt(maxlevel);
			new price = RS_Shop_LevelUpPrice(client);

			if (coins[client] >= price)
			{
				if(Lv[client] < maxLevelValue)
				{
					if (RS_Shop_TryCharge(client, price))
					{
						Lv[client] += 1;
						StatusPoint[client] += 5;
						SkillPoint[client] += 1;
						EmitSoundToClient(client,"level/gnomeftw.wav");
						PrintToChat(client, "\x04:: 레벨 %d :: \x05레벨이 올랐습니다! \x03 :: 스탯 포인트 +5 스킬 포인트 +1 ::",Lv[client]);
						EXP[client] = 0;
						AttachParticleV2(client, "achieved");
						AttachParticleV2(client, "mini_fireworks");
					}
				}
				else
				{
					PrintToChat(client, "\x04[RS]\x03 최대 레벨 %d에 도달했습니다.", maxLevelValue);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 52: //전체 재분배
		{
			new price = RS_Shop_ItemPrice(client, 52);
			if (coins[client] >= price)
			{
				if(JD[client] == 0 || Lv[client] < RS_Balance_ResetRequiredLevel()){
					PrintToChat(client, "\x04[RS]\x05 직업\x03이 없거나\x05 %d \x03레벨이 아니여서 재분배를 하지 못했습니다.", RS_Balance_ResetRequiredLevel());
					return;
				}

				else if (RS_Shop_TryCharge(client, price))
				{
					Reaet_All(client);
					StatusPoint[client] = 5*Lv[client] + reincarnation[client]*5;
					SkillPoint[client] = Lv[client] + RS_Rebirth_GetSkillPointBonus(reincarnation[client]);
					PrintToChat(client, "\x04[RS] \x05전체 재분배가 완료되었습니다.\n");
					RS_Data_MarkDirty(client);
				}
			}
			else
			{
				PrintToChat(client,"\x04[RS] \x05코인\x03이 부족합니다.");
			}
		}
		case 55: //환생 특전 재분배
		{
			RS_Rebirth_ResetPerks(client);
		}
		case 56: //스킬 포인트 구매
		{
			new cost = RS_Shop_ItemPrice(client, 56);
			new amount = RS_Balance_RebirthSkillAmount();
			if (RS_Shop_IsPriceDisabled(56))
			{
				PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				return;
			}
			if (reincarnationCoins[client] < cost)
			{
				PrintToChat(client, "\x04[RS] \x03환생 코인이 부족합니다.");
				return;
			}

			reincarnationCoins[client] -= cost;
			SkillPoint[client] += amount;
			PrintToChat(client, "\x04[RS] \x03스킬 포인트 +%d (환생 코인 -%d)", amount, cost);
			RS_Data_MarkDirty(client);
			RS_Data_SavePlayer(client);
			RebirthCoinShopMenuDraw(client);
		}
		case 57: //스탯 포인트 구매
		{
			new cost = RS_Shop_ItemPrice(client, 57);
			new amount = RS_Balance_RebirthStatAmount();
			if (RS_Shop_IsPriceDisabled(57))
			{
				PrintToChat(client,"\x04[RS]\x03 죽어 있는 상태에선 구매할 수 없습니다.");
				return;
			}
			if (reincarnationCoins[client] < cost)
			{
				PrintToChat(client, "\x04[RS] \x03환생 코인이 부족합니다.");
				return;
			}

			reincarnationCoins[client] -= cost;
			StatusPoint[client] += amount;
			PrintToChat(client, "\x04[RS] \x03스탯 포인트 +%d (환생 코인 -%d)", amount, cost);
			RS_Data_MarkDirty(client);
			RS_Data_SavePlayer(client);
			RebirthCoinShopMenuDraw(client);
		}
	}
}

public Action:WaitForRespawnLoc(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if (client < 1 || client > MaxClients || !IsClientInGame(client))
		return Plugin_Stop;
	if (RS_BlockIfRPGNotLoaded(client))
		return Plugin_Stop;
	if (GetClientTeam(client) != TEAM_SURVIVOR)
		return Plugin_Stop;
	if (IsPlayerAlive(client))
	{
		PrintToChat(client, "\x04[RS]\x03 죽은 상태에서만 살 수 있습니다.");
		return Plugin_Stop;
	}

	new bool:foundTeammate = false;
	new Float:bestDistance = 0.0;
	new nearClient = 0;

	for(new i = 1; i <= MaxClients; i++)
	{
		if(i == client || !IsClientInGame(i) || !IsPlayerAlive(i))
			continue;
		if(GetClientTeam(i) != TEAM_SURVIVOR)
			continue;

		GetClientAbsOrigin(i, Respawn_Origin[i]);
		new Float:distance = GetVectorDistance(Respawn_Origin[client], Respawn_Origin[i]);
		if(!foundTeammate || distance < bestDistance)
		{
			foundTeammate = true;
			bestDistance = distance;
			nearClient = i;
		}
	}

	if(foundTeammate)
	{
		new price = RS_Shop_ConVarPrice(client, respawnbesidememberpoints);
		if(!RS_Shop_TryCharge(client, price))
		{
			PrintToChat(client, "\x04[RS] \x05코인\x03이 부족합니다.");
			return Plugin_Stop;
		}

		new NearLoc = nearClient;
				L4D_RespawnPlayer(client);
				GetClientAbsOrigin(NearLoc, Respawn_Origin[NearLoc]);
				SetEntityMoveType(client, MOVETYPE_NOCLIP);
				Respawn_Origin[NearLoc][2] = Respawn_Origin[NearLoc][2] + 20;
				TeleportEntity(client, Respawn_Origin[NearLoc], NULL_VECTOR, NULL_VECTOR);
				SetEntityMoveType(client, MOVETYPE_WALK);
				PrintToChatAll("\x04[RS]\x05 %N\x03님이 부활을 구매했습니다.", client);
				if(JD[client] != 0)
				{
					if(JD[client] == 1)
					{
						if(TC1_MALv[client] > 0)
						{
							TC1_MABL[client] = true;
						}
					}
					else if(JD[client] == 2)
					{
					}
					else if(JD[client] == 3)
					{
						if(WA1_BSLv[client] > 0)
						{
							WA1_BSBL[client] = true;
						}
					}
					else if(JD[client] == 4)
					{
						if(AM1_BZLv[client] > 0)
						{
							AM1_BZBL[client] = true;
							AM1_BZU[client] = false;
						}
						if(AM1_INLv[client] > 0)
						{
							AM1_INBL[client] = true;
							AM1_INU[client] = false;
						}
					}
					else if(JD[client] == 6)
					{
						if(MA1_BTLv[client] > 0)
						{
							MA1_BTBL[client] = true;
						}
					}
					else if(JD[client] == 7)
					{
						if(BS1_HSLv[client] > 0)
						{
							BS1_HSBL[client] = true;
							
							if(BS1_HS_Cheak[client] == true)
							{
								BS1_HS_Cheak[client] = false;
							}
						}
						if(BS1_HLv[client] > 0)
						{
							BS1_BBL[client] = true;
						}
					}
				}
				// 2차 직업스킬 초기화
				if(JD2[client] != 0)
				{
					if(JD2[client] == 1)
					{
						if(TC2_F18Lv[client] > 0)
						{
							TC2_F18BL[client] = true;
						}
						if(TC2_SMLv[client] > 0)
						{
							TC2_SMBL[client] = true;
						}
					}
					if(JD2[client] == 2)
					{
					}
					if(JD2[client] == 3)
					{
						if(WA2_PHMLv[client] > 0)
							RS_WA2_InitializeClient(client);
					}
					if(JD2[client] == 4)
					{
					}
					if(JD2[client] == 5)
					{
					}
					if(JD2[client] == 6)
					{
					}
					if(JD2[client] == 7)
					{
					}
					if(JD2[client] == 8)
					{
					}
				}
			}
			else
			{
				PrintToChat(client,"근처에 생존자가 없습니다.");
			}
	return Plugin_Stop;
}

public Action:StatusUp(Handle:timer, any:userid)
{
	int client = GetClientOfUserId(userid);
	if(client < 1 || client > MaxClients || !IsClientInGame(client))
		return Plugin_Stop;

	RebuildStatus(client);
	return Plugin_Stop;
}

stock RebuildStatus(client)
{
	new bool:isSurvivor = (GetClientTeam(client) == TEAM_SURVIVOR && !IsFakeClient(client));
	new maxHealth = isSurvivor ? RPG_CalculateMaxHealth(client) : 100;
	new Float:gravity = isSurvivor ? (1.0 - (Agi[client] * 0.001)) : 1.0;

	// 엔진/캐시가 이미 목표값이면 NetProp 쓰기를 건너뛴다.
	new maxHealthOffset = -1;
	if (RPG_EnsureHealthOffsets(client))
		maxHealthOffset = g_iRPGMaxHealthOffset;
	else
		maxHealthOffset = FindDataMapInfo(client, "m_iMaxHealth");

	if (maxHealthOffset != -1)
	{
		new curMaxHealth = GetEntData(client, maxHealthOffset, 4);
		if (curMaxHealth != maxHealth)
			SetEntData(client, maxHealthOffset, maxHealth, 4, true);
	}

	new Float:curGravity = GetEntityGravity(client);
	if (FloatAbs(curGravity - gravity) > 0.0001)
		SetEntityGravity(client, gravity);

	if (isSurvivor)
		RS_ResetSurvivorLaggedMovement(client);

	RS_SyncAgiSpeedCvars(client);
}