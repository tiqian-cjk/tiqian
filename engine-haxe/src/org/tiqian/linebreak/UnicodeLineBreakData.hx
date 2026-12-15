package org.tiqian.linebreak;


@:build(DataTables.rangesField("engine-haxe/data/line-break-class-ranges.txt", "RANGES"))
class UnicodeLineBreakData {
    public static final CLASS_MASK:Int = 0x3F;
    public static final EAST_ASIAN:Int = 0x40;
    public static final INITIAL_QUOTE:Int = 0x80;
    public static final FINAL_QUOTE:Int = 0x100;
    public static final COMPLEX_MARK:Int = 0x200;
    public static final UNASSIGNED_PICTOGRAPH:Int = 0x400;
    public static final AI:Int = 0x00;
    public static final AK:Int = 0x01;
    public static final AL:Int = 0x02;
    public static final AP:Int = 0x03;
    public static final AS:Int = 0x04;
    public static final B2:Int = 0x05;
    public static final BA:Int = 0x06;
    public static final BB:Int = 0x07;
    public static final BK:Int = 0x08;
    public static final CB:Int = 0x09;
    public static final CJ:Int = 0x0A;
    public static final CL:Int = 0x0B;
    public static final CM:Int = 0x0C;
    public static final CP:Int = 0x0D;
    public static final CR:Int = 0x0E;
    public static final EB:Int = 0x0F;
    public static final EM:Int = 0x10;
    public static final EX:Int = 0x11;
    public static final GL:Int = 0x12;
    public static final H2:Int = 0x13;
    public static final H3:Int = 0x14;
    public static final HH:Int = 0x15;
    public static final HL:Int = 0x16;
    public static final HY:Int = 0x17;
    public static final ID:Int = 0x18;
    public static final IN:Int = 0x19;
    public static final IS:Int = 0x1A;
    public static final JL:Int = 0x1B;
    public static final JT:Int = 0x1C;
    public static final JV:Int = 0x1D;
    public static final LF:Int = 0x1E;
    public static final NL:Int = 0x1F;
    public static final NS:Int = 0x20;
    public static final NU:Int = 0x21;
    public static final OP:Int = 0x22;
    public static final PO:Int = 0x23;
    public static final PR:Int = 0x24;
    public static final QU:Int = 0x25;
    public static final RI:Int = 0x26;
    public static final SA:Int = 0x27;
    public static final SG:Int = 0x28;
    public static final SP:Int = 0x29;
    public static final SY:Int = 0x2A;
    public static final VF:Int = 0x2B;
    public static final VI:Int = 0x2C;
    public static final WJ:Int = 0x2D;
    public static final XX:Int = 0x2E;
    public static final ZW:Int = 0x2F;
    public static final ZWJ:Int = 0x30;

    // Index the static table in place. Passing it as Array<Int> copies it on the Web.
    public static function lookup(cp:Int):Int {
        var low = 0;
        var high = Std.int(RANGES.length / 3) - 1;
        while (low <= high) {
            final middle = (low + high) >> 1;
            final base = middle * 3;
            if (cp < RANGES[base])
                high = middle - 1;
            else if (cp > RANGES[base + 1])
                low = middle + 1;
            else
                return RANGES[base + 2];
        }
        return XX;
    }
}
