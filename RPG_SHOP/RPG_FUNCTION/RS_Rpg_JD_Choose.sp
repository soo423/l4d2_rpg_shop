//전직 메뉴
public JD_Choose_1st_MenuDraw(client)
{
	if (RS_BlockIfRPGNotLoaded(client))
		return;

	new String:Infotext[64];
	new Handle:menu = CreatePanel();
	Format(Infotext, sizeof(Infotext), "전직 메뉴 | Lv.%d ",Lv[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "원하는 메뉴를 선택하세요.");
	DrawPanelText(menu, "--------------------------------ǂ");
	DrawPanelItem(menu, "1차 전직[Lv.25]");
	DrawPanelItem(menu, "2차 전직[Lv.50]");
	DrawPanelText(menu, "--------------------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	DrawPanelItem(menu, "닫기");
	SendPanelToClient(menu, client, JD_Choose_1stHandler,MENU_TIME_FOREVER);
	CloseHandle(menu);
}

//전직 메뉴 핸들러
public JD_Choose_1stHandler(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR)
		{	
			switch(param2)
			{
				case 1://1차 직업
				{
					JobNormal_Choose_1_MenuDraw(client);
				}
				case 2://2차 직업
				{
					JobNormal_Choose_2_MenuDraw(client);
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

//1차 전직 메뉴
public JobNormal_Choose_1_MenuDraw(client)
{
	new String:Infotext[64];
	new Handle:menu = CreatePanel();
	Format(Infotext, sizeof(Infotext), "1차 전직 메뉴 | Lv.%d",Lv[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "---------------------------ǂ");
	DrawPanelItem(menu, "전술가 1차");
	DrawPanelItem(menu, "레인저 1차");
	DrawPanelItem(menu, "팔라딘 1차");
	DrawPanelItem(menu, "아크메이지 1차");
	DrawPanelItem(menu, "소드마스터 1차");
	DrawPanelItem(menu, "마이스터 1차");
	DrawPanelItem(menu, "비숍 1차");
	DrawPanelText(menu, "---------------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	SendPanelToClient(menu, client, JobNormal_Choose_1_MenuFunc,MENU_TIME_FOREVER);
	CloseHandle(menu);
}

//1차 직업 메뉴 모음
public JobNormal_Choose_1_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR)
		{	
			switch(param2)
			{
				case 1://전술가
				{		
					JDG[client] = 1;
					JobInfo_ChooseMenuGuide(client);
				}
				case 2://레인저
				{
					JDG[client] = 2;
					JobInfo_ChooseMenuGuide(client);
				}
				case 3://팔라딘
				{
					JDG[client] = 3;
					JobInfo_ChooseMenuGuide(client);
				}
				case 4://아크메이지
				{
					JDG[client] = 4;
					JobInfo_ChooseMenuGuide(client);
				}
				case 5://소드마스터
				{
					JDG[client] = 5;
					JobInfo_ChooseMenuGuide(client);
				}
				case 6://마이스터 1차
				{
					JDG[client] = 6;
					JobInfo_ChooseMenuGuide(client);
				}
				case 7://비숍
				{
					JDG[client] = 7;
					JobInfo_ChooseMenuGuide(client);
				}
				case 8://뒤로
				{
					FakeClientCommand(client, "rpg");
				}
			}
		}
	}
}

//1차 전직 직업 가이드 모음
public JobInfo_ChooseMenuGuide(client)
{
	if(GetClientTeam(client) == TEAM_SURVIVOR)
	{	
		if(JDG[client] == 1)
		{
			new String:Infotext[64];
			new Handle:menu = CreatePanel();
			Format(Infotext, sizeof(Infotext), "전술가 1차");
			SetPanelTitle(menu, Infotext);
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "추천 스탯 순위 : 힘 > 지능");
			DrawPanelText(menu, "직업 스킬 : 탄약 제작");
			DrawPanelText(menu, "직업 스킬 : 전술 매그넘");
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "탄약 제작으로 무기를 재장전하지 않고 계속 사용할 수 있게 합니다.");
			DrawPanelText(menu, "전술 매그넘으로 매그넘의 공격력을 강화시킵니다.");
			DrawPanelText(menu, " ");
			DrawPanelItem(menu, "전술가 전직");
			DrawPanelItem(menu, "뒤로");
			SendPanelToClient(menu,client,Job_Choose1,MENU_TIME_FOREVER);
			CloseHandle(menu);
		}
		else if(JDG[client] == 2)
		{
			new String:Infotext[64];
			new Handle:menu = CreatePanel();
			Format(Infotext, sizeof(Infotext), "레인저 1차");
			SetPanelTitle(menu, Infotext);
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "추천 스탯 순위 : 힘 > 지능");
			DrawPanelText(menu, "직업 스킬 : 쓸만한 저격소총");
			DrawPanelText(menu, "직업 스킬 : 무한 밀치기");
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "쓸만한 저격소총으로 저격 소총의 피해를 높입니다.");
			DrawPanelText(menu, "저격 소총이 코어 무기입니다.");
			DrawPanelText(menu, " ");
			DrawPanelItem(menu, "레인저 전직");
			DrawPanelItem(menu, "뒤로");
			SendPanelToClient(menu,client,Job_Choose2,MENU_TIME_FOREVER);
			CloseHandle(menu);
		}
		else if(JDG[client] == 3)
		{
			new String:Infotext[64];
			new Handle:menu = CreatePanel();
			Format(Infotext, sizeof(Infotext), "팔라딘 1차");
			SetPanelTitle(menu, Infotext);
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "추천 스탯 순위 : 인내 > 힘");
			DrawPanelText(menu, "직업 스킬 : 용맹한 기운");
			DrawPanelText(menu, "직업 스킬 : 화염 오로라");
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "용맹한 기운은 체력을 회복하고 받는 피해를 줄입니다.");
			DrawPanelText(menu, "화염 오로라는 용맹한 기운에 범위 화염 피해를 추가합니다.");
			DrawPanelText(menu, " ");
			DrawPanelItem(menu, "팔라딘 전직");
			DrawPanelItem(menu, "뒤로");
			SendPanelToClient(menu,client,Job_Choose3,MENU_TIME_FOREVER);
			CloseHandle(menu);
		}
		else if(JDG[client] == 4)
		{
			new String:Infotext[64];
			new Handle:menu = CreatePanel();
			Format(Infotext, sizeof(Infotext), "아크메이지 1차");
			SetPanelTitle(menu, Infotext);
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "추천 스탯 순위 : 지능 > 힘");
			DrawPanelText(menu, "직업 스킬 : 흑월식");
			DrawPanelText(menu, "직업 스킬 : 파이어볼");
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "흑월식은 적을 제압하고 주변의 적에게 피해를 줍니다.");
			DrawPanelText(menu, "파이어볼은 조준 지점으로 날아가 범위 피해를 입힙니다.");
			DrawPanelText(menu, " ");
			DrawPanelItem(menu, "아크메이지 전직");
			DrawPanelItem(menu, "뒤로");
			SendPanelToClient(menu,client,Job_Choose4,MENU_TIME_FOREVER);
			CloseHandle(menu);
		}
		else if(JDG[client] == 5)
		{
			new String:Infotext[64];
			new Handle:menu = CreatePanel();
			Format(Infotext, sizeof(Infotext), "소드마스터 1차");
			SetPanelTitle(menu, Infotext);
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "추천 스탯 순위 : 힘 > 민첩");
			DrawPanelText(menu, "직업 스킬 : 치명적 속도");
			DrawPanelText(menu, "직업 스킬 : 피바라기");
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "치명적 속도는 근접 공격 속도와 치명타 확률을 높입니다.");
			DrawPanelText(menu, "피바라기는 근접 공격 적중 시 체력을 회복합니다.");
			DrawPanelText(menu, " ");
			DrawPanelItem(menu, "소드마스터 전직");
			DrawPanelItem(menu, "뒤로");
			SendPanelToClient(menu,client,Job_Choose5,MENU_TIME_FOREVER);
			CloseHandle(menu);
		}
		else if(JDG[client] == 6)
		{
			new String:Infotext[64];
			new Handle:menu = CreatePanel();
			Format(Infotext, sizeof(Infotext), "마이스터 1차");
			SetPanelTitle(menu, Infotext);
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "추천 스탯 순위 : 지능 > 힘");
			DrawPanelText(menu, "직업 스킬 : 마이스터 할인");
			DrawPanelText(menu, "직업 스킬 : 탄약 강화");
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "할인은 일반 상점 아이템 구매 비용을 줄입니다.");
			DrawPanelText(menu, "탄약 강화는 탄약 피해를 높이고 가공 파편탄을 해금합니다.");
			DrawPanelText(menu, " ");
			DrawPanelItem(menu, "마이스터 1차 전직");
			DrawPanelItem(menu, "뒤로");
			SendPanelToClient(menu,client,Job_Choose6,MENU_TIME_FOREVER);
			CloseHandle(menu);
		}
		else if(JDG[client] == 7)
		{
			new String:Infotext[64];
			new Handle:menu = CreatePanel();
			Format(Infotext, sizeof(Infotext), "비숍 1차");
			SetPanelTitle(menu, Infotext);
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "추천 스탯 순위 : 지능 > 민첩");
			DrawPanelText(menu, "직업 스킬 : 홀리심볼");
			DrawPanelText(menu, "직업 스킬 : 축복");
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "홀리심볼은 팀의 경험치 획득량을 높입니다.");
			DrawPanelText(menu, "축복은 범위 800 이내의 아군을 회복시킵니다.");
			DrawPanelText(menu, " ");
			DrawPanelItem(menu, "비숍 전직");
			DrawPanelItem(menu, "뒤로");
			SendPanelToClient(menu,client,Job_Choose7,MENU_TIME_FOREVER);
			CloseHandle(menu);
		}
	}
}

