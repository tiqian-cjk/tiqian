package org.tiqian.protocol;


/**
 * ECMAScript Number-stringification for plan JSON numbers (Stage1-P3).
 * Replaces three hand-written copies (research 5.3): the Kotlin commonMain
 * ecmaJsonNumber (PreparedParagraph.kt:418-550), the Rust js_compat.rs
 * js_number_string, and the engine Haxe PreparedParagraphFns.ecmaJsonNumber.
 *
 * The value is first rounded to binary32 and then printed the way JavaScript
 * prints that binary32 value widened to a double: the shortest decimal that
 * reads back as the same double, the closest one among equally short ones.
 *
 * `ExactShortDecimal`: the binary32 value is a finite decimal. When it has at
 * most 15 significant digits it is the answer: a decimal with fewer digits
 * lies at least one unit of the value's last digit away, more than half a
 * double ulp (below 1.12e-16 of the value). Longer values run the shortest
 * search over the double interval. All arithmetic is exact, on base-10000
 * limbs in `Int` arrays, so no target reads `Float` precision here.
 */

typedef PlanJsonDigitsAndExponent = {digits:String, exponent:Int};
typedef PlanJsonF32Decomposed = {mant24:Int, exp2:Int};

class PlanJsonNumber {
    /** `ExactShortDecimal`: the longest exact expansion that is its own shortest round-trip form. */
    static inline final EXACT_SHORT_DECIMAL_DIGITS:Int = 15;
    static inline final LIMB:Int = 10000;

    public static function ecmaJsonNumber(floatValue:Float):String {
        #if tiqian_ts
        return Std.string(haxe.io.FPHelper.i32ToFloat(haxe.io.FPHelper.floatToI32(floatValue)));
        #else
        if (Math.isNaN(floatValue))
            return "NaN";
        if (Math.isFinite(floatValue) == false)
            return floatValue < 0 ? "-Infinity" : "Infinity";
        if (floatValue == 0)
            return "0";
        final negative = floatValue < 0;
        final magnitudeValue = negative ? -floatValue : floatValue;
        final f = decomposeF32(magnitudeValue);
        final exact = exactDecimal(f.mant24, f.exp2);
        var digits = exact.digits;
        var n = exact.exponent;
        if (exact.digits.length > EXACT_SHORT_DECIMAL_DIGITS) {
            final shortest = shortestDigits(f, exact);
            digits = canonicalFloatDigits(exact.digits, shortest.digits);
            n = shortest.exponent;
        }
        final k = digits.length;
        final sign = negative ? "-" : "";
        if (k <= n && n <= 21)
            return sign + digits + zeros(n - k);
        if (0 < n && n <= 21)
            return sign + digits.substr(0, n) + "." + digits.substr(n);
        if (-6 < n && n <= 0)
            return sign + "0." + zeros(-n) + digits;
        final mantissa = k > 1 ? digits.substr(0, 1) + "." + digits.substr(1) : digits;
        final ev = n - 1;
        final esign = ev < 0 ? "-" : "+";
        final absoluteExponent:Int = ev < 0 ? -ev : ev;
        return sign + mantissa + "e" + esign + Std.string(absoluteExponent);
        #end
    }

    public static function appendJsonString(out:Array<String>, value:String):Void {
        out.push("\"");
        for (i in 0...value.length) {
            final c = value.charCodeAt(i);
            if (c == 34)
                out.push("\\\"");
            else if (c == 92)
                out.push("\\\\");
            else if (c == 8)
                out.push("\\b");
            else if (c == 12)
                out.push("\\f");
            else if (c == 10)
                out.push("\\n");
            else if (c == 13)
                out.push("\\r");
            else if (c == 9)
                out.push("\\t");
            else if (c < 32)
                out.push("\\u" + StringTools.hex(c, 4).toLowerCase());
            else
                out.push(String.fromCharCode(c));
        }
        out.push("\"");
    }

    /** The shortest round-trip digits of the binary32 `magnitude` widened to a double. */
    public static function shortestRoundTripDigits(magnitude:Float):PlanJsonDigitsAndExponent {
        final f = decomposeF32(magnitude);
        return shortestDigits(f, exactDecimal(f.mant24, f.exp2));
    }

