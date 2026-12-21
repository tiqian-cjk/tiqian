package org.tiqian.layout;
import org.tiqian.clreq.ClreqPunctuationPolicies;
import org.tiqian.clreq.PunctuationClass;
import org.tiqian.clreq.PunctuationGluePlacement;
import org.tiqian.core.TextRange;
import org.tiqian.core.TiqianError;
import org.tiqian.layout.PunctuationModel.PunctuationAtom;
import org.tiqian.layout.PunctuationModel.PunctuationAtomBuilder;
import org.tiqian.layout.PunctuationModel.PunctuationSpacingCompressor;
import std.Result;

class PunctuationSpacingRuleTestSupport {
    public static final em:Float = 16.0;
    public static final builder:PunctuationAtomBuilder = new PunctuationAtomBuilder(PunctuationGluePlacement.MainlandSimplified);
    public static final compressor:PunctuationSpacingCompressor = new PunctuationSpacingCompressor();

    public static function atom(char:String, index:Int):Result<PunctuationAtom, TiqianError> {
        final a = builder.build(char, ResultTools.propagate(TextRange.create(index, index + 1)), em);
        if (a == null)
            return Ok(ResultTools.propagate(Err(InvalidArgument("atom build returned null for " + char))));
        final polClass = ClreqPunctuationPolicies.classify(char);
        if (polClass == PunctuationClass.Other)
            return Ok(ResultTools.propagate(Err(InvalidArgument("unexpected punctuation class for " + char))));
        return Ok(ResultTools.propagate(Ok(a)));
    }
}
