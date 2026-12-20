package org.tiqian.layout;

using std.Functional;

import org.tiqian.core.Cluster;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import org.tiqian.core.RoleOverrideInfo;
import std.Result;
import org.tiqian.font.FontRole;
import org.tiqian.font.FontPolicy.FontDecision;
import org.tiqian.font.FontRoleContext;
import org.tiqian.font.FontRoleContext.FontRoleClassifier;
import org.tiqian.font.UnicodeEmojiData;
import org.tiqian.font.UnicodeEmojiStyleVariationData;
import org.tiqian.core.UnicodeEmojiModifierBaseData;
import org.tiqian.clreq.ClreqProfile;
import org.tiqian.core.UnicodeCombiningMarkData;
import org.tiqian.linebreak.LineBreakFns;
import std.SortedMap;

@:dataClass class ResolvedClusterRange {
    public final range:TextRange;
    public final role:FontRole;
    public final mandatoryBreak:Bool;
    public final zeroWidthSoftBreak:Bool;
    public final roleOverride:Null<RoleOverrideInfo>;

    public function new(range:TextRange, role:FontRole, ?mandatoryBreak:Null<Bool>, ?zeroWidthSoftBreak:Null<Bool>, ?roleOverride:Null<RoleOverrideInfo>) {
        this.range = range;
        this.role = role;
        this.mandatoryBreak = mandatoryBreak == null ? false : mandatoryBreak;
        this.zeroWidthSoftBreak = zeroWidthSoftBreak == null ? false : zeroWidthSoftBreak;
        this.roleOverride = roleOverride;
    }
}

class ClusterRoleResolution {
    public static function clusterRoleRanges(text:String, classifier:FontRoleClassifier, context:FontRoleContext, profile:ClreqProfile,
            spanBoundaries:std.SortedSet<Int>, emojiShapingBoundaries:std.SortedSet<Int>,
            ?inlineObjectsByStart:Null<SortedMap<Int, org.tiqian.core.InlineObjectSpan>>):Array<ResolvedClusterRange> {
        var fullRange:Null<TextRange> = null;
        switch (TextRange.create(0, text.length)) {
            case Ok(r): fullRange = r;
            case Err(_): fullRange = null;
        }
        if (fullRange == null)
            return [];
        final graphemes = org.tiqian.core.SourceInteractionBoundaries.sourceGraphemeBoundaries(text, fullRange);
        final out:Array<ResolvedClusterRange> = [];
        var index = 0;
        var gi = text.length == 0 ? 0 : 1;
        var gs = graphemes[0];
        var ge = gi < graphemes.length ? graphemes[gi] : text.length;
        while (index < text.length) {
            while (index >= ge && gi < graphemes.length - 1) {
                gs = ge;
                gi++;
                ge = graphemes[gi];
            }
            final io = inlineObjectsByStart == null ? null : inlineObjectsByStart.get(index);
            if (io != null) {
                out.push(new ResolvedClusterRange(io.range, FontRole.Unknown));
                index = io.range.end;
                continue;
            }
            final cp = ClusterRoleResolution.codePoint(text, index);
            final count = cp > 0xFFFF ? 2 : 1;
            final start = index;
            if (ClusterRoleResolution.isMandatory(text, index, cp)) {
                var end = (cp == 13 && index + 1 < text.length && text.charCodeAt(index + 1) == 10) ? index + 2 : index + count;
                switch (TextRange.create(start, end)) {
                    case Ok(mr): out.push(new ResolvedClusterRange(mr, FontRole.Unknown, true));
                    case Err(_): out.length;
                }
                index = end;
                continue;
            }
            if (LineBreakFns.isZeroWidthSpaceCodePoint(cp)) {
                switch (TextRange.create(start, index + count)) {
                    case Ok(zr): out.push(new ResolvedClusterRange(zr, FontRole.Unknown, false, true));
                    case Err(_): out.length;
                }
                index += count;
                continue;
            }
            var charRange:Null<TextRange> = null;
            switch (TextRange.create(start, start + count)) {
                case Ok(rr): charRange = rr;
                case Err(_): charRange = null;
            }
            if (charRange == null)
                break;
            final classified = classifier.classify(text, charRange, context);
            final promotion = ClusterRoleResolution.emojiPromotion(text, start, ge);
            final role = (classified == FontRole.Emoji || promotion != null) ? FontRole.Emoji : classified;
            final prev = out.length == 0 ? null : out[out.length - 1];
            final attached = role == FontRole.WesternText
                && ClusterRoleResolution.isAsciiPoint(cp)
                && prev != null
                && prev.role != FontRole.Unknown
                && !ClusterRoleResolution.isWs(text.charCodeAt(prev.range.end - 1))
                && prev.range.end == start;
            index += count;
            if (role == FontRole.Emoji) {
                var b = ge;
                var bi = 0;
                while (bi < emojiShapingBoundaries.size()) {
                    final k = emojiShapingBoundaries.at(bi);
                    if (k > start && k < ge && (b == ge || k < b))
                        b = k;
                    bi++;
                }
                index = b;
            } else if (role == FontRole.WesternText) {
                if (cp == 0x2014 || cp == 0x2026) {
                    // `ContextualDashEllipsisRunSegmentation`: a mark run resolved to the
                    // Latin face still forms its own cluster, keeping the code-point
                    // line-break classes' opportunities at the run boundary. The same
                    // profile coalesce set gates repeats on both faces.
                    if (ClusterRoleResolution.contains(profile.coalesceRepeatablePunctuation, cp)) {
                        while (index < text.length && !spanBoundaries.has(index) && ClusterRoleResolution.codePoint(text, index) == cp)
                            index += cp > 0xFFFF ? 2 : 1;
                    }
                } else if (attached) {
                    while (index < text.length
                        && !spanBoundaries.has(index)
                        && ClusterRoleResolution.isAsciiPoint(ClusterRoleResolution.codePoint(text, index)))
                        index += 1;
                } else {
                    while (index < text.length && !spanBoundaries.has(index)) {
                        final n = ClusterRoleResolution.codePoint(text, index);
                        var nr:Null<TextRange> = null;
                        switch (TextRange.create(index, index + (n > 0xFFFF ? 2 : 1))) {
                            case Ok(rr): nr = rr;
                            case Err(_): nr = null;
                        }
                        if (nr == null)
                            break;
                        if (n == 0x2014
                            || n == 0x2026
                            || classifier.classify(text, nr, context) != FontRole.WesternText
                            || ClusterRoleResolution.emojiPromotion(text, index, text.length) != null)
                            break;
                        index += n > 0xFFFF ? 2 : 1;
                    }
                }
            } else if (role == FontRole.CjkPunctuation && ClusterRoleResolution.contains(profile.coalesceRepeatablePunctuation, cp)) {
                while (index < text.length && !spanBoundaries.has(index) && ClusterRoleResolution.codePoint(text, index) == cp)
                    index += cp > 0xFFFF ? 2 : 1;
            }
            var graphemeIndex = gi;
            while (graphemeIndex < graphemes.length - 1 && graphemes[graphemeIndex] < index)
                graphemeIndex++;
            final graphemeEnd = graphemes[graphemeIndex];
            while (index < graphemeEnd && !spanBoundaries.has(index))
                index += ClusterRoleResolution.codePoint(text, index) > 0xFFFF ? 2 : 1;
            var r:Null<TextRange> = null;
            switch (TextRange.create(start, index)) {
                case Ok(rr): r = rr;
                case Err(_): r = null;
            }
            if (r == null)
                break;
            var roleInfo:Null<RoleOverrideInfo> = null;
            if (role == FontRole.Emoji && classified != FontRole.Emoji)
                roleInfo = new RoleOverrideInfo(r, text.substring(r.start, r.end), Std.string(classified), Std.string(role),
                    "UnicodeEmojiSequenceRolePromotion", promotion == null ? "EmojiPresentationCodePoint" : promotion);
            out.push(new ResolvedClusterRange(r, role, false, false, roleInfo));
        }
        return out;
    }

