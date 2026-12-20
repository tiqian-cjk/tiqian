package org.tiqian.core;

import std.Result;

@:dataClass
class TextRange {
    public static function empty():TextRange {
        return new TextRange(0, 0);
    }
    public final start:Int;
    public final end:Int;

    public static function create(start:Int, end:Int):Result<TextRange, TiqianError> {
        if (start > end) {
            return Err(InvalidArgument("Start must not be greater than end."));
        }
        if (start < 0) {
            return Err(InvalidArgument("Start must not be negative."));
        }
        return Ok(new TextRange(start, end));
    }

    private function new(start:Int, end:Int) {
        this.start = start;
        this.end = end;
    }

    public var length(get, never):Int;

    public function get_length():Int {
        return end - start;
    }

    public var isEmpty(get, never):Bool;

    public function get_isEmpty():Bool {
        return length == 0;
    }
}
