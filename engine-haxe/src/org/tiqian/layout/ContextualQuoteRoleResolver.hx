package org.tiqian.layout;

using std.Functional;

import org.tiqian.core.TiqianError;
import org.tiqian.core.UnicodeEastAsianSpacing;
import org.tiqian.core.UnicodeScriptEvidence;
import org.tiqian.core.UnicodeScriptEvidenceClassifier;
import org.tiqian.core.UnicodeNumber;
import org.tiqian.core.UnicodeWordCharacter;
import org.tiqian.font.FontRole;
import org.tiqian.font.FontRoleContext;
import org.tiqian.layout.QuotePairAnalyzer.QuotePair;
import org.tiqian.layout.QuotePairAnalyzer.QuoteRoleDecision;
import std.Result;
import std.SortedMap;
import std.SortedSet;

class ContextualQuoteRoleResolver {
    private final text:String;
    private final pairs:Array<QuotePair>;
    private final context:FontRoleContext;
    private final pairByOpen:SortedMap<Int, QuotePair>;
    private final pairByClose:SortedMap<Int, QuotePair>;
    private final parentByPair:SortedMap<Int, Null<QuotePair>>;

    public function new(text:String, pairs:Array<QuotePair>, context:FontRoleContext) {
        this.text = text;
        this.pairs = pairs;
        this.context = context;
        final openBuilder = SortedMap.builder();
        final closeBuilder = SortedMap.builder();
        var pi:Int = 0;
        while (pi < pairs.length) {
            final pair = pairs[pi];
            pi++;
            openBuilder.put(pair.openIndex, pair);
            closeBuilder.put(pair.closeIndex, pair);
        }
        pairByOpen = openBuilder.build();
        pairByClose = closeBuilder.build();
        final parentBuilder = SortedMap.builder();
        pi = 0;
        while (pi < pairs.length) {
            final pair = pairs[pi];
            pi++;
            parentBuilder.put(pair.openIndex, findParent(pair));
        }
        parentByPair = parentBuilder.build();
    }

    public function resolve():Result<Array<QuoteRoleDecision>, TiqianError> {
        final decisions:Array<QuoteRoleDecision> = [];
        final resolvedPairs:SortedMapBuilder<Int, FontRole> = SortedMap.builder();
        final ordered:Array<QuotePair> = pairs.sortedBy(function(pair:QuotePair):Int return pair.openIndex);
        var oi:Int = 0;
        while (oi < ordered.length) {
            final pair = ordered[oi];
            oi++;
            final resolution:Resolution = ResultTools.propagate(resolvePair(pair, resolvedPairs));
            resolvedPairs.put(pair.openIndex, resolution.role);
            decisions.push(new QuoteRoleDecision(pair.openIndex, resolution.role, resolution.source, resolution.reason));
            decisions.push(new QuoteRoleDecision(pair.closeIndex, resolution.role, resolution.source, resolution.reason));
        }

        final pairedIndicesBuilder = SortedSet.builder();
        var pi:Int = 0;
        while (pi < pairs.length) {
            final pair = pairs[pi];
            pi++;
            pairedIndicesBuilder.put(pair.openIndex);
            pairedIndicesBuilder.put(pair.closeIndex);
        }
        final pairedIndices:SortedSet<Int> = pairedIndicesBuilder.build();
        for (index in 0...text.length) {
            if (pairedIndices.has(index) || !isAmbiguousCurlyQuote(text.charCodeAt(index)))
                continue;
            final resolution:Resolution = ResultTools.propagate(resolveUnmatched(index));
            decisions.push(new QuoteRoleDecision(index, resolution.role, resolution.source, resolution.reason));
        }
        final sorted = decisions.sortedBy(function(d:QuoteRoleDecision):Int return d.index);
        return Ok(sorted);
    }

    private function resolvePair(pair:QuotePair, resolvedPairs:SortedMapBuilder<Int, FontRole>):Result<Resolution, TiqianError> {
        final parent:Null<QuotePair> = parentByPair.get(pair.openIndex);
        final enclosingStart:Int = parent == null ? 0 : parent.openIndex + 1;
        final enclosingEnd:Int = parent == null ? text.length : parent.closeIndex;
        final outerEvidence:ScriptEvidence = new ScriptEvidence(this);
        ResultTools.propagate(outerEvidence.addRange(enclosingStart, pair.openIndex));
        ResultTools.propagate(outerEvidence.addRange(pair.closeIndex + 1, enclosingEnd));
        final contentEvidence:ScriptEvidence = new ScriptEvidence(this);
        ResultTools.propagate(contentEvidence.addRange(pair.openIndex + 1, pair.closeIndex));

        if (charAt(pair.openIndex - 1) != null
            && isAsciiSpaceOrTab(charAt(pair.openIndex - 1))
            && contentEvidence.hasWestern
            && !contentEvidence.hasCjk) {
            return Ok(new Resolution(FontRole.WesternText, "DelimitedWesternQuotationRun", "whitespace-delimited-wholly-western-quotation"));
        }
        if (ResultTools.propagate(isNonCjkWordInternalQuotePair(pair))) {
            return Ok(new Resolution(FontRole.WesternText, "NonCjkWordInternalQuotePair", "non-cjk-word-internal-quotation"));
        }
        final outerRole:Null<FontRole> = outerEvidence.unambiguousRole();
        if (outerRole != null) {
            return Ok(new Resolution(outerRole, "PairedPunctuationOuterScriptContext", "quote-pair-inherits-enclosing-level-script"));
        }
        if (outerEvidence.isMixed)
            return Ok(paragraphLanguageResolution("mixed-enclosing-level-script"));
        if (parent != null) {
            final enclosingRole:Null<FontRole> = resolvedPairs.get(parent.openIndex);
            if (enclosingRole != null)
                return Ok(new Resolution(enclosingRole, "PairedPunctuationEnclosingQuoteContext", "quote-pair-inherits-enclosing-quotation"));
        }
        final contentRole:Null<FontRole> = contentEvidence.unambiguousRole();
        if (contentRole != null)
            return Ok(new Resolution(contentRole, "PairedPunctuationContentScriptContext", "quoted-content-script"));
        return Ok(paragraphLanguageResolution(contentEvidence.isMixed ? "mixed-quoted-content" : "no-strong-script-context"));
    }

    private function resolveUnmatched(index:Int):Result<Resolution, TiqianError> {
        if (text.charCodeAt(index) == 0x2019 && ResultTools.propagate(isNonCjkInWordApostrophe(index)))
            return Ok(new Resolution(FontRole.WesternText, "NonCjkInWordApostrophe", "non-cjk-in-word-apostrophe"));
        if (ResultTools.propagate(isDigitBoundClosingQuote(index)))
            return Ok(new Resolution(FontRole.WesternText, "NumericPrimeUnmatchedQuote", "digit-bound-unmatched-quote-as-prime"));
        final leftRole:Null<FontRole> = ResultTools.propagate(nearestStrongScriptRole(index - 1, -1));
        final rightRole:Null<FontRole> = ResultTools.propagate(nearestStrongScriptRole(index + 1, 1));
        if (isAsciiSpaceOrTab(charAt(index - 1)) && rightRole == FontRole.WesternText)
            return Ok(new Resolution(FontRole.WesternText, "DelimitedUnmatchedWesternQuote", "whitespace-delimited-unmatched-western-quote"));
        if (leftRole != null && (rightRole == null || rightRole == leftRole))
            return Ok(new Resolution(leftRole, "UnmatchedQuoteSurroundingScriptContext", "unmatched-quote-surrounding-script"));
        if (rightRole != null && leftRole == null)
            return Ok(new Resolution(rightRole, "UnmatchedQuoteSurroundingScriptContext", "unmatched-quote-surrounding-script"));
        final reason:String = leftRole != null && rightRole != null ? "conflicting-unmatched-quote-context" : "no-unmatched-quote-context";
        return Ok(paragraphLanguageResolution(reason));
    }

    private function nearestStrongScriptRole(startIndex:Int, direction:Int):Result<Null<FontRole>, TiqianError> {
        var index:Int = startIndex;
        while (index >= 0 && index < text.length) {
            if (direction < 0) {
                final pair:Null<QuotePair> = pairByClose.get(index);
                if (pair != null) {
                    index = pair.openIndex - 1;
                    continue;
                }
            } else {
                final pair:Null<QuotePair> = pairByOpen.get(index);
                if (pair != null) {
                    index = pair.closeIndex + 1;
                    continue;
                }
            }
            final scalarStart:Int = direction < 0
                && isLowSurrogate(text.charCodeAt(index))
                && index > 0
                && isHighSurrogate(text.charCodeAt(index - 1)) ? index - 1 : index;
            final length:Int = codePointLengthAt(scalarStart, text.length);
            final role:Null<FontRole> = ResultTools.propagate(strongScriptRole(scalarStart, length));
            if (role != null)
                return Ok(role);
            index = direction < 0 ? scalarStart - 1 : scalarStart + length;
        }
        return Ok(null);
    }

    private function paragraphLanguageResolution(reason:String):Resolution {
        final role:FontRole = UnicodeEastAsianSpacing.isChineseLanguageContext(context.locale) ? FontRole.CjkPunctuation : FontRole.WesternText;
        return new Resolution(role, "ParagraphLanguageQuoteContext", reason + "; paragraph-language=" + context.locale);
    }

    private function findParent(pair:QuotePair):Null<QuotePair> {
        var result:Null<QuotePair> = null;
        var ci:Int = 0;
        while (ci < pairs.length) {
            final candidate = pairs[ci];
            ci++;
            if (candidate != pair
                && candidate.openIndex < pair.openIndex
                && candidate.closeIndex > pair.closeIndex
                && (result == null || candidate.closeIndex - candidate.openIndex < result.closeIndex - result.openIndex))
                result = candidate;
        }
        return result;
    }

    private function strongScriptRole(index:Int, length:Int):Result<Null<FontRole>, TiqianError> {
        switch (UnicodeScriptEvidenceClassifier.classify(codePointAt(index, index + length))) {
            case Ok(ev):
                switch (ev) {
                    case UnicodeScriptEvidence.EastAsian:
                        return Ok(FontRole.CjkPunctuation);
                    case UnicodeScriptEvidence.Other:
                        return Ok(FontRole.WesternText);
                    case UnicodeScriptEvidence.Neutral:
                        return Ok(null);
                }
            case Err(e):
                return Err(e);
        }
    }

    private function isNonCjkInWordApostrophe(index:Int):Result<Bool, TiqianError> {
        final before:Null<Int> = codePointBefore(index);
        final after:Null<Int> = codePointAtOrNull(index + 1);
        if (before == null || after == null)
            return Ok(false);
        if (!ResultTools.propagate(isNonCjkWordCharacter(before)) || !ResultTools.propagate(isNonCjkWordCharacter(after)))
            return Ok(false);
        if (ResultTools.propagate(isNonCjkNonNumericWordCharacter(before)))
            return Ok(true);
        return isNonCjkNonNumericWordCharacter(after);
    }

    private function isDigitBoundClosingQuote(index:Int):Result<Bool, TiqianError> {
        final before:Null<Int> = codePointBefore(index);
        if ((text.charCodeAt(index) != 0x2019 && text.charCodeAt(index) != 0x201D) || before == null)
            return Ok(false);
        return UnicodeNumber.contains(before);
    }

    private function isNonCjkWordInternalQuotePair(pair:QuotePair):Result<Bool, TiqianError> {
        final before:Null<Int> = codePointBefore(pair.openIndex);
        final after:Null<Int> = codePointAtOrNull(pair.closeIndex + 1);
        if (before == null || after == null)
            return Ok(false);
        if (!ResultTools.propagate(isNonCjkNonNumericWordCharacter(before)) || !ResultTools.propagate(isNonCjkNonNumericWordCharacter(after)))
            return Ok(false);
        var index:Int = pair.openIndex + 1;
        while (index < pair.closeIndex) {
            final codePoint:Null<Int> = codePointAtOrNull(index);
            if (codePoint == null || !ResultTools.propagate(isNonCjkWordCharacter(codePoint)))
                return Ok(false);
            index += codePoint > 0xFFFF ? 2 : 1;
        }
        return Ok(true);
    }

    private function isNonCjkWordCharacter(codePoint:Int):Result<Bool, TiqianError> {
        if (!ResultTools.propagate(UnicodeWordCharacter.contains(codePoint)))
            return Ok(false);
        switch (UnicodeScriptEvidenceClassifier.classify(codePoint)) {
            case Ok(ev):
                return Ok(ev != UnicodeScriptEvidence.EastAsian);
            case Err(e):
                return Err(e);
        }
    }

    private function isNonCjkNonNumericWordCharacter(codePoint:Int):Result<Bool, TiqianError> {
        if (!ResultTools.propagate(isNonCjkWordCharacter(codePoint)) || isFullwidth(codePoint))
            return Ok(false);
        switch (UnicodeNumber.contains(codePoint)) {
            case Ok(v):
                return Ok(!v);
            case Err(e):
                return Err(e);
        }
    }

    private function isFullwidth(codePoint:Int):Bool
        return codePoint == 0x3000 || (codePoint >= 0xFF01 && codePoint <= 0xFF60) || (codePoint >= 0xFFE0 && codePoint <= 0xFFE6);

    private static function isAmbiguousCurlyQuote(codePoint:Int):Bool
        return codePoint == 0x2018 || codePoint == 0x2019 || codePoint == 0x201C || codePoint == 0x201D;

    private static function isAsciiSpaceOrTab(codePoint:Null<Int>):Bool
        return codePoint != null && (codePoint == 0x20 || codePoint == 0x09);

    private static function isHighSurrogate(codePoint:Int):Bool
        return codePoint >= 0xD800 && codePoint <= 0xDBFF;

    private static function isLowSurrogate(codePoint:Int):Bool
        return codePoint >= 0xDC00 && codePoint <= 0xDFFF;

    private function charAt(index:Int):Null<Int>
        return index >= 0 && index < text.length ? text.charCodeAt(index) : null;

    private function codePointAt(index:Int, end:Int):Int {
        final high:Int = text.charCodeAt(index);
        if (!isHighSurrogate(high) || index + 1 >= end)
            return high;
        final low:Int = text.charCodeAt(index + 1);
        return isLowSurrogate(low) ? 0x10000 + ((high - 0xD800) << 10) + low - 0xDC00 : high;
    }

    private function codePointLengthAt(index:Int, end:Int):Int
        return isHighSurrogate(text.charCodeAt(index)) && index + 1 < end && isLowSurrogate(text.charCodeAt(index + 1)) ? 2 : 1;

    private function codePointBefore(index:Int):Null<Int> {
        if (index <= 0)
            return null;
        final low:Int = text.charCodeAt(index - 1);
        if (!isLowSurrogate(low) || index < 2)
            return low;
        final high:Int = text.charCodeAt(index - 2);
        return isHighSurrogate(high) ? 0x10000 + ((high - 0xD800) << 10) + low - 0xDC00 : low;
    }

    private function codePointAtOrNull(index:Int):Null<Int>
        return index < 0 || index >= text.length ? null : codePointAt(index, text.length);
}

// Kotlin declares ScriptEvidence as a private inner class reading the
// resolver's private members (pairByOpen, codePointLengthAt,
// strongScriptRole). Haxe private members are class-visible only, so this
// module-private mirror carries an @:access grant for the same reach.

@:access(org.tiqian.layout.ContextualQuoteRoleResolver)
private class ScriptEvidence {
    public var hasCjk:Bool = false;
    public var hasWestern:Bool = false;
    public var isMixed(get, never):Bool;

    private function get_isMixed():Bool
        return hasCjk && hasWestern;

    private final resolver:ContextualQuoteRoleResolver;

    public function new(resolver:ContextualQuoteRoleResolver) {
        this.resolver = resolver;
    }

    public function addRange(start:Int, end:Int):Result<Bool, TiqianError> {
        var index:Int = start;
        while (index < end) {
            final nested:Null<QuotePair> = resolver.pairByOpen.get(index);
            if (nested != null && nested.closeIndex < end) {
                index = nested.closeIndex + 1;
                continue;
            }
            final length:Int = resolver.codePointLengthAt(index, end);
            final role:Null<FontRole> = ResultTools.propagate(resolver.strongScriptRole(index, length));
            if (role == FontRole.CjkPunctuation)
                hasCjk = true;
            else if (role == FontRole.WesternText)
                hasWestern = true;
            index += length;
        }
        return Ok(true);
    }

    public function unambiguousRole():Null<FontRole>
        return hasCjk && !hasWestern ? FontRole.CjkPunctuation : hasWestern && !hasCjk ? FontRole.WesternText : null;
}

private class Resolution {
    public final role:FontRole;
    public final source:String;
    public final reason:String;

    public function new(role:FontRole, source:String, reason:String) {
        this.role = role;
        this.source = source;
        this.reason = reason;
    }
}
