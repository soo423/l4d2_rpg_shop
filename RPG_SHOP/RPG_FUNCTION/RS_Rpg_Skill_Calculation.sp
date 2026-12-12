int g_iSkillCalculationPage[MAXPLAYERS + 1];
bool g_bSkillCalculationSecondJob[MAXPLAYERS + 1];

stock void RS_SkillCalculation_DrawLine(Handle panel, const char[] format, any ...)
{
	char line[192];
	VFormat(line, sizeof(line), format, 3);
	DrawPanelText(panel, line);
}

public void RS_SkillCalculation_Show(int client)
{
	if (!rpgson || client < 1 || client > MaxClients || !IsClientInGame(client))
		return;

	Handle menu = CreatePanel();
	char title[96];
	char jobName[32];
	SelectJobname(client, jobName, sizeof(jobName));
	Format(title, sizeof(title), "스킬 계수 확인 | %s", jobName);
	SetPanelTitle(menu, title);
	DrawPanelText(menu, "확인할 계수 항목을 선택하세요.");
	DrawPanelText(menu, "----------------------------");
	DrawPanelItem(menu, "1차 직업 계수");
	if (JD2[client] > 0)
		DrawPanelItem(menu, "2차 직업 계수");
	else
		DrawPanelItem(menu, "2차 직업 계수 (2차 전직 필요)", ITEMDRAW_DISABLED);
	DrawPanelText(menu, "----------------------------");
	DrawPanelItem(menu, "뒤로");
    DrawPanelItem(menu, "닫기");
	SendPanelToClient(menu, client, RS_SkillCalculation_MenuHandler, MENU_TIME_FOREVER);
	CloseHandle(menu);
}

public int RS_SkillCalculation_MenuHandler(Handle menu, MenuAction action, int client, int item)
{
	if (action != MenuAction_Select || client < 1 || client > MaxClients || !IsClientInGame(client))
		return 0;

	switch (item)
	{
		case 1:
		{
			g_bSkillCalculationSecondJob[client] = false;
			g_iSkillCalculationPage[client] = 0;
			RS_SkillCalculation_ShowPage(client);
		}
		case 2:
		{
			if (JD2[client] > 0)
			{
				g_bSkillCalculationSecondJob[client] = true;
				g_iSkillCalculationPage[client] = 0;
				RS_SkillCalculation_ShowPage(client);
			}
			else
			{
				RS_SkillCalculation_Show(client);
			}
		}
		case 3:
		{
			RPG_MAIN_SU_MenuDraw(client);
		}
	}
	return 0;
}

stock int RS_SkillCalculation_GetPageCount(int client, bool secondJob)
{
	if (!secondJob)
	{
		switch (JD[client])
		{
			case 1: return 3;
			case 2, 3, 4, 5, 6, 7: return 2;
		}
	}
	else
	{
		switch (JD2[client])
		{
			case 5: return 3;
			case 1, 2, 3, 4, 6, 7: return 2;
		}
	}
	return 0;
}

stock void RS_SkillCalculation_ShowPage(int client)
{
	bool secondJob = g_bSkillCalculationSecondJob[client];
	int pageCount = RS_SkillCalculation_GetPageCount(client, secondJob);
	if (pageCount <= 0)
	{
		PrintToChat(client, "\x04[RS] \x03먼저 전직하면 계수 확인이 가능합니다.");
		RS_SkillCalculation_Show(client);
		return;
	}

	if (g_iSkillCalculationPage[client] >= pageCount)
		g_iSkillCalculationPage[client] = pageCount - 1;

	Handle panel = CreatePanel();
	char title[96];
	char jobName[32];
	if (secondJob)
		SelectJobname2(client, jobName, sizeof(jobName));
	else
		SelectJobname(client, jobName, sizeof(jobName));
	Format(title, sizeof(title), "%s 계수 | %s | %d/%d",
		secondJob ? "2차" : "1차", jobName,
		g_iSkillCalculationPage[client] + 1, pageCount);
	SetPanelTitle(panel, title);
    DrawPanelText(panel, "----------------------------");
	RS_SkillCalculation_DrawSkill(panel, client, secondJob, g_iSkillCalculationPage[client]);
    DrawPanelText(panel, "----------------------------");
	DrawPanelItem(panel, "이전", g_iSkillCalculationPage[client] > 0 ? ITEMDRAW_DEFAULT : ITEMDRAW_DISABLED);
	DrawPanelItem(panel, "다음", g_iSkillCalculationPage[client] + 1 < pageCount ? ITEMDRAW_DEFAULT : ITEMDRAW_DISABLED);
	DrawPanelItem(panel, "직업 선택으로");
	SendPanelToClient(panel, client, RS_SkillCalculation_PageHandler, MENU_TIME_FOREVER);
	CloseHandle(panel);
}