//------------------------------------------------ 구분선 ------------------------------------------------//

public Job_Choose1(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR && Lv[client] >= 25)
		{	
			switch(param2)
			{
				case 1://전술가
				{		
					if(JobChooseBool[client] == true)
					{
						PrintToChat(client, "\x04이미 직업이 있습니다.");
					}	
					if(JobChooseBool[client] == false)
					{
						JobChooseBool[client] = true;
						PrintToChatAll("\x04[RS] %N\x03님이 \x04전술가 1차\x03(으)로 전직하였습니다.", client);
						JD[client] = 1;
						UpEpat(client);
						RS_Data_MarkDirty(client);
					}
				}
				case 2://뒤로
				{
					JobNormal_Choose_1_MenuDraw(client);
				}
			}
		}
		else
		{
			PrintToChat(client, "\x04전직하기엔 너무 이릅니다.");
			JobNormal_Choose_1_MenuDraw(client);
		}
	}
}

public Job_Choose2(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR && Lv[client] >= 25)
		{	
			switch(param2)
			{
				case 1://레인저
				{
					if(JobChooseBool[client] == true)
					{
						PrintToChat(client, "\x04이미 직업이 있습니다.");
					}
					if(JobChooseBool[client] == false)
					{
						JobChooseBool[client] = true;
						PrintToChatAll("\x04[RS] %N\x03님이 \x04레인저 1차\x03(으)로 전직하였습니다.", client);
						JD[client] = 2;
						UpEpat(client);
						RS_Data_MarkDirty(client);
					}
				}
				case 2://뒤로
				{
					JobNormal_Choose_1_MenuDraw(client);
				}
			}
		}
		else
		{
			PrintToChat(client, "\x04전직하기엔 너무 이릅니다.");
			JobNormal_Choose_1_MenuDraw(client);
		}
	}
}

public Job_Choose3(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR && Lv[client] >= 25)
		{	
			switch(param2)
			{
				case 1://팔라딘
				{
					if(JobChooseBool[client] == true)
					{
						PrintToChat(client, "\x04이미 직업이 있습니다.");	
					}
					if(JobChooseBool[client] == false)
					{
						JobChooseBool[client] = true;
						PrintToChatAll("\x04[RS] %N\x03님이 \x04팔라딘 1차\x03(으)로 전직하였습니다.", client);
						JD[client] = 3;
						UpEpat(client);
						RS_Data_MarkDirty(client);
					}
				}
				case 2://뒤로
				{
					JobNormal_Choose_1_MenuDraw(client);
				}
			}
		}
		else
		{
			PrintToChat(client, "\x04전직하기엔 너무 이릅니다.");
			JobNormal_Choose_1_MenuDraw(client);
		}
	}
}

public Job_Choose4(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR && Lv[client] >= 25)
		{	
			switch(param2)
			{
				case 1://아크메이지
				{
					if(JobChooseBool[client] == true)
					{
						PrintToChat(client, "\x04이미 직업이 있습니다.");	
					}
					if(JobChooseBool[client] == false)
					{
						JobChooseBool[client] = true;
						PrintToChatAll("\x04[RS] %N\x03님이 \x04아크메이지 1차\x03(으)로 전직하였습니다.", client);
						JD[client] = 4;
						UpEpat(client);
						RS_Data_MarkDirty(client);
					}
				}
				case 2://뒤로
				{
					JobNormal_Choose_1_MenuDraw(client);
				}
			}
		}
		else
		{
			PrintToChat(client, "\x04전직하기엔 너무 이릅니다.");
			JobNormal_Choose_1_MenuDraw(client);
		}
	}
}

public Job_Choose5(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR && Lv[client] >= 25)
		{	
			switch(param2)
			{
				case 1://소드마스터
				{
					if(JobChooseBool[client] == true)
					{
						PrintToChat(client, "\x04이미 직업이 있습니다.");	
					}
					if(JobChooseBool[client] == false)
					{
						JobChooseBool[client] = true;
						PrintToChatAll("\x04[RS] %N\x03님이 \x04소드마스터 1차\x03(으)로 전직하였습니다.", client);
						JD[client] = 5;
						UpEpat(client);
						RS_Data_MarkDirty(client);
					}
				}
				case 2://뒤로
				{
					JobNormal_Choose_1_MenuDraw(client);
				}
			}
		}
		else
		{
			PrintToChat(client, "\x04전직하기엔 너무 이릅니다.");
			JobNormal_Choose_1_MenuDraw(client);
		}
	}
}

public Job_Choose6(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR && Lv[client] >= 25)
		{	
			switch(param2)
			{
				case 1://마이스터 1차
				{
					if(JobChooseBool[client] == true)
					{
						PrintToChat(client, "\x04이미 직업이 있습니다.");	
					}
					if(JobChooseBool[client] == false)
					{
						JobChooseBool[client] = true;
						PrintToChatAll("\x04[RS] %N\x03님이 \x04마이스터 1차\x03(으)로 전직하였습니다.", client);
						JD[client] = 6;
						UpEpat(client);
						RS_Data_MarkDirty(client);
					}
				}
				case 2://뒤로
				{
					JobNormal_Choose_1_MenuDraw(client);
				}
			}
		}
		else
		{
			PrintToChat(client, "\x04전직하기엔 너무 이릅니다.");
			JobNormal_Choose_1_MenuDraw(client);
		}
	}
}

public Job_Choose7(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR && Lv[client] >= 25)
		{	
			switch(param2)
			{
				case 1://비숍
				{
					if(JobChooseBool[client] == true)
					{
						PrintToChat(client, "\x04이미 직업이 있습니다.");
					}
					if(JobChooseBool[client] == false)
					{
						JobChooseBool[client] = true;
						PrintToChatAll("\x04[RS] %N\x03님이 \x04비숍 1차\x03(으)로 전직하였습니다.", client);
						JD[client] = 7;
						UpEpat(client);
						RS_Data_MarkDirty(client);
					}
				}
				case 2://뒤로
				{
					JobNormal_Choose_1_MenuDraw(client);
				}
			}
		}
		else
		{
			PrintToChat(client, "\x04전직하기엔 너무 이릅니다.");
			JobNormal_Choose_1_MenuDraw(client);
		}
	}
}

//------------------------------------------------ 구분선 ------------------------------------------------//

//2차 전직 모음