    public static function requireCoveredBy(clusters:Array<Cluster>, decisions:Array<FontDecision>):Result<Bool, TiqianError> {
        var ci = 0;
        var di = 0;
        while (di < decisions.length) {
            final d = decisions[di++];
            while (ci < clusters.length && clusters[ci].range.end <= d.range.start)
                ci++;
            var cursor = d.range.start;
            while (ci < clusters.length && clusters[ci].range.start < d.range.end) {
                final c = clusters[ci];
                if (!(c.range.start >= d.range.start && c.range.end <= d.range.end))
                    return Err(InvalidArgument("TextShaper returned cluster " + c.range
                        + " crossing " + d.range));
                if (c.range.start != cursor)
                    return Err(InvalidArgument("TextShaper returned non-contiguous clusters for "
                        + d.range + "; expected start=" + cursor + ", actual=" + c.range));
                cursor = c.range.end;
                ci++;
            }
            if (cursor != d.range.end)
                return Err(InvalidArgument("TextShaper must return clusters covering "
                    + d.range + "; coveredUntil=" + cursor));
        }
        return Ok(true);
    }

    static function codePoint(t:String, i:Int):Int {
        final h = t.charCodeAt(i);
        if (h < 0xD800 || h > 0xDBFF || i + 1 >= t.length)
            return h;
        final l = t.charCodeAt(i + 1);
        return l < 0xDC00 || l > 0xDFFF ? h : 0x10000 + ((h - 0xD800) << 10) + (l - 0xDC00);
    }

    static function isMandatory(t:String, i:Int, c:Int):Bool {
        return LineBreakFns.isMandatoryBreakCodePoint(c) && !(c == 10 && i > 0 && t.charCodeAt(i - 1) == 13);
    }

    static function contains(a:std.ReadOnlyArray<Int>, v:Int):Bool {
        var i = 0;
        while (i < a.length) {
            if (a[i] == v)
                return true;
            i++;
        }
        return false;
    }

    static function isVariation(c:Int):Bool {
        return c >= 0xFE00 && c <= 0xFE0F || c >= 0xE0100 && c <= 0xE01EF;
    }

    static function isCombining(c:Int):Bool {
        return c <= 0xFFFF && UnicodeCombiningMarkData.contains(c);
    }

    // Mirrors Kotlin Char.isWhitespace on the JVM: Character.isWhitespace || Character.isSpaceChar
    // (the union includes non-breaking spaces); copied from UnicodePunctuationBoundaryResolver.hx.
    static function isWs(cp:Int):Bool {
        return cp <= 0xFFFF
            && ((cp >= 9 && cp <= 13) || (cp >= 0x1C && cp <= 0x20) || cp == 0xA0 || cp == 0x1680 || (cp >= 0x2000 && cp <= 0x200A) || cp == 0x2028
                || cp == 0x2029 || cp == 0x202F || cp == 0x205F || cp == 0x3000);
    }

    static function isAsciiPoint(c:Int):Bool {
        return c == 44 || c == 46 || c == 59 || c == 58 || c == 33 || c == 63;
    }

    static function emojiPromotion(t:String, s:Int, e:Int):Null<String> {
        final b = codePoint(t, s);
        var n = s + (b > 0xFFFF ? 2 : 1);
        if ((b == 35 || b == 42 || b >= 48 && b <= 57)) {
            if (n < e && codePoint(t, n) == 0xFE0F)
                n++;
            if (n < e && codePoint(t, n) == 0x20E3)
                return "KeycapSequence";
        }
        if (UnicodeEmojiData.contains(b) && UnicodeEmojiStyleVariationData.contains(b) && n < e && codePoint(t, n) == 0xFE0F)
            return "EmojiStyleVariationSequence";
        if (UnicodeEmojiModifierBaseData.contains(b)) {
            while (n < e && (isCombining(codePoint(t, n)) || isVariation(codePoint(t, n))))
                n += codePoint(t, n) > 0xFFFF ? 2 : 1;
            final m = n < e ? codePoint(t, n) : -1;
            if (m >= 0x1F3FB && m <= 0x1F3FF)
                return "EmojiModifierSequence";
        }
        return null;
    }
}
