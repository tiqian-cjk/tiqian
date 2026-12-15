package org.tiqian.font;

enum FontRole {
    CjkText;
    CjkPunctuation;
    /** Left-to-right non-East-Asian letters and ASCII digits and punctuation.
     * Excludes right-to-left scripts and dictionary-based (SA) scripts.
     * Font selection is independent of ParagraphShapingStage.isLetter. */
    WesternText;
    Symbol;
    Emoji;
    Unknown;
}
