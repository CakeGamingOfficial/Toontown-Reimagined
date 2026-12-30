"""Clears the lot at the end of Pitchfork Place for the Mastermind's Think Tank Barn.

street.py builds the whole street and puts a fence, a goat pen and sunflowers there. Run this
after it:   python -I tools/pitchfork_place/barn_lot.py   (from the project folder)
It only takes away what stands on the lot. The ground stays, and running it twice does no harm.
"""
import array
import json
import struct

FOLDER = 'assets/neighborhoods/funny_farm/pitchfork/'
# West, east, north and south sides of the lot, and how high something has to be to go.
WEST, EAST, NORTH, SOUTH, LOW = 167.4, 209.4, 435.5, 458.5, 0.7
SHOP = {'b': 37, 'd': 9, 'm': 'think_tank', 'p': [189.0, 0.42, 449.0], 's': 1, 'sign': [], 'w': 32.0, 'yaw': 0}
SIZES = {5126: 'f', 5125: 'I', 5123: 'H', 5121: 'B'}
WIDE = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def clear():
    path = FOLDER + 'pitchfork_street.glb'
    data = bytearray(open(path, 'rb').read())
    size = struct.unpack('<I', data[12:16])[0]
    doc = json.loads(data[20:20 + size].decode())
    start = 28 + size

    def where(index):
        row = doc['accessors'][index]
        view = doc['bufferViews'][row['bufferView']]
        return row, start + view.get('byteOffset', 0) + row.get('byteOffset', 0), SIZES[row['componentType']], WIDE[row['type']]

    def read(index):
        row, at, kind, wide = where(index)
        found = array.array(kind)
        found.frombytes(bytes(data[at:at + row['count'] * wide * found.itemsize]))
        return found

    gone = 0
    for node in doc['nodes']:
        if 'mesh' not in node or not node['name'].startswith('block_'):
            continue
        for part in doc['meshes'][node['mesh']]['primitives']:
            spots = read(part['attributes']['POSITION'])
            order = read(part['indices'])
            up = {}

            def top(key):
                while up.setdefault(key, key) != key:
                    up[key] = up[up[key]]
                    key = up[key]
                return key

            def key_of(index):
                return tuple(round(spots[3 * index + side], 2) for side in range(3))

            for step in range(0, len(order), 3):
                corners = [top(key_of(index)) for index in order[step:step + 3]]
                up[corners[1]] = corners[0]
                up[top(corners[2])] = top(corners[0])
            whole = {}
            for key in list(up):
                whole.setdefault(top(key), []).append(key)
            out = set()
            for name, keys in whole.items():
                middle = [(min(k[side] for k in keys) + max(k[side] for k in keys)) / 2 for side in range(3)]
                high = max(k[1] for k in keys)
                wide = max(k[0] for k in keys) - min(k[0] for k in keys)
                if WEST < middle[0] < EAST and NORTH < middle[2] < SOUTH and high > LOW and wide < 40:
                    out.add(name)
            if not out:
                continue
            kept = array.array(order.typecode)
            for step in range(0, len(order), 3):
                if top(key_of(order[step])) not in out:
                    kept.extend(order[step:step + 3])
            gone += (len(order) - len(kept)) // 3
            # The rest of the list becomes empty triangles, so nothing else in the file has to move.
            kept.extend([kept[0] if kept else order[0]] * (len(order) - len(kept)))
            row, at, _kind, _wide = where(part['indices'])
            raw = kept.tobytes()
            data[at:at + len(raw)] = raw
    if gone:
        open(path, 'wb').write(bytes(data))
    print('triangles taken away:', gone)


def plan():
    path = FOLDER + 'pitchfork_street.json'
    text = open(path, encoding='utf-8').read()
    doc = json.loads(text)
    doc['place'] = [row for row in doc['place'] if row['b'] != SHOP['b']] + [SHOP]
    # The fence behind the shops used to run across the lot.
    solid = []
    for box in doc['solid']:
        if box[2] == 449.0 and box[0] + box[3] / 2 > WEST and box[3] > 40:
            west, east = box[0] - box[3] / 2, box[0] + box[3] / 2
            solid.append([round((west + WEST) / 2, 3), box[1], box[2], round(WEST - west, 3)] + box[4:])
            if east > EAST:
                solid.append([round((east + EAST) / 2, 3), box[1], box[2], round(east - EAST, 3)] + box[4:])
        else:
            solid.append(box)
    doc['solid'] = solid
    json.dump(doc, open(path, 'w', encoding='utf-8', newline='\n'), separators=(',', ':'))


if __name__ == '__main__':
    clear()
    plan()
