"""
Minimal Roblox binary model (.rbxm) codec — writer + reader.

Only what the admin-panel build needs: a tree of instances whose properties are
String (Name / Source) and Bool (Disabled), plus parent relationships. Chunks
are stored as valid LZ4 "all-literal" blocks so strict readers (Studio, rbx-dom)
accept them without us implementing real LZ4 matching.

References: rbx-dom binary format spec.
"""

import struct


# ---------------------------------------------------------------- LZ4 (store) --
def lz4_compress_stored(data: bytes) -> bytes:
    out = bytearray()
    n = len(data)
    if n < 15:
        out.append(n << 4)
    else:
        out.append(0xF0)
        rem = n - 15
        while rem >= 255:
            out.append(255)
            rem -= 255
        out.append(rem)
    out += data
    return bytes(out)


def lz4_decompress(block: bytes, expected: int) -> bytes:
    out = bytearray()
    i = 0
    n = len(block)
    while i < n:
        token = block[i]
        i += 1
        lit = token >> 4
        if lit == 15:
            while True:
                b = block[i]
                i += 1
                lit += b
                if b != 255:
                    break
        out += block[i : i + lit]
        i += lit
        if i >= n or len(out) >= expected:
            break
        offset = block[i] | (block[i + 1] << 8)
        i += 2
        match = token & 0x0F
        if match == 15:
            while True:
                b = block[i]
                i += 1
                match += b
                if b != 255:
                    break
        match += 4
        start = len(out) - offset
        for k in range(match):
            out.append(out[start + k])
    return bytes(out[:expected])


# ------------------------------------------------------------- int transforms --
def zigzag(n: int) -> int:
    return ((n << 1) ^ (n >> 31)) & 0xFFFFFFFF


def unzigzag(n: int) -> int:
    return (n >> 1) ^ (-(n & 1))


def interleave_i32(values):
    raw = b"".join(struct.pack(">I", zigzag(v)) for v in values)
    out = bytearray(len(raw))
    count = len(values)
    for i in range(count):
        for b in range(4):
            out[b * count + i] = raw[i * 4 + b]
    return bytes(out)


def deinterleave_i32(data: bytes, count: int):
    vals = []
    for i in range(count):
        b0 = data[0 * count + i]
        b1 = data[1 * count + i]
        b2 = data[2 * count + i]
        b3 = data[3 * count + i]
        vals.append(unzigzag((b0 << 24) | (b1 << 16) | (b2 << 8) | b3))
    return vals


def accumulate_referents(refs):
    out = []
    prev = 0
    for r in refs:
        out.append(r - prev)
        prev = r
    return out


def deaccumulate_referents(deltas):
    out = []
    total = 0
    for d in deltas:
        total += d
        out.append(total)
    return out


# ----------------------------------------------------------------- instances --
class Inst:
    __slots__ = ("class_name", "props", "children", "referent")

    def __init__(self, class_name, name):
        self.class_name = class_name
        self.props = {"Name": ("String", name)}
        self.children = []
        self.referent = -1

    def add(self, child):
        self.children.append(child)
        return child

    def set_source(self, source):
        self.props["Source"] = ("String", source)

    def set_bool(self, key, value):
        self.props[key] = ("Bool", value)


def _flatten(root):
    order = []

    def walk(node):
        order.append(node)
        for c in node.children:
            walk(c)

    for r in root:
        walk(r)
    for i, node in enumerate(order):
        node.referent = i
    return order


def _chunk(name: bytes, payload: bytes) -> bytes:
    comp = lz4_compress_stored(payload)
    return name + struct.pack("<III", len(comp), len(payload), 0) + comp


TYPE_STRING = 0x01
TYPE_BOOL = 0x02