    /**
     * The shortest digits inside the rounding interval of the double `mant24 * 2^exp2`. The double
     * mantissa is `mant24 * 2^shift` with 53 bits; the interval reaches half a double ulp to each
     * side, a quarter ulp below a power of two, and includes its ends for an even mantissa.
     */
    static function shortestDigits(f:PlanJsonF32Decomposed, exact:PlanJsonDigitsAndExponent):PlanJsonDigitsAndExponent {
        final shift = 53 - bitLength(f.mant24);
        final exp2 = f.exp2 - shift;
        final hi = dyadicDecimal(f.mant24, shift + 1, 1, exp2 - 1);
        final powerOfTwo = f.mant24 == (1 << (bitLength(f.mant24) - 1));
        final lo = powerOfTwo ? dyadicDecimal(f.mant24, shift + 2, -1, exp2 - 2) : dyadicDecimal(f.mant24, shift + 1, -1, exp2 - 1);
        final inclusive = shift > 0 || f.mant24 % 2 == 0;
        final n = exact.exponent;
        var length = 1;
        while (length <= 17) {
            final keep = exact.digits.substr(0, length);
            final up = incrementDecimal(keep);
            final upN = n + up.length - keep.length;
            if (inInterval(keep, n, lo, hi, inclusive) || inInterval(up, upN, lo, hi, inclusive)) {
                final rounded = roundToSignificant(exact.digits, length);
                return {digits: rounded.digits, exponent: n + rounded.exponent};
            }
            length += 1;
        }
        return exact;
    }

    private static function inInterval(digits:String, n:Int, lo:PlanJsonDigitsAndExponent, hi:PlanJsonDigitsAndExponent,
            inclusive:Bool):Bool {
        final low = compareDecimal(digits, n, lo.digits, lo.exponent);
        final high = compareDecimal(digits, n, hi.digits, hi.exponent);
        return (low > 0 || (low == 0 && inclusive)) && (high < 0 || (high == 0 && inclusive));
    }

    /** The binary32 digits that JavaScript prints when the exact expansion rounds to the double digits' length. */
    private static function canonicalFloatDigits(exactDigits:String, doubleDigits:String):String {
        if (exactDigits.length <= doubleDigits.length)
            return doubleDigits;
        final rounded = roundToSignificant(exactDigits, doubleDigits.length);
        return rounded.digits.length == doubleDigits.length ? rounded.digits : doubleDigits;
    }

    /** The exact decimal expansion of `mant24 * 2^exp2`, `mant24 > 0`: trimmed digits and the exponent `n` of `0.digits * 10^n`. */
    static function exactDecimal(mant24:Int, exp2:Int):PlanJsonDigitsAndExponent {
        var m = mant24;
        var e = exp2;
        while (e < 0 && m % 2 == 0) {
            m = Std.int(m / 2);
            e++;
        }
        final limbs = limbsOf(m);
        var scale = 0;
        if (e >= 0) {
            multiplyByPowerOfTwo(limbs, e);
        } else {
            multiplyByPowerOfFive(limbs, -e);
            scale = -e;
        }
        final all = limbDigits(limbs);
        return {digits: trimZeros(all), exponent: all.length - scale};
    }

    /** The decimal expansion of `(mant24 * 2^shift + delta) * 2^exp2`, `delta` one of -1 and 1. */
    static function dyadicDecimal(mant24:Int, shift:Int, delta:Int, exp2:Int):PlanJsonDigitsAndExponent {
        final limbs = limbsOf(mant24);
        multiplyByPowerOfTwo(limbs, shift);
        if (delta > 0)
            addOne(limbs);
        else
            subtractOne(limbs);
        var scale = 0;
        if (exp2 >= 0) {
            multiplyByPowerOfTwo(limbs, exp2);
        } else {
            multiplyByPowerOfFive(limbs, -exp2);
            scale = -exp2;
        }
        final all = limbDigits(limbs);
        return {digits: all, exponent: all.length - scale};
    }

    /** Little-endian base-`LIMB` digits of `value >= 0`. */
    static function limbsOf(value:Int):Array<Int> {
        final limbs:Array<Int> = [];
        var rest = value;
        while (rest > 0) {
            limbs.push(rest % LIMB);
            rest = Std.int(rest / LIMB);
        }
        if (limbs.length == 0)
            limbs.push(0);
        return limbs;
    }

    /** `limbs *= factor` for `factor <= 131072`, so every product stays below 2^31. */
    static function multiplySmall(limbs:Array<Int>, factor:Int):Void {
        var carry = 0;
        for (i in 0...limbs.length) {
            final product = limbs[i] * factor + carry;
            limbs[i] = product % LIMB;
            carry = Std.int(product / LIMB);
        }
        while (carry > 0) {
            limbs.push(carry % LIMB);
            carry = Std.int(carry / LIMB);
        }
    }

    static function multiplyByPowerOfTwo(limbs:Array<Int>, k:Int):Void {
        var rest = k;
        while (rest >= 16) {
            multiplySmall(limbs, 65536);
            rest -= 16;
        }
        if (rest > 0)
            multiplySmall(limbs, 1 << rest);
    }

    static function multiplyByPowerOfFive(limbs:Array<Int>, k:Int):Void {
        var rest = k;
        while (rest >= 7) {
            multiplySmall(limbs, 78125);
            rest -= 7;
        }
        var factor = 1;
        while (rest > 0) {
            factor *= 5;
            rest--;
        }
        if (factor > 1)
            multiplySmall(limbs, factor);
    }

    static function addOne(limbs:Array<Int>):Void {
        var i = 0;
        while (i < limbs.length && limbs[i] == LIMB - 1) {
            limbs[i] = 0;
            i++;
        }
        if (i == limbs.length)
            limbs.push(1);
        else
            limbs[i] = limbs[i] + 1;
    }

    /** `limbs -= 1` for a positive value. */
    static function subtractOne(limbs:Array<Int>):Void {
        var i = 0;
        while (limbs[i] == 0) {
            limbs[i] = LIMB - 1;
            i++;
        }
        limbs[i] = limbs[i] - 1;
        while (limbs.length > 1 && limbs[limbs.length - 1] == 0)
            limbs.pop();
    }

    /** The decimal digits of positive `limbs`, without leading zeros. */
    static function limbDigits(limbs:Array<Int>):String {
        final buf = new StringBuf();
        var i = limbs.length - 1;
        buf.add(Std.string(limbs[i]));
        i--;
        while (i >= 0) {
            final limb = limbs[i];
            buf.addChar(48 + Std.int(limb / 1000));
            buf.addChar(48 + Std.int(limb / 100) % 10);
            buf.addChar(48 + Std.int(limb / 10) % 10);
            buf.addChar(48 + limb % 10);
            i--;
        }
        return buf.toString();
    }

    static function bitLength(value:Int):Int {
        var length = 0;
        var rest = value;
        while (rest > 0) {
            rest = rest >>> 1;
            length++;
        }
        return length;
    }

    private static function roundToSignificant(exact:String, length:Int):PlanJsonDigitsAndExponent {
        if (length >= exact.length)
            return {digits: exact, exponent: 0};
        final keep = exact.substr(0, length);
        final next = exact.charCodeAt(length);
        var up = false;
        if (next > 53)
            up = true;
        else if (next == 53) {
            var tail = length + 1;
            while (tail < exact.length && exact.charCodeAt(tail) == 48)
                tail++;
            up = tail < exact.length || ((keep.charCodeAt(keep.length - 1) - 48) % 2 != 0);
        }
        final rounded = up ? incrementDecimal(keep) : keep;
        return {digits: trimZeros(rounded), exponent: rounded.length - length};
    }

    /** Compares `0.a * 10^nA` with `0.b * 10^nB` for digit strings without leading zeros. */
    private static function compareDecimal(a:String, nA:Int, b:String, nB:Int):Int {
        if (nA != nB)
            return nA - nB;
        final length = a.length > b.length ? a.length : b.length;
        var i = 0;
        while (i < length) {
            final da = i < a.length ? a.charCodeAt(i) : 48;
            final db = i < b.length ? b.charCodeAt(i) : 48;
            if (da != db)
                return da - db;
            i++;
        }
        return 0;
    }

    private static function incrementDecimal(digits:String):String {
        var a = digits.split("");
        var i = a.length - 1;
        while (true) {
            if (a[i] != "9") {
                a[i] = String.fromCharCode(a[i].charCodeAt(0) + 1);
                return a.join("");
            }
            a[i] = "0";
            if (i == 0)
                return "1" + a.join("");
            i--;
        }
    }

    private static function decomposeF32(v:Float):PlanJsonF32Decomposed {
        final bits = haxe.io.FPHelper.floatToI32(v);
        final rawExponent = (bits >>> 23) & 0xff;
        final rawMantissa = bits & 0x7fffff;
        if (rawExponent == 0)
            return {mant24: rawMantissa, exp2: -149};
        return {mant24: rawMantissa | 0x800000, exp2: rawExponent - 150};
    }

    private static function zeros(n:Int):String {
        final buf = new StringBuf();
        var i = 0;
        while (i < n) {
            buf.addChar(48);
            i++;
        }
        return buf.toString();
    }

    private static function trimZeros(s:String):String {
        var e = s.length;
        while (e > 1 && s.charCodeAt(e - 1) == 48)
            e--;
        return s.substr(0, e);
    }
}
