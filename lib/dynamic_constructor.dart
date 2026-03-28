import 'package:collection/collection.dart';

class DynamicConstructor<T> {
  final Function constructor;
  final dynamic parameters;

  DynamicConstructor(
    this.constructor,
    this.parameters,
  );

  T get instance {
    return Function.apply(
      constructor,
      positionalArgs,
      namedArgs,
    );
  }

  /// Parses the constructor's runtime type string into its two sections:
  /// - `positional`: the raw string before the `{` (named-args block), if any
  /// - `named`: the raw string inside `{ }`, if any
  ({String? positional, String? named}) get _parseSignature {
    final sig = constructor.runtimeType.toString();
    // Match everything between the outer parens, e.g.  "(int, String, {bool? flag})"
    final inner = RegExp(r'^\((.+)\) =>').firstMatch(sig)?.group(1);

    if (inner == null) {
      return (positional: null, named: null);
    }

    final braceIndex = inner.indexOf('{');

    if (braceIndex == -1) {
      // No named args — the whole inner is positional
      return (positional: inner.trimRight().replaceAll(RegExp(r',\s*$'), ''), named: null);
    }

    final positionalRaw = inner.substring(0, braceIndex).trimRight().replaceAll(RegExp(r',\s*$'), '');
    final namedRaw = inner.substring(braceIndex + 1, inner.lastIndexOf('}'));

    return (
      positional: positionalRaw.isEmpty ? null : positionalRaw,
      named: namedRaw.trim().isEmpty ? null : namedRaw.trim(),
    );
  }

  /// Splits a generic-aware comma-separated type list, respecting `<...>` nesting.
  static List<String> _splitTypes(String raw) {
    final result = <String>[];
    final buffer = StringBuffer();

    int depth = 0;

    for (final char in raw.split('')) {
      if (char == '<') {
        depth++;
      }

      if (char == '>') {
        depth--;
      }

      if (char == ',' && depth == 0) {
        final token = buffer.toString().trim();

        if (token.isNotEmpty) {
          result.add(token);
        }

        buffer.clear();
      } else {
        buffer.write(char);
      }
    }

    final last = buffer.toString().trim();

    if (last.isNotEmpty) {
      result.add(last);
    }

    return result;
  }

  List? get positionalArgs {
    final positionalRaw = _parseSignature.positional;

    // No positional section in the signature at all
    if (positionalRaw == null) {
      return null;
    }

    final positionalArgTypes = _splitTypes(positionalRaw);

    if (positionalArgTypes.isEmpty) {
      return null;
    }

    if (parameters == null) {
      throw ArgumentError(
        'positionalArgs: expected ${positionalArgTypes.length} positional '
        'argument(s) but parameters is null.',
      );
    }

    // Single scalar value — wrap it automatically
    if (parameters is! List && parameters is! Map) {
      return [parameters];
    }

    if (parameters is! List) {
      return null;
    }

    final args = List<dynamic>.from(parameters as List);

    // Strip the trailing Map only when the constructor actually has named args.
    // A positional Map argument (e.g. Map<String, List<int>>) must not be removed.
    final hasNamedParams = _parseSignature.named != null;
    if (hasNamedParams) {
      while (args.isNotEmpty && args.last is Map) {
        args.removeLast();
      }
    }

    if (args.length > positionalArgTypes.length) {
      args.removeRange(positionalArgTypes.length, args.length);
    }

    if (args.length < positionalArgTypes.length) {
      throw ArgumentError(
        'positionalArgs: constructor expects ${positionalArgTypes.length}'
        'positional argument(s) but only ${args.length} were provided.',
      );
    }

    return args;
  }

  Map<Symbol, dynamic>? get namedArgs {
    if (parameters == null) {
      return null;
    }

    final args = parameters is Map
        ? parameters as Map
        : parameters is List
        ? (parameters as List).lastWhereOrNull((p) => p is Map<String, dynamic>)
        : null;

    if (args == null) {
      return null;
    }

    final namedRaw = _parseSignature.named;

    if (namedRaw == null || namedRaw.isEmpty) {
      return null;
    }

    // Each token looks like "Type paramName" or "required Type paramName"
    final paramNames = namedRaw.split(',').map((p) => p.trim().split(' ').last.trim()).where((name) => name.isNotEmpty).toList();

    return {
      for (final name in paramNames)
        if ((args as Map).containsKey(name)) Symbol(name): args[name]
    };
  }
}
