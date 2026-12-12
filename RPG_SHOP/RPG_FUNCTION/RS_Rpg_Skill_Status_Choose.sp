#define RS_SKILL_INVEST_SOUND "weapons/auto_shotgun/gunother/autoshotgun_boltforward.wav"

/**
 * 공통 스킬 포인트 투자.
 * @return 투자 성공 시 true
 */
stock bool RS_InvestSkillPoint(int client, int &level, int maxLevel, int requiredJob, bool requireSecondary, const char[] jobLabel)
{
	int job = requireSecondary ? JD2[client] : JD[client];
	if (job != requiredJob)
	{
		PrintToChat(client, "\x04%s \x03전용스킬 입니다.", jobLabel);
		return false;
	}

	if (RS_BlockIfRPGNotLoaded(client))
		return false;

	if (SkillPoint[client] < 1)
	{
		PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
		return false;
	}

	if (level >= maxLevel)
	{
		PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
		return false;
	}

	level += 1;
	SkillPoint[client] -= 1;
	EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
	RS_Data_MarkDirty(client);
	return true;
}

public Skill_Choose_SU_MenuDraw(client)
{
	if (RS_BlockIfRPGNotLoaded(client))
		return;

	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	FormatEx(Infotext, sizeof(Infotext), "스킬 메뉴 | 스킬 포인트: %d", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	DrawPanelText(menu, ">> 공통 스킬");
	FormatEx(Infotext, sizeof(Infotext), "정수의 힘[%d]", C_EP[client]);
	DrawPanelItem(menu, Infotext);
	FormatEx(Infotext, sizeof(Infotext),"----------------------ǂ");
	DrawPanelText(menu, Infotext);
	DrawPanelText(menu, ">> 직업 스킬");
	if(JD[client] == 1)
	{
		DrawPanelItem(menu, "전술가 1차");
	}
	else if(JD[client] == 2)
	{
		DrawPanelItem(menu, "레인저 1차");
	}
	else if(JD[client] == 3)
	{
		DrawPanelItem(menu, "팔라딘 1차");
	}
	else if(JD[client] == 4)
	{
		DrawPanelItem(menu, "아크메이지 1차");
	}
	else if(JD[client] == 5)
	{
		DrawPanelItem(menu, "소드마스터 1차");
	}
	else if(JD[client] == 6)
	{
		DrawPanelItem(menu, "마이스터 1차");
	}
	else if(JD[client] == 7)
	{
		DrawPanelItem(menu, "비숍 1차");
	}
	else
	{
		DrawPanelItem(menu, "1차 직업 스킬", ITEMDRAW_DISABLED);
	}
	if(JD2[client] == 1)
	{
		DrawPanelItem(menu, "전술가 2차");
	}
	else if(JD2[client] == 2)
	{
		DrawPanelItem(menu, "레인저 2차");
	}
	else if(JD2[client] == 3)
	{
		DrawPanelItem(menu, "팔라딘 2차");
	}
	else if(JD2[client] == 4)
	{
		DrawPanelItem(menu, "아크메이지 2차");
	}
	else if(JD2[client] == 5)
	{
		DrawPanelItem(menu, "소드마스터 2차");
	}
	else if(JD2[client] == 6)
	{
		DrawPanelItem(menu, "마이스터 2차");
	}
	else if(JD2[client] == 7)
	{
		DrawPanelItem(menu, "비숍 2차");
	}
	else
	{
		DrawPanelItem(menu, "2차 직업 스킬", ITEMDRAW_DISABLED);
	}
	DrawPanelText(menu, "----------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");
	
	SendPanelToClient(menu, client, Skill_Choose_SU_MenuFunc,MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Skill_Choose_SU_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action == MenuAction_Select)
	{
		switch(param2)
		{
			case 1://정수의 힘
			{
				Skill_Essential_power_MenuDraw(client);
			}
			case 2://1차 직업스킬 선택
			{
				if(JD[client] == 1)
				{
					Skill_Choose_Engineer_MenuDraw(client);
				}
				else if(JD[client] == 2)
				{
					Skill_Choose_Sniper_MenuDraw(client);
				}
				else if(JD[client] == 3)
				{
					Skill_Choose_Bionic_MenuDraw(client);
				}
				else if(JD[client] == 4)
				{
					Skill_Choose_Wizard_MenuDraw(client);
				}
				else if(JD[client] == 5)
				{
					Skill_Choose_SM_MenuDraw(client);
				}
				else if(JD[client] == 6)
				{
					Skill_Choose_MA1_MenuDraw(client);
				}
				else if(JD[client] == 7)
				{
					Skill_Choose_PR_MenuDraw(client);
				}
				else
				{
					RPG_MAIN_SU_MenuDraw(client);
				}
			}
			case 3://2차 직업스킬 선택
			{
				if(JD2[client] != 0)
				{
					if(JD2[client] == 1)
					{
						Skill_Choose_TC2_MenuDraw(client);
					}
					else if(JD2[client] == 2)
					{
						Skill_Choose_RG2_MenuDraw(client);
					}
					else if(JD2[client] == 3)
					{
						Skill_Choose_BN2_MenuDraw(client);
					}
					else if(JD2[client] == 4)
					{
						Skill_Choose_MG_MenuDraw(client);
					}
					else if(JD2[client] == 5)
					{
						Skill_Choose_SM2_MenuDraw(client);
					}
					else if(JD2[client] == 6)
					{
						Skill_Choose_MA2_MenuDraw(client);
					}
					else if(JD2[client] == 7)
					{
						Skill_Choose_BS2_MenuDraw(client);
					}
				}
				else if(JD[client] != 0)
				{
					RPG_MAIN_SU_MenuDraw(client);
				}
			}
			case 4: //뒤로
			{
				RPG_MAIN_SU_MenuDraw(client);
			}
			case 5://종료
			{
				if(JD[client] != 0 && JD2[client] != 0)
				{
					
				}
			}
		}
	}	
}

public Skill_Essential_power_MenuDraw(client)
{
	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	FormatEx(Infotext, sizeof(Infotext), "스킬 메뉴 | 스킬 포인트: %d ", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	switch(SkillConfirm[client])
	{
		default://정수의 힘
		{
			FormatEx(Infotext, sizeof(Infotext),"----------------------ǂ");
			DrawPanelText(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext),"정수의 힘 - %d/20",C_EP[client]);
			DrawPanelText(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext)," ");
			DrawPanelText(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext),"스킬 레벨에 따라 스탯이 추가로 증가합니다.");
			DrawPanelText(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext),"최대치를 초과할 수 있습니다.");
			DrawPanelText(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext)," ");
			DrawPanelText(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext),"필요 스킬 포인트: 1");
			DrawPanelText(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext),"조건: 레벨 %d 이상", GetConVarInt(maxlevel));
			DrawPanelText(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext), " ")
			DrawPanelText(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext),"힘: %d", C_EP[client]);
			DrawPanelText(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext),"체력: %d(체력: %d)", C_EP[client], C_EP[client]*2);
			DrawPanelText(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext),"지능: %d", C_EP[client]);
			DrawPanelText(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext),"----------------------ǂ");
			DrawPanelText(menu, Infotext);
			DrawPanelItem(menu, "배우기");			
			DrawPanelItem(menu, "뒤로");
			DrawPanelItem(menu, "닫기");					
		}
	}
	SendPanelToClient(menu, client, Skill_Essential_power_MenuFunc, MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Skill_Essential_power_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		switch(param2)
		{
			case 1://정수의 힘
			{
				if(Lv[client] < GetConVarInt(maxlevel))
				{
					Skill_Essential_power_MenuDraw(client);	
					PrintToChat(client, "\x05 %d \x03레벨부터 이 작업을 수행할 수 있습니다.", GetConVarInt(maxlevel))
					return;
				}
				if(SkillPoint[client] > 0)
				{
					if(C_EP[client] < 20)
					{
						C_EP[client] += 1;
						SkillPoint[client] -= 1;
						Str[client] += 1;
						Intelligence[client] += 1;
						CreateTimer(0.1, StatusUp, GetClientUserId(client));
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						Skill_Essential_power_MenuDraw(client);
						if(SkillPoint[client] > 0)
						{
							Skill_Essential_power_MenuDraw(client);
						}
					}
					else
					{
						Skill_Essential_power_MenuDraw(client);
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1)
				{
					Skill_Essential_power_MenuDraw(client);
					PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
				}
			}
			case 2://뒤로
			{
				Skill_Choose_SU_MenuDraw(client);
			}
		}
	}
}

