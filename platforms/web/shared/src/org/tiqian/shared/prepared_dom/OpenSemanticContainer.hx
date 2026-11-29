package org.tiqian.shared.prepared_dom;

/** An element whose closing run can still update its attributes. */
typedef OpenSemanticContainer = {
    var spanIndex:Int;
    var end:Float;
    var tagName:String;
    var node:RenderedMarkupContainer;
}