public JobNormal_Choose_2_MenuDraw(client)
{
	new String:Infotext[64];
	new Handle:menu = CreatePanel();
	Format(Infotext, sizeof(Infotext), "2차 전직 메뉴 | Lv.%d",Lv[client]);
	SetPanelTitle(menu, Infotext);
	DrawPanelText(menu, "---------------------------ǂ");
	DrawPanelItem(menu, "전술가 2차");
	DrawPanelItem(menu, "레인저 2차");
	DrawPanelItem(menu, "팔라딘 2차");
	DrawPanelItem(menu, "아크메이지 2차");
	DrawPanelItem(menu, "소드마스터 2차");
	DrawPanelItem(menu, "마이스터 2차");
	DrawPanelItem(menu, "비숍 2차");
	DrawPanelText(menu, "---------------------------ǂ");
	DrawPanelItem(menu, "뒤로");
	SendPanelToClient(menu, client, JobNormal_Choose_2_MenuFunc,MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public JobNormal_Choose_2_MenuFunc(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR)
		{	
			switch(param2)
			{
				case 1://전술가
				{		
					JDG2[client] = 1;
					JobInfo_ChooseMenuGuide2(client);
				}
				case 2://레인저
				{
					JDG2[client] = 2;
					JobInfo_ChooseMenuGuide2(client);
				}
				case 3://팔라딘
				{
					JDG2[client] = 3;
					JobInfo_ChooseMenuGuide2(client);
				}
				case 4://메이지
				{
					JDG2[client] = 4;
					JobInfo_ChooseMenuGuide2(client);
				}
				case 5://소드마스터
				{
					JDG2[client] = 5;
					JobInfo_ChooseMenuGuide2(client);
				}
				case 6://마이스터 2차
				{
					JDG2[client] = 6;
					JobInfo_ChooseMenuGuide2(client);
				}
				case 7://비숍
				{
					JDG2[client] = 7;
					JobInfo_ChooseMenuGuide2(client);
				}
				case 8://뒤로
				{
					FakeClientCommand(client, "rpg");
				}
			}
		}
	}
}

//------------------------------------------------ 구분선 ------------------------------------------------//