public Skill_Choose_Engineer_MenuDraw(client)
{
	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	FormatEx(Infotext, sizeof(Infotext), "전술가 스킬 | 스킬 포인트: %d ", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	FormatEx(Infotext, sizeof(Infotext), "탄약 제작 - 액티브 [%d/50]", TC1_MALv[client]);
	DrawPanelItem(menu, Infotext);
	FormatEx(Infotext, sizeof(Infotext), "전술 매그넘 - 패시브 [%d/30]", TC1_TMLv[client]);
	DrawPanelItem(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");
	SendPanelToClient(menu, client, Skill_Choose_Engineer_MenuFunc, MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Skill_Choose_Engineer_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_RPG_SkillDetails_Intercept(client, RS_RPG_SKILL_DETAILS_TC1, param2))
			return;
		switch(param2)
		{
			case 1://탄약 제작
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_AMMO;
				if (RS_InvestSkillPoint(client, TC1_MALv[client], 50, 1, false, "전술가"))
				{
					if (TC1_MALv[client] == 1)
						TC1_MABL[client] = true;
					if (SkillPoint[client] > 0)
						Skill_Choose_Engineer_MenuDraw(client);
				}
				else if (JD[client] == 1 && SkillPoint[client] < 1 && TC1_MALv[client] > 0)
				{
					PrintToChat(client, "\x03스킬 \x04탄약 제작 \x03가 활성화 되었습니다.");
					PrintToChat(client, "\x03스킬사용 : Zoom(마우스휠)클릭");
				}
			}
			case 2://전술 매그넘
			{
				if (RS_InvestSkillPoint(client, TC1_TMLv[client], 30, 1, false, "전술가")
					&& SkillPoint[client] > 0)
				{
					Skill_Choose_Engineer_MenuDraw(client);
				}
			}
			case 3://뒤로
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			case 4://닫기
			{

			}
		}
	}
}

public Skill_Choose_Sniper_MenuDraw(client)
{
	new String:Infotext[128];
	new Handle:menu = CreatePanel();

	FormatEx(Infotext, sizeof(Infotext), "레인저 1차 스킬 | 스킬 포인트: %d", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");	
	FormatEx(Infotext, sizeof(Infotext), "쓸만한 저격소총 - 패시브 [%d/30]",RG1_PRLv[client]);
	DrawPanelItem(menu, Infotext);
	FormatEx(Infotext, sizeof(Infotext), "무한 밀치기 - 패시브 [%d/10]", RG1_ISLv[client]);
	DrawPanelItem(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");

	SendPanelToClient(menu, client, Skill_Choose_Sniper_MenuFunc, MENU_TIME_FOREVER);
	CloseHandle(menu);
}


public Skill_Choose_Sniper_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_RPG_SkillDetails_Intercept(client, RS_RPG_SKILL_DETAILS_RG1, param2))
			return;
		switch(param2)
		{
			case 1://쓸만한 저격소총
			{
				if (RS_InvestSkillPoint(client, RG1_PRLv[client], 30, 2, false, "레인저 1차")
					&& SkillPoint[client] > 0)
				{
					Skill_Choose_Sniper_MenuDraw(client);
				}
			}
			case 2://무한 밀치기
			{
				if (RS_InvestSkillPoint(client, RG1_ISLv[client], 10, 2, false, "레인저 1차")
					&& SkillPoint[client] > 0)
				{
					Skill_Choose_Sniper_MenuDraw(client);
				}
			}
			case 3://뒤로
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			case 4://닫기
			{

			}
		}
	}
}

