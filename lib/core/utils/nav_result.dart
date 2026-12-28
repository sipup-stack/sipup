/// Result of `Get.toNamed(...)` as [T].
///
/// Don't write `Get.toNamed<T>()`: the GetPage routes are `GetPageRoute<dynamic>`,
/// so a typed call crashes with "GetPageRoute<dynamic> is not a subtype of
/// Route<T?>". Navigate untyped and read the result with this instead.
T? asResult<T>(Object? result) => result is T ? result : null;
