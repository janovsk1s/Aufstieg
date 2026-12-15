"""Only fixed controller names reach reports. Earlier streams remain readable."""
GAMES = frozenset("ring relay daily blitz sprint aurora press radio grammar latvian post "
                  "market shop dispatch signals route decisions".split())
# Old game-only IDs remain exposures even without the new game/pressure metadata.
# Use the display ID before canonicalisation. A Praxis answer has its own ID.
GAME_ONLY = ("gate/", "generator/", "report/", "comms/", "contacts/", "return_",
             "press/", "post/", "call/", "decision/", "route/", "signal/", "dispatch/")


def practice_only(r):
    # Untimed German repair has a distinct, pre-scheduled delayed recall test.
    # It remains a grammar observation. An interrupted or assisted attempt
    # will still be excluded separately.
    return (r.get("pressure") is True
            or r.get("game") and r["game"] != "grammar"
            or r.get("id", "").startswith(GAME_ONLY))
