package org.tiqian.core;

enum TiqianError {
    InvalidArgument(message:String);
    InvalidState(message:String);
    NoSuchElement(message:String);
}

class TiqianErrors {
    public static function message(error:TiqianError):String {
        return switch (error) {
            case InvalidArgument(msg): msg;
            case InvalidState(msg): msg;
            case NoSuchElement(msg): msg;
        };
    }
}
