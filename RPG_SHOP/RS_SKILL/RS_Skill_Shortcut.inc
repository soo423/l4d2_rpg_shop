/*
 * RS_Skill_Shortcut.inc
 * SourceMod 1.12 / build 7249
 *
 * 기존 SetSkillCooldown(client, Cooltime, <Skill>CoolTime[client]) 값을
 * 그대로 재활용하는 스킬 단축키 관리 모듈.
 *
 * 중요:
 * - 이 파일에서는 SetSkillCooldown()을 호출하지 않습니다.
 * - 단축키 입력은 SkillConfirm만 변경합니다.
 * - 실제 스킬 발동부에서 기존 방식으로:
 *
 *   SetSkillCooldown(client, Cooltime, TC1_MACoolTime[client]);
 *
 *   를 호출해야 합니다.
 *
 * 따라서 단축키를 여러 번 눌러도 쿨타임이 새로 시작되지 않습니다.
 */

#if defined _RS_SKILL_SHORTCUT_REUSED_COOLDOWN_INCLUDED
	#endinput
#endif
#define _RS_SKILL_SHORTCUT_REUSED_COOLDOWN_INCLUDED

// 단축키 중복 실행 방지
// 같은 명령이 매우 짧은 시간 안에 두 번 전달될 경우에만 차단합니다.
// 6 -> 7처럼 서로 다른 단축키를 빠르게 누르는 것은 차단하지 않습니다.
new Float:g_fShortcutLastCommandTime[MAXPLAYERS+1];
new g_iShortcutLastCommand[MAXPLAYERS+1];
#define RS_SHORTCUT_DEBOUNCE 0.15

stock void RS_SkillShortcut_ResetClient(int client)
{
	if(client < 1 || client > MaxClients)
		return;

	g_fShortcutLastCommandTime[client] = 0.0;
	g_iShortcutLastCommand[client] = 0;
}

stock bool RS_ShortcutAcceptCommand(int client, int commandId)
{
	if(client < 1 || client > MaxClients || !IsClientInGame(client))
		return false;

	new Float:now = GetGameTime();
	if(g_iShortcutLastCommand[client] == commandId
		&& g_fShortcutLastCommandTime[client] > 0.0
		&& (now - g_fShortcutLastCommandTime[client]) < RS_SHORTCUT_DEBOUNCE)
	{
		return false;
	}

	g_iShortcutLastCommand[client] = commandId;
	g_fShortcutLastCommandTime[client] = now;
	return true;
}

// 단축키 등록: 6=1차 직업 스킬, 7=2차 직업 스킬(소드마스터 2차 예외 적용)
// 기존 메인 플러그인의 OnPluginStart()에서 RS_SkillShortcut_Init()을 호출합니다.
public void RS_SkillShortcut_Init()
{
    RegConsoleCmd("6", Skill_Choose_ShortcutJD1, "1차 직업 스킬");
    RegConsoleCmd("7", Skill_Choose_ShortcutJD2, "2차 직업 스킬");
}

public Action Skill_Choose_ShortcutJD1(int client, int args)
{
	if(!RS_ShortcutAcceptCommand(client, RS_SKILL_CONFIRM_AMMO))
        return Plugin_Handled;

	if (RS_ShortcutValidClient(client) && JD2[client] == 5)
		return Skill_Choose_ShortcutSM2(client, 0);

    Skill_Choose_ShortcutJD1Draw(client);
    return Plugin_Handled;
}

public Action Skill_Choose_ShortcutJD2(int client, int args)
{
	if(!RS_ShortcutAcceptCommand(client, RS_SKILL_CONFIRM_AMMO + 100))
        return Plugin_Handled;

	if (RS_ShortcutValidClient(client) && JD2[client] == 5)
	{
		SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
		RS_ShortcutPrintPassive(client, "번개검", SM2_LSLv[client], 30);
		RS_ShortcutPrintPassive(client, "소드마스터의 긍지", SM2_PDLv[client], 30);
		RS_Pride_PrintEnergyStatus(client);
		return Plugin_Handled;
	}

	Skill_Choose_ShortcutJD2Draw(client);
    return Plugin_Handled;
}


