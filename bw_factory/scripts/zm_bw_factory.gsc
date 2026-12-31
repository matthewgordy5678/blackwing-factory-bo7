// Blackwing Factory 0.9 - a script-only Zombies map by Blackwing for Black Ops 7 with Kronos.
// Runs on Paradox Junction (zm_sat_mantis) while this mod is on. Built with parts the game already has.
#using scripts\common\utility;
#using scripts\common\trace;
#using scripts\mp\zm\systems\zm_round_spawning;
#using scripts\common\values;
#using scripts\common\weapon;
#using scripts\mp\mp_agent;
#using scripts\mp\wallbuy;
#using scripts\mp\zm\zm_utility;
#using script_4c770a9a4ad7659c;
#using script_77dca3b46e01eb1e;
#using script_3f8889c16399185c;
#using script_2301d27669c5a079;
#using scripts\mp\common\perks\zombie\zombie_perks;
autoexec bw_gt_init()
{
    level thread bw_gt_main();
}

bw_gt_main()
{
    while (!isdefined(level.gamemodebundle))
    {
        waitframe();
    }
    wait 2;
    level.bw_gt_z = int("0");
    level.bw_gt_on = 1;
    // another map of the Blackwing menu was picked in the lobby: stay out of its way
    level.bw_gt_hp = strtok(getdvar(@"kronos_bo6_var", ""), ";");
    for (level.bw_gt_hi = level.bw_gt_z; level.bw_gt_hi < level.bw_gt_hp.size; level.bw_gt_hi++)
    {
        level.bw_gt_hk = strtok(level.bw_gt_hp[level.bw_gt_hi], "=");
        if (level.bw_gt_hk.size == 2 && level.bw_gt_hk[1] != "-" && (level.bw_gt_hk[level.bw_gt_z] == "bwmap" || level.bw_gt_hk[level.bw_gt_z] == "bwsr" || level.bw_gt_hk[level.bw_gt_z] == "bwkino" || level.bw_gt_hk[level.bw_gt_z] == "bwgiant" || level.bw_gt_hk[level.bw_gt_z] == "bworigins" || level.bw_gt_hk[level.bw_gt_z] == "bwown" || level.bw_gt_hk[level.bw_gt_z] == "bwrooms"))
        {
            level.bw_gt_on = level.bw_gt_z;
        }
    }
    // Kronos can leave mapname empty
    level.bw_gt_mn = getdvar(@"mapname", "");
    if (level.bw_gt_mn == "" && isdefined(level.script))
    {
        level.bw_gt_mn = level.script;
    }
    if (level.bw_gt_mn != "zm_sat_mantis" && getdvar(@"ui_mapname", "") != "zm_sat_mantis")
    {
        level.bw_gt_on = level.bw_gt_z;
    }
    if (!utility::iszm() || level.bw_gt_on < 1)
    {
        return;
    }
    while (!isdefined(level.players) || level.players.size < 1 || !isdefined(level.players[level.bw_gt_z]) || !isalive(level.players[level.bw_gt_z]))
    {
        wait 1;
    }
    level.bw_gt_p = level.players[level.bw_gt_z];
    level.bw_gt_made = [];
    level.bw_gt_mc = [];
    level.bw_gt_lt = [];
    level.bw_gt_open = [];
    level.bw_gt_open["S"] = 1;
    level.bw_gt_gn = [];
    level.bw_gt_pwr = level.bw_gt_z;
    level.bw_gt_miss = "";
    level.bw_gt_snapfail = level.bw_gt_z;
    level.bw_gt_rs = "";
    wait 3;
    // the host player's spawn point is the anchor: it is on the host navmesh in every BO7 map
    level.bw_gt_o = level.players[level.bw_gt_z].origin;
    bw_gt_build();
    level thread bw_gt_hold();
    level thread bw_gt_lights();
    setdvar(@"bw_giant_st", "on zm_sat_mantis at " + int(level.bw_gt_o[level.bw_gt_z]) + " " + int(level.bw_gt_o[1]) + " " + int(level.bw_gt_o[2]) + ", " + level.bw_gt_mc.size + " usables, navmesh misses " + level.bw_gt_snapfail + ", missing models: " + level.bw_gt_miss);
    iprintlnbold("BLACKWING FACTORY - hold USE at doors and machines");
}

// a navmesh point near anchor + (dx, dy): full offset first, then nearer the anchor -> level.bw_gt_q
bw_gt_spot(dx, dy)
{
    level.bw_gt_q = undefined;
    level.bw_gt_sc = strtok("1 0.7 0.45 0.25", " ");
    for (level.bw_gt_si = level.bw_gt_z; level.bw_gt_si < level.bw_gt_sc.size && !isdefined(level.bw_gt_q); level.bw_gt_si++)
    {
        level.bw_gt_sr = level.bw_gt_o + (dx * float(level.bw_gt_sc[level.bw_gt_si]), dy * float(level.bw_gt_sc[level.bw_gt_si]), level.bw_gt_z);
        level.bw_gt_sg = getclosestpointonnavmesh(level.bw_gt_sr);
        if (isdefined(level.bw_gt_sg) && distance(level.bw_gt_sg, level.bw_gt_sr) < 64)
        {
            level.bw_gt_q = level.bw_gt_sg;
        }
    }
    if (!isdefined(level.bw_gt_q))
    {
        level.bw_gt_q = level.bw_gt_o + (dx * 0.1, dy * 0.1, level.bw_gt_z);
        level.bw_gt_snapfail++;
    }
}
// centre-pivoted, width along local y, so ONE substitute fills the whole 104 opening from leaf 0 and leaf 1 is hidden.
// table: name, uniform scale (104 / width), yaw add, shift along leaf 0's +x to the opening centre, lateral shift.
// roller y +-74.5 z -0.2..123.9. UNTESTED in game: the sign of the yaw/lateral shift may need flipping.
bw_gt_leaf(e, i)
{
    if (modelexists("door_wood_ornate_large_exterior_01_mp_wear"))
    {
        e setmodel("door_wood_ornate_large_exterior_01_mp_wear");
        return;
    }
    if (!isdefined(level.bw_gt_sn))
    {
        // substitute table (append-built): name, scale, yaw add, shift along leaf 0's forward, lateral shift
        level.bw_gt_sn = [];
        level.bw_gt_ss = [];
        level.bw_gt_sy = [];
        level.bw_gt_sf = [];
        level.bw_gt_sl = [];
        level.bw_gt_sn[level.bw_gt_sn.size] = "t10_zm_door_metal_gate_01";
        level.bw_gt_ss[level.bw_gt_ss.size] = 0.95;
        level.bw_gt_sy[level.bw_gt_sy.size] = level.bw_gt_z - 90;
        level.bw_gt_sf[level.bw_gt_sf.size] = 52;
        level.bw_gt_sl[level.bw_gt_sl.size] = level.bw_gt_z;
        level.bw_gt_sn[level.bw_gt_sn.size] = "sat_construction_door_farm_barn_door_01";
        level.bw_gt_ss[level.bw_gt_ss.size] = 0.479;
        level.bw_gt_sy[level.bw_gt_sy.size] = level.bw_gt_z - 90;
        level.bw_gt_sf[level.bw_gt_sf.size] = 52;
        level.bw_gt_sl[level.bw_gt_sl.size] = 3.2;
        level.bw_gt_sn[level.bw_gt_sn.size] = "door_metal_roller_01_closed_large_03";
        level.bw_gt_ss[level.bw_gt_ss.size] = 0.698;
        level.bw_gt_sy[level.bw_gt_sy.size] = level.bw_gt_z - 90;
        level.bw_gt_sf[level.bw_gt_sf.size] = 52;
        level.bw_gt_sl[level.bw_gt_sl.size] = level.bw_gt_z;
    }
    for (level.bw_gt_si = level.bw_gt_z; level.bw_gt_si < level.bw_gt_sn.size; level.bw_gt_si++)
    {
        if (!modelexists(level.bw_gt_sn[level.bw_gt_si]))
        {
            continue;
        }
        if (i != level.bw_gt_z)
        {
            e setmodel("tag_origin");
            return;
        }
        level.bw_gt_sv = anglestoforward(e.angles);
        level.bw_gt_sr = anglestoright(e.angles);
        e.origin = e.origin + level.bw_gt_sv * level.bw_gt_sf[level.bw_gt_si] + level.bw_gt_sr * level.bw_gt_sl[level.bw_gt_si];
        e.angles = e.angles + (level.bw_gt_z, level.bw_gt_sy[level.bw_gt_si], level.bw_gt_z);
        e setmodel(level.bw_gt_sn[level.bw_gt_si]);
        e setscale(level.bw_gt_ss[level.bw_gt_si]);
        // evidence lands in the bw_giant_st dvar via bw_gt_miss
        level.bw_gt_miss = level.bw_gt_miss + "door->" + level.bw_gt_sn[level.bw_gt_si] + " ";
        return;
    }
    bw_gt_setmodel(e, "door_wood_ornate_large_exterior_01_mp_wear");
}

bw_gt_setmodel(e, model)
{
    if (model != "" && modelexists(model))
    {
        e setmodel(model);
        return;
    }
    e setmodel("tag_origin");
    if (model != "")
    {
        level.bw_gt_miss = level.bw_gt_miss + model + " ";
    }
}

// one usable thing: machine, pad, generator, dig spot ... (kind decides what USE does)
bw_gt_mach(model, dx, dy, yaw, kind, cost, pk, name, zone, block)
{
    bw_gt_spot(dx, dy);
    level.bw_gt_e = spawn("script_model", level.bw_gt_q);
    level.bw_gt_e dontinterpolate();
    level.bw_gt_e.angles = (level.bw_gt_z, yaw, level.bw_gt_z);
    bw_gt_setmodel(level.bw_gt_e, model);
    level.bw_gt_e solid();
    level.bw_gt_e.bw_gt_kind = kind;
    level.bw_gt_e.bw_gt_cost = cost;
    level.bw_gt_e.bw_gt_pk = pk;
    level.bw_gt_e.bw_gt_md = model;
    level.bw_gt_e.bw_gt_nm = name;
    level.bw_gt_e.bw_gt_zn = zone;
    level.bw_gt_e.bw_gt_cd = level.bw_gt_z;
    level.bw_gt_made[level.bw_gt_made.size] = level.bw_gt_e;
    level.bw_gt_mc[level.bw_gt_mc.size] = level.bw_gt_e;
    level.bw_gt_lt[level.bw_gt_lt.size] = level.bw_gt_q;
    bw_gt_skin(level.bw_gt_e);
    if (block > level.bw_gt_z)
    {
        level.bw_gt_e.bw_gt_no = createnavobstaclebybounds(level.bw_gt_q + (level.bw_gt_z, level.bw_gt_z, 40), (24, 24, 40), (level.bw_gt_z, yaw, level.bw_gt_z));
    }
    waitframe();
}

// Kino's skinning: perks via the perk's own scriptable / a machine of the map; Pack-a-Punch falls back to the map's own model
bw_gt_skin(e)
{
    level.bw_gt_s1 = undefined;
    if (e.bw_gt_kind == "nperk")
    {
        bw_gt_perkskin(e);
    }
    else if (e.bw_gt_kind == "pap" && !modelexists(e.bw_gt_md) && isdefined(level.var_db52bcfd04d45a7a) && level.var_db52bcfd04d45a7a.size > level.bw_gt_z && isdefined(level.var_db52bcfd04d45a7a[level.bw_gt_z].var_b3c2c35b436aed93))
    {
        e setmodel(level.var_db52bcfd04d45a7a[level.bw_gt_z].var_b3c2c35b436aed93);
    }
    if (isdefined(level.bw_gt_s1))
    {
        e setmodel("tag_origin");
        e.bw_gt_sc = level.bw_gt_s1;
        level.bw_gt_made[level.bw_gt_made.size] = level.bw_gt_s1;
        if (e.bw_gt_pk == "specialty_quickrevive")
        {
            bw_gt_lit(e);
        }
    }
}

bw_gt_perkskin(e)
{
    if (isdefined(level._custom_perks) && isdefined(level._custom_perks[e.bw_gt_pk]) && isdefined(level._custom_perks[e.bw_gt_pk].str_scriptable))
    {
        level.bw_gt_s1 = spawnscriptable(level._custom_perks[e.bw_gt_pk].str_scriptable, e.origin, e.angles);
    }
    if (!isdefined(level.bw_gt_s1) && isdefined(level.a_s_perk_machines))
    {
        for (level.bw_gt_k3 = level.bw_gt_z; level.bw_gt_k3 < level.a_s_perk_machines.size && !isdefined(level.bw_gt_s1); level.bw_gt_k3++)
        {
            level.bw_gt_s3 = level.a_s_perk_machines[level.bw_gt_k3];
            if (isdefined(level.bw_gt_s3) && isdefined(level.bw_gt_s3.var_94650194e2160349) && level.bw_gt_s3.var_94650194e2160349 == e.bw_gt_pk && isdefined(level.bw_gt_s3.mdl_perk_machine))
            {
                if (isent(level.bw_gt_s3.mdl_perk_machine))
                {
                    e setmodel(level.bw_gt_s3.mdl_perk_machine.model);
                    return;
                }
                if (isdefined(level.bw_gt_s3.mdl_perk_machine.scriptablename))
                {
                    level.bw_gt_s1 = spawnscriptable(level.bw_gt_s3.mdl_perk_machine.scriptablename, e.origin, e.angles);
                }
            }
        }
    }
    if (!isdefined(level.bw_gt_s1))
    {
        level.bw_gt_s1 = spawnscriptable(e.bw_gt_md, e.origin, e.angles);
    }
}

bw_gt_lit(e)
{
    if (isdefined(e.bw_gt_sc) && e.bw_gt_sc getscriptablehaspart("base") && e.bw_gt_sc getscriptableparthasstate("base", "power_on"))
    {
        e.bw_gt_sc setscriptablepartstate("base", "power_on");
    }
}

// a buyable gate in front of zone `zone`: two door leaves + a nav obstacle. plane 1 = the gate runs along x, else along y.
// NOTE: it unlocks the zone's machines; it does not seal host-map geometry.
bw_gt_gate(name, cost, plane, dx, dy, zone)
{
    bw_gt_spot(dx, dy);
    level.bw_gt_ax = plane;
    level.bw_gt_ay = 1 - plane;
    level.bw_gt_g = spawn("script_model", level.bw_gt_q);
    level.bw_gt_g setmodel("tag_origin");
    level.bw_gt_g.bw_gt_pc = [];
    level.bw_gt_g.bw_gt_kind = "gate";
    level.bw_gt_g.bw_gt_cost = cost;
    level.bw_gt_g.bw_gt_nm = name;
    level.bw_gt_g.bw_gt_zn = "S";
    level.bw_gt_g.bw_gt_to = zone;
    level.bw_gt_g.bw_gt_cd = level.bw_gt_z;
    level.bw_gt_gn[zone] = name;
    level.bw_gt_made[level.bw_gt_made.size] = level.bw_gt_g;
    for (level.bw_gt_i = level.bw_gt_z; level.bw_gt_i < 2; level.bw_gt_i++)
    {
        // Kino's leaf layout for a 104 wide door: every second leaf turned round, so the handles meet
        level.bw_gt_tw = level.bw_gt_i % 2;
        level.bw_gt_off = (level.bw_gt_i - 0.5) * 52 - 26 + 52 * level.bw_gt_tw;
        level.bw_gt_e = spawn("script_model", level.bw_gt_g.origin + (level.bw_gt_off * level.bw_gt_ax + level.bw_gt_tw * level.bw_gt_ay, level.bw_gt_off * level.bw_gt_ay + level.bw_gt_tw * level.bw_gt_ax, level.bw_gt_z));
        level.bw_gt_e dontinterpolate();
        level.bw_gt_e.angles = (level.bw_gt_z, 90 * level.bw_gt_ay + 180 * level.bw_gt_tw, level.bw_gt_z);
        bw_gt_leaf(level.bw_gt_e, level.bw_gt_i);
        level.bw_gt_e solid();
        level.bw_gt_g.bw_gt_pc[level.bw_gt_g.bw_gt_pc.size] = level.bw_gt_e;
        level.bw_gt_made[level.bw_gt_made.size] = level.bw_gt_e;
        waitframe();
    }
    level.bw_gt_g.bw_gt_no = createnavobstaclebybounds(level.bw_gt_g.origin + (level.bw_gt_z, level.bw_gt_z, 50), (16 + level.bw_gt_ax * 36, 16 + level.bw_gt_ay * 36, 55), (level.bw_gt_z, level.bw_gt_z, level.bw_gt_z));
    level.bw_gt_mc[level.bw_gt_mc.size] = level.bw_gt_g;
    level.bw_gt_lt[level.bw_gt_lt.size] = level.bw_gt_q;
}

bw_gt_opengate(d)
{
    d.bw_gt_kind = "open";
    if (isdefined(d.bw_gt_no))
    {
        destroynavobstacle(d.bw_gt_no);
        d.bw_gt_no = undefined;
    }
    for (level.bw_gt_i = level.bw_gt_z; level.bw_gt_i < d.bw_gt_pc.size; level.bw_gt_i++)
    {
        if (isdefined(d.bw_gt_pc[level.bw_gt_i]))
        {
            d.bw_gt_pc[level.bw_gt_i] delete();
        }
    }
    level.bw_gt_open[d.bw_gt_to] = 1;
    level.bw_gt_rs = d.bw_gt_nm + " open";
}

bw_gt_light(q)
{
    playfx(level.bw_gt_lf, q + (level.bw_gt_z, level.bw_gt_z, 100), undefined, undefined, undefined, undefined, 1);
    waitframe();
}

bw_gt_lights()
{
    level.bw_gt_lf = loadfxasset("vfx_t10_gameplay_zm_field_trap_light_yellow");
    while (isdefined(level.bw_gt_lf))
    {
        for (level.bw_gt_li = level.bw_gt_z; level.bw_gt_li < level.bw_gt_lt.size; level.bw_gt_li++)
        {
            bw_gt_light(level.bw_gt_lt[level.bw_gt_li]);
        }
        wait 6;
    }
}

bw_gt_cash()
{
    level.bw_gt_ess = level.bw_gt_p namespace_c40c7bec6c50de09::function_8f0a9502ff7321a();
    if (!isdefined(level.bw_gt_ess))
    {
        level.bw_gt_ess = level.bw_gt_z;
    }
}

bw_gt_money(n)
{
    self namespace_c40c7bec6c50de09::function_40dc4b206b63ac2e(n);
    wait 0.2;
}

// level.bw_gt_p pays m.bw_gt_cost -> 1 when paid
bw_gt_pay(m)
{
    bw_gt_cash();
    if (level.bw_gt_ess < m.bw_gt_cost)
    {
        level.bw_gt_rs = "You need " + m.bw_gt_cost + " essence";
        return level.bw_gt_z;
    }
    if (m.bw_gt_cost > level.bw_gt_z)
    {
        level.bw_gt_p bw_gt_money(level.bw_gt_ess - m.bw_gt_cost);
    }
    return 1;
}

bw_gt_hintline(m)
{
    level.bw_gt_hs = "Hold USE: " + m.bw_gt_nm;
    if (m.bw_gt_cost > level.bw_gt_z)
    {
        level.bw_gt_hs = level.bw_gt_hs + " [" + m.bw_gt_cost + "]";
    }
    if (!isdefined(level.bw_gt_open[m.bw_gt_zn]))
    {
        level.bw_gt_hs = m.bw_gt_nm + ": open the " + level.bw_gt_gn[m.bw_gt_zn] + " first";
        return;
    }
    bw_gt_hint(m);
}

// every player: hint when near, hold the use key to buy. One buy after the other (Kino's bw_kib_hold)
bw_gt_hold()
{
    while (true)
    {
        wait 0.1;
        for (level.bw_gt_pi = level.bw_gt_z; level.bw_gt_pi < level.players.size; level.bw_gt_pi++)
        {
            level.bw_gt_pl = level.players[level.bw_gt_pi];
            if (!isdefined(level.bw_gt_pl) || !isalive(level.bw_gt_pl))
            {
                continue;
            }
            if (!isdefined(level.bw_gt_pl.bw_gt_ht))
            {
                level.bw_gt_pl.bw_gt_ht = level.bw_gt_z;
                level.bw_gt_pl.bw_gt_hh = level.bw_gt_z;
            }
            level.bw_gt_hm = undefined;
            level.bw_gt_hd = 90;
            for (level.bw_gt_hi = level.bw_gt_z; level.bw_gt_hi < level.bw_gt_mc.size; level.bw_gt_hi++)
            {
                level.bw_gt_he = level.bw_gt_mc[level.bw_gt_hi];
                if (isdefined(level.bw_gt_he) && level.bw_gt_he.bw_gt_kind != "open" && distance(level.bw_gt_he.origin, level.bw_gt_pl.origin) < level.bw_gt_hd)
                {
                    level.bw_gt_hm = level.bw_gt_he;
                    level.bw_gt_hd = distance(level.bw_gt_he.origin, level.bw_gt_pl.origin);
                }
            }
            if (!isdefined(level.bw_gt_hm))
            {
                level.bw_gt_pl.bw_gt_hh = level.bw_gt_z;
                level.bw_gt_pl.bw_gt_hl = undefined;
                continue;
            }
            if (!isdefined(level.bw_gt_pl.bw_gt_hl) || level.bw_gt_pl.bw_gt_hl != level.bw_gt_hm || gettime() - level.bw_gt_pl.bw_gt_ht > 6000)
            {
                level.bw_gt_pl.bw_gt_hl = level.bw_gt_hm;
                level.bw_gt_pl.bw_gt_ht = gettime();
                bw_gt_hintline(level.bw_gt_hm);
                level.bw_gt_pl iprintlnbold(level.bw_gt_hs);
            }
            if (!level.bw_gt_pl usebuttonpressed())
            {
                level.bw_gt_pl.bw_gt_hh = level.bw_gt_z;
                continue;
            }
            level.bw_gt_pl.bw_gt_hh++;
            if (level.bw_gt_pl.bw_gt_hh == 4)
            {
                level.bw_gt_p = level.bw_gt_pl;
                level.bw_gt_rs = "";
                if (!isdefined(level.bw_gt_open[level.bw_gt_hm.bw_gt_zn]))
                {
                    level.bw_gt_rs = "Open the " + level.bw_gt_gn[level.bw_gt_hm.bw_gt_zn] + " first";
                }
                else if (level.bw_gt_hm.bw_gt_kind == "gate")
                {
                    if (bw_gt_pay(level.bw_gt_hm) > level.bw_gt_z)
                    {
                        bw_gt_opengate(level.bw_gt_hm);
                    }
                }
                else
                {
                    bw_gt_use(level.bw_gt_hm);
                }
                if (level.bw_gt_rs != "")
                {
                    level.bw_gt_p iprintlnbold(level.bw_gt_rs);
                }
            }
        }
    }
}

bw_gt_givegun(wn)
{
    level.bw_gt_wn = wn;
    if (!weaponexists(level.bw_gt_wn))
    {
        level.bw_gt_wn = level.bw_gt_wn + "_mp";
    }
    level.bw_gt_wb = undefined;
    level thread bw_gt_build_w();
    wait 0.5;
    if (!isdefined(level.bw_gt_wb) || isnullweapon(level.bw_gt_wb))
    {
        level.bw_gt_rs = level.bw_gt_rs + "could not build " + level.bw_gt_wn;
        return;
    }
    level.bw_gt_p giveweapon(level.bw_gt_wb);
    level.bw_gt_p switchtoweaponimmediate(level.bw_gt_wb);
    level.bw_gt_p givemaxammo(level.bw_gt_wb);
    wait 2;
    level.bw_gt_rs = level.bw_gt_rs + "in the hand " + getcompleteweaponname(level.bw_gt_p getcurrentweapon());
}

bw_gt_build_w()
{
    level.bw_gt_wb = weapon::buildweapon(level.bw_gt_wn, getweapondefaultattachments(level.bw_gt_wn));
}

bw_gt_usebox()
{
    level.bw_gt_bl = strtok("sat_ar_eagle sat_ar_condor sat_sm_otter sat_sh_husky sat_lm_typhon sat_sn_caspian sat_ww_raygun", " ");
    level.bw_gt_rs = "Mystery Box: ";
    bw_gt_givegun(level.bw_gt_bl[randomint(level.bw_gt_bl.size)]);
}

bw_gt_papcall()
{
    level.bw_gt_pn2 = level.bw_gt_p utility::callsharedfunc(#"pack_a_punch", #"pap_weapon", level.bw_gt_pg, level.bw_gt_pv + 1, level.bw_gt_z, undefined, undefined, level.bw_gt_z, level.bw_gt_z, level.bw_gt_pv + 1);
}

bw_gt_usepap()
{
    level.bw_gt_pg = level.bw_gt_p getcurrentweapon();
    level.bw_gt_pv = level.bw_gt_p utility::callsharedfunc(#"pack_a_punch", #"get_pap_level", level.bw_gt_pg);
    if (!isdefined(level.bw_gt_pv) || level.bw_gt_pv < level.bw_gt_z)
    {
        level.bw_gt_pv = level.bw_gt_z;
    }
    level.bw_gt_pn2 = undefined;
    level thread bw_gt_papcall();
    wait 1;
    if (!isdefined(level.bw_gt_pn2) || isnullweapon(level.bw_gt_pn2))
    {
        level.bw_gt_rs = "Pack-a-Punch gave nothing, level was " + level.bw_gt_pv;
        return;
    }
    level.bw_gt_p switchtoweaponimmediate(level.bw_gt_pn2);
    level.bw_gt_p givemaxammo(level.bw_gt_pn2);
    wait 2;
    level.bw_gt_rs = "Pack-a-Punch level " + level.bw_gt_pv + " to " + level.bw_gt_p utility::callsharedfunc(#"pack_a_punch", #"get_pap_level", level.bw_gt_p getcurrentweapon());
}

bw_gt_giveperk(m)
{
    if (istrue(level.bw_gt_p zombie_perks::has_perk(m.bw_gt_pk)))
    {
        level.bw_gt_rs = "You have it already";
        return;
    }
    if (bw_gt_pay(m) < 1)
    {
        return;
    }
    level.bw_gt_p thread zombie_perks::give_perk(m.bw_gt_pk, 1, level.bw_gt_z);
    wait 2;
    level.bw_gt_rs = m.bw_gt_nm;
}

// power on: light the perk scriptables (Kino's bw_kib_power)
bw_gt_lightperks()
{
    for (level.bw_gt_i = level.bw_gt_z; level.bw_gt_i < level.bw_gt_mc.size; level.bw_gt_i++)
    {
        if (isdefined(level.bw_gt_mc[level.bw_gt_i]) && level.bw_gt_mc[level.bw_gt_i].bw_gt_kind == "nperk" && bw_gt_powered(level.bw_gt_mc[level.bw_gt_i]) > level.bw_gt_z)
        {
            bw_gt_lit(level.bw_gt_mc[level.bw_gt_i]);
        }
    }
}

// ---------------------------------------------------------------- The Giant flavour
// Start zone S: Quick Revive, Mystery Box, Mainframe, Pack-a-Punch. Lab Door (750) -> zone L: power, Juggernog, Teleporter A.
// Furnace Door (1000) -> zone F: Speed Cola, Teleporter B. Like the Giant: power on, then link each teleporter to the
// Mainframe (USE at the pad, then USE at the Mainframe within 30 s). Both linked = Pack-a-Punch on, and a linked pad
// sends you to the Mainframe for 1500 (60 s cooldown). Zombies and rounds stay BO7's own.
bw_gt_build()
{
    level.bw_gt_nl = level.bw_gt_z;
    level.bw_gt_lk = undefined;
    bw_gt_spot(level.bw_gt_z, level.bw_gt_z - 110);
    level.bw_gt_dest = level.bw_gt_q;
    bw_gt_gate("Lab Door", 750, level.bw_gt_z, 300, level.bw_gt_z, "L");
    bw_gt_gate("Furnace Door", 1000, level.bw_gt_z, level.bw_gt_z - 300, level.bw_gt_z, "F");
    bw_gt_mach("t10_zm_machine_quick_revive", level.bw_gt_z - 170, 140, 270, "nperk", 500, "specialty_quickrevive", "Quick Revive", "S", 1);
    bw_gt_mach("sat_zm_mystery_box", 170, 140, 270, "box", 950, "", "Mystery Box", "S", 1);
    bw_gt_mach("sat_zm_player_teleport_station_fxanim", level.bw_gt_z, level.bw_gt_z - 200, 90, "main", level.bw_gt_z, "", "Mainframe", "S", level.bw_gt_z);
    level.bw_gt_mf = level.bw_gt_e;
    bw_gt_mach("t10_zm_pap_fxanim", 150, level.bw_gt_z - 210, 90, "pap", 5000, "", "Pack-a-Punch", "S", 1);
    bw_gt_mach("t10_zm_power_switch", 520, 130, 180, "npower", level.bw_gt_z, "", "Power", "L", 1);
    bw_gt_mach("t10_zm_machine_juggernog", 520, level.bw_gt_z - 130, 180, "nperk", 2500, "specialty_juggernog", "Juggernog", "L", 1);
    bw_gt_mach("sat_zm_player_teleport_station_fxanim", 620, level.bw_gt_z, 180, "tele", 1500, "", "Teleporter A", "L", level.bw_gt_z);
    bw_gt_mach("t10_zm_machine_speed_cola", level.bw_gt_z - 520, 130, level.bw_gt_z, "nperk", 3000, "specialty_speedcola", "Speed Cola", "F", 1);
    bw_gt_mach("sat_zm_player_teleport_station_fxanim", level.bw_gt_z - 620, level.bw_gt_z, level.bw_gt_z, "tele", 1500, "", "Teleporter B", "F", level.bw_gt_z);
}

// 1 = this machine has its power
bw_gt_powered(m)
{
    if (m.bw_gt_kind == "nperk" && m.bw_gt_pk == "specialty_quickrevive")
    {
        return 1;
    }
    if (m.bw_gt_kind == "nperk" || m.bw_gt_kind == "pap" || m.bw_gt_kind == "tele" || m.bw_gt_kind == "main")
    {
        return level.bw_gt_pwr;
    }
    return 1;
}

bw_gt_hint(m)
{
    if (bw_gt_powered(m) < 1)
    {
        level.bw_gt_hs = m.bw_gt_nm + ": the power is off";
    }
    else if (m.bw_gt_kind == "pap" && level.bw_gt_nl < 2)
    {
        level.bw_gt_hs = "Pack-a-Punch: link both teleporters to the Mainframe (" + level.bw_gt_nl + "/2)";
    }
    else if (m.bw_gt_kind == "tele" && !isdefined(m.bw_gt_ln))
    {
        level.bw_gt_hs = "Hold USE: link " + m.bw_gt_nm + " to the Mainframe";
    }
    else if (m.bw_gt_kind == "main")
    {
        level.bw_gt_hs = "Mainframe: " + level.bw_gt_nl + "/2 teleporters linked";
        if (isdefined(level.bw_gt_lk))
        {
            level.bw_gt_hs = "Hold USE: finish the link of " + level.bw_gt_lk.bw_gt_nm;
        }
    }
}

bw_gt_use(m)
{
    if (m.bw_gt_kind == "open")
    {
        return;
    }
    if (bw_gt_powered(m) < 1)
    {
        level.bw_gt_rs = "The power is off";
        return;
    }
    if (m.bw_gt_kind == "npower")
    {
        if (level.bw_gt_pwr < 1)
        {
            level.bw_gt_pwr = 1;
            bw_gt_lightperks();
            iprintlnbold("The power is on: link the teleporters to the Mainframe");
        }
        return;
    }
    if (m.bw_gt_kind == "nperk")
    {
        bw_gt_giveperk(m);
        return;
    }
    if (m.bw_gt_kind == "box")
    {
        if (bw_gt_pay(m) > level.bw_gt_z)
        {
            bw_gt_usebox();
        }
        return;
    }
    if (m.bw_gt_kind == "pap")
    {
        if (level.bw_gt_nl < 2)
        {
            level.bw_gt_rs = "Link both teleporters to the Mainframe first";
            return;
        }
        if (bw_gt_pay(m) > level.bw_gt_z)
        {
            bw_gt_usepap();
        }
        return;
    }
    if (m.bw_gt_kind == "main")
    {
        bw_gt_mainframe();
        return;
    }
    // a teleporter pad
    if (!isdefined(m.bw_gt_ln))
    {
        level.bw_gt_lk = m;
        level.bw_gt_lkt = gettime();
        level.bw_gt_rs = "Linking " + m.bw_gt_nm + ": reach the Mainframe in 30 s";
        return;
    }
    if (m.bw_gt_cd > gettime())
    {
        level.bw_gt_rs = "The teleporter cools down";
        return;
    }
    if (bw_gt_pay(m) > level.bw_gt_z)
    {
        m.bw_gt_cd = gettime() + 60000;
        level thread bw_gt_tele(level.bw_gt_p);
        level.bw_gt_rs = m.bw_gt_nm + ": to the Mainframe";
    }
}

bw_gt_mainframe()
{
    if (!isdefined(level.bw_gt_lk))
    {
        level.bw_gt_rs = "Mainframe: " + level.bw_gt_nl + "/2 teleporters linked";
        return;
    }
    if (gettime() - level.bw_gt_lkt > 30000)
    {
        level.bw_gt_rs = "Link of " + level.bw_gt_lk.bw_gt_nm + " timed out: start again at the pad";
        level.bw_gt_lk = undefined;
        return;
    }
    if (!isdefined(level.bw_gt_lk.bw_gt_ln))
    {
        level.bw_gt_lk.bw_gt_ln = 1;
        level.bw_gt_nl++;
    }
    level.bw_gt_rs = level.bw_gt_lk.bw_gt_nm + " linked (" + level.bw_gt_nl + "/2)";
    level.bw_gt_lk = undefined;
    if (level.bw_gt_nl >= 2)
    {
        iprintlnbold("Both teleporters linked: Pack-a-Punch is on");
    }
}

bw_gt_tele(pl)
{
    wait 1;
    if (isdefined(pl) && isalive(pl))
    {
        pl setorigin(level.bw_gt_dest);
    }
}
