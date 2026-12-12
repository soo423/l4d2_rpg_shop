public RPG_Help_Window_1(client)
{
	if(rpgson)
	{
		new String:Infotext[128];
		new Handle:menu = CreatePanel();
		Format(Infotext, sizeof(Infotext), "플레이 방법");
		SetPanelTitle(menu, Infotext);
		Format(Infotext, sizeof(Infotext), " ");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "적을 처치하고, 경험치를 획득하세요.");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "레벨 업 후 스탯/스킬 포인트를 획득하면");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "!rpg 명령어를 통해 스탯/스킬을 투자하세요.");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "상점에서 게임에서 사용하는 아이템을 구매하거나");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "캐릭터 상점을 통해 캐릭터를 성장시켜 보세요.");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "상점은 !shop 명령어로 이용하세요.");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), " ");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "더 자세한 내용이 필요하다면 도움말을 참조하세요.");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), " ");
		DrawPanelText(menu,Infotext);
        EmitSoundToClient(client,"buttons/button14.wav");
        DrawPanelItem(menu, "캐릭터 메뉴[!rpg]");
        EmitSoundToClient(client,"buttons/button14.wav");
        DrawPanelItem(menu, "상점 메뉴[!shop]");
        EmitSoundToClient(client,"buttons/button14.wav");
        DrawPanelItem(menu, "뒤로");

		SendPanelToClient(menu, client, RPG_Help_Window_1Handler, MENU_TIME_FOREVER);
		CloseHandle(menu);
	}
}

public RPG_Help_Window_2(client)
{
	if(rpgson)
	{
		new String:Infotext[128];
		new Handle:menu = CreatePanel();
		Format(Infotext, sizeof(Infotext), "명령어");
		SetPanelTitle(menu, Infotext);
		Format(Infotext, sizeof(Infotext), " ");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "명령어는 !(느낌표) 또는 /(슬래시)로 입력하세요.");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), " ");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "메뉴: rs");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "상점: shop");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "캐릭터 메뉴: rpg");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "재구매: rebuy ");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "1차 스킬 선택: s1");
        DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "2차 스킬 선택: s2");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), " ");
		DrawPanelText(menu,Infotext);
        EmitSoundToClient(client,"buttons/button14.wav");
        DrawPanelItem(menu, "뒤로");

		SendPanelToClient(menu, client, RPG_Help_Window_2Handler, MENU_TIME_FOREVER);
		CloseHandle(menu);
	}
}

public RPG_Help_Window_7(client)
{
	if(rpgson)
	{
		new String:Infotext[128];
		new Handle:menu = CreatePanel();
		Format(Infotext, sizeof(Infotext), "상점 메뉴");
		SetPanelTitle(menu, Infotext);
		Format(Infotext, sizeof(Infotext), " ");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "일반 메뉴 - 일반적인 아이템을 구매할 수 있는 메뉴");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), " ");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "특수 상점 - 특별한 아이템을 구매할 수 있는 메뉴");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), " ");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "상태 회복 - 쓰러진 상태에서 일어설 수 있습니다.");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), " ");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), "캐릭터 상점 - 캐릭터와 관련된 상품을 구매할 수 있는 상점");
		DrawPanelText(menu,Infotext);
		Format(Infotext, sizeof(Infotext), " ");
		DrawPanelText(menu,Infotext);
        EmitSoundToClient(client,"buttons/button14.wav");
        DrawPanelItem(menu, "뒤로"); 

		SendPanelToClient(menu, client, RPG_Help_Window_7Handler, MENU_TIME_FOREVER);
		CloseHandle(menu);
	}
}

public RPG_Help_Window_1Handler(Handle:menu, MenuAction:action, client, param2)
{
    if (action == MenuAction_Select)
	{
        switch (param2)
        {
            case 1: // RPG 메뉴열기
            {
                FakeClientCommand(client, "rpg");
            }
            case 2: // SHOP 메뉴열기
            {
                FakeClientCommand(client, "shop");
            }
            case 3: // 돌아가기
            {
                RPG_SHOP_HELP_MenuDraw(client);
            }
        }
    }
}

public RPG_Help_Window_2Handler(Handle:menu, MenuAction:action, client, param2)
{
    if (action == MenuAction_Select)
	{
        switch (param2)
        {
            case 1: // 돌아가기
            {
                RPG_SHOP_HELP_MenuDraw(client);
            }
        }
    }
}

public RPG_Help_Window_7Handler(Handle:menu, MenuAction:action, client, param2)
{
    if (action == MenuAction_Select)
	{
        switch (param2)
        {
            case 1: // 뒤로
            {
                RPG_SHOP_HELP_MenuDraw(client);
            }
        }
    }
}
