package org.tiqian.core;

@:mainOnly
class IllegalStateException extends TiqianIllegalArgumentException {
    public function new(message:String) {
        super(Message(message));
    }
}
