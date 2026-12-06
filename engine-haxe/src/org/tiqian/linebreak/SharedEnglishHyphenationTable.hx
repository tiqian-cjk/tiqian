package org.tiqian.linebreak;

import org.tiqian.linebreak.EnglishHyphenationPatterns.EnglishHyphenationTableData;

/**
 * `SharedEnglishHyphenationTable`: the en-US `PackedHyphenationTable` that every
 * `EnglishHyphenation.enUs()` hyphenator reads. The table does not change after its constructor
 * has scanned the token offsets, so engines on different threads read it without a lock, and an
 * engine created per paragraph (the Web prepared-paragraph path) does not rescan the pattern
 * sequence. The field is a static `new` form: Swift initializes it once on first access, Kotlin
 * when the class loads, Dart on first access, the Rust target once per thread (its statics are
 * thread-local), and TypeScript when the module loads.
 *
 * The holder is its own module and only this module imports `EnglishHyphenationPatterns`, so the
 * TypeScript target has initialized the pattern data before this initializer reads it.
 */
class SharedEnglishHyphenationTable {
    public static final value:PackedHyphenationTable = new PackedHyphenationTable(new EnglishHyphenationTableData());
}
