"""rounds_table.py <log> [<log> ...]: one row per log of a natural run (a listen server, 10 bots): the rounds that started with at least 10 players, by why they ended,
the hostages the bots rescued, the hostage events of every kind (called, refused, fled, killed), the bot lines of the plan.
Reads the TFGAMERULES / TFROUND / TFHOSTAGE / TFBOTH lines of one engine.log."""
import collections
import re
import sys


def one(path):
    mode = "?"
    mp = "?"
    rounds = []
    cur = None
    tot = collections.Counter()
    with open(path, "rb") as f:
        for raw in f:
            l = raw.decode("latin-1")
            m = re.search(r"TFGAMERULES rules=\S+ deathmatch=\d mode=(\S+) source=\S+ map=(\S+)", l)
            if m:
                mode, mp = m.group(1), m.group(2)
                continue
            m = re.search(r"TFROUND start round=(\d+) players=(\d+)", l)
            if m:
                cur = collections.Counter(players=int(m.group(2)))
                continue
            if "TFHOSTAGE call " in l:
                tot["called"] += 1
                if "result=refused" in l:
                    tot["call-refused"] += 1
                if "result=follow" in l:
                    tot["call-follow"] += 1
                if "result=yield" in l:
                    tot["call-yield"] += 1
                if "result=roll-failed" in l:
                    tot["call-roll-failed"] += 1
            if "TFHOSTAGE flee " in l:
                tot["fled"] += 1
            if "TFHOSTAGE cowering " in l:
                tot["cowering"] += 1
            if re.search(r"TFHOSTAGE state ent=\d+ \S+->scared", l):
                tot["scared"] += 1
            if re.search(r"TFHOSTAGE state ent=\d+ \S+->yielding", l):
                tot["yielding"] += 1
            if "TFHOSTAGE killed " in l:
                tot["hostage-killed"] += 1
            if "TFHOSTAGE rescued " in l or "TFHOSTAGE rescue ent" in l:
                tot["hostage-rescued"] += 1
            if "TFBOTH rescued" in l:
                tot["rescued-by-bots"] += 1
            if "TFBOTH lead " in l:
                tot["bot-escorts"] += 1
            if "TFBOTFLANK plan" in l:
                tot["flank-plans"] += 1
            if "TFLOADOUT hostage-ban" in l:
                tot["h48-bans"] += 1
            if "TFLOADOUT hostage-penalty" in l and "applied=1" in l:
                tot["penalties"] += 1
            if "TFBOTH unreachable" in l:
                tot["unreachable-no-path" if "(no path)" in l else "unreachable-no-progress"] += 1
            if "TFPHYS area list walk cut" in l:
                tot["phys-cut"] += 1
            if "TFNAV source=" in l and "map=cs_" in l:
                tot["nav:" + l.split("TFNAV source=")[1].split()[0]] += 1
            if "Host_Error" in l or "Sys_Error" in l:
                tot["errors"] += 1
            m = re.search(r"TFROUND end winner=(\w+) why=([\w-]+) round=(\d+)", l)
            if m and cur is not None:
                if cur["players"] >= 10:
                    rounds.append((m.group(1), m.group(2)))
                cur = None
    return mode, mp, rounds, tot


def main():
    print("| Log | Mode | Map | Counted rounds | Round ends by why | Hostage events |")
    print("|---|---|---|---|---|---|")
    for p in sys.argv[1:]:
        mode, mp, rounds, tot = one(p)
        why = collections.Counter("%s/%s" % r for r in rounds)
        print("| %s | %s | %s | %d | %s | %s |" % (p.split("/")[-1], mode, mp, len(rounds), ", ".join("%s %d" % kv for kv in sorted(why.items())) or "-", ", ".join("%s %d" % kv for kv in sorted(tot.items())) or "-"))


main()