public Skill_Choose_Bionic_MenuDraw(client)
{
	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	FormatEx(Infotext, sizeof(Infotext), "팔라딘 스킬 | 스킬 포인트: %d", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	FormatEx(Infotext, sizeof(Infotext), "용맹한 기운 - 액티브 [%d/40]", WA1_BSLv[client]);
	DrawPanelItem(menu, Infotext);
	FormatEx(Infotext, sizeof(Infotext), "화염 오로라 - 패시브 [%d/30]", WA1_FALv[client]);
	DrawPanelItem(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");

	SendPanelToClient(menu, client, Skill_Choose_Bionic_MenuFunc, MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Skill_Choose_Bionic_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_RPG_SkillDetails_Intercept(client, RS_RPG_SKILL_DETAILS_WA1, param2))
			return;
		switch(param2)
		{
			case 1://용맹한 기운
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_BIO_SHIELD;
				if(SkillPoint[client] > 0 && JD[client] == 3)
				{
					if(WA1_BSLv[client] < 40)
					{
						WA1_BSLv[client] += 1;
						if(WA1_BSLv[client] == 1)
						{
							WA1_BSBL[client] = true;
						}
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_Bionic_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					if(WA1_BSLv[client] > 0)
					{
						PrintToChat(client, "\x03스킬 \x04용맹한 기운 \x03가 활성화 되었습니다.");
						PrintToChat(client, "\x03스킬사용 : Zoom(마우스휠)클릭");
					}
					else
					{
						PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
					}
				}
				if(JD[client] != 3)
				{
					PrintToChat(client, "\x04팔라딘 \x03전용스킬 입니다.");
				}
			}
			case 2://화염 오로라
			{
				if(SkillPoint[client] > 0 && JD[client] == 3)
				{
					if(WA1_FALv[client] < 30)
					{
						WA1_FALv[client] += 1;
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_Bionic_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
				}
				if(JD[client] != 3)
				{
					PrintToChat(client, "\x04팔라딘 \x03전용스킬 입니다.");
				}
			}
			case 3://뒤로
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			case 4://닫기
			{

			}
		}
	}
}

public Skill_Choose_Wizard_MenuDraw(client)
{
	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	FormatEx(Infotext, sizeof(Infotext), "아크메이지 1차 스킬 | 스킬 포인트: %d", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	FormatEx(Infotext, sizeof(Infotext), "흑월식 - 액티브 [%d/40]", AM1_BZLv[client]);
	DrawPanelItem(menu, Infotext);
	FormatEx(Infotext, sizeof(Infotext), "파이어볼 - 액티브 [%d/40]", AM1_INLv[client]);
	DrawPanelItem(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");
	SendPanelToClient(menu,client,Skill_Choose_Wizard_MenuFunc,MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Skill_Choose_Wizard_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_RPG_SkillDetails_Intercept(client, RS_RPG_SKILL_DETAILS_AM1, param2))
			return;
		switch(param2)
		{
			case 1://흑월식
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_BLIZZARD;
				if(SkillPoint[client] > 0 && JD[client] == 4)
				{
					if(AM1_BZLv[client] < 40)
					{
						AM1_BZLv[client] += 1;
						if(AM1_BZLv[client] == 1)
						{
							AM1_BZBL[client] = true;
						}
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_Wizard_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					if(AM1_BZLv[client] > 0)
					{
						PrintToChat(client, "\x03스킬 \x04흑월식 \x03가 활성화 되었습니다.");
						PrintToChat(client, "\x03스킬사용 : Zoom(마우스휠)클릭");
					}
					else
					{
						PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
					}
				}
				if(JD[client] != 4)
				{
					PrintToChat(client, "\x04아크메이지 \x03전용스킬 입니다.");
				}
			}
			case 2://파이어볼
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_FIREBALL;
				if(SkillPoint[client] > 0 && JD[client] == 4)
				{
					if(AM1_INLv[client] < 40)
					{
						AM1_INLv[client] += 1;
						if(AM1_INLv[client] == 1)
						{
							AM1_INBL[client] = true;
						}
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_Wizard_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					if(AM1_INLv[client] > 0)
					{
						PrintToChat(client, "\x03스킬 \x04파이어볼 \x03가 활성화 되었습니다.");
						PrintToChat(client, "\x03스킬사용 : Zoom(마우스휠)클릭");
					}
					else
					{
						PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
					}
				}
				if(JD[client] != 4)
				{
					PrintToChat(client, "\x04아크메이지 \x03전용스킬 입니다.");
				}
			}
			case 3://뒤로
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			case 4://닫기
			{

			}
		}
	}
}

public Skill_Choose_SM_MenuDraw(client)
{
	new String:Infotext[128];
	new Handle:menu = CreatePanel();

	FormatEx(Infotext, sizeof(Infotext), "소드마스터 1차 스킬 | 스킬 포인트: %d", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	FormatEx(Infotext, sizeof(Infotext), "치명적 속도 - 패시브 [%d/30]", SM_GSLv[client]);
	DrawPanelItem(menu, Infotext);
	FormatEx(Infotext, sizeof(Infotext), "피바라기 - 패시브 [%d/30]", SM_LSLv[client]);
	DrawPanelItem(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");
	
	SendPanelToClient(menu,client,Skill_Choose_SM_MenuFunc,MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Skill_Choose_SM_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_RPG_SkillDetails_Intercept(client, RS_RPG_SKILL_DETAILS_SM1, param2))
			return;
		switch(param2)
		{
			case 1://치명적 속도
			{
				if(SkillPoint[client] > 0 && JD[client] == 5)
				{
					if(SM_GSLv[client] < 30)
					{			
						SM_GSLv[client] += 1;
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_SM_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
				}
				if(JD[client] != 5)
				{
					PrintToChat(client, "\x04소드마스터 \x03전용스킬 입니다.");
				}
			}
			case 2://피바라기
			{
				if(SkillPoint[client] > 0 && JD[client] == 5)
				{
					if(SM_LSLv[client] < 30)
					{
						SM_LSLv[client] += 1;
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_SM_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
				}
				if(JD[client] != 5)
				{
					PrintToChat(client, "\x04소드마스터 \x03전용스킬 입니다.");
				}
			}
			case 3://뒤로
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			case 4://닫기
			{

			}
		}
	}
}

public Skill_Choose_MA1_MenuDraw(client)
{
	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	FormatEx(Infotext, sizeof(Infotext), "마이스터 1차 스킬 | 스킬 포인트: %d", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	FormatEx(Infotext, sizeof(Infotext), "마이스터 할인 - 패시브 [%d/20]", MA1_DCLv[client]);
	DrawPanelItem(menu, Infotext);
	FormatEx(Infotext, sizeof(Infotext), "탄약 강화 - 패시브 [%d/40]", MA1_PWLv[client]);
	DrawPanelItem(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");		
	SendPanelToClient(menu,client,JobSkillMA1_ChooseMenuFunc,MENU_TIME_FOREVER);
	CloseHandle(menu);
}


public JobSkillMA1_ChooseMenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_RPG_SkillDetails_Intercept(client, RS_RPG_SKILL_DETAILS_MA1, param2))
			return;
		switch(param2)
		{
			case 1://디스카운트
			{
				if(SkillPoint[client] > 0 && JD[client] == 6)
				{
					if(MA1_DCLv[client] < 20)
					{
						MA1_DCLv[client] += 1;
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_MA1_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
				}
				if(JD[client] != 6)
				{
					PrintToChat(client, "\x04마이스터 1차 \x03전용스킬 입니다.");
				}
			}
			case 2://탄약 강화
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_AWAKENING_AMMO;
				if(SkillPoint[client] > 0 && JD[client] == 6)
				{
					if(MA1_PWLv[client] < 40)
					{			
						MA1_PWLv[client] += 1;
						if(MA1_PWLv[client] == 40)
						{
							MA1_BTBL[client] = true;
						}
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_MA1_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
				}
				if(JD[client] != 6)
				{
					PrintToChat(client, "\x04마이스터 1차 \x03전용스킬 입니다.");
				}
			}
			case 3://뒤로
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			case 4://닫기
			{

			}
		}
	}
}

public Skill_Choose_PR_MenuDraw(client)
{
	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	FormatEx(Infotext, sizeof(Infotext), "비숍 1차 스킬 | 스킬 포인트: %d", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	FormatEx(Infotext, sizeof(Infotext), "홀리심볼 - 액티브 [%d/30]", BS1_HSLv[client]);
	DrawPanelItem(menu, Infotext);
	FormatEx(Infotext, sizeof(Infotext), "축복 - 액티브 [%d/30]", BS1_HLv[client]);
	DrawPanelItem(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");
	SendPanelToClient(menu,client,Skill_Choose_PR_MenuFunc,MENU_TIME_FOREVER);
	CloseHandle(menu);
}


public Skill_Choose_PR_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_RPG_SkillDetails_Intercept(client, RS_RPG_SKILL_DETAILS_BS1, param2))
			return;
		switch(param2)
		{
			case 1://홀리심볼
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_HOLY_SYMBOL;
				if(SkillPoint[client] > 0 && JD[client] == 7)
				{
					if(BS1_HSLv[client] < 30)
					{
						BS1_HSLv[client] += 1;
						if(BS1_HSLv[client] == 1)
						{
							BS1_HSBL[client] = true;
						}
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_PR_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					if(BS1_HSLv[client] > 0)
					{
						PrintToChat(client, "\x03스킬 \x04홀리심볼 \x03가 활성화 되었습니다.");
						PrintToChat(client, "\x03스킬사용 : Zoom(마우스휠)클릭");
					}
					else
					{
						PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
					}
				}
				if(JD[client] != 7)
				{
					PrintToChat(client, "\x04비숍 \x03전용스킬 입니다.");
				}
			}
			case 2://축복
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_BLESSING;
				if(SkillPoint[client] > 0 && JD[client] == 7)
				{
					if(BS1_HLv[client] < 30)
					{
						BS1_HLv[client] += 1;
						if(BS1_HLv[client] == 1)
						{
							BS1_BBL[client] = true;
						}
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_PR_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					if(BS1_HLv[client] > 0)
					{
						PrintToChat(client, "\x03스킬 \x04축복 \x03가 활성화 되었습니다.");
						PrintToChat(client, "\x03스킬사용 : Zoom(마우스휠) 클릭");
					}
					else
					{
						PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
					}
				}
				if(JD[client] != 7)
				{
					PrintToChat(client, "\x04비숍 \x03전용스킬 입니다.");
				}
			}
			case 3://뒤로
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			case 4://닫기
			{

			}
		}
	}
}


public Skill_Choose_TC2_MenuDraw(client)
{
	if(JD2[client] != 1)
	{
		if(JD2[client] == 5)
		{
			Skill_Choose_SM2_MenuDraw(client);
		}
		else
		{
			Skill_Choose_SU_MenuDraw(client);
		}
		return;
	}

	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	FormatEx(Infotext, sizeof(Infotext), "전술가 2차 스킬 | 스킬 포인트: %d", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	switch(SkillConfirm[client])
	{
		case RS_SKILL_CONFIRM_F18://F-18 공습
		{
			FormatEx(Infotext, sizeof(Infotext),"F-18 공습 - 액티브(활성화) [%d/30]", TC2_F18Lv[client]);
			DrawPanelItem(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext),"감시 포탑 - 액티브 [%d/50]", TC2_SMLv[client]);
			DrawPanelItem(menu, Infotext);
			DrawPanelText(menu, "----------------------ǂ");
			DrawPanelItem(menu, "뒤로");
			DrawPanelItem(menu, "닫기");
			
		
			
		}
		case RS_SKILL_CONFIRM_MACHINE_GUN://감시 포탑
		{
			FormatEx(Infotext, sizeof(Infotext),"F-18 공습 - 액티브 [%d/30]", TC2_F18Lv[client]);
			DrawPanelItem(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext),"감시 포탑 - 액티브 [%d/50](활성화)", TC2_SMLv[client]);
			DrawPanelItem(menu, Infotext);
			DrawPanelText(menu, "----------------------ǂ");
			DrawPanelItem(menu, "뒤로");
			DrawPanelItem(menu, "닫기");

		
			
		}
		default://선택하지 않은 경우
		{
			FormatEx(Infotext, sizeof(Infotext),"F-18 공습 - 액티브 [%d/30]", TC2_F18Lv[client]);
			DrawPanelItem(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext),"감시 포탑 - 액티브 [%d/50]", TC2_SMLv[client]);
			DrawPanelItem(menu, Infotext);
			DrawPanelText(menu, "----------------------ǂ");
			DrawPanelItem(menu, "뒤로");
			DrawPanelItem(menu, "닫기");	
		}
	}
	SendPanelToClient(menu,client,Skill_Choose_TC2_MenuFunc,MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Skill_Choose_TC2_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_RPG_SkillDetails_Intercept(client, RS_RPG_SKILL_DETAILS_TC2, param2))
			return;
		if(JD2[client] != 1)
		{
			if(JD2[client] == 5)
			{
				Skill_Choose_SM2_MenuDraw(client);
			}
			else
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			return;
		}

		switch(param2)
		{
			case 1://F-18 공습
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_F18;
				if(SkillPoint[client] > 0 && JD2[client] == 1)
				{
					if(TC2_F18Lv[client] < 30)
					{
						TC2_F18Lv[client] += 1;
						if(TC2_F18Lv[client] == 1)
						{
							TC2_F18BL[client] = true;
						}
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_TC2_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				if(SkillPoint[client] < 1) 
				{
					if(TC2_F18Lv[client] > 0)
					{
						PrintToChat(client, "\x03스킬 \x04F-18 공습 \x03이 활성화 되었습니다.");
						PrintToChat(client, "\x03스킬사용 : Zoom(마우스휠)클릭");
					}
					else
					{
						PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
					}	
				}
				if(JD2[client] != 1)
				{
					PrintToChat(client, "\x04전술가 \x03전용스킬 입니다.");
				}
			}
			case 2://감시 포탑
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_MACHINE_GUN;
				if(SkillPoint[client] > 0 && JD2[client] == 1)
				{
					if(TC2_SMLv[client] < 50)
					{
						TC2_SMLv[client] += 1;
						if(TC2_SMLv[client] == 1)
						{
							TC2_SMBL[client] = true;
						}
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_TC2_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				if(SkillPoint[client] < 1) 
				{
					if(TC2_SMLv[client] > 0)
					{
						PrintToChat(client, "\x03스킬 \x04감시 포탑 \x03이 활성화 되었습니다.");
						PrintToChat(client, "\x03스킬사용 : Zoom(마우스휠)클릭");
					}
					else
					{
						PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
					}	
				}
				if(JD2[client] != 1)
				{
					PrintToChat(client, "\x04전술가 \x03전용스킬 입니다.");
				}
			}
			case 3://뒤로
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			case 4://닫기
			{

			}
		}
	}
}

public Skill_Choose_RG2_MenuDraw(client)
{
	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	FormatEx(Infotext, sizeof(Infotext), "레인저 2차 스킬 | 스킬 포인트: %d", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	switch(SkillConfirm[client])
	{
		case RS_SKILL_CONFIRM_CHARGE_SHOT://차지샷
		{
			FormatEx(Infotext, sizeof(Infotext),"차지샷 - 액티브 [%d/50]", RG2_CRLv[client]);
			DrawPanelItem(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext),"집중 공격 - 패시브 [%d/30]", RG2_FCLv[client]);
			DrawPanelItem(menu, Infotext);
			DrawPanelText(menu, "----------------------ǂ");
			DrawPanelItem(menu, "뒤로");
			DrawPanelItem(menu, "닫기");	
		}
		case RS_SKILL_CONFIRM_STRENGTH_TRAINING://집중 공격
		{
			FormatEx(Infotext, sizeof(Infotext),"차지샷 - 액티브 [%d/50]", RG2_CRLv[client]);
			DrawPanelItem(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext),"집중 공격 - 패시브 [%d/30]", RG2_FCLv[client]);
			DrawPanelItem(menu, Infotext);
			DrawPanelText(menu, "----------------------ǂ");
			DrawPanelItem(menu, "뒤로");
			DrawPanelItem(menu, "닫기");		
		}
		default://선택하지 않은 경우
		{
			FormatEx(Infotext, sizeof(Infotext),"차지샷 - 액티브 [%d/50]", RG2_CRLv[client]);
			DrawPanelItem(menu, Infotext);
			FormatEx(Infotext, sizeof(Infotext),"집중 공격 - 패시브 [%d/30]", RG2_FCLv[client]);
			DrawPanelItem(menu, Infotext);
			DrawPanelText(menu, "----------------------ǂ");
			DrawPanelItem(menu, "뒤로");
			DrawPanelItem(menu, "닫기");
		}
	}
	SendPanelToClient(menu, client, Skill_Choose_RG2_MenuFunc, MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Skill_Choose_RG2_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_RPG_SkillDetails_Intercept(client, RS_RPG_SKILL_DETAILS_RG2, param2))
			return;
		switch(param2)
		{
			case 1://차지샷
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_CHARGE_SHOT;
				if(SkillPoint[client] > 0 && JD2[client] == 2)
				{
					if(RG2_CRLv[client] < 50)
					{
						RG2_CRLv[client] += 1;
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_RG2_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
				}
				if(JD2[client] != 2)
				{
					PrintToChat(client, "\x04레인저 \x03전용스킬 입니다.");
				}
			}
			case 2://집중 공격
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_STRENGTH_TRAINING;
				if(SkillPoint[client] > 0 && JD2[client] == 2)
				{
					if(RG2_FCLv[client] < 30)
					{
						RG2_FCLv[client] += 1;
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_RG2_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
				}
				if(JD2[client] != 2)
				{
					PrintToChat(client, "\x04레인저 \x03전용스킬 입니다.");
				}
			}
			case 3://뒤로
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			case 4://닫기
			{

			}
		}
	}
}

public Skill_Choose_BN2_MenuDraw(client)
{
	new String:Infotext[192];
	new Handle:menu = CreatePanel();
	FormatEx(Infotext, sizeof(Infotext), "팔라딘 2차 스킬 | 스킬 포인트: %d", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	FormatEx(Infotext, sizeof(Infotext), "피닉스 빔 - 액티브 [%d/40]", WA2_PHMLv[client]);
	DrawPanelItem(menu, Infotext);
	FormatEx(Infotext, sizeof(Infotext), "태양의 검 - 패시브 [%d/40]", WA2_DOELv[client]);
	DrawPanelItem(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");

	SendPanelToClient(menu, client, Skill_Choose_BN2_MenuFunc, MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Skill_Choose_BN2_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action != MenuAction_Select)
		return;

	if (RS_RPG_SkillDetails_Intercept(client, RS_RPG_SKILL_DETAILS_WA2, param2))
		return;

	switch (param2)
	{
		case 1:
		{
			SkillConfirm[client] = RS_SKILL_CONFIRM_PHOENIX_BEAM;
			if (JD2[client] != 3)
			{
				PrintToChat(client, "\x04팔라딘 2차 전용 스킬입니다.");
				return;
			}
			if (SkillPoint[client] <= 0)
			{
				PrintToChat(client, "\x04스킬 포인트가 부족합니다.");
				return;
			}
			if (WA2_PHMLv[client] >= WA2_PHM_MAX_LEVEL)
			{
				PrintToChat(client, "\x04피닉스 빔은 이미 최대 레벨입니다.");
				return;
			}

			WA2_PHMLv[client]++;
			SkillPoint[client]--;
			if (WA2_PHMLv[client] == 1)
				RS_WA2_InitializeClient(client);
			EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
			if (SkillPoint[client] > 0)
				Skill_Choose_BN2_MenuDraw(client);
			else
				PrintToChat(client, "\x03피닉스 빔 습득 완료. 근접 무기를 들고 휘둘러 발사하세요.");
		}
		case 2:
		{
			if (JD2[client] != 3)
			{
				PrintToChat(client, "\x04팔라딘 2차 전용 스킬입니다.");
				return;
			}
			if (SkillPoint[client] <= 0)
			{
				PrintToChat(client, "\x04스킬 포인트가 부족합니다.");
				return;
			}
			if (WA2_DOELv[client] >= WA2_PHM_MAX_LEVEL)
			{
				PrintToChat(client, "\x04태양의 검은 이미 최대 레벨입니다.");
				return;
			}

			WA2_DOELv[client]++;
			SkillPoint[client]--;
			if (WA2_DOELv[client] == 10 && IsPlayerAlive(client))
				RPG_ApplyHealthStat(client);
			EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
			if (SkillPoint[client] > 0)
				Skill_Choose_BN2_MenuDraw(client);
		}
		case 3:
			Skill_Choose_SU_MenuDraw(client);
	}
}
public Skill_Choose_MG_MenuDraw(client)
{
	if (client < 1 || client > MaxClients || !IsClientInGame(client) || JD2[client] != 4)
		return;

	int invalidMageLevels = TC2_F18Lv[client] + TC2_SMLv[client];
	if (invalidMageLevels > 0)
	{
		SkillPoint[client] += invalidMageLevels;
		TC2_F18Lv[client] = 0;
		TC2_SMLv[client] = 0;
		TC2_F18BL[client] = false;
		TC2_SMBL[client] = false;
		PrintToChat(client, "\x04[RS] \x03아크메이지 메뉴에 잘못 배정된 스킬 포인트 %d를 반환했습니다.", invalidMageLevels);
	}

	if (AM2_LFLv[client] > 40)
	{
		int refund = AM2_LFLv[client] - 40;
		SkillPoint[client] += refund;
		AM2_LFLv[client] = 40;
		RS_Data_MarkDirty(client);
		PrintToChat(client, "\x04[RS] \x03썬더 볼트 최대 레벨이 40으로 바뀌어 스킬 포인트 \x04%d\x03를 반환했습니다.", refund);
	}

	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	FormatEx(Infotext, sizeof(Infotext), "아크메이지 2차 스킬 | 스킬 포인트: %d", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	if (SkillConfirm[client] == RS_SKILL_CONFIRM_LIGHTNING_FIELD)
		FormatEx(Infotext, sizeof(Infotext), "썬더 볼트 - 액티브(선택됨) [%d/40]", AM2_LFLv[client]);
	else
		FormatEx(Infotext, sizeof(Infotext), "썬더 볼트 - 액티브 [%d/40]", AM2_LFLv[client]);
	DrawPanelItem(menu, Infotext);
	FormatEx(Infotext, sizeof(Infotext), "매직 앰플리피케이션 - 패시브 [%d/30]", AM2_MALv[client]);
	DrawPanelItem(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");
	SendPanelToClient(menu, client, Skill_Choose_MG_MenuFunc, MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Skill_Choose_MG_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_RPG_SkillDetails_Intercept(client, RS_RPG_SKILL_DETAILS_AM2, param2))
			return;
		// The panel also includes Magic Amplification.
		switch(param2)
		{
			case 1://썬더 볼트
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_LIGHTNING_FIELD;
				if(SkillPoint[client] > 0 && JD2[client] == 4)
				{
					if(AM2_LFLv[client] < 40)
					{
						AM2_LFLv[client]++;
						if(AM2_LFLv[client] == 1)
							AM2_LFBL[client] = true;

						SkillPoint[client]--;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						if(SkillPoint[client] > 0)
							Skill_Choose_MG_MenuDraw(client);
					}
					else
					{
						PrintToChat(client, "\x04썬더 볼트가 최대 레벨입니다.");
						PrintToChat(client, "\x04[RS] \x03썬더 볼트 선택됨. ZOOM으로 준비한 뒤 공격키 또는 ZOOM 재입력으로 시전합니다.");
					}
				}
				else if(SkillPoint[client] < 1)
				{
					if(AM2_LFLv[client] > 0)
					{
						PrintToChat(client, "\x04[RS] \x03썬더 볼트 선택됨. ZOOM으로 준비한 뒤 공격키 또는 ZOOM 재입력으로 시전합니다.");
						PrintToChat(client, "\x04[RS] \x03남은 재사용 대기시간: \x04%.1f\x03초", GetSkillCooldownRemaining(AM2_LFCoolTime[client]));
					}
					else
					{
						PrintToChat(client, "\x04스킬 포인트가 부족합니다.");
					}
				}
				if(JD2[client] != 4)
					PrintToChat(client, "\x04아크메이지 2차 전용 스킬입니다.");
			}
			case 2://매직 앰플리피케이션
			{
				if (JD2[client] != 4)
					return;

				if (SkillPoint[client] <= 0)
				{
					PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
					return;
				}

				if (AM2_MALv[client] >= 30)
				{
					PrintToChat(client, "\x04매직 앰플리피케이션이 최대 레벨입니다.");
					return;
				}

				AM2_MALv[client]++;
				SkillPoint[client]--;
				EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
				Skill_Choose_MG_MenuDraw(client);
			}
			case 3://뒤로
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			case 4://닫기
			{

			}
		}
	}
}

public Skill_Choose_SM2_MenuDraw(client)
{
	if(JD2[client] != 5)
	{
		if(JD2[client] == 1)
		{
			Skill_Choose_TC2_MenuDraw(client);
		}
		else
		{
			Skill_Choose_SU_MenuDraw(client);
		}
		return;
	}

	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	FormatEx(Infotext, sizeof(Infotext), "소드마스터 2차 스킬 | 스킬 포인트: %d", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	if(SM2_LSLv[client] > 0)
	{
		FormatEx(Infotext, sizeof(Infotext), "번개검 - 패시브 [%d/30]", SM2_LSLv[client]);
		DrawPanelItem(menu, Infotext);
	}
	else
	{
		FormatEx(Infotext, sizeof(Infotext), "번개검 - 패시브 [%d/30]", SM2_LSLv[client]);
		DrawPanelItem(menu, Infotext);
	}
	if(SM2_PDLv[client] > 0)
	{
		FormatEx(Infotext, sizeof(Infotext), "소드마스터의 긍지 - 패시브 [%d/30]", SM2_PDLv[client]);
		DrawPanelItem(menu, Infotext);
	}
	else
	{
		FormatEx(Infotext, sizeof(Infotext), "소드마스터의 긍지 - 패시브 [%d/30]", SM2_PDLv[client]);
		DrawPanelItem(menu, Infotext);
	}
	DrawPanelText(menu, "----------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");
	
	SendPanelToClient(menu,client,Skill_Choose_SM2_MenuFunc, MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Skill_Choose_SM2_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_RPG_SkillDetails_Intercept(client, RS_RPG_SKILL_DETAILS_SM2, param2))
			return;
		if(JD2[client] != 5)
		{
			if(JD2[client] == 1)
			{
				Skill_Choose_TC2_MenuDraw(client);
			}
			else
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			return;
		}

		switch(param2)
		{
			case 1://번개검
			{
				if(SkillPoint[client] > 0 && JD2[client] == 5)
				{
					if(SM2_LSLv[client] < 30)
					{
						SM2_LSLv[client] += 1;
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
									
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_SM2_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
				}
				if(JD2[client] != 5)
				{
					PrintToChat(client, "\x04소드마스터 2차 \x03전용스킬 입니다.");
				}
			}
			case 2://소드마스터의 긍지
			{
				if(SkillPoint[client] > 0 && JD2[client] == 5)
				{
					if(SM2_PDLv[client] < 30)
					{			
						SM2_PDLv[client] += 1;
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
									
						decl Float:meleespeedf;
						meleespeedf = 0.85-((SM_GSLv[client]*0.009)+(SM2_PDLv[client]*0.003));
						melee_speed[client] = meleespeedf;
						
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_SM2_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
				}
				if(JD2[client] != 5)
				{
					PrintToChat(client, "\x04소드마스터 2차 \x03전용스킬 입니다.");
				}
			}
			case 3://뒤로
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			case 4://닫기
			{

			}
		}
	}
}

public Skill_Choose_MA2_MenuDraw(client)
{
	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	FormatEx(Infotext, sizeof(Infotext), "마이스터 2차 스킬 | 스킬 포인트: %d", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	FormatEx(Infotext, sizeof(Infotext), "확산탄 [%d/30]", MA2_LSWLv[client]);
	DrawPanelItem(menu, Infotext);
	FormatEx(Infotext, sizeof(Infotext), "고성능 각성탄 [%d/30]", MA2_HPWLv[client]);
	DrawPanelItem(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");
	
	SendPanelToClient(menu,client,Skill_Choose_MA2_MenuFunc,MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Skill_Choose_MA2_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_RPG_SkillDetails_Intercept(client, RS_RPG_SKILL_DETAILS_MA2, param2))
			return;
		switch(param2)
		{
			case 1://확산탄
			{
				if(JD2[client] != 6)
				{
					RS_ShortcutWarn(client, "마이스터 2차 전용 스킬입니다.");
				}
				else if(SkillPoint[client] > 0)
				{
					if(MA2_LSWLv[client] < 30)
					{
						MA2_LSWLv[client] += 1;
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						Skill_Choose_MA2_MenuDraw(client);
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else
				{
					RS_ShortcutWarn(client, "스킬 포인트가 부족합니다.");
				}
			}
			case 2://고성능 각성탄
			{
				if(JD2[client] != 6)
				{
					RS_ShortcutWarn(client, "마이스터 2차 전용 스킬입니다.");
				}
				else if(MA1_PWLv[client] < 40)
				{
					RS_ShortcutWarn(client, "탄약 강화(MA1_PW)를 최대 레벨(40)까지 올려야 배울 수 있습니다.");
				}
				else if(SkillPoint[client] <= 0)
				{
					RS_ShortcutWarn(client, "스킬 포인트가 부족합니다.");
				}
				else if(MA2_HPWLv[client] >= 30)
				{
					RS_ShortcutWarn(client, "고성능 각성탄은 이미 최대 레벨입니다.");
				}
				else
				{
					MA2_HPWLv[client] += 1;
					SkillPoint[client] -= 1;
					EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
					Skill_Choose_MA2_MenuDraw(client);
				}
			}
			case 3://뒤로
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			case 4://닫기
			{

			}
		}
	}
}

public Skill_Choose_BS2_MenuDraw(client)
{
	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	FormatEx(Infotext, sizeof(Infotext), "비숍 2차 스킬 | 스킬 포인트: %d", SkillPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "----------------------ǂ");
	switch(SkillConfirm[client])
	{
		case RS_SKILL_CONFIRM_GENESIS://제네시스
		{
			FormatEx(Infotext, sizeof(Infotext), "제네시스 - 액티브(활성화) [%d/30]", BS2_GSLv[client]);
			DrawPanelItem(menu, Infotext);
			if(BS2_MALv[client] > 0)
			{
				FormatEx(Infotext, sizeof(Infotext), "매직 앰플리피케이션 - 패시브 [%d/30]", BS2_MALv[client]);
				DrawPanelItem(menu, Infotext);
			}
			else
			{
				FormatEx(Infotext, sizeof(Infotext), "매직 앰플리피케이션 - 패시브 [%d/30]", BS2_MALv[client]);
				DrawPanelItem(menu, Infotext);
			}
			DrawPanelText(menu, "----------------------ǂ");
			DrawPanelItem(menu, "뒤로");
			DrawPanelItem(menu, "닫기");
			
		
			
		}
		default://선택하지 않은 경우
		{

			FormatEx(Infotext, sizeof(Infotext), "제네시스 - 액티브 [%d/30]", BS2_GSLv[client]);
			DrawPanelItem(menu, Infotext);
			if(BS2_MALv[client] > 0)
			{
				FormatEx(Infotext, sizeof(Infotext), "매직 앰플리피케이션 - 패시브 [%d/30]", BS2_MALv[client]);
				DrawPanelItem(menu, Infotext);
			}
			else
			{
				FormatEx(Infotext, sizeof(Infotext), "매직 앰플리피케이션 - 패시브 [%d/30]", BS2_MALv[client]);
				DrawPanelItem(menu, Infotext);
			}
			DrawPanelText(menu, "----------------------ǂ");
			DrawPanelItem(menu, "뒤로");
			DrawPanelItem(menu, "닫기");
			
		
			
		}
	}
	SendPanelToClient(menu,client,Skill_Choose_BS2_MenuFunc,MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Skill_Choose_BS2_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_RPG_SkillDetails_Intercept(client, RS_RPG_SKILL_DETAILS_BS2, param2))
			return;
		switch(param2)
		{
			case 1://제네시스
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_GENESIS;
				if(SkillPoint[client] > 0 && JD2[client] == 7)
				{
					if(BS2_GSLv[client] < 30)
					{
						BS2_GSLv[client] += 1;
						if(BS2_GSLv[client] == 1)
						{
							BS2_GSBL[client] = true;
						}
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_BS2_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					if(BS2_GSLv[client] > 0)
					{
						PrintToChat(client, "\x03스킬 \x04제네시스 \x03가 활성화 되었습니다.");
						PrintToChat(client, "\x03스킬사용 : Zoom(마우스휠)클릭");
					}
					else
					{
						PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
					}
				}
				if(JD2[client] != 7)
				{
					PrintToChat(client, "\x04비숍 \x03전용스킬 입니다.");
				}
			}
			case 2: //매직 앰플리피케이션
			{
				if(SkillPoint[client] > 0 && JD2[client] == 7)
				{
					if(BS2_MALv[client] < 30)
					{			
						BS2_MALv[client] += 1;
						SkillPoint[client] -= 1;
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						
						if(SkillPoint[client] > 0)
						{
							Skill_Choose_BS2_MenuDraw(client);
						}
					}
					else
					{
						PrintToChat(client, "\x04이 스킬은 이미 최대 레벨입니다.");
					}
				}
				else if(SkillPoint[client] < 1) 
				{
					PrintToChat(client, "\x04스킬 포인트\x03가 부족합니다.");
				}
				if(JD2[client] != 7)
				{
					PrintToChat(client, "\x04비숍 \x03전용스킬 입니다.");
				}
			}
			case 3://뒤로
			{
				Skill_Choose_SU_MenuDraw(client);
			}
			case 4://닫기
			{

			}
		}
	}
}
//////////////////////////
//STP를 찍을 수 있는 공간//
/////////////////////////

public Status_Choose_SU_MenuDraw(client)
{
	if (RS_BlockIfRPGNotLoaded(client))
		return;

	new String:Infotext[128];
	new Handle:menu = CreatePanel();
	FormatEx(Infotext, sizeof(Infotext), "스탯 메뉴 | 스탯 포인트: %d", StatusPoint[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "------------------------------ǂ");
	FormatEx(Infotext, sizeof(Infotext), "레벨/환생 추가 체력: +%d", RPG_CalculateMaxHealth(client) - 100);
	DrawPanelText(menu, Infotext);

	FormatEx(Infotext, sizeof(Infotext), "힘[%d/500] - 공격력 : %d%%", Str[client], Str[client]/2);
	DrawPanelItem(menu, Infotext);
	DrawPanelText(menu, "화기, 근접무기의 공격력 증가");
	FormatEx(Infotext, sizeof(Infotext), "민첩[%d/100] - 이속: %.0f%%", Agi[client], Agi[client]*0.001*50);
	DrawPanelItem(menu, Infotext);
	DrawPanelText(menu, "미묘하게 이동 속도 증가");
	FormatEx(Infotext, sizeof(Infotext), "인내력[%d/100] - 방어력 : %.0f%%", Endurance[client], Endurance[client]*0.15);
	DrawPanelItem(menu, Infotext);
	DrawPanelText(menu, "받는 피해 감소");
	FormatEx(Infotext, sizeof(Infotext), "지능[%d/500] - 주문력 : %d%%", Intelligence[client], Intelligence[client]/2);
	DrawPanelItem(menu, Infotext);
	DrawPanelText(menu, "주문력 증가");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "투자값 변경");
	
	if(statusvalue[client] == 0)
	{
		DrawPanelText(menu, "현재: 1씩");
	}
	else if(statusvalue[client] == 1)
	{
		DrawPanelText(menu, "현재: 5씩");
	}
	else if(statusvalue[client] == 2)
	{
		DrawPanelText(menu, "현재: 10씩");
	}
	else if(statusvalue[client] == 3)
	{
		DrawPanelText(menu, "현재: 20씩");
	}
	
	SendPanelToClient(menu, client, Status_Choose_SUMenuFunc, MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public Status_Choose_SUMenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		int selectedItem = param2;
		if (selectedItem >= 3)
			selectedItem++;

		switch(selectedItem)
		{
			case 1://힘
			{
					int amount = 1;
					if (statusvalue[client] == 1)
						amount = 5;
					else if (statusvalue[client] == 2)
						amount = 10;
					else if (statusvalue[client] == 3)
						amount = 20;

					if (Str[client] + amount > GetConVarInt(strlimit)
						|| StatusPoint[client] < amount)
					{
						Status_Choose_SU_MenuDraw(client);
						PrintToChat(client, "\x04스텟 포인트\x01가 부족하거나 \x05이미 최대치에 도달했습니다.");
					}
					else
					{
						Str[client] += amount;
						StatusPoint[client] -= amount;
						CreateTimer(0.1, StatusUp, GetClientUserId(client));
						EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
						if (StatusPoint[client] > 0)
							Status_Choose_SU_MenuDraw(client);
					}
				}
			case 2://민첩
			{
				if(statusvalue[client] == 0)
				{
					if(Agi[client]+1 <= GetConVarInt(agilimit))
					{
						if(StatusPoint[client] >= 1)
						{
							Agi[client] += 1;
							StatusPoint[client] -= 1;
							CreateTimer(0.1, StatusUp, GetClientUserId(client));
							EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
							if(StatusPoint[client] > 0)
							{
								Status_Choose_SU_MenuDraw(client);
							}
						}
						else
						{	
							Status_Choose_SU_MenuDraw(client);
							PrintToChat(client, "\x04스텟 포인트\x01가 부족하거나 \x05이미 최대치에 도달했습니다.");
						}
					}
				}
				if(statusvalue[client] == 1)
				{
					if(Agi[client]+5 <= GetConVarInt(agilimit))
					{
						if(StatusPoint[client] >= 5)
						{
							Agi[client] += 5;
							StatusPoint[client] -= 5;
							CreateTimer(0.1, StatusUp, GetClientUserId(client));
							EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
							if(StatusPoint[client] > 0)
							{
								Status_Choose_SU_MenuDraw(client);
							}
						}
						else
						{	
							Status_Choose_SU_MenuDraw(client);
							PrintToChat(client, "\x04스텟 포인트\x01가 부족하거나 \x05이미 최대치에 도달했습니다.");
						}
					}
				}
				if(statusvalue[client] == 2)
				{
					if(Agi[client]+10 <= GetConVarInt(agilimit))
					{
						if(StatusPoint[client] >= 10)
						{
							Agi[client] += 10;
							StatusPoint[client] -= 10;
							CreateTimer(0.1, StatusUp, GetClientUserId(client));
							EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
							if(StatusPoint[client] > 0)
							{
								Status_Choose_SU_MenuDraw(client);
							}
						}
						else
						{	
							Status_Choose_SU_MenuDraw(client);
							PrintToChat(client, "\x04스텟 포인트\x01가 부족하거나 \x05이미 최대치에 도달했습니다.");
						}
					}
				}
				if(statusvalue[client] == 3)
				{
					if(Agi[client]+20 <= GetConVarInt(agilimit))
					{
						if(StatusPoint[client] >= 20)
						{
							Agi[client] += 20;
							StatusPoint[client] -= 20;
							CreateTimer(0.1, StatusUp, GetClientUserId(client));
							EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
							if(StatusPoint[client] > 0)
							{
								Status_Choose_SU_MenuDraw(client);
							}
						}
						else
						{	
							Status_Choose_SU_MenuDraw(client);
							PrintToChat(client, "\x04스텟 포인트\x01가 부족하거나 \x05이미 최대치에 도달했습니다.");
						}
					}
				}
			}
			case 4://인내
			{
				if(statusvalue[client] == 0)
				{
					if(Endurance[client]+1 <= GetConVarInt(endurancelimit))
					{
						if(StatusPoint[client] >= 1)
						{
							Endurance[client] += 1;
							StatusPoint[client] -= 1;
							EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
							CreateTimer(0.1, StatusUp, GetClientUserId(client));
							if(StatusPoint[client] > 0)
							{
								Status_Choose_SU_MenuDraw(client);
							}
						}
						else
						{
							Status_Choose_SU_MenuDraw(client);
							PrintToChat(client, "\x04스텟 포인트\x01가 부족하거나 \x05이미 최대치에 도달했습니다.");
						}
					}
				}
				if(statusvalue[client] == 1)
				{
					if(Endurance[client]+5 <= GetConVarInt(endurancelimit))
					{
						if(StatusPoint[client] >= 5)
						{
							Endurance[client] += 5;
							StatusPoint[client] -= 5;
							EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
							CreateTimer(0.1, StatusUp, GetClientUserId(client));
							if(StatusPoint[client] > 0)
							{
								Status_Choose_SU_MenuDraw(client);
							}
						}
						else
						{
							Status_Choose_SU_MenuDraw(client);
							PrintToChat(client, "\x04스텟 포인트\x01가 부족하거나 \x05이미 최대치에 도달했습니다.");
						}
					}
				}
				if(statusvalue[client] == 2)
				{
					if(Endurance[client]+10 <= GetConVarInt(endurancelimit))
					{
						if(StatusPoint[client] >= 10)
						{
							Endurance[client] += 10;
							StatusPoint[client] -= 10;
							EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
							CreateTimer(0.1, StatusUp, GetClientUserId(client));
							if(StatusPoint[client] > 0)
							{
								Status_Choose_SU_MenuDraw(client);
							}
						}
						else
						{
							Status_Choose_SU_MenuDraw(client);
							PrintToChat(client, "\x04스텟 포인트\x01가 부족하거나 \x05이미 최대치에 도달했습니다.");
						}
					}
				}
				if(statusvalue[client] == 3)
				{
					if(Endurance[client]+20 <= GetConVarInt(endurancelimit))
					{
						if(StatusPoint[client] >= 20)
						{
							Endurance[client] += 20;
							StatusPoint[client] -= 20;
							EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
							CreateTimer(0.1, StatusUp, GetClientUserId(client));
							if(StatusPoint[client] > 0)
							{
								Status_Choose_SU_MenuDraw(client);
							}
						}
						else
						{
							Status_Choose_SU_MenuDraw(client);
							PrintToChat(client, "\x04스텟 포인트\x01가 부족하거나 \x05이미 최대치에 도달했습니다.");
						}
					}
				}
			}
			case 5://지능
			{
				if(statusvalue[client] == 0)
				{
					if(Intelligence[client]+1 <= GetConVarInt(intelligencelimit))
					{
						if(StatusPoint[client] >= 1)
						{
							Intelligence[client] += 1;
							StatusPoint[client] -= 1;
							CreateTimer(0.1, StatusUp, GetClientUserId(client));
							EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
							if(StatusPoint[client] > 0)
							{
								Status_Choose_SU_MenuDraw(client);
							}
						}
						else
						{
							Status_Choose_SU_MenuDraw(client);
							PrintToChat(client, "\x04스텟 포인트\x01가 부족하거나 \x05이미 최대치에 도달했습니다.");
						}
					}
				}
				if(statusvalue[client] == 1)
				{
					if(Intelligence[client]+5 <= GetConVarInt(intelligencelimit))
					{
						if(StatusPoint[client] >= 5)
						{
							Intelligence[client] += 5;
							StatusPoint[client] -= 5;
							CreateTimer(0.1, StatusUp, GetClientUserId(client));
							EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
							if(StatusPoint[client] > 0)
							{
								Status_Choose_SU_MenuDraw(client);
							}
						}
						else
						{
							Status_Choose_SU_MenuDraw(client);
							PrintToChat(client, "\x04스텟 포인트\x01가 부족하거나 \x05이미 최대치에 도달했습니다.");
						}
					}
				}
				if(statusvalue[client] == 2)
				{
					if(Intelligence[client]+10 <= GetConVarInt(intelligencelimit))
					{
						if(StatusPoint[client] >= 10)
						{
							Intelligence[client] += 10;
							StatusPoint[client] -= 10;
							CreateTimer(0.1, StatusUp, GetClientUserId(client));
							EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
							if(StatusPoint[client] > 0)
							{
								Status_Choose_SU_MenuDraw(client);
							}
						}
						else
						{
							Status_Choose_SU_MenuDraw(client);
							PrintToChat(client, "\x04스텟 포인트\x01가 부족하거나 \x05이미 최대치에 도달했습니다.");
						}
					}
				}
				if(statusvalue[client] == 3)
				{
					if(Intelligence[client]+20 <= GetConVarInt(intelligencelimit))
					{
						if(StatusPoint[client] >= 20)
						{
							Intelligence[client] += 20;
							StatusPoint[client] -= 20;

							CreateTimer(0.1, StatusUp, GetClientUserId(client));
							EmitSoundToClient(client, RS_SKILL_INVEST_SOUND);
						RS_Data_MarkDirty(client);
							if(StatusPoint[client] > 0)
							{
								Status_Choose_SU_MenuDraw(client);
							}
						}
						else
						{
							Status_Choose_SU_MenuDraw(client);
							PrintToChat(client, "\x04스텟 포인트\x01가 부족하거나 \x05이미 최대치에 도달했습니다.");
						}
					}
				}
			}
			case 6://뒤로
			{
				RPG_MAIN_SU_MenuDraw(client);
			}
			case 7://스텟포인트 오르는값 변경
			{
				if(statusvalue[client] != 3)
				{
					statusvalue[client] += 1;
				}
				else 
				{
					statusvalue[client] = 0;
				}
				
				Status_Choose_SU_MenuDraw(client);
			}
		}
	}
}