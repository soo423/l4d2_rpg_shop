public Action:CoinsConfirmFunc(clientId) 
{
	if (RS_BlockIfRPGNotLoaded(clientId))
		return Plugin_Handled;

	new cost = RS_Shop_ItemPrice(clientId, buyitem[clientId]);
	new discount = RS_Shop_DiscountPercent(clientId, buyitem[clientId]);
	new Handle:menu = CreateMenu(CoinsConfirmHandler);
	SetMenuTitle(menu, "-----------------ǂ\n코인: %d \n가격: %d \n할인율: %d%%\n-----------------ǂ\n", coins[clientId], cost, discount);
	AddMenuItem(menu, "option1", "구매");
	AddMenuItem(menu, "option2", "취소");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);
	return Plugin_Handled;
}

public CoinLvupConfirmFunc(clientId)
{
	if (RS_BlockIfRPGNotLoaded(clientId))
		return;

	new cost = RS_Shop_LevelUpPrice(clientId);
	new nextCost = RS_Balance_LevelUpPrice(Lv[clientId] + 1);
	new Handle:menu = CreateMenu(CoinsConfirmHandler);
	SetMenuTitle(menu, "-----------------ǂ\n코인: %d \n가격: %d \n다음 레벨 가격: %d\n-----------------ǂ", coins[clientId], cost, nextCost);
	AddMenuItem(menu, "option1", "구매");
	AddMenuItem(menu, "option2", "취소");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);
}

public AmmoResupplyConfirmFunc(clientId)
{
	if (RS_BlockIfRPGNotLoaded(clientId))
		return;

	new cost = RS_Shop_ItemPrice(clientId, 47);
	new discount = RS_Shop_DiscountPercent(clientId, 47);
	new Handle:menu = CreateMenu(CoinsConfirmHandler);
	SetMenuTitle(menu, "-----------------ǂ\n코인: %d \n가격: %d \n할인율: %d%%\n-----------------ǂ\n현재 사용 횟수: %d/%d회\n-----------------ǂ\n", coins[clientId], cost, discount, ammobuyremain[clientId], RS_Balance_AmmoBuyLimit());
	AddMenuItem(menu, "option1", "구매");
	AddMenuItem(menu, "option2", "취소");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);
}
public PipebombConfirmFunc(clientId)
{
	if (RS_BlockIfRPGNotLoaded(clientId))
		return;

	new cost = RS_Shop_ItemPrice(clientId, 18);
	new discount = RS_Shop_DiscountPercent(clientId, 18);
	new Handle:menu = CreateMenu(CoinsConfirmHandler);
	SetMenuTitle(menu, "-----------------ǂ\n코인: %d \n가격: %d \n할인율: %d%%\n-----------------ǂ\n현재 사용 횟수: %d/%d회\n-----------------ǂ\n", coins[clientId], cost, discount, pipebombbuyremain[clientId], RS_Balance_ThrowableLimit());
	AddMenuItem(menu, "option1", "구매");
	AddMenuItem(menu, "option2", "취소");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);
}

public MolotovConfirmFunc(clientId)
{
	if (RS_BlockIfRPGNotLoaded(clientId))
		return;

	new cost = RS_Shop_ItemPrice(clientId, 19);
	new discount = RS_Shop_DiscountPercent(clientId, 19);
	new Handle:menu = CreateMenu(CoinsConfirmHandler);
	SetMenuTitle(menu, "-----------------ǂ\n코인: %d \n가격: %d \n할인율: %d%%\n-----------------ǂ\n현재 사용 횟수: %d/%d회\n-----------------ǂ\n", coins[clientId], cost, discount, molotovbuyremain[clientId], RS_Balance_ThrowableLimit());
	AddMenuItem(menu, "option1", "구매");
	AddMenuItem(menu, "option2", "취소");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);
}

public JarConfirmFunc(clientId)
{
	if (RS_BlockIfRPGNotLoaded(clientId))
		return;

	new cost = RS_Shop_ItemPrice(clientId, 20);
	new discount = RS_Shop_DiscountPercent(clientId, 20);
	new Handle:menu = CreateMenu(CoinsConfirmHandler);
	SetMenuTitle(menu, "-----------------ǂ\n코인: %d \n가격: %d \n할인율: %d%%\n-----------------ǂ\n현재 사용 횟수: %d/%d회\n-----------------ǂ\n", coins[clientId], cost, discount, bilebuyremain[clientId], RS_Balance_ThrowableLimit());
	AddMenuItem(menu, "option1", "구매");
	AddMenuItem(menu, "option2", "취소");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);
}

public FireworkConfirmFunc(clientId)
{
	if (RS_BlockIfRPGNotLoaded(clientId))
		return;

	new cost = RS_Shop_ItemPrice(clientId, 29);
	new discount = RS_Shop_DiscountPercent(clientId, 29);
	new Handle:menu = CreateMenu(CoinsConfirmHandler);
	SetMenuTitle(menu, "-----------------ǂ\n코인: %d \n가격: %d \n할인율: %d%%\n-----------------ǂ\n현재 사용 횟수: %d/%d회\n-----------------ǂ\n", coins[clientId], cost, discount, fireworkbuyremain[clientId], RS_Balance_ThrowableLimit());
	AddMenuItem(menu, "option1", "구매");
	AddMenuItem(menu, "option2", "취소");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);
}

public ReincarnationsConfirmFunc(clientId) 
{
	if (RS_BlockIfRPGNotLoaded(clientId))
		return Plugin_Handled;

	new totalCost = RS_Shop_ItemPrice(clientId, buyitem[clientId]);
	new String:confirmItem[64] = "환생";
	if (buyitem[clientId] == 55)
		strcopy(confirmItem, sizeof(confirmItem), "특전 재분배");
	else if (buyitem[clientId] == 56)
		Format(confirmItem, sizeof(confirmItem), "스킬 포인트 %d개 구매", RS_Balance_RebirthSkillAmount());
	else if (buyitem[clientId] == 57)
		Format(confirmItem, sizeof(confirmItem), "스탯 포인트 %d개 구매", RS_Balance_RebirthStatAmount());

	new Handle:menu = CreateMenu(ReincarnationsConfirmHandler);
	if (buyitem[clientId] == 56 || buyitem[clientId] == 57)
		SetMenuTitle(menu, "환생 코인 상점\n-----------------ǂ\n환생 코인: %d \n가격: %d\n-----------------ǂ\n", reincarnationCoins[clientId], totalCost);
	else
		SetMenuTitle(menu, "-----------------ǂ\n코인: %d \n가격: %d\n-----------------ǂ\n", coins[clientId], totalCost);
	AddMenuItem(menu, "option1", confirmItem);
	AddMenuItem(menu, "option2", "취소");
	SetMenuExitButton(menu, true);
	DisplayMenu(menu, clientId, MENU_TIME_FOREVER);
	return Plugin_Handled;
}