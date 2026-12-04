/// Constants shared by the calculation engine.
library;

/// 100 percent expressed in basis points.
const int kBpsFull = 10000;

/// Default "getting close" threshold: 77 percent.
const int kDefaultWarnBps = 7700;

/// Maximum digits before the decimal point in the Add sheet keypad.
const int kMaxIntegerDigits = 9;

/// Sort order given to categories that are not in the category list.
const int kUnknownCategoryOrder = 1 << 30;