public int RS_SkillCalculation_PageHandler(Handle panel, MenuAction action, int client, int item)
{
	if (action != MenuAction_Select || client < 1 || client > MaxClients || !IsClientInGame(client))
		return 0;

	switch (item)
	{
		case 1:
		{
			if (g_iSkillCalculationPage[client] > 0)
				g_iSkillCalculationPage[client]--;
			RS_SkillCalculation_ShowPage(client);
		}
		case 2:
		{
			if (g_iSkillCalculationPage[client] + 1
				< RS_SkillCalculation_GetPageCount(client, g_bSkillCalculationSecondJob[client]))
			{
				g_iSkillCalculationPage[client]++;
			}
			RS_SkillCalculation_ShowPage(client);
		}
		case 3:
		{
			RS_SkillCalculation_Show(client);
		}
	}
	return 0;
}

stock void RS_SkillCalculation_DrawSkill(Handle panel, int client, bool secondJob, int page)
{
	if (!secondJob)
	{
		switch (JD[client])
		{
			case 1:
			{
				if (page == 0)
				{
					DrawPanelText(panel, "탄약 제작");
					DrawPanelText(panel, "탄약: MAX: 200, (스킬 레벨 X 4)");
					DrawPanelText(panel, "재사용 대기시간: MAX(200 - (2 X 레벨))초");
				}
				else if (page == 1)
				{
					DrawPanelText(panel, "전술 매그넘");
					DrawPanelText(panel, "추가 피해: (8 X 레벨) + (0.5 X 힘) + (2 X 환생) + (0.25 X 지능)");
					RS_SkillCalculation_DrawLine(panel, "현재 추가 피해: %d", RS_TacticalMagnum_GetDamage(client));
					DrawPanelText(panel, "매그넘 기본 피해에도 힘 보너스 적용");
				}
				else
				{
					DrawPanelText(panel, "특수탄 제작");
					DrawPanelText(panel, "조건: 탄약 제작 50, 전술 매그넘 30");
					DrawPanelText(panel, "조건: F-18 공습 30, 감시 포탑 50");
					DrawPanelText(panel, "화염탄 또는 폭발탄을 50% 확률로 지급");
					DrawPanelText(panel, "특수탄: 탄약 제작과 동일 (레벨 X 4)");
					if (RS_Tactician_CanCraftSpecialAmmo(client))
						RS_SkillCalculation_DrawLine(panel, "현재 특수탄: %d발 / 사용 가능", RS_SpecialAmmo_Count(client));
					else
						RS_SkillCalculation_DrawLine(panel, "현재 특수탄: %d발 / 조건 미달", RS_SpecialAmmo_Count(client));
					DrawPanelText(panel, "재사용 대기시간: 180초");
					DrawPanelText(panel, "장탄에 지급. 재장전하면 특수탄은 사라짐");
					DrawPanelText(panel, "권총, 매그넘, M60에는 사용할 수 없음");
				}
			}
			case 2:
			{
				if (page == 0)
				{
					DrawPanelText(panel, "쓸만한 저격소총");
					DrawPanelText(panel, "저격 추가 피해: (8 X 레벨) + (0.5 X 힘) + (2 X 환생)");
					RS_SkillCalculation_DrawLine(panel, "현재 추가 피해: %d", RS_Focus_GetDamage(client));
					DrawPanelText(panel, "레벨 30: 피격 대상 표시 효과 해금");
				}
				else
				{
					DrawPanelText(panel, "무한 밀치기");
					DrawPanelText(panel, "레벨 10에서 재사용 대기시간 없이 작동");
					DrawPanelText(panel, "레벨 10 미만은 효과가 발동하지 않음");
				}
			}
			case 3:
			{
				if (page == 0)
				{
					DrawPanelText(panel, "용맹한 기운");
					DrawPanelText(panel, "지속시간: 10 + 레벨 (최대 50초)");
					DrawPanelText(panel, "초당 회복: 최대 체력의 10%");
					DrawPanelText(panel, "받는 피해: 15% 감소");
					DrawPanelText(panel, "재사용 대기시간: (200 - 레벨)초");
				}
				else
				{
					DrawPanelText(panel, "화염 오로라");
					DrawPanelText(panel, "용맹한 기운 비콘 반경: 350");
					DrawPanelText(panel, "레벨 30: 2초마다 35 피해");
					DrawPanelText(panel, "점화 지속시간 4초");
				}
			}
			case 4:
			{
				if (page == 0)
				{
					float level = float(AM1_BZLv[client]);
					float damage = 65.0 + level * 8.0
						+ float(Intelligence[client]) * 1.5
						+ float(reincarnation[client]) * 5.0
						+ float(AM2_MALv[client]) * 10.0;
					DrawPanelText(panel, "흑월식");
					DrawPanelText(panel, "일반 피해: 65 + (8 X 레벨) + (1.5 X 지능) + (5 X 환생) + (10 X 앰플)");
					DrawPanelText(panel, "최종타 피해: 일반 피해 X 2.25");
					DrawPanelText(panel, "6타+최종타 합산: 일반 피해 X 8.25");
					RS_SkillCalculation_DrawLine(panel, "현재 일반 피해: %.1f", damage);
					DrawPanelText(panel, "일반 반경: 150 + (0.5 X 레벨) / 최종 반경: 300 + (4 X 레벨)");
					DrawPanelText(panel, "처치 회복: 최대 체력의 0.5% (시전당 최대 10%)");
				}
				else
				{
					float damage = 300.0 + float(AM1_INLv[client]) * 10.0
						+ float(Intelligence[client]) * 5.0
						+ float(reincarnation[client]) * 50.0
						+ float(AM2_MALv[client]) * 30.0;
					DrawPanelText(panel, "파이어볼");
					RS_SkillCalculation_DrawLine(panel, "피해: %.0f + (%.0f X 레벨) + (%.0f X 지능) + (%.0f X 환생) + (%.0f X 앰플)",
						RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_DAMAGE_BASE),
						RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_DAMAGE_PER_LEVEL),
						RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_DAMAGE_PER_INT),
						RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_DAMAGE_PER_REBIRTH),
						RS_Balance_Skill(RS_SK_ARCHMAGE_AM1_IN_DAMAGE_PER_AMP));
					RS_SkillCalculation_DrawLine(panel, "현재 피해: %.1f / 폭발 반경 280", damage);
				}
			}
			case 5:
			{
				if (page == 0)
				{
					DrawPanelText(panel, "치명적 속도 / 근접 전투 패시브");
					DrawPanelText(panel, "공격 간격: 0.50 - (0.003 X 긍지 레벨) - (0.001 X 환생)초, 발동 시 추가 -(0.005 X 기본 레벨)초");
					DrawPanelText(panel, "치명타 확률: 기본 레벨 X 1%");
				}
				else
				{
					int healAmount = SM_LSLv[client];
					if (healAmount > 20)
						healAmount = 20;
					if (SM_LSLv[client] >= 30)
						healAmount += 5;
					DrawPanelText(panel, "피바라기");
					DrawPanelText(panel, "회복량: 레벨당 1 (최대 20) + 최대 레벨 보너스 5");
					RS_SkillCalculation_DrawLine(panel, "현재 회복량: %d", healAmount);
				}
			}
			case 6:
			{
				if (page == 0)
				{
					int ammoLevel = GetMerchantAmmoLevel(client);
					int tier = GetAmmoEffectTier(ammoLevel);
					float multiplier = GetAmmoDamageMul(tier) * 100.0;
					DrawPanelText(panel, "탄약 강화 (마이스터)");
					RS_SkillCalculation_DrawLine(panel, "피해 보너스: MIN(%d, 레벨/%d) X %.1f%% (최대 %.0f%%)",
						RS_Balance_SkillInt(RS_SK_MEISTER_MA1_PW_TIER_MAX),
						RS_Balance_SkillInt(RS_SK_MEISTER_MA1_PW_TIER_LEVELS),
						RS_Balance_Skill(RS_SK_MEISTER_MA1_PW_TIER_DAMAGE) * 100.0,
						RS_Balance_Skill(RS_SK_MEISTER_MA1_PW_TIER_DAMAGE) * float(RS_Balance_SkillInt(RS_SK_MEISTER_MA1_PW_TIER_MAX)) * 100.0);
					RS_SkillCalculation_DrawLine(panel, "현재 피해 보너스: %.1f%%", multiplier);
					DrawPanelText(panel, "각성탄: 강화 레벨 40에서 30초");
					DrawPanelText(panel, "가공 파편: 지능 X 2 / 분쇄: 40 + 지능");
					DrawPanelText(panel, "재사용 대기시간: 120초");
				}
				else
				{
					DrawPanelText(panel, "마이스터 할인");
					RS_SkillCalculation_DrawLine(panel, "할인율: 할인 레벨 X %d%%", RS_Balance_DiscountPercentPerLevel());
					DrawPanelText(panel, "캐릭터 상점 구매는 할인 제외");
				}
			}
			case 7:
			{
				if (page == 0)
				{
					int bonus = BS1_HSLv[client] * 4 + BS2_MALv[client];
					if (bonus > 150)
						bonus = 150;
					DrawPanelText(panel, "홀리심볼");
					DrawPanelText(panel, "경험치 보너스: (4% X 레벨) + 앰플 레벨(최대 150%)");
					RS_SkillCalculation_DrawLine(panel, "현재 보너스: %d%% / 지속: %d초",
						bonus, 30 + BS1_HSLv[client]);
				}
				else
				{
					int level = BS1_HLv[client] > 30 ? 30 : BS1_HLv[client];
					DrawPanelText(panel, "축복");
					DrawPanelText(panel, "범위 800 안의 아군 회복");
					DrawPanelText(panel, "즉시 회복률: 축복 레벨 X 1%");
					DrawPanelText(panel, BS2_MALv[client] >= 30
						? "앰플 Lv.30: 5초간 최대 체력의 50% 추가 회복"
						: "기본: 2초간 최대 체력의 25% 추가 회복");
					RS_SkillCalculation_DrawLine(panel, "현재 즉시 회복률: %d%%", level);
				}
			}
		}
		return;
	}

	switch (JD2[client])
	{
		case 1:
		{
			if (page == 0)
			{
				int duration = RS_F18_GetDuration(client);
				int missilePulses = RS_F18_GetMissilePulses(client);
				int gunPulses = RS_F18_GetGunPulses(client);
				float damage = RS_F18_GetDamage(client);
				float gunDamage = RS_F18_GetGunDamage(client);
				float focused = (damage * float(missilePulses)) + (gunDamage * float(gunPulses));
				DrawPanelText(panel, "F-18 공습");
				RS_SkillCalculation_DrawLine(panel, "피해: %.0f + (%.0f X 레벨) + (%.1f X 힘) + (%.0f X 환생)",
					RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_DAMAGE_BASE),
					RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_DAMAGE_PER_LEVEL),
					RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_DAMAGE_PER_STR),
					RS_Balance_Skill(RS_SK_TACTICIAN_TC2_F18_DAMAGE_PER_REBIRTH));
				DrawPanelText(panel, "기총: 미사일 피해의 70%, 대상당 1회");
				DrawPanelText(panel, "폭발 반경: 500 + (100 X 단계)");
				DrawPanelText(panel, "플레어 배치 3초 후 발사");
				RS_SkillCalculation_DrawLine(panel, "지속 %d초 / 미사일 %.0f / 기총 %.0f", duration, damage, gunDamage);
				RS_SkillCalculation_DrawLine(panel, "집중 합산 %.0f (미사일 %d회, 기총 %d회)", focused, missilePulses, gunPulses);
			}
			else
			{
				DrawPanelText(panel, "감시 포탑");
				DrawPanelText(panel, "DPS: 150 + (10 X 30레벨 초과) + (0.5 X 힘)");
				DrawPanelText(panel, "최대 DPS 450 / 초당 15발 / 한 발 피해 = DPS / 15");
				DrawPanelText(panel, "체력: 500 + (15 X 30레벨 초과) + 지능 + (5 X 환생)");
				DrawPanelText(panel, "탄약: 180 + (5 X 30레벨 초과) + (6 X 탄약 제작) + (2 X 환생)");
				RS_SkillCalculation_DrawLine(panel, "현재 DPS %.0f / 한 발 %.1f / 체력 %.0f / 탄약 %d",
					RSMG_GetDps(client), RSMG_GetDamage(client), RSMG_GetHealth(client), RSMG_GetAmmo(client));
				RS_SkillCalculation_DrawLine(panel, "설치 %d대 / 재사용 대기시간 %.0f초",
					RSMG_GetTurretLimit(client), RSMG_GetCooldown(client));
				DrawPanelText(panel, "Lv.30에 1대, 5레벨마다 1대, 최대 5대");
			}
		}
		case 2:
		{
			if (page == 0)
			{
				int damage = RSCS_GetDirectDamage(client);
				DrawPanelText(panel, "차지샷");
				DrawPanelText(panel, "주 피해량: 4000 + (10 X 힘) + (10 X 환생) + (50 X (30 레벨부터))");
				DrawPanelText(panel, "광역 피해 2000 / 반경 500");
				RS_SkillCalculation_DrawLine(panel, "현재 피해량: %d / 충전 시간: 2.5초", damage);
				DrawPanelText(panel, "Lv.30부터 사용 / 범위 피해는 고정");
			}
			else
			{
				DrawPanelText(panel, "집중 공격");
				DrawPanelText(panel, "특수 감염자 저격 3회 명중 후 6초간 발동. 지속 중에는 갱신되지 않습니다.");
				DrawPanelText(panel, "발동 중 추가 피해: (4 X 레벨) + (힘 X 레벨 / 250) + (환생 X 레벨 / 15)");
				RS_SkillCalculation_DrawLine(panel, "현재 추가 피해: %d", RS_Expose_GetDamage(client));
				DrawPanelText(panel, "발동 중 윤곽선 표시");
				DrawPanelText(panel, "15레벨: 윤곽선 대상 차지샷 직격 + (25 X 레벨)");
			}
		}
		case 3:
		{
			if (page == 0)
			{
				float damage = 50.0 + float(WA2_PHMLv[client] * 5)
					+ float(Str[client] * 2) + float(reincarnation[client] * 7)
					+ float(WA2_DOELv[client] * 10);
				DrawPanelText(panel, "피닉스 빔");
				RS_SkillCalculation_DrawLine(panel, "피해: %.0f + (%.0f X 레벨) + (%.0f X 힘) + (%.0f X 환생) + (%.0f X 태양의 검 레벨)",
					RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_DAMAGE_BASE),
					RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_DAMAGE_PER_LEVEL),
					RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_DAMAGE_PER_STR),
					RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_DAMAGE_PER_REBIRTH),
					RS_Balance_Skill(RS_SK_PALADIN_WA2_PHM_SUN_PER_LEVEL));
				RS_SkillCalculation_DrawLine(panel, "현재 피해 %.1f / 충전 %d/5",
					damage, RS_WA2_GetCharges(client));
				DrawPanelText(panel, "사거리 1500 / 최대 5회 충전");
			}
			else
			{
				DrawPanelText(panel, "태양의 검");
				DrawPanelText(panel, "레벨 10: 최대 체력 +10%");
				DrawPanelText(panel, "피닉스 빔 추가 피해: 태양의 검 레벨 X 10");
				DrawPanelText(panel, "레벨 20+: 흑백 상태에서 맵당 1회 구원 발동");
				DrawPanelText(panel, "구원 지속: 2.5 + (0.125 X (레벨-20))초");
				DrawPanelText(panel, "구원 회복: 최대 체력의 20% + (0.75% X (레벨-20))");
			}
		}
		case 4:
		{
			if (page == 0)
			{
				int level = AM2_LFLv[client];
				if (level > 40)
					level = 40;
				float damage = 50.0 + float(Intelligence[client])
					+ float(AM2_MALv[client]) * 5.0
					+ float(reincarnation[client]) * 5.0
					+ float(level) * 10.0;
				DrawPanelText(panel, "썬더 볼트");
				RS_SkillCalculation_DrawLine(panel, "피해: %.0f + 지능 + (%.0f X 앰플) + (%.0f X 환생) + (%.0f X 스킬 레벨)",
					RS_Balance_Skill(RS_SK_ARCHMAGE_AM2_TB_DAMAGE_BASE),
					RS_Balance_Skill(RS_SK_ARCHMAGE_AM2_TB_DAMAGE_PER_AMP),
					RS_Balance_Skill(RS_SK_ARCHMAGE_AM2_TB_DAMAGE_PER_REBIRTH),
					RS_Balance_Skill(RS_SK_ARCHMAGE_AM2_TB_DAMAGE_PER_LEVEL));
				RS_SkillCalculation_DrawLine(panel, "현재 타격당 피해: %.0f / 3회", damage);
				DrawPanelText(panel, "범위 900 / 특수 6명 / 일반 좀비 전부");
				DrawPanelText(panel, "ZOOM 준비 후 공격키=조준 위치, ZOOM 재입력=자신 주변");
			}
			else
			{
				DrawPanelText(panel, "매직 앰플리피케이션");
				DrawPanelText(panel, "흑월식·파이어볼 추가 피해: 앰플 레벨 X 10");
				DrawPanelText(panel, "썬더 볼트 추가 피해: 앰플 레벨 X 5");
				RS_SkillCalculation_DrawLine(panel, "현재 추가 피해: %d / 썬더 볼트 %d",
					AM2_MALv[client] * 10, AM2_MALv[client] * 5);
			}
		}
		case 5:
		{
			if (page == 0)
			{
				int chainTargets = RS_SwordMaster_GetMaxTargets(SM2_LSLv[client]) - 1;
				DrawPanelText(panel, "번개검");
				DrawPanelText(panel, "첫 피해: 스킬 레벨 X 1");
				DrawPanelText(panel, "연쇄 반경 120 / 다음 대상 피해 X 60%");
				DrawPanelText(panel, "특수 감염자 피해 75% / 탱크 피해 50%");
				RS_SkillCalculation_DrawLine(panel, "현재 추가 연쇄 대상: %d", chainTargets);
			}
			else if (page == 1)
			{
				DrawPanelText(panel, "소드마스터의 긍지");
				DrawPanelText(panel, "근접 피해 보너스: 레벨 X 1%");
				DrawPanelText(panel, "공격 간격 감소: 레벨 X 0.003초");
				DrawPanelText(panel, "레벨 30: 각성 효과 해금");
			}
            else
            {
                DrawPanelText(panel, "기력 시스템 정보");
                DrawPanelText(panel, "기력 1: 재생의 바람 - 5초간 체력 회복");
                DrawPanelText(panel, "기력 2: 무기 각성 - 7초간 근접 피해 강화");
                DrawPanelText(panel, "기력 3: 공격속도 +15%, 치명타 +25% (7초)");
                DrawPanelText(panel, "기력 4: 번개검 각성, 원거리 번개 발사 (40초)");
                DrawPanelText(panel, "기력 5: 탱크 3회 적중 시 감전 (재사용 6.5초)");
                DrawPanelText(panel, "3번째 감전: 피해 4배 / 4번째: 탱크 즉사 5%");
                
            }
		}
		case 6:
		{
			if (page == 0)
			{
				float damage = Calc_MA2_CB_Damage(client);
				DrawPanelText(panel, "확산탄");
				DrawPanelText(panel, "자탄 피해: 25 + (5 X 레벨) + (2 X 지능) + (10 X 환생)");
				DrawPanelText(panel, "폭심 배율 1.6 / 가장자리 배율 0.7");
				DrawPanelText(panel, "Lv.1 자탄 4, 6파동 / Lv.15 자탄 6, 8파동");
				DrawPanelText(panel, "Lv.15 잔열 0.8초, 0.4초마다 15%");
				DrawPanelText(panel, "Lv.30 자탄 8, 10파동 / 마지막 탄 배율 2.5");
				RS_SkillCalculation_DrawLine(panel, "현재 자탄 %.0f / 폭심 %.0f / 최대 합산 %.0f",
					damage, damage * RS_MA2_CB_CORE_MULTIPLIER,
					RS_MA2_CB_MaxTotalDamage(client, damage));
			}
			else if (page == 1)
			{
				DrawPanelText(panel, "고성능 각성탄");
				RS_SkillCalculation_DrawLine(panel, "작약 피해: %d + (%d X 레벨) + 지능",
					RS_Balance_SkillInt(RS_SK_MEISTER_MA2_HPW_DAMAGE_BASE),
					RS_Balance_SkillInt(RS_SK_MEISTER_MA2_HPW_DAMAGE_PER_LEVEL));
				RS_SkillCalculation_DrawLine(panel, "반경: %.0f + 레벨 (최대 %.0f), %.1f초마다",
					RS_Balance_Skill(RS_SK_MEISTER_MA2_HPW_RADIUS_BASE),
					RS_Balance_Skill(RS_SK_MEISTER_MA2_HPW_RADIUS_MAX),
					RS_Balance_Skill(RS_SK_MEISTER_MA2_HPW_CHARGE_INTERVAL));
				RS_SkillCalculation_DrawLine(panel, "현재 작약 피해 %d / 반경 %.0f",
					RS_MA2_ChargeDamage(client), RS_MA2_ChargeRadius(client));
				DrawPanelText(panel, "Lv.15 미만 소이탄, Lv.15 이상 폭발탄 1회");
			}
		}
		case 7:
		{
			if (page == 0)
			{
				float damage = Calc_BS2_GS_Damage(client);
				DrawPanelText(panel, "제네시스");
				DrawPanelText(panel, "광선 피해: ((25 X 레벨) + (10 X 앰플) + (10 X 환생)) X 지능 계수");
				DrawPanelText(panel, "지능 계수: 1 + (지능/5 X 1%)");
				RS_SkillCalculation_DrawLine(panel, "현재 광선당 피해: %.1f (최대 7광선)", damage);
				DrawPanelText(panel, "반경: 200 + (30 X 레벨)");
			}
			else
			{
				DrawPanelText(panel, "비숍 매직 앰플리피케이션");
				DrawPanelText(panel, "제네시스 추가 피해: 앰플 레벨 X 10");
				DrawPanelText(panel, "홀리심볼 추가 경험치: 앰플 레벨 X 1%");
				DrawPanelText(panel, "앰플 레벨 30: 축복 강화");
			}
		}
	}
}