// ------------------------------------------------------------
// 소드마스터 2차 / 번개검 ON/OFF 토글
//
// 주의:
// - 번개검은 SkillConfirm으로 선택하는 스킬이 아니다.
// - SM2_LSActive 상태만 ON <-> OFF로 전환한다.
// - 실제 번개 피해/Beam 발동은 RS_SwordMaster.inc가 담당한다.
// - 소드마스터 2차의 6번 단축키에서 호출된다.
// ------------------------------------------------------------
public Action Skill_Choose_ShortcutSM2(int client, int args)
{
    // 번개검 전용 command ID를 사용한다.
    // 기존 JD1/JD2 단축키의 debounce 상태와 충돌하지 않는다.
    if (!RS_ShortcutAcceptCommand(client, 250))
        return Plugin_Handled;

    if (!RS_ShortcutValidClient(client))
        return Plugin_Handled;

    if (IsFakeClient(client))
        return Plugin_Handled;

    if (JD2[client] != 5)
    {
        PrintToChat(client, "\x04[RS]\x03 번개검은 소드마스터 2차 스킬입니다.");
        return Plugin_Handled;
    }

    if (SM2_LSLv[client] <= 0)
    {
        PrintToChat(client, "\x04[RS]\x03 번개검 스킬 레벨이 없습니다.");
        return Plugin_Handled;
    }

    // RS_SwordMaster.inc의 토글 함수.
    RS_SwordMaster_CommandToggle(client, 0);

    return Plugin_Handled;
}

// ------------------------------------------------------------
// 기존 SetSkillCooldown()이 저장한 종료 시각을 재활용
// ------------------------------------------------------------
stock float RS_ShortcutRemain(float cooldownEndTime)
{
	float remain = cooldownEndTime - GetGameTime();

	if(remain < 0.0)
		return 0.0;

	return remain;
}

stock bool RS_ShortcutOnCooldown(float cooldownEndTime)
{
	return RS_ShortcutRemain(cooldownEndTime) > 0.0;
}

stock void RS_ShortcutPrintCooldown(
	int client,
	const char[] skillName,
	float cooldownEndTime)
{
	float remain = RS_ShortcutRemain(cooldownEndTime);

	// 이미 사용해 재사용 대기 중이면 ZOOM 안내 없이 대기시간만 알린다.
	if(remain > 0.0)
	{
		PrintToChat(client,"\x04[RS] \x05%s\x03 재사용 대기시간: \x04%.0f\x03초",skillName,remain);
		return;
	}

	PrintToChat(client,"\x04[RS] \x05%s\x03을(를) 사용하려면 스킬 키(ZOOM)를 클릭하세요.",skillName);
	PrintToChat(client,"\x04[RS] \x03재사용 대기시간: \x04%.0f\x03초",remain);
}


stock bool RS_ShortcutValidClient(int client)
{
	return (client >= 1 && client <= MaxClients && IsClientInGame(client));
}

stock void RS_ShortcutWarn(int client, const char[] message)
{
	if(!RS_ShortcutValidClient(client))
		return;

	EmitSoundToClient(client, "buttons/blip2.wav");
	PrintToChat(client, "\x04[RS]\x03 %s", message);
}

stock void RS_ShortcutPrintPassive(int client, const char[] skillName, int level, int maxLevel)
{
	if(level <= 0)
		return;

	//PrintToChat(client, "\x04[RS]\x03 %s Lv.%d/%d은 패시브 스킬이며 자동 적용됩니다.",skillName, level, maxLevel);
}

stock void RS_ShortcutPrintPassiveOnly(int client)
{
	SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
	RS_ShortcutWarn(client, "패시브 스킬은 자동 적용되므로 단축키로 시전할 수 없습니다.");
}