//2차 전직 직업 가이드 모음
public JobInfo_ChooseMenuGuide2(client)
{
	if(GetClientTeam(client) == TEAM_SURVIVOR)
	{	
		if(JDG2[client] == 1)
		{
			new String:Infotext[64];
			new Handle:menu = CreatePanel();
			Format(Infotext, sizeof(Infotext), "전술가 2차");
			SetPanelTitle(menu, Infotext);
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "추천 스탯 순위 : 힘 > 지능");
			DrawPanelText(menu, "직업 조건 : 전술가");
			DrawPanelText(menu, "직업 스킬 : F-18 공습");
			DrawPanelText(menu, "직업 스킬 : 감시 포탑");
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "플레어를 배치하면 3초 후 조준 지점에 반복 폭격이 들어옵니다.");
			DrawPanelText(menu, "감시 포탑은 주변의 적을 자동으로 공격합니다.");
			DrawPanelText(menu, " ");
			DrawPanelItem(menu, "전술가 전직");
			DrawPanelItem(menu, "뒤로");
			SendPanelToClient(menu,client,Job_Choose21,MENU_TIME_FOREVER);
			CloseHandle(menu);
		}
		else if(JDG2[client] == 2)
		{
			new String:Infotext[64];
			new Handle:menu = CreatePanel();
			Format(Infotext, sizeof(Infotext), "레인저 2차");
			SetPanelTitle(menu, Infotext);
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "추천 스탯 순위 : 힘 > 지능");
			DrawPanelText(menu, "직업 조건 : 레인저");
			DrawPanelText(menu, "직업 스킬 : 차지샷");
			DrawPanelText(menu, "직업 스킬 : 집중 공격");
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "차지샷은 충전 후 조준 지점에 큰 피해를 주는 공격입니다.");
			DrawPanelText(menu, "집중 공격은 특수 감염자 저격 3회 명중 후 6초간 발동합니다.");
			DrawPanelText(menu, "발동 중에는 윤곽선이 표시되고 지속 시간은 갱신되지 않습니다.");
			DrawPanelText(menu, "15레벨부터 윤곽선 대상의 차지샷 피해가 증가합니다.");
			DrawPanelText(menu, " ");
			DrawPanelItem(menu, "레인저 전직");
			DrawPanelItem(menu, "뒤로");
			SendPanelToClient(menu,client,Job_Choose22,MENU_TIME_FOREVER);
			CloseHandle(menu);
		}
		else if(JDG2[client] == 3)
		{
			new String:Infotext[64];
			new Handle:menu = CreatePanel();
			Format(Infotext, sizeof(Infotext), "팔라딘 2차");
			SetPanelTitle(menu, Infotext);
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "추천 스탯 순위 : 인내 > 힘");
			DrawPanelText(menu, "직업 조건 : 팔라딘");
			DrawPanelText(menu, "직업 스킬 : 피닉스 빔");
			DrawPanelText(menu, "직업 스킬 : 태양의 검");
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "피닉스 빔은 최대 사거리 1500 유닛의 관통 투사체를 발사합니다.");
			DrawPanelText(menu, "태양의 검은 흑백 상태에서 구원을 발동하고 피닉스 빔 피해를 높입니다.");
			DrawPanelText(menu, " ");
			DrawPanelItem(menu, "팔라딘 전직");
			DrawPanelItem(menu, "뒤로");
			SendPanelToClient(menu,client,Job_Choose23,MENU_TIME_FOREVER);
			CloseHandle(menu);
		}
		else if(JDG2[client] == 4)
		{
			new String:Infotext[64];
			new Handle:menu = CreatePanel();
			Format(Infotext, sizeof(Infotext), "아크메이지 2차");
			SetPanelTitle(menu, Infotext);
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "추천 스탯 순위 : 지능 > 힘");
			DrawPanelText(menu, "직업 조건 : 아크메이지");
			DrawPanelText(menu, "직업 스킬 : 썬더 볼트");
			DrawPanelText(menu, "직업 스킬 : 매직 앰플리피케이션");
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "ZOOM으로 준비한 뒤 공격키는 조준 위치, 다시 ZOOM하면 자신의 주변에 번개를 떨어뜨립니다.");
			DrawPanelText(menu, "매직 앰플리피케이션은 아크메이지의 마법 피해를 높입니다.");
			DrawPanelText(menu, " ");
			DrawPanelItem(menu, "아크메이지 전직");
			DrawPanelItem(menu, "뒤로");
			SendPanelToClient(menu,client,Job_Choose24,MENU_TIME_FOREVER);
			CloseHandle(menu);
		}
		else if(JDG2[client] == 5)
		{
			new String:Infotext[64];
			new Handle:menu = CreatePanel();
			Format(Infotext, sizeof(Infotext), "소드마스터 2차");
			SetPanelTitle(menu, Infotext);
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "추천 스탯 순위 : 힘 > 지능 > 민첩");
			DrawPanelText(menu, "직업 조건 : 소드마스터");
			DrawPanelText(menu, "직업 스킬 : 번개검");
			DrawPanelText(menu, "직업 스킬 : 소드마스터의 긍지");
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "번개검은 근접 공격에 연쇄 번개 피해를 추가합니다.");
			DrawPanelText(menu, "소드마스터의 긍지는 근접 피해와 공격 속도를 강화합니다.");
			DrawPanelText(menu, " ");
			DrawPanelItem(menu, "소드마스터 전직");
			DrawPanelItem(menu, "뒤로");
			SendPanelToClient(menu,client,Job_Choose25,MENU_TIME_FOREVER);
			CloseHandle(menu);
		}
		else if(JDG2[client] == 6)
		{
			new String:Infotext[64];
			new Handle:menu = CreatePanel();
			Format(Infotext, sizeof(Infotext), "마이스터 2차");
			SetPanelTitle(menu, Infotext);
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "추천 스탯 순위 : 지능 > 힘");
			DrawPanelText(menu, "직업 조건 : 마이스터 1차");
			DrawPanelText(menu, "직업 스킬 : 확산탄");
			DrawPanelText(menu, "직업 스킬 : 고성능 각성탄");
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "확산탄은 지정 지점부터 퍼져 나가는 미사일 포격입니다.");
			DrawPanelText(menu, "고성능 각성탄은 각성 중 특수탄과 작약 피해를 추가합니다.");
			DrawPanelText(menu, " ");
			DrawPanelItem(menu, "마이스터 2차 전직");
			DrawPanelItem(menu, "뒤로");
			SendPanelToClient(menu,client,Job_Choose26,MENU_TIME_FOREVER);
			CloseHandle(menu);
		}
		else if(JDG2[client] == 7)
		{
			new String:Infotext[64];
			new Handle:menu = CreatePanel();
			Format(Infotext, sizeof(Infotext), "비숍 2차");
			SetPanelTitle(menu, Infotext);
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "추천 스탯 순위 : 지능 > 민첩");
			DrawPanelText(menu, "직업 조건 : 비숍");
			DrawPanelText(menu, "직업 스킬 : 제네시스");
			DrawPanelText(menu, "직업 스킬 : 매직 앰플리피케이션");
			DrawPanelText(menu, " ");
			DrawPanelText(menu, "제네시스는 지정 범위에 광선을 떨어뜨려 피해를 줍니다.");
			DrawPanelText(menu, "매직 앰플리피케이션은 홀리심볼, 축복, 제네시스 효과를 강화합니다.");
			DrawPanelText(menu, " ");
			DrawPanelItem(menu, "비숍 전직");
			DrawPanelItem(menu, "뒤로");
			SendPanelToClient(menu,client,Job_Choose27,MENU_TIME_FOREVER);
			CloseHandle(menu);
		}
	}
}

public Job_Choose21(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR && Lv[client] >= 50)
		{	
			switch(param2)
			{
				case 1://전술가
				{
				
					if(JobChooseBool2[client] == true)
					{
						PrintToChat(client, "\x04이미 직업이 있습니다.");	
					}
					if(JobChooseBool2[client] == false)
					{
						if(JD[client] == 1)
						{
							JobChooseBool2[client] = true;
							PrintToChatAll("\x04[RS] %N\x03님이 2차 직업\x04 전술가 2차\x03(으)로 전직하였습니다.", client);
							JD2[client] = 1;
							UpEpat(client);
						RS_Data_MarkDirty(client);
						}
						else
						{
							PrintToChat(client, "\x04조건이 일치하지 않습니다.");
						}
					}
				}
				case 2://뒤로
				{
					JobNormal_Choose_2_MenuDraw(client);
				}
			}
		}
		else
		{
			PrintToChat(client, "\x04전직하기엔 너무 이릅니다.");
			JobNormal_Choose_2_MenuDraw(client);
		}
	}
}

public Job_Choose22(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR && Lv[client] >= 50)
		{	
			switch(param2)
			{
				case 1://레인저
				{
				
					if(JobChooseBool2[client] == true)
					{
						PrintToChat(client, "\x04이미 직업이 있습니다.");	
					}
					if(JobChooseBool2[client] == false)
					{
						if(JD[client] == 2)
						{
							JobChooseBool2[client] = true;
							PrintToChatAll("\x04[RS] %N\x03님이 2차직업\x04 레인저 2차\x03(으)로 전직하였습니다.", client);
							JD2[client] = 2;
							UpEpat(client);
						RS_Data_MarkDirty(client);
						}
						else
						{
							PrintToChat(client, "\x04조건이 일치하지 않습니다.");
						}
					}
				}
				case 2://뒤로
				{
					JobNormal_Choose_2_MenuDraw(client);
				}
			}
		}
		else
		{
			PrintToChat(client, "\x04전직하기엔 너무 이릅니다.");
			JobNormal_Choose_2_MenuDraw(client);
		}
	}
}

public Job_Choose23(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR && Lv[client] >= 50)
		{	
			switch(param2)
			{
				case 1://팔라딘
				{
				
					if(JobChooseBool2[client] == true)
					{
						PrintToChat(client, "\x04이미 직업이 있습니다.");	
					}
					if(JobChooseBool2[client] == false)
					{
						if(JD[client] == 3)
						{
							JobChooseBool2[client] = true;
							PrintToChatAll("\x04[RS] %N\x03님이 2차 직업 \x04팔라딘 2차\x03(으)로 전직하였습니다.", client);
							JD2[client] = 3;
							UpEpat(client);
						RS_Data_MarkDirty(client);
						}
						else
						{
							PrintToChat(client, "\x04조건이 일치하지 않습니다.");
						}
					}
				}
				case 2://뒤로
				{
					JobNormal_Choose_2_MenuDraw(client);
				}
			}
		}
		else
		{
			PrintToChat(client, "\x04전직하기엔 너무 이릅니다.");
			JobNormal_Choose_2_MenuDraw(client);
		}
	}
}

