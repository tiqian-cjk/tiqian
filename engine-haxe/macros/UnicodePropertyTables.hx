#if macro
import haxe.macro.Context;
import haxe.macro.Expr;
import sys.io.File;

/** Merge the Unicode properties at their range boundaries, without expanding the code space. */
class UnicodePropertyTables {
    static inline final LIMIT = 0x110000;
    static inline final PAGE_SIZE = 256;
    static inline final GROUP_SIZE = 16;
    static inline final SCRIPT_SHIFT = 21;
    static inline final XX = 0x2E;

    macro public static function build():Array<Field> {
        final fields = Context.getBuildFields();
        final changes = new Map<Int, Int>();
        final scripts = [0];
        readRanges(changes, "line-break-class", 0, 11, XX);
        readRanges(changes, "grapheme-break", 11, 6, 0);
        readRanges(changes, "font-script-class", 17, 3, 0);
        readRanges(changes, "latin-uppercase", 20, 1, 0);
        readRanges(changes, "script", SCRIPT_SHIFT, 8, 0, scripts);

        // Each page ends with an inclusive bound of 255, even in unassigned planes.
        for (page in 0...Std.int(LIMIT / PAGE_SIZE) + 1) {
            final start = page * PAGE_SIZE;
            if (!changes.exists(start))
                changes.set(start, 0);
        }
        final cuts = [for (cp => delta in changes) if (delta != 0 || cp % PAGE_SIZE == 0) cp];
        cuts.sort((a, b) -> a - b);
        // Index zero also covers inputs outside the Unicode code space.
        final records = [XX];
        final recordIds = new Map<Int, Int>();
        recordIds.set(XX, 0);
        final ascii = [];
        final ends = [];
        final ids = [];
        final offsets = [0];
        final pageIds = new Map<String, Int>();
        final pages = [];
        final groupOffsets = new Map<String, Int>();
        final groups = [];
        var page = [];
        var group = [];
        var packed = XX;
        for (i in 0...cuts.length - 1) {
            packed ^= changes.get(cuts[i]);
            var id = recordIds.get(packed);
            if (id == null) {
                id = records.length;
                records.push(packed);
                recordIds.set(packed, id);
            }
            final end = cuts[i + 1] - 1;
            while (ascii.length <= end && ascii.length < 128)
                ascii.push(id);
            page.push(end % PAGE_SIZE);
            page.push(id);
            if ((end + 1) % PAGE_SIZE != 0)
                continue;

            final pageKey = page.join(",");
            if (!pageIds.exists(pageKey)) {
                pageIds.set(pageKey, offsets.length - 1);
                // Separate columns preserve repeated values for gzip and Brotli.
                for (j in 0...Std.int(page.length / 2)) {
                    ends.push(page[j * 2]);
                    ids.push(page[j * 2 + 1]);
                }
                offsets.push(ends.length);
            }
            group.push(pageIds.get(pageKey));
            page = [];
            if (group.length == GROUP_SIZE) {
                final key = group.join(",");
                if (!groupOffsets.exists(key)) {
                    groupOffsets.set(key, pages.length);
                    for (index in group)
                        pages.push(index);
                }
                groups.push(groupOffsets.get(key));
                group = [];
            }
        }
        // One data table lets the Kotlin backend split large initializers across
        // methods. Separate fields would all share a single JVM class initializer.
        final pos = Context.currentPos();
        final entries:Array<Expr> = [];
        function column(name:String, values:Array<Int>):Void {
            fields.push({
                name: name,
                access: [APrivate, AStatic, AInline],
                kind: FVar(macro :Int, macro $v{entries.length}),
                pos: pos
            });
            for (value in values)
                entries.push({expr: EConst(CInt(Std.string(value))), pos: pos});
        }
        column("GROUPS", groups);
        column("PAGES", pages);
        column("OFFSETS", offsets);
        column("ASCII", ascii);
        column("ENDS", ends);
        column("IDS", ids);
        column("PROPERTIES", [for (r in records) r & ((1 << SCRIPT_SHIFT) - 1)]);
        column("SCRIPT_IDS", [for (r in records) r >> SCRIPT_SHIFT]);
        column("SCRIPTS", scripts);
        fields.push({
            name: "DATA",
            access: [APrivate, AStatic, AFinal],
            kind: FVar(macro :Array<Int>, {expr: EArrayDecl(entries), pos: pos}),
            pos: pos
        });
        return fields;
    }

    static function readRanges(changes:Map<Int, Int>, name:String, shift:Int, bits:Int, fallback:Int, ?scripts:Array<Int>):Void {
        final path = 'engine-haxe/data/$name-ranges.txt';
        final pos = Context.currentPos();
        Context.registerModuleDependency(Context.getLocalModule(), path);
        final pattern = ~/^([0-9a-fA-F]{1,6})\s+([0-9a-fA-F]{1,6})\s+([0-9a-fA-F]{1,8})$/;
        var previous = -1;
        var lineNumber = 0;
        for (raw in File.getContent(path).split("\n")) {
            lineNumber++;
            final line = StringTools.trim(raw.split("#")[0]);
            if (line == "")
                continue;
            if (!pattern.match(line))
                Context.fatalError('$path:$lineNumber: expected three hexadecimal fields', pos);
            final start = Std.parseInt("0x" + pattern.matched(1));
            final end = Std.parseInt("0x" + pattern.matched(2));
            var value = Std.parseInt("0x" + pattern.matched(3));
            if (start <= previous || start > end || end >= LIMIT)
                Context.fatalError('$path:$lineNumber: invalid or overlapping range', pos);
            previous = end;
            if (scripts != null) {
                var index = scripts.indexOf(value);
                if (index < 0) {
                    index = scripts.length;
                    scripts.push(value);
                }
                value = index;
            }
            if (value < 0 || value >= (1 << bits))
                Context.fatalError('$path:$lineNumber: value exceeds $bits bits', pos);
            // XOR toggles this field between its default and its value. Adjacent ranges
            // and simultaneous changes in other fields share one boundary.
            final delta = (value ^ fallback) << shift;
            for (cp in [start, end + 1])
                changes.set(cp, (changes.exists(cp) ? changes.get(cp) : 0) ^ delta);
        }
        if (previous < 0)
            Context.fatalError('$path: no ranges', pos);
    }
}
#end
