/// Builds "(?, ?, ?)" for an IN clause. Returns "(NULL)" for an empty list
/// so the query stays valid and matches nothing.
String inPlaceholders(List<Object?> values) =>
    values.isEmpty ? '(NULL)' : '(${List.filled(values.length, '?').join(', ')})';