// ------------------------------------------------------------
// 전술가 1차
// ------------------------------------------------------------
public void Skill_Choose_ShortcutJD1Draw(int client)
{
	if(!RS_ShortcutValidClient(client))
		return;

	if(JD[client] == 0)
	{
		SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
		RS_ShortcutWarn(client, "직업이 없어 사용할 스킬이 없습니다.");
		return;
	}

	// 전술가 1차
	if(JD[client] == 1)
	{
		RS_ShortcutPrintPassive(client, "전술 매그넘", TC1_TMLv[client], 30);
		if(TC1_MALv[client] <= 0)
		{
			SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
			RS_ShortcutWarn(client, "전술가 1차 액티브 스킬을 먼저 습득하세요.");
			return;
		}

		if (RS_Tactician_CanCraftSpecialAmmo(client)
			&& SkillConfirm[client] == RS_SKILL_CONFIRM_AMMO)
		{
			SkillConfirm[client] = RS_SKILL_CONFIRM_SPECIAL_AMMO;
			float specialRemain = RS_ShortcutRemain(TC1_SACoolTime[client]);
			if (specialRemain > 0.0)
				PrintToChat(client, "\x04[RS] \x05특수탄 제작\x03 재사용 대기시간: \x04%.0f\x03초", specialRemain);
			else
				PrintToChat(client, "\x04[RS] \x05특수탄 제작\x03을(를) 사용하려면 저격 키(ZOOM)를 클릭하세요.");
			return;
		}

		SkillConfirm[client] = RS_SKILL_CONFIRM_AMMO;

		float remain = RS_ShortcutRemain(TC1_MACoolTime[client]);

		if(remain > 0.0)
		{
			PrintToChat(client,"\x04[RS] \x05탄약 제작\x03 재사용 대기시간: \x04%.0f\x03초",remain);
		}
		else
		{
			PrintToChat(client,"\x04[RS] \x05탄약 제작\x03을(를) 사용하려면 저격 키(ZOOM)를 클릭하세요.");
		}

		return;
	}

	// 레인저 1차
	if(JD[client] == 2)
	{
		RS_ShortcutPrintPassive(client, "쓸만한 저격소총", RG1_PRLv[client], 30);
		RS_ShortcutPrintPassive(client, "무한 밀치기", RG1_ISLv[client], 10);
		RS_ShortcutPrintPassiveOnly(client);
		return;
	}

	if(JD[client] == 3)
	{
		RS_ShortcutPrintPassive(client, "화염 오로라", WA1_FALv[client], 30);
		if(WA1_BSLv[client] <= 0)
		{
			SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
			RS_ShortcutWarn(client, "팔라딘 1차 용맹한 기운(을)를 먼저 습득하세요.");
			return;
		}
		SkillConfirm[client] = RS_SKILL_CONFIRM_BIO_SHIELD;
		RS_ShortcutPrintCooldown(client, "용맹한 기운", WA1_BSCoolTime[client]);
		return;
	}

	// 아크메이지 1차
	if(JD[client] == 4)
	{
		Skill_Choose_ShortcutWizard(client);
		return;
	}

	if(JD[client] == 5)
	{
		RS_ShortcutPrintPassive(client, "치명적 속도", SM_GSLv[client], 30);
		RS_ShortcutPrintPassive(client, "피바라기", SM_LSLv[client], 30);
		RS_ShortcutPrintPassiveOnly(client);
		return;
	}

	if(JD[client] == 6)
	{
		RS_ShortcutPrintPassive(client, "할인", MA1_DCLv[client], 20);
		RS_ShortcutPrintPassive(client, "탄약 강화", MA1_PWLv[client], 40);
		if(MA1_PWLv[client] <= 0)
		{
			SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
			RS_ShortcutWarn(client, "마이스터 1차 탄약 강화를 먼저 습득하세요.");
			return;
		}
		if(MA1_PWLv[client] < 40)
		{
			SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
			RS_ShortcutWarn(client, "각성탄은 탄약 강화 40레벨에서 사용할 수 있습니다.");
			return;
		}
		SkillConfirm[client] = RS_SKILL_CONFIRM_AWAKENING_AMMO;
		RS_ShortcutPrintCooldown(client, "각성탄", MA1_PWCoolTime[client]);
		return;
	}

	// 비숍
	if(JD[client] == 7)
	{
		Skill_Choose_ShortcutPriest(client);
		return;
	}

	RS_ShortcutWarn(client, "현재 1차 직업군의 액티브 스킬은 구현 중입니다.");
}

public void Skill_Choose_ShortcutJD2Draw(int client)
{
	if(!RS_ShortcutValidClient(client))
		return;

	if(JD2[client] == 0)
	{
		SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
		RS_ShortcutWarn(client, "2차 직업이 없어 사용할 스킬이 없습니다.");
		return;
	}

	switch(JD2[client])
	{
		case 1:
		{
			bool hasF18 = (TC2_F18Lv[client] > 0);
			bool hasMachineGun = (TC2_SMLv[client] > 0);

			if(!hasF18 && !hasMachineGun)
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
				RS_ShortcutWarn(client, "전술가 2차 스킬을 먼저 습득하세요.");
				return;
			}

			if(hasF18 && hasMachineGun)
			{
				if(SkillConfirm[client] == RS_SKILL_CONFIRM_F18)
				{
					SkillConfirm[client] = RS_SKILL_CONFIRM_MACHINE_GUN;
					RS_ShortcutPrintCooldown(client, "감시 포탑", TC2_SMCoolTime[client]);
				}
				else
				{
					SkillConfirm[client] = RS_SKILL_CONFIRM_F18;
					RS_ShortcutPrintCooldown(client, "F-18 공습", TC2_F18CoolTime[client]);
				}
				return;
			}

			if(hasF18)
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_F18;
				RS_ShortcutPrintCooldown(client, "F-18 공습", TC2_F18CoolTime[client]);
				return;
			}

			SkillConfirm[client] = RS_SKILL_CONFIRM_MACHINE_GUN;
			RS_ShortcutPrintCooldown(client, "감시 포탑", TC2_SMCoolTime[client]);
		}
		case 2:
		{
			RS_ShortcutPrintPassive(client, "집중 공격", RG2_FCLv[client], 30);
			SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
			if(RG2_CRLv[client] >= RG2_CHARGESHOT_REQUIRED_LEVEL)
				PrintToChat(client, "\x04[RS]\x03 차지샷은 패시브 스킬입니다.");
			else if(RG2_CRLv[client] > 0)
				RS_ShortcutWarn(client, "차지샷은 30레벨부터 사용할 수 있습니다.");
			else
				RS_ShortcutWarn(client, "레인저 2차 스킬을 먼저 습득하세요.");
		}
		case 3:
		{
			RS_ShortcutPrintPassive(client, "태양의 검", WA2_DOELv[client], 40);
			if(WA2_PHMLv[client] <= 0)
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
				RS_ShortcutWarn(client, "팔라딘 2차 피닉스 빔을 먼저 습득하세요.");
				return;
			}

			if (SkillConfirm[client] == RS_SKILL_CONFIRM_PHOENIX_BEAM)
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
				PrintToChat(client, "\x04[RS]\x03 피닉스 빔을 비활성화했습니다.");
				EmitSoundToClient(client,"buttons/arena_switch_press_02.wav");
				return;
			}

			RS_WA2_InitializeClient(client);
			SkillConfirm[client] = RS_SKILL_CONFIRM_PHOENIX_BEAM;
			PrintToChat(client, "\x04[RS]\x03 피닉스 빔을 활성화했습니다. (충전 %d/5)", RS_WA2_GetCharges(client));
			PrintToChat(client, "\x04[RS]\x03 다음 충전까지 %.0f초", RS_ShortcutRemain(WA2_PHMCoolTime[client]));
			EmitSoundToClient(client,"buttons/arena_switch_press_01.wav");
		}
		case 4:
		{
			RS_ShortcutPrintPassive(client, "매직 앰플리피케이션", AM2_MALv[client], 30);
			if(AM2_LFLv[client] <= 0)
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
				RS_ShortcutWarn(client, "아크메이지 2차 썬더 볼트를 먼저 습득하세요.");
				return;
			}
			SkillConfirm[client] = RS_SKILL_CONFIRM_LIGHTNING_FIELD;
			AM2_TB_RefundOverflow(client);
			RS_ShortcutPrintCooldown(client, "썬더 볼트", AM2_LFCoolTime[client]);
		}
		case 5:
		{
			SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
			RS_ShortcutPrintPassive(client, "소드마스터의 긍지", SM2_PDLv[client], 30);
			if(SM2_LSLv[client] > 0)
			{
				PrintToChat(client, "\x04[RS]\x03 번개검은 패시브형 스킬이며 단축키 6으로 켜고 끌 수 있습니다.");
				RS_ShortcutPrintPassiveOnly(client);
			}
			else
				RS_ShortcutPrintPassiveOnly(client);
		}
		case 6:
		{
			if(MA2_HPWLv[client] > 0)
			{
				// PrintToChat(client, "\x04[RS]\x03 고성능 각성탄 Lv.%d/%d: 작약 피해 %d, 반경 %.0f",
				// 	MA2_HPWLv[client], 30, RS_MA2_ChargeDamage(client), RS_MA2_ChargeRadius(client));
			}
			SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
			RS_MA2_PrepareCluster(client);
		}
		case 7:
		{
			RS_ShortcutPrintPassive(client, "매직 앰플리피케이션", BS2_MALv[client], 30);
			if(BS2_GSLv[client] <= 0)
			{
				SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
				RS_ShortcutWarn(client, "비숍 2차 제네시스를 먼저 습득하세요.");
				return;
			}
			SkillConfirm[client] = RS_SKILL_CONFIRM_GENESIS;
			RS_ShortcutPrintCooldown(client, "제네시스", BS2_GSCoolTime[client]);
		}
		default:
		{
			SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
			RS_ShortcutWarn(client, "현재 직업군의 2차 스킬은 구현 중입니다.");
		}
	}
}

// ------------------------------------------------------------
// 아크메이지 1차 /6
//
// 흑월식 + 파이어볼 둘 다 보유:
//   1회 → 흑월식
//   2회 → 파이어볼
//   3회 → 흑월식
//
// 단, 현재 선택된 SkillConfirm을 기준으로 전환하므로
// 단축키를 눌러도 SetSkillCooldown()은 호출되지 않습니다.
// ------------------------------------------------------------
public void Skill_Choose_ShortcutWizard(int client)
{
	bool hasBlizzard = (AM1_BZLv[client] > 0);
	bool hasInferno = (AM1_INLv[client] > 0);

	if(!hasBlizzard && !hasInferno)
	{
		SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
		RS_ShortcutWarn(client, "아크메이지 1차 액티브 스킬을 먼저 습득하세요.");
		return;
	}

	// 둘 다 보유
	if(hasBlizzard && hasInferno)
	{
		if(SkillConfirm[client] == RS_SKILL_CONFIRM_BLIZZARD)
		{
			SkillConfirm[client] = RS_SKILL_CONFIRM_FIREBALL;

			RS_ShortcutPrintCooldown(client,"파이어볼",AM1_INCoolTime[client]);
		}
		else
		{
			SkillConfirm[client] = RS_SKILL_CONFIRM_BLIZZARD;

			RS_ShortcutPrintCooldown(client,"흑월식",AM1_BZCoolTime[client]);
		}

		return;
	}

	// 흑월식만 보유
	if(hasBlizzard)
	{
		SkillConfirm[client] = RS_SKILL_CONFIRM_BLIZZARD;

		RS_ShortcutPrintCooldown(client,"흑월식",AM1_BZCoolTime[client]);

		return;
	}

	// 파이어볼만 보유
	SkillConfirm[client] = RS_SKILL_CONFIRM_FIREBALL;

	RS_ShortcutPrintCooldown(client,"파이어볼",AM1_INCoolTime[client]);
}

