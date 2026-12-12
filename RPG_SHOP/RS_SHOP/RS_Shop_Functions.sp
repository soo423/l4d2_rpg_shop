AttachParticleV2(ent, String:particleType[], Float:time=10.0)
{
    new particle = CreateEntityByName("info_particle_system");
  
	
    if (IsValidEdict(particle))
    {
		new String:tName[128];
		new Float:pos[3];

		GetEntPropVector(ent, Prop_Send, "m_vecOrigin", pos);
		pos[2] += 60;
		TeleportEntity(particle, pos, NULL_VECTOR, NULL_VECTOR);

		Format(tName, sizeof(tName), "target%i", ent);
		DispatchKeyValue(ent, "targetname", tName);

		DispatchKeyValue(particle, "targetname", "tf2particle");
		DispatchKeyValue(particle, "effect_name", particleType);
		DispatchSpawn(particle);
		SetVariantString(tName);
		AcceptEntityInput(particle, "SetParent", particle, particle, 0);
		ActivateEntity(particle);
		AcceptEntityInput(particle, "start");

		RS_ScheduleDeleteParticle(particle, time);
    }
}

// 공통 파티클/엔티티 지연 삭제 (스킬별 CreateTimer(0.01, ...) 클론 대체)
stock void RS_ScheduleDeleteParticle(int entity, float delay = 0.01)
{
	if (entity > MaxClients && IsValidEntity(entity))
		CreateTimer(delay, DeleteParticle, EntIndexToEntRef(entity), TIMER_FLAG_NO_MAPCHANGE);
}

public Action:DeleteParticle(Handle:timer, any:ref)
{
	int particle = EntRefToEntIndex(ref);
    if (particle != INVALID_ENT_REFERENCE && IsValidEntity(particle))
    {
        new String:classname[128];
        GetEdictClassname(particle, classname, sizeof(classname));
        if (StrEqual(classname, "info_particle_system", false))
        {
            RemoveEdict(particle);
        }
    }
}


SetPlayerHealth(client)
{
	CheatCommand(client, "give", "health");
	
	if(GetClientTeam(client) == TEAM_SURVIVOR && !IsFakeClient(client) && Lv[client] > 0)
	{
		SetEntData(client, FindDataMapInfo(client, "m_iMaxHealth"), RPG_CalculateMaxHealth(client), 4, true);
		SetEntData(client, FindDataMapInfo(client, "m_iHealth"), RPG_CalculateMaxHealth(client), 4, true);
	}
}

CheatCommand(client, const String:command[], const String:arguments[]="", const String:arguments2[]="")
{
	if (!client) return;
	new admindata = GetUserFlagBits(client);
	SetUserFlagBits(client, ADMFLAG_ROOT);
	new flags = GetCommandFlags(command);
	SetCommandFlags(command, flags & ~FCVAR_CHEAT);
	FakeClientCommand(client, "%s %s %s", command, arguments, arguments2);
	SetCommandFlags(command, flags);
	SetUserFlagBits(client, admindata);
}