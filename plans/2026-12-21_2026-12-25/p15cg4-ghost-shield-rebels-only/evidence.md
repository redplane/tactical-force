# P15cg.4 evidence (test build, TF_EXPECT_KIND=test, scratch TF_LOADOUT_DIR with profile: ballistic shield, HK USP, M61 x1, Kevlar)

Screenshot of run A (SF human after spawn: HK USP in hand, armour 100) kept local, not committed (1.6 MB).

## run cg4a
    ================================================================================
    TFGHOST equip player=1 team=sf kept=weapon_hkusp,weapon_knife,weapon_m61,item_kevlar removed=weapon_ballisticshield
    TFLOADOUT equip player=1 why=spawn stripped=0 kept-c4=0 map-equip=0 given=weapon_hkusp,weapon_knife,weapon_m61x1 armor=kevlar armour=100 active=weapon_hkusp mode=bomb-defuse sp=0 map-rule=full ghost=0
    TFLOADOUT equip player=1 why=round round=1 stripped=3 kept-c4=0 map-equip=0 given=weapon_hkusp,weapon_knife,weapon_m61x1 armor=kevlar armour=100 active=weapon_hkusp mode=bomb-defuse sp=0 map-rule=full ghost=0
    TFBOT shield-skip why=ghost
    ===A1-SF-HUMAN-SPAWN 
    TFGHOSTTEST ok no Special Force bot is a shield carrier in a Ghost match (eligible bots 0)
    TFGHOSTTEST ok special-force-human 1 keeps his normal loadout (guns=1 shield=0)
    TFGHOSTTEST ok special-force-human 1 carries no shield in a Ghost match (shield=0)
    TFGHOSTTEST ok special-force-human 1 keeps his armour (100)
    TFGHOSTTEST ok special-force-bot 4 keeps his normal loadout (guns=2 shield=0)
    TFGHOSTTEST ok special-force-bot 4 carries no shield in a Ghost match (shield=0)
    TFGHOSTTEST ok special-force-bot 5 keeps his normal loadout (guns=2 shield=0)
    TFGHOSTTEST ok special-force-bot 5 carries no shield in a Ghost match (shield=0)
    tf_test_ghost equip: 16 passed, 0 failed
    tf_test_ghost equip: 3 passed, 0 failed
    ===A2-PICKUP 
    TFGHOSTTEST ok special force player 1 picks up a gun as before
    TFGHOST pickup refused player=1 weapon=weapon_ballisticshield
    TFGHOSTTEST ok special force player 1 touching a dropped shield keeps nothing
    TFGHOSTTEST ok special force player 1 touching an armoury shield keeps nothing
    TFGHOSTTEST ok special force player 1 touching a weaponbox with a shield keeps nothing
    tf_test_ghost pickup: 4 passed, 0 failed
    ===A3-DROPPED-SHIELD-ON-FLOOR 
    ===DONE 

## run cg4b
    ================================================================================
    TFGHOST equip player=1 kept=weapon_ballisticshield,weapon_knife removed=weapon_hkusp,weapon_m61,item_kevlar armour=0
    TFLOADOUT equip player=1 why=spawn stripped=0 kept-c4=0 map-equip=0 given=weapon_ballisticshield,weapon_knife armor=none armour=0 active=weapon_ballisticshield mode=bomb-defuse sp=0 map-rule=full ghost=1
    TFLOADOUT equip player=1 why=round round=1 stripped=2 kept-c4=0 map-equip=0 given=weapon_ballisticshield,weapon_knife armor=none armour=0 active=weapon_ballisticshield mode=bomb-defuse sp=0 map-rule=full ghost=1
    TFBOT shield-skip why=ghost
    ===B-REBEL-HUMAN-KEEPS-SHIELD 
    tf_test_ghost equip: 4 passed, 0 failed
    TFGHOST pickup refused player=1 weapon=weapon_hkusp
    tf_test_ghost pickup: 9 passed, 0 failed
    ===DONE 

## run cg4c
    ================================================================================
    TFGHOST equip player=1 team=sf kept=weapon_hkusp,weapon_knife,weapon_m61,item_kevlar removed=weapon_ballisticshield
    TFLOADOUT equip player=1 why=spawn stripped=0 kept-c4=0 map-equip=0 given=weapon_hkusp,weapon_knife armor=kevlar armour=100 active=weapon_hkusp mode=vip-assassination sp=0 map-rule=full ghost=0
    TFGHOST equip player=1 team=sf kept=weapon_deagle,weapon_knife,weapon_m61,weapon_flashbang removed=weapon_ballisticshield why=vip-kit
    TFVIP kit player=1 why=round given=weapon_deagle,weapon_knife,weapon_m61,weapon_flashbang deagle-reserve=35 m61=1 flashbang=1 armour=200 active=weapon_deagle profile-ignored=1
    TFBOT shield-skip why=ghost
    ===C-AS-GHOST-VIP 
    TFGHOSTTEST ok the VIP 1 carries no shield in a Ghost match
    TFGHOSTTEST ok the VIP carries the kit minus the shield (4 of 4)
    TFGHOSTTEST ok the VIP holds the Deagle
    TFGHOSTTEST ok the VIP has armour 200
    TFGHOSTTEST ok the VIP touching a shield keeps nothing
    tf_test_ghost vipkit: 5 passed, 0 failed
    TFGHOSTTEST ok no Special Force bot is a shield carrier in a Ghost match (eligible bots 0)
    TFGHOSTTEST ok special-force-human 1 keeps his normal loadout (guns=1 shield=0)
    TFGHOSTTEST ok special-force-human 1 carries no shield in a Ghost match (shield=0)
    TFGHOSTTEST ok special-force-human 1 keeps his armour (200)
    TFGHOSTTEST ok special-force-bot 4 keeps his normal loadout (guns=2 shield=0)
    TFGHOSTTEST ok special-force-bot 4 carries no shield in a Ghost match (shield=0)
    TFGHOSTTEST ok special-force-bot 5 keeps his normal loadout (guns=2 shield=0)
    TFGHOSTTEST ok special-force-bot 5 carries no shield in a Ghost match (shield=0)
    tf_test_ghost equip: 16 passed, 0 failed
    ===DONE 

## run cg4d
    ================================================================================
    TFLOADOUT equip player=1 why=spawn stripped=0 kept-c4=0 map-equip=0 given=weapon_ballisticshield,weapon_hkusp,weapon_knife,weapon_m61x1 armor=kevlar armour=100 active=weapon_ballisticshield mode=bomb-defuse sp=0 map-rule=full ghost=0
    TFLOADOUT equip player=1 why=round round=1 stripped=4 kept-c4=0 map-equip=0 given=weapon_ballisticshield,weapon_hkusp,weapon_knife,weapon_m61x1 armor=kevlar armour=100 active=weapon_ballisticshield mode=bomb-defuse sp=0 map-rule=full ghost=0
    TFBOT shield-skip why=no-eligible
    ===D-DEFAULT-SF-KEEPS-SHIELD 
    ===DONE 

## run cg4e
    ================================================================================
    TFLOADOUT equip player=1 why=spawn stripped=0 kept-c4=0 map-equip=0 given=weapon_hkusp,weapon_knife armor=kevlar armour=100 active=weapon_hkusp mode=vip-assassination sp=0 map-rule=full ghost=0
    TFVIP kit player=1 why=round given=weapon_ballisticshield,weapon_deagle,weapon_knife,weapon_m61,weapon_flashbang deagle-reserve=35 m61=1 flashbang=1 armour=200 active=weapon_deagle profile-ignored=1
    TFBOT shield-skip why=vip-round
    ===E-AS-DEFAULT-VIP-KIT 
    TFVIPTEST multiplayer kit: ok complete=1() active=weapon_deagle deagle-reserve=35/35 m61=1 flashbang=1 armour=200 cap=200
    ===DONE 

## real build
scripts\smoke-map.bat de_dust2_cz 40 (SP): logcheck engine log OK (0 warnings). Real-build multiplayer ghost run with bots (de_dust2_cz, tf_mode ghost): quiet engine.log, no Host_Error / Sys_Error / crash, stopped by command.

## self-tests (test build)
tf_ghost_selftest: 103 passed, 0 failed; tf_bot_selftest: 1273 passed, 0 failed; tf_vip_selftest: 72 passed, 0 failed.
Note: tf_test_ghost equip once showed a pre-existing Rebel bot flashbang-count FAIL (a bot had already thrown it); not related, 16/16 in later runs.