public Job_Choose24(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR && Lv[client] >= 50)
		{	
			switch(param2)
			{
				case 1://아크메이지
				{
				
					if(JobChooseBool2[client] == true)
					{
						PrintToChat(client, "\x04이미 직업이 있습니다.");	
					}
					if(JobChooseBool2[client] == false)
					{
						if(JD[client] == 4)
						{
							JobChooseBool2[client] = true;
							PrintToChatAll("\x04[RS] %N\x03님이 2차직업\x04 아크메이지 2차\x03(으)로 전직하였습니다.", client);
							JD2[client] = 4;
							UpEpat(client);
						RS_Data_MarkDirty(client);
						}
						else
						{
							PrintToChat(client, "\x04조건이 일치하지 않습니다.");
						}
					}
				}
				case 2://뒤로
				{
					JobNormal_Choose_2_MenuDraw(client);
				}
			}
		}
		else
		{
			PrintToChat(client, "\x04전직하기엔 너무 이릅니다.");
			JobNormal_Choose_2_MenuDraw(client);
		}
	}
}

public Job_Choose25(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR && Lv[client] >= 50)
		{	
			switch(param2)
			{
				case 1://소드마스터
				{
					if(JobChooseBool2[client] == true)
					{
						PrintToChat(client, "\x04이미 직업이 있습니다.");	
					}
					if(JobChooseBool2[client] == false)
					{
						if(JD[client] == 5)
						{
							JobChooseBool2[client] = true;
							PrintToChatAll("\x04[RS] %N\x03님이 2차 직업 \x04소드마스터 2차\x03(으)로 전직하였습니다.", client);
							JD2[client] = 5;
							UpEpat(client);
						RS_Data_MarkDirty(client);
							RS_SwordMaster_TryGiveKatana(client);
						}
						else
						{
							PrintToChat(client, "\x04조건이 일치하지 않습니다.");
						}
					}
				}
				case 2://뒤로
				{
					JobNormal_Choose_2_MenuDraw(client);
				}
			}
		}
		else
		{
			PrintToChat(client, "\x04전직하기엔 너무 이릅니다.");
			JobNormal_Choose_2_MenuDraw(client);
		}
	}
}

public Job_Choose26(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR && Lv[client] >= 50)
		{	
			switch(param2)
			{
				case 1://마이스터 2차
				{
					if(JobChooseBool2[client] == true)
					{
						PrintToChat(client, "\x04이미 직업이 있습니다.");	
					}
					if(JobChooseBool2[client] == false)
					{
						if(JD[client] == 6)
						{
							JobChooseBool2[client] = true;
							PrintToChatAll("\x04[RS] %N\x03님이 2차직업\x04 마이스터 2차\x03(으)로 전직하였습니다.", client);
							JD2[client] = 6;
							UpEpat(client);
						RS_Data_MarkDirty(client);
						}
						else
						{
							PrintToChat(client, "\x04조건이 일치하지 않습니다.");
						}
					}
				}
				case 2://뒤로
				{
					JobNormal_Choose_2_MenuDraw(client);
				}
			}
		}
		else
		{
			PrintToChat(client, "\x04전직하기엔 너무 이릅니다.");
			JobNormal_Choose_2_MenuDraw(client);
		}
	}
}

public Job_Choose27(Handle:handle, MenuAction:action, client, param2)
{
	if (action==MenuAction_Select)
	{
		if (RS_BlockIfRPGNotLoaded(client))
			return;
		if(GetClientTeam(client) == TEAM_SURVIVOR && Lv[client] >= 50)
		{	
			switch(param2)
			{
				case 1://비숍
				{
				
					if(JobChooseBool2[client] == true)
					{
						PrintToChat(client, "\x04이미 직업이 있습니다.");	
					}
					if(JobChooseBool2[client] == false)
					{
						if(JD[client] == 7)
						{
							JobChooseBool2[client] = true;
							PrintToChatAll("\x04[RS] %N\x03님이 2차직업\x04 비숍 2차\x03(으)로 전직하였습니다.", client);
							JD2[client] = 7;
							UpEpat(client);
						RS_Data_MarkDirty(client);
						}
						else
						{
							PrintToChat(client, "\x04조건이 일치하지 않습니다.");
						}
					}
				}
				case 2://뒤로
				{
					JobNormal_Choose_2_MenuDraw(client);
				}
			}
		}
		else
		{
			PrintToChat(client, "\x04전직하기엔 너무 이릅니다.");
			JobNormal_Choose_2_MenuDraw(client);
		}
	}
}