package org.tiqian.shared.snapshot;

/** Both Web hosts classify displayed text after whitespace projection (ADR 0039). */
class TechnicalBreaks {
    public static function resolve(text:String, spans:Array<BreakSourceSpan>):Array<TechnicalRange> {
        final result:Array<TechnicalRange> = [];
        final ends:Array<Int> = [];
        final modes:Array<Bool> = [];
        var start = 0;
        var index = 0;

        // Close a child before visiting its sibling. Resume the enclosing policy
        // after an explicit override, keeping adjacent independent links separate.
        while (index < spans.length || ends.length > 0) {
            final depth = ends.length;
            final active = depth > 0 && modes[depth - 1];
            if (depth > 0 && (index == spans.length || ends[depth - 1] <= spans[index].start)) {
                final end = ends[depth - 1];
                ends.pop();
                modes.pop();
                final resume = modes.length > 0 && modes[modes.length - 1];
                if (active && !resume && start < end) result.push({start: start, end: end});
                if (!active && resume) start = end;
                continue;
            }

            // An explicit parent policy outranks implicit child code. An implicit
            // prose link contributes no range, so its code children still apply.
            final span = spans[index];
            index++;
            final forced = span.policy == "technical" || span.policy == "prose";
            if (!forced && ends.length > 0) continue;
            final technical = forced ? span.policy == "technical" :
                span.code || isTechnicalLabel(text.substring(span.start, span.end));
            if (!forced && !technical) continue;

            // Only a change of policy splits an enclosing technical range.
            if (active && !technical && start < span.start) result.push({start: start, end: span.start});
            if (!active && technical) start = span.start;
            ends.push(span.end);
            modes.push(technical);
        }
        return result;
    }

    static function isTechnicalLabel(label:String):Bool {
        // Ordinary words, product names and bare dotted names stay with the engine.
        if (label.length < 2) return false;
        for (i in 0...label.length) {
            final c = label.charCodeAt(i);
            if (c <= 32 || c == 160 || c == 12288) return false;
        }

        // Require a path prefix or drive root. A slash between words is ambiguous.
        final first = label.charCodeAt(0);
        if (first == 47 || StringTools.startsWith(label, "\\\\")) return true;
        if (StringTools.startsWith(label, "./") || StringTools.startsWith(label, "../") || StringTools.startsWith(label, "~/")) return true;
        final drive = (first >= 65 && first <= 90) || (first >= 97 && first <= 122);
        if (drive && label.length >= 3 && label.charAt(1) == ":" && (label.charAt(2) == "\\" || label.charAt(2) == "/")) return true;

        // A visible scheme or www prefix identifies a URL independently of href.
        final prefix = label.substring(0, 8).toLowerCase();
        if ((StringTools.startsWith(prefix, "http://") && label.length > 7) ||
            (prefix == "https://" && label.length > 8) ||
            (StringTools.startsWith(prefix, "ftp://") && label.length > 6)) return true;
        if (StringTools.startsWith(prefix, "www.") && hasDomain(label, 4)) return true;

        // A mailbox needs one @, a local part and a dotted domain.
        final at = label.indexOf("@");
        return at > 0 && label.indexOf("@", at + 1) < 0 && hasDomain(label, at + 1);
    }

    static function hasDomain(label:String, start:Int):Bool {
        final dot = label.indexOf(".", start);
        return dot > start && dot + 1 < label.length && label.charAt(dot + 1) != ".";
    }
}
