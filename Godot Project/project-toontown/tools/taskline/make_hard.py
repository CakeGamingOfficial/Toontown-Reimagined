"""Writes scenes/quests/taskline/hard.json, the Hard Mode sizes of every taskline ToonTask.

Hard Mode is the same taskline, step for step, and asks for more. Run this again after any
change to a taskline file:  python tools/taskline/make_hard.py
Add --show to print every sentence that changes.

Each entry is a task's own number, and what is different about it:
  goal, level, top, waves, bare, cover_each   the new numbers
  parts   the same for one part of it, by its place
  say     [old, new] for every sentence with a number in it
"""
import json, glob, os, re, sys, time

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'scenes', 'quests', 'taskline')
_ONES = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve', 'thirteen',
         'fourteen', 'fifteen', 'sixteen', 'seventeen', 'eighteen', 'nineteen']
WORDS = _ONES + [ten + ('-' + _ONES[n] if n else '') for ten in ('twenty', 'thirty', 'forty') for n in range(10)]
MORE = {'cog', 'skelecog', 'recover', 'hit', 'use', 'damage', 'catch', 'beans', 'win', 'combo', 'building', 'fish', 'trick', 'trolley', 'listen'}
SAID = ['lines', 'after', 'busy', 'choice', 'caption', 'headline', 'where', 'speech', 'say', 'knows']
TOP = 12
# Tasks where the number is part of the story, such as two halves of one label.
SAME = {int(n) for n in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'hard_same.txt')).read().split()}
# Sentences the rules below get wrong, by hand.
HAND = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'hard_words.json'), encoding='utf-8'))


def keep(path, text):
    """The open editor can hold a file for a moment."""
    for _ in range(40):
        try:
            with open(path, 'w', encoding='utf-8', newline='') as f:
                f.write(text)
            return
        except OSError:
            time.sleep(0.5)
    sys.exit('Could not write ' + path)


def more(goal, by):
    return max(goal + 1, int(goal * by + (0 if by == 1.5 else 0.5)))


def harder(part, row, hq):
    """What is different about one part."""
    kind, goal, new = part.get('kind'), int(part.get('goal', 1)), {}
    if kind in MORE and goal > 1 and 'different' not in part:
        slow = 'within' in row or 'breaks' in part or 'variety' in part or hq or goal >= 20 and kind == 'building'
        new['goal'] = more(goal, 1.25 if slow else 1.5)
        if kind in ('damage', 'beans'):
            new['goal'] = int(round(goal * 1.5 / 10.0)) * 10
    elif kind == 'guard' and goal > 2:
        new['goal'] = goal + (2 if goal > 4 else 1)
        if 'bare' in part:
            new['bare'] = int(part['bare']) + new['goal'] - goal
    if kind == 'wanted' and 'level' in part:
        new['level'] = min(int(part['level']) + 1, TOP)
        if 'top' in part:
            new['top'] = min(int(part['top']) + 1, TOP)
    if kind == 'hold' and 'waves' in part:
        waves = int(part['waves'])
        new['waves'] = waves + (1 if waves < 4 or waves > 7 else 2)
    return {k: v for k, v in new.items() if v != part.get(k)}


def strings(row, top=True):
    if isinstance(row, str):
        yield row
    elif isinstance(row, list):
        for item in row:
            yield from strings(item, False)
    elif isinstance(row, dict):
        for key, item in row.items():
            if key in SAID or key == 'parts' or (not top and key != 'then'):
                yield from strings(item, False)


BEFORE = re.compile(r'(against|level|each of|levels|holds|all of the|of the|the middle|the side|[a-z]-) $', re.I)
AFTER = re.compile(r'^( |-)(minutes?|seconds?|turns?|or more|playgrounds?|streets?|stories|different|story|departments?|of them have|laff|or higher|other|halls?|factories|slopes|sorts|flavors|kinds|notes|inches|customers)\b', re.I)


def retell(text, sizes, levels):
    def one(found):
        was = int(found.group(0))
        head, tail = text[:found.start()], text[found.end():]
        if re.search(r'levels? $|are both level $', head, re.I):
            return str(levels.get(was, was))
        if was in sizes and not BEFORE.search(head) and not AFTER.search(tail):
            return str(sizes[was])
        return found.group(0)

    def word(found):
        was = WORDS.index(found.group(0).lower())
        head, tail = text[:found.start()], text[found.end():]
        if was not in sizes or sizes[was] >= len(WORDS) or BEFORE.search(head) or AFTER.search(tail):
            return found.group(0)
        new = WORDS[sizes[was]]
        return new.capitalize() if found.group(0)[0].isupper() else new
    said = re.sub(r'(?<![-\w])(%s)(?![-\w])' % '|'.join(reversed(WORDS)), word, text, flags=re.I)
    if said != text:
        text = said
    return re.sub(r'\d+', one, text)


