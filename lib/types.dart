enum ValueType { constant, linear, exponential, complex }

class FunctionType {
  // Arithmetic on function types is not implemented yet.
  FunctionType operator +(Object other) =>
      throw UnimplementedError('FunctionType + ${other.runtimeType}');
}
