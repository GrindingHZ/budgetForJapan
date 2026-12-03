import 'package:flutter/widgets.dart';

/// A tap anywhere outside a text field drops its focus: the keyboard goes
/// down and the cursor goes away. Flutter only does this for mouse clicks.
void unfocusOnTapOutside(PointerDownEvent _) =>
    FocusManager.instance.primaryFocus?.unfocus();