def main():
    show = '--show' in sys.argv
    made, seen, odd = {}, set(), []
    for path in sorted(glob.glob(os.path.join(HERE, '*.json'))):
        if os.path.basename(path) == 'hard.json':
            continue
        book = json.load(open(path, encoding='utf-8'))
        hq = not book['tiers'] and not book.get('side')
        for lane in book['lanes']:
            for step in lane['steps']:
                for row in book.get('pools', {}).get(step['pool'], []) if 'pool' in step else step.get('versions', []):
                    told = {}
                    while row:
                        number = row['n']
                        if number not in seen and number not in SAME:
                            seen.add(number)
                            # What is said at the end can still be about an earlier part.
                            entry, told = build(row, hq, odd, show, told)
                            if entry:
                                made[str(number)] = entry
                        row = row.get('then')
    out = os.path.join(HERE, 'hard.json')
    keep(out, '{\n' + ',\n'.join('%s: %s' % (json.dumps(k), json.dumps(made[k], ensure_ascii=False)) for k in sorted(made, key=int)) + '\n}\n')
    if show:
        print('\nLOOK AT THESE')
        for line in odd:
            print(line)
    print(len(made), 'of', len(seen), 'tasks are harder')


def build(row, hq, odd, show, told):
    parts = row['parts'] if 'parts' in row else [row]
    news = [harder(p, row, hq) for p in parts]
    if 'cover' in row and 'goal' in news[0]:
        each = int(row.get('cover_each', 1))
        if each > 1:
            news[0]['cover_each'] = each + 1
            news[0]['goal'] = max(news[0]['goal'], (each + 1) * len(row['cover']))
    if not any(news) and not told:
        return None, {}
    sizes, levels, stays = {}, {}, set()
    for part, new in zip(parts, news):
        for key in ('goal', 'waves', 'cover_each'):
            was = part.get(key, 1 if key == 'goal' else None)
            if was is None or int(was) == 1:
                continue
            if key in new:
                if sizes.get(int(was), new[key]) != new[key]:
                    stays.add(int(was))
                sizes[int(was)] = new[key]
            else:
                stays.add(int(was))
        if 'level' in new and 'level' in part:
            levels[int(part['level'])] = new['level']
            levels[int(part.get('top', part['level']))] = new.get('top', new['level'])
    for was in told:
        if was not in stays:
            sizes.setdefault(was, told[was])
    # A total, such as 10 Cogs for 2 from each of five departments.
    whole = parts[0].get('goal', 1)
    if 'per_dept' in row and 'goal' in news[0]:
        many = len(row['per_dept'])
        sizes.setdefault(int(whole) * many, news[0]['goal'] * many)
    if len(parts) > 1 and all(p.get('kind') == 'building' for p in parts):
        was = [int(p.get('goal', 1)) for p in parts]
        sizes.setdefault(sum(was), sum(n.get('goal', w) for n, w in zip(news, was)))
    entry = {}
    if 'parts' in row:
        if any(news):
            entry['parts'] = {str(i): n for i, n in enumerate(news) if n}
    else:
        entry.update(news[0])
    hand = HAND.get(str(row['n']), {})
    say = []
    for text in dict.fromkeys(strings(row)):
        new = hand[text] if text in hand else retell(text, sizes, levels)
        if new != text:
            say.append([text, new])
        words = [WORDS[n] for n in set(sizes) | set(levels) if n < len(WORDS)]
        if text not in hand and ((new == text and re.search(r'\b(%s)\b' % '|'.join(words or ['@']), text, re.I)) or (2 in sizes and re.search(r'\b(both|pair|couple|twins?|half|halves)\b', new, re.I)) or (new != text and stays & {int(x) for x in re.findall(r'\d+', text)})):
            odd.append('%s ? %s%s' % (row['n'], text, '' if new == text else '  ==> ' + new))
        elif show and new != text:
            print(row['n'], new)
    for text in hand:
        if text not in set(strings(row)):
            sys.exit('hard_words.json: %s has no sentence "%s"' % (row['n'], text))
    if say:
        entry['say'] = say
    return entry, sizes


main()
