package org.tiqian.linebreak;

/**
 * `SharedEnglishHyphenationTable`: the en-US `PackedHyphenationTable` that every
 * `EnglishHyphenation.enUs()` hyphenator reads. The table does not change after its constructor
 * has scanned the token offsets, so engines on different threads read it without a lock, and an
 * engine created per paragraph (the Web prepared-paragraph path) does not rescan the pattern
 * sequence.
 *
 * boring accepts only null, literal, array and `new` forms as static field initializers, so the
 * static field holds an instance of this class and its constructor calls
 * `EnglishHyphenationPatterns.table()`. Swift initializes `instance` once on first access, Kotlin
 * when the class loads, Dart on first access, TypeScript when the module loads, and the Rust
 * target once per thread (its statics are thread-local).
 *
 * The holder is its own module and `EnglishHyphenationPatterns` does not import it, so the
 * TypeScript target has initialized the pattern data before this initializer reads it.
 */
class SharedEnglishHyphenationTable {
    public static final instance:SharedEnglishHyphenationTable = new SharedEnglishHyphenationTable();

    public final table:PackedHyphenationTable;

    public function new() {
        this.table = EnglishHyphenationPatterns.table();
    }
}
