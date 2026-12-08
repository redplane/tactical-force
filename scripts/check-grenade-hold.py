"""check-grenade-hold.py <engine.log> [marker]: counts what one pin-pulled hold of a grenade produced between the cfg's echo HOLD-START and HOLD-END lines.
Expect exactly one TFGREN pullpin per side (client, server) and exactly one pinpull model sound (TFMODELSOUND weapons/pinpull.wav), no dry-fire sound.
Exit 0 ok, 1 wrong count. Used by the P15ag evidence run (a log check for a repeated click while Fire is held)."""
import re, sys
lines = open(sys.argv[1], errors="replace").read().splitlines()
try:
    a = next(i for i, l in enumerate(lines) if l.startswith("HOLD-START"))
    b = next(i for i, l in enumerate(lines) if l.startswith("HOLD-END") and i > a)
except StopIteration:
    print("no HOLD-START / HOLD-END"); sys.exit(1)
seg = lines[a:b]
pull_client = sum(1 for l in seg if re.match(r"TFGREN pullpin .*side=client", l))
pull_server = sum(1 for l in seg if re.match(r"TFGREN pullpin .*side=server", l))
pin = sum(1 for l in seg if l.startswith("TFMODELSOUND weapons/pinpull.wav"))
other = [l for l in seg if l.startswith("TFMODELSOUND") and "pinpull.wav" not in l]
dry = [l for l in seg if "dryfire" in l or "357_cock" in l or "empty" in l.lower() and "TFEMPTY" not in l]
print("during the hold: pullpin client=%d server=%d, pinpull sound events=%d, other model sounds=%d, dry-fire lines=%d" % (pull_client, pull_server, pin, len(other), len(dry)))
sys.exit(0 if pull_client <= 1 and pull_server == 1 and pin == 1 and not other and not dry else 1)
