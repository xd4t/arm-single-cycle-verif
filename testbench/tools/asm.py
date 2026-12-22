#!/usr/bin/env python3
# asm.py - assembler nho cho tap lenh ARM cua project
# Lenh ho tro: ADD/SUB/AND/ORR{S}{cond} Rd, Rn, Rm|#imm8
#              LDR/STR{cond} Rd, [Rn, #imm12]  (hoac [Rn])
#              B{cond} label
# Chi thi trong comment:
#   ; .dmem <word_index> <hex>   -> gia tri khoi tao cho dmem
#   ; EXPECT R<n> = <hex>        -> gia tri cuoi cung cua thanh ghi
#   ; EXPECT M[<byte_addr>] = <hex>
# Output: <name>.hex, <name>_dmem.hex, <name>_exp.txt
# Cach dung: python asm.py tests/t01_add_sub.s   (hoac: python asm.py --all tests)

import os
import re
import sys

MEM_WORDS = 64
CONDS = {'EQ': 0, 'NE': 1, 'CS': 2, 'HS': 2, 'CC': 3, 'LO': 3, 'MI': 4, 'PL': 5,
         'VS': 6, 'VC': 7, 'HI': 8, 'LS': 9, 'GE': 10, 'LT': 11, 'GT': 12,
         'LE': 13, 'AL': 14, '': 14}
DP_CMD = {'AND': 0b0000, 'SUB': 0b0010, 'ADD': 0b0100, 'ORR': 0b1100}


def parse_int(s):
    s = s.strip().lstrip('#')
    return int(s, 0)


def parse_reg(s):
    s = s.strip().upper()
    alias = {'SP': 13, 'LR': 14, 'PC': 15}
    if s in alias:
        return alias[s]
    m = re.fullmatch(r'R(\d+)', s)
    if not m or int(m.group(1)) > 15:
        raise ValueError('thanh ghi sai: ' + s)
    return int(m.group(1))


def split_mnemonic(mn):
    mn = mn.upper()
    for base in ('ADD', 'SUB', 'AND', 'ORR', 'LDR', 'STR'):
        if mn.startswith(base):
            rest = mn[3:]
            s = 0
            if base in DP_CMD and rest.endswith('S') and rest[:-1] in CONDS:
                s, rest = 1, rest[:-1]
            elif base in DP_CMD and rest.startswith('S') and rest[1:] in CONDS:
                s, rest = 1, rest[1:]
            if rest not in CONDS:
                raise ValueError('dieu kien sai: ' + mn)
            return base, s, CONDS[rest]
    if mn.startswith('B') and mn[1:] in CONDS:
        return 'B', 0, CONDS[mn[1:]]
    raise ValueError('lenh khong ho tro: ' + mn)


def encode(line, pc, labels):
    m = re.match(r'(\w+)\s*(.*)', line)
    mn, args = m.group(1), m.group(2)
    op, s, cond = split_mnemonic(mn)

    if op in DP_CMD:
        a = [x.strip() for x in args.split(',')]
        if len(a) != 3:
            raise ValueError('can 3 toan hang: ' + line)
        rd, rn = parse_reg(a[0]), parse_reg(a[1])
        if a[2].startswith('#'):
            imm = parse_int(a[2])
            if not 0 <= imm <= 255:
                raise ValueError('imm8 ngoai 0..255: ' + line)
            i, src2 = 1, imm
        else:
            i, src2 = 0, parse_reg(a[2])
        return (cond << 28) | (0b00 << 26) | (i << 25) | (DP_CMD[op] << 21) | \
               (s << 20) | (rn << 16) | (rd << 12) | src2

    if op in ('LDR', 'STR'):
        m2 = re.fullmatch(r'(\w+)\s*,\s*\[\s*(\w+)\s*(?:,\s*#?([-\w]+))?\s*\]', args.strip())
        if not m2:
            raise ValueError('cu phap LDR/STR sai: ' + line)
        rd, rn = parse_reg(m2.group(1)), parse_reg(m2.group(2))
        imm = parse_int(m2.group(3)) if m2.group(3) else 0
        if not 0 <= imm <= 4095:
            raise ValueError('imm12 ngoai 0..4095: ' + line)
        l = 1 if op == 'LDR' else 0
        # I=0 (imm), P=1, U=1, B=0, W=0
        funct = (0 << 5) | (1 << 4) | (1 << 3) | (0 << 2) | (0 << 1) | l
        return (cond << 28) | (0b01 << 26) | (funct << 20) | (rn << 16) | (rd << 12) | imm

    # B
    target = args.strip()
    if target in labels:
        addr = labels[target]
    else:
        addr = parse_int(target)
    off = (addr - (pc + 8)) >> 2
    if not -(1 << 23) <= off < (1 << 23):
        raise ValueError('nhanh qua xa: ' + line)
    return (cond << 28) | (0b10 << 26) | (0b10 << 24) | (off & 0xFFFFFF)


def assemble(path):
    lines = open(path, encoding='utf-8').read().splitlines()
    insts, labels, dmem, expects = [], {}, {}, []
    for ln in lines:
        code, _, comment = ln.partition(';')
        c = comment.strip()
        md = re.match(r'\.dmem\s+(\S+)\s+(\S+)', c)
        if md:
            dmem[parse_int(md.group(1))] = parse_int(md.group(2)) & 0xFFFFFFFF
        me = re.match(r'EXPECT\s+R(\d+)\s*=\s*(\S+)', c, re.I)
        if me:
            expects.append('R %d %08X' % (int(me.group(1)), parse_int(me.group(2)) & 0xFFFFFFFF))
        mm = re.match(r'EXPECT\s+M\[\s*(\S+)\s*\]\s*=\s*(\S+)', c, re.I)
        if mm:
            expects.append('M %d %08X' % (parse_int(mm.group(1)), parse_int(mm.group(2)) & 0xFFFFFFFF))
        code = code.strip()
        while True:
            ml = re.match(r'(\w+)\s*:\s*(.*)', code)
            if not ml:
                break
            labels[ml.group(1)] = 4 * len(insts)
            code = ml.group(2).strip()
        if code:
            insts.append(code)

    words = []
    for idx, ins in enumerate(insts):
        try:
            words.append(encode(ins, 4 * idx, labels))
        except ValueError as e:
            sys.exit('%s: lenh %d "%s": %s' % (path, idx, ins, e))
    if len(words) > MEM_WORDS:
        sys.exit('%s: chuong trinh qua dai' % path)

    base = os.path.splitext(path)[0]
    with open(base + '.hex', 'w') as f:
        for w in words:
            f.write('%08X\n' % w)
    with open(base + '_dmem.hex', 'w') as f:
        for i in range(MEM_WORDS):
            f.write('%08X\n' % dmem.get(i, 0))
    with open(base + '_exp.txt', 'w') as f:
        for e in expects:
            f.write(e + '\n')
    print('%s: %d lenh, %d dmem, %d expect' % (path, len(words), len(dmem), len(expects)))
    return words


if __name__ == '__main__':
    if len(sys.argv) == 3 and sys.argv[1] == '--all':
        d = sys.argv[2]
        for fn in sorted(os.listdir(d)):
            if fn.endswith('.s'):
                assemble(os.path.join(d, fn))
    elif len(sys.argv) == 2:
        assemble(sys.argv[1])
    else:
        print('usage: asm.py file.s | asm.py --all dir')