def write_model(roots, path):
    order = _flatten(roots)

    by_class = {}
    class_order = []
    for node in order:
        if node.class_name not in by_class:
            by_class[node.class_name] = []
            class_order.append(node.class_name)
        by_class[node.class_name].append(node)

    class_index = {cn: i for i, cn in enumerate(class_order)}

    out = bytearray()
    out += b"<roblox!" + bytes([0x89, 0xFF, 0x0D, 0x0A, 0x1A, 0x0A]) + struct.pack("<H", 0)
    out += struct.pack("<II", len(class_order), len(order))
    out += b"\x00" * 8

    for cn in class_order:
        nodes = by_class[cn]
        payload = bytearray()
        payload += struct.pack("<I", class_index[cn])
        cnb = cn.encode("utf-8")
        payload += struct.pack("<I", len(cnb)) + cnb
        payload += bytes([0])  # not a service
        payload += struct.pack("<I", len(nodes))
        payload += interleave_i32(accumulate_referents([n.referent for n in nodes]))
        out += _chunk(b"INST", bytes(payload))

    for cn in class_order:
        nodes = by_class[cn]
        prop_names = []
        seen = set()
        for n in nodes:
            for k in n.props:
                if k not in seen:
                    seen.add(k)
                    prop_names.append(k)
        for pname in prop_names:
            ptype = None
            for n in nodes:
                if pname in n.props:
                    ptype = n.props[pname][0]
                    break
            payload = bytearray()
            payload += struct.pack("<I", class_index[cn])
            pnb = pname.encode("utf-8")
            payload += struct.pack("<I", len(pnb)) + pnb
            if ptype == "String":
                payload += bytes([TYPE_STRING])
                for n in nodes:
                    val = n.props.get(pname, ("String", ""))[1]
                    vb = val.encode("utf-8")
                    payload += struct.pack("<I", len(vb)) + vb
            elif ptype == "Bool":
                payload += bytes([TYPE_BOOL])
                for n in nodes:
                    val = n.props.get(pname, ("Bool", False))[1]
                    payload += bytes([1 if val else 0])
            else:
                raise ValueError("unsupported prop type " + str(ptype))
            out += _chunk(b"PROP", bytes(payload))

    parents = []
    childs = []
    for node in order:
        for c in node.children:
            childs.append(c.referent)
            parents.append(node.referent)
    for node in roots:
        childs.append(node.referent)
        parents.append(-1)

    payload = bytearray()
    payload += bytes([0])
    payload += struct.pack("<I", len(childs))
    payload += interleave_i32(accumulate_referents(childs))
    payload += interleave_i32(accumulate_referents(parents))
    out += _chunk(b"PRNT", bytes(payload))

    out += _chunk(b"END\x00", b"</roblox>")

    with open(path, "wb") as f:
        f.write(bytes(out))
    return len(out)


# --------------------------------------------------------------------- reader --
def read_model(path):
    with open(path, "rb") as f:
        data = f.read()
    assert data[:8] == b"<roblox!", "not a binary rbxm"
    pos = 16
    class_count, inst_count = struct.unpack_from("<II", data, pos)
    pos += 8
    pos += 8

    classes = {}
    instances = {}
    order_by_class = {}

    while pos < len(data):
        name = data[pos : pos + 4]
        comp_len, uncomp_len, _ = struct.unpack_from("<III", data, pos + 4)
        pos += 16
        if comp_len == 0:
            payload = data[pos : pos + uncomp_len]
            pos += uncomp_len
        else:
            payload = lz4_decompress(data[pos : pos + comp_len], uncomp_len)
            pos += comp_len

        tag = name.rstrip(b"\x00")
        if tag == b"INST":
            p = 0
            cidx = struct.unpack_from("<I", payload, p)[0]
            p += 4
            nlen = struct.unpack_from("<I", payload, p)[0]
            p += 4
            cname = payload[p : p + nlen].decode("utf-8")
            p += nlen
            p += 1  # service byte
            icount = struct.unpack_from("<I", payload, p)[0]
            p += 4
            refblock = payload[p : p + icount * 4]
            refs = deaccumulate_referents(deinterleave_i32(refblock, icount))
            classes[cidx] = cname
            order_by_class[cidx] = refs
            for r in refs:
                instances[r] = {"ClassName": cname, "props": {}}
        elif tag == b"PROP":
            p = 0
            cidx = struct.unpack_from("<I", payload, p)[0]
            p += 4
            nlen = struct.unpack_from("<I", payload, p)[0]
            p += 4
            pname = payload[p : p + nlen].decode("utf-8")
            p += nlen
            ptype = payload[p]
            p += 1
            refs = order_by_class.get(cidx, [])
            if ptype == TYPE_STRING:
                for r in refs:
                    vlen = struct.unpack_from("<I", payload, p)[0]
                    p += 4
                    val = payload[p : p + vlen]
                    p += vlen
                    try:
                        instances[r]["props"][pname] = val.decode("utf-8")
                    except UnicodeDecodeError:
                        instances[r]["props"][pname] = val
            # other types skipped for this minimal reader
        elif tag == b"PRNT":
            p = 1
            cnt = struct.unpack_from("<I", payload, p)[0]
            p += 4
            childs = deaccumulate_referents(deinterleave_i32(payload[p : p + cnt * 4], cnt))
            p += cnt * 4
            parents = deaccumulate_referents(deinterleave_i32(payload[p : p + cnt * 4], cnt))
            for c, pr in zip(childs, parents):
                if c in instances:
                    instances[c]["parent"] = pr
        elif tag == b"END":
            break

    return {"class_count": class_count, "inst_count": inst_count, "instances": instances, "classes": classes}


if __name__ == "__main__":
    import sys

    info = read_model(sys.argv[1])
    print("classes:", info["class_count"], "instances:", info["inst_count"])
    from collections import Counter

    c = Counter(v["ClassName"] for v in info["instances"].values())
    for k, n in c.most_common(15):
        print(f"  {k:28} {n}")
