"""Prints, as Markdown tables, what the simulated Matches of simulate.sh came to: python3 tools/simulation_report.py <file of its lines>."""
import sys
from collections import Counter, defaultdict
from statistics import median

LEVELS = ["", "Rookie", "Club", "Pro", "Champion", "Adaptive"]
KINDS = {}  # the name of each kind of Pick-up by its key, in the game's order, as the simulation says them


class Group:
    """The Matches of one pairing, with Pick-ups or without."""

    def __init__(self):
        self.matches, self.rallies = [], []
        self.endless = []  # the seeds of the Matches that never ended
        self.counts = Counter()  # of each event, by its name and fields
        # Of who collected a kind, or "returned": how many, the Rallies they won, and the Points they then got ahead by.
        self.tried, self.won, self.ahead = Counter(), Counter(), Counter()


def read(path):
    groups = defaultdict(Group)
    for line in open(path):
        if not line.startswith("SIM "):
            sys.exit("A simulation failed: " + line)
        _, what, left, right, pickups, seed, *rest = line.split()
        if what == "kind":
            KINDS[rest[0]] = " ".join(rest[1:])
            continue
        group = groups[int(left), int(right), pickups]
        if what == "match":
            winner, seconds, *points = map(float, rest)
            group.matches.append((int(winner), seconds, points))
            if not winner:
                group.endless.append(seed)
        elif what == "rally":
            group.rallies.append((float(rest[1]), int(rest[2])))
        elif what == "collected":
            kind, player, won, ahead = rest
            group.counts[what, kind, player] += 1
            group.tried[kind] += 1
            group.won[kind] += int(won)
            group.ahead[kind] += int(ahead)
        elif what == "returned":
            _, returns, won, ahead = rest
            group.tried["returned"] += int(returns)
            group.won["returned"] += int(returns) * int(won)
            group.ahead["returned"] += int(returns) * int(ahead)
        else:
            group.counts[(what, *rest)] += 1
    return groups


def table(title, head, rows):
    print(f"\n### {title}\n\n| {' | '.join(head)} |\n|{' --- |' * len(head)}")
    for row in rows:
        print(f"| {' | '.join(map(str, row))} |")


def name(pairing):
    left, right = pairing
    return "Attract mode" if pairing == (5, 5) else f"{LEVELS[left]}-{LEVELS[right]}"


def percent(part, whole):
    return f"{100 * part / whole:.0f}%" if whole else "-"


def match_row(pairing, pickups, group):
    over = [match for match in group.matches if match[0]]
    row = [name(pairing), pickups, len(group.matches), len(group.matches) - len(over)]
    if not over:
        return row + ["-"] * 7
    seconds = [match[1] for match in over]
    points = [each for match in over for each in match[2]]
    fastest = max(max(match[2]) / match[1] for match in over)
    wins = Counter(match[0] for match in over)
    return row + [
        f"{median(seconds):.0f} ({min(seconds):.0f}-{max(seconds):.0f})",
        f"{median(rally[0] for rally in group.rallies):.0f} ({max(rally[0] for rally in group.rallies):.0f})",
        f"{median(rally[1] for rally in group.rallies):.0f} ({max(rally[1] for rally in group.rallies)})",
        f"{median(points):.0f}", f"{max(points):.0f}", f"{fastest:.2f}", f"{wins[1]}-{wins[2]}",
    ]


def pickup_row(pairing, group):
    matches, counts = len(group.matches), group.counts
    total = lambda *start: sum(n for key, n in counts.items() if key[: len(start)] == start)
    by = lambda player: sum(n for key, n in counts.items() if key[0] == "collected" and key[2] == player)
    return [
        name(pairing), f"{total('appeared') / matches:.1f}", percent(total("collected"), total("appeared")),
        f"{by('1') / matches:.1f}", f"{by('2') / matches:.1f}", percent(total("shield_save"), total("collected", "shield")),
        percent(total("catch"), total("collected", "magnet")), percent(total("lost_ball", "opponent"), total("collected", "split")),
        percent(total("lost_ball", "collector"), total("collected", "split")),
    ]


def kind_rows(pairing, group, without):
    """For each kind, how often its collector wins the Rally, beside how often whoever made the last Return does anyway."""
    returned = max(1, without.tried["returned"])
    usual, usual_ahead = without.won["returned"] / returned, without.ahead["returned"] / returned
    for kind in KINDS:
        tried, won = group.tried[kind], group.won[kind]
        if not tried:
            continue
        error = 100 * (won / tried * (1 - won / tried) / tried) ** 0.5
        turned = 100 * (won - usual * tried) / len(group.rallies)
        yield [
            name(pairing), KINDS[kind], group.counts["appeared", kind], group.counts["collected", kind, "1"],
            group.counts["collected", kind, "2"], f"{percent(won, tried)} ±{error:.0f}", f"{100 * usual:.0f}%", f"{turned:.1f}",
            f"{group.ahead[kind] / tried - usual_ahead:+.0f}",
        ]


def pooled(groups, pickups):
    """All the Matches between two alike, as one."""
    all_of = Group()
    for (left, right, which), group in groups.items():
        if left == right and which == pickups:
            all_of.rallies += group.rallies
            for field in ("counts", "tried", "won", "ahead"):
                getattr(all_of, field).update(getattr(group, field))
    return all_of


def main():
    groups = read(sys.argv[1])
    pairings = sorted({key[:2] for key in groups}, key=lambda pair: (pair[0] != pair[1], pair))
    table(
        "Matches, with Pick-ups and without",
        ["CPU levels", "Pick-ups", "Matches", "Endless", "Length in s", "Rally in s (longest)", "Rally length (longest)",
         "Points a player", "Most Points", "Most Points a second", "Won by cyan-orange"],
        [match_row(pair, which, groups[(*pair, which)]) for pair in pairings for which in ("on", "off")],
    )
    for (left, right, which), group in groups.items():
        if group.endless:
            print(f"\nEndless: {name((left, right))} with Pick-ups {which}, seed {', '.join(sorted(group.endless, key=int))}.")
    table(
        "Pick-ups a Match",
        ["CPU levels", "Appeared", "Collected", "by cyan", "by orange", "Shield saves", "Catches", "Lost Balls",
         "by the collector"],
        [pickup_row(pair, groups[(*pair, "on")]) for pair in pairings],
    )
    print(
        "\nShield saves, Catches and Lost Balls are shares of the Shields, Magnets and Splits collected. Lost Balls are those the "
        "collector's opponent let past."
    )
    head = ["CPU levels", "Pick-up", "Appeared", "by cyan", "by orange", "Collector wins", "Without", "Turned", "Points gained"]
    alike = [pair for pair in pairings if pair[0] == pair[1]]
    if not alike:
        return
    rows = [row for pair in alike for row in kind_rows(pair, groups[(*pair, "on")], groups[(*pair, "off")])]
    if len(alike) > 1:
        rows += [["**All**", *row[1:]] for row in kind_rows((0, 0), pooled(groups, "on"), pooled(groups, "off"))]
    table("Each Pick-up, and how often its collector wins that Rally", head, rows)
    print(
        "\nOnly between two at the same CPU level. Without: how often a player who has just made a Return wins the Rally anyway, from "
        "the Return at which the first Pick-up would appear. Turned: Rallies in 100 won because of it. Points "
        "gained: how many more its collector gets ahead by in that Rally than they would have."
    )


main()