// ------------------------------------------------------------
// 비숍 /6
//
// 홀리심볼 + 축복 둘 다 보유:
//   1회 → 홀리심볼
//   2회 → 축복
//   3회 → 홀리심볼
// ------------------------------------------------------------
public void Skill_Choose_ShortcutPriest(int client)
{
	bool hasHolySymbol = (BS1_HSLv[client] > 0);
	bool hasBlessing = (BS1_HLv[client] > 0);

	if(!hasHolySymbol && !hasBlessing)
	{
		SkillConfirm[client] = RS_SKILL_CONFIRM_NONE;
		RS_ShortcutWarn(client, "비숍 1차 액티브 스킬을 먼저 습득하세요.");
		return;
	}

	if(hasHolySymbol && hasBlessing)
	{
		if(SkillConfirm[client] == RS_SKILL_CONFIRM_HOLY_SYMBOL)
		{
			SkillConfirm[client] = RS_SKILL_CONFIRM_BLESSING;

			RS_ShortcutPrintCooldown(client,"축복",BS1_BCoolTime[client]);
		}
		else
		{
			SkillConfirm[client] = RS_SKILL_CONFIRM_HOLY_SYMBOL;

			RS_ShortcutPrintCooldown(client,"홀리심볼",BS1_HSCoolTime[client]);
		}

		return;
	}

	if(hasHolySymbol)
	{
		SkillConfirm[client] = RS_SKILL_CONFIRM_HOLY_SYMBOL;

		RS_ShortcutPrintCooldown(client,"홀리심볼",BS1_HSCoolTime[client]);

		return;
	}

	SkillConfirm[client] = RS_SKILL_CONFIRM_BLESSING;

	RS_ShortcutPrintCooldown(client,"축복",BS1_BCoolTime[client]);
}

// ------------------------------------------------------------
// 공통 스킬 선택 확인
// 실제 발동부에서 이 함수로 쿨타임을 확인할 수 있음.
// ------------------------------------------------------------
stock bool RS_ShortcutCanUse(int client, int skill)
{
	switch(skill)
	{
		case RS_SKILL_CONFIRM_AMMO:
		{
			return !RS_ShortcutOnCooldown(TC1_MACoolTime[client]);
		}

		case RS_SKILL_CONFIRM_SPECIAL_AMMO:
		{
			return !RS_ShortcutOnCooldown(TC1_SACoolTime[client]);
		}

		case RS_SKILL_CONFIRM_BLIZZARD:
		{
			return !RS_ShortcutOnCooldown(AM1_BZCoolTime[client]);
		}

		case RS_SKILL_CONFIRM_FIREBALL:
		{
			return !RS_ShortcutOnCooldown(AM1_INCoolTime[client]);
		}

		case RS_SKILL_CONFIRM_HOLY_SYMBOL:
		{
			return !RS_ShortcutOnCooldown(BS1_HSCoolTime[client]);
		}

		case RS_SKILL_CONFIRM_BLESSING:
		{
			return !RS_ShortcutOnCooldown(BS1_BCoolTime[client]);
		}
	}

	return true;
}

// ------------------------------------------------------------
// 공통 선택 스킬 쿨타임 메시지
// ------------------------------------------------------------
stock void RS_ShortcutPrintSelectedCooldown(int client)
{
	switch(SkillConfirm[client])
	{
		case RS_SKILL_CONFIRM_AMMO:
		{
			RS_ShortcutPrintCooldown(client,"탄약 제작",TC1_MACoolTime[client]);
		}

		case RS_SKILL_CONFIRM_SPECIAL_AMMO:
		{
			RS_ShortcutPrintCooldown(client,"특수탄 제작",TC1_SACoolTime[client]);
		}

		case RS_SKILL_CONFIRM_BLIZZARD:
		{
			RS_ShortcutPrintCooldown(client,"흑월식",AM1_BZCoolTime[client]);
		}

		case RS_SKILL_CONFIRM_FIREBALL:
		{
			RS_ShortcutPrintCooldown(client,"파이어볼",AM1_INCoolTime[client]);
		}

		case RS_SKILL_CONFIRM_HOLY_SYMBOL:
		{
			RS_ShortcutPrintCooldown(client,"홀리심볼",BS1_HSCoolTime[client]);
		}

		case RS_SKILL_CONFIRM_BLESSING:
		{
			RS_ShortcutPrintCooldown(client,"축복",BS1_BCoolTime[client]);
		}
	}
}
