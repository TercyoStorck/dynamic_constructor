import 'package:dynamic_constructor/dynamic_constructor.dart';
import 'package:flutter_test/flutter_test.dart';

import 'model/mixed.dart';
import 'model/only_named.dart';
import 'model/only_positional.dart';
import 'model/single_positional.dart';
import 'model/with_generics.dart';
import 'model/with_defaults.dart';

void main() {
  // -------------------------------------------------------------------------
  // positionalArgs
  // -------------------------------------------------------------------------
  group('positionalArgs', () {
    test('returns correct positional args for purely-positional constructor', () {
      final dc = DynamicConstructor<OnlyPositional>(
        OnlyPositional.new,
        [42, 'hello'],
      );
      expect(dc.positionalArgs, equals([42, 'hello']));
    });

    test('returns null when constructor has only named args', () {
      final dc = DynamicConstructor<OnlyNamed>(
        OnlyNamed.new,
        {'x': 7, 'y': 'world'},
      );
      expect(dc.positionalArgs, isNull);
    });

    test('strips trailing Map entries when constructor has named args', () {
      // Mixed(int pos, {String? name}) — the trailing Map is named, not positional
      final dc = DynamicConstructor<Mixed>(
        Mixed.new,
        [99, {'name': 'bob'}],
      );
      expect(dc.positionalArgs, equals([99]));
    });

    test('does NOT strip trailing Map when constructor has no named args', () {
      // WithGenerics(List<int>, Map<String, List<int>>) — both are positional
      final dc = DynamicConstructor<WithGenerics>(
        WithGenerics.new,
        [[1, 2], {'k': [3, 4]}],
      );
      expect(dc.positionalArgs?.length, equals(2));
    });

    test('wraps a single scalar value into a list', () {
      final dc = DynamicConstructor<SinglePositional>(
        SinglePositional.new,
        3.14,
      );
      expect(dc.positionalArgs, equals([3.14]));
    });

    test('truncates extra positional values beyond what the constructor expects', () {
      final dc = DynamicConstructor<OnlyPositional>(
        OnlyPositional.new,
        [1, 'a', 'extra', 'more'],
      );
      // OnlyPositional expects exactly 2 positional args
      expect(dc.positionalArgs, equals([1, 'a']));
    });

    test('throws ArgumentError when fewer values than expected positional args', () {
      final dc = DynamicConstructor<OnlyPositional>(
        OnlyPositional.new,
        [1], // missing second arg
      );
      expect(() => dc.positionalArgs, throwsA(isA<ArgumentError>()));
    });

    test('throws ArgumentError when parameters is null but positional args are expected', () {
      final dc = DynamicConstructor<OnlyPositional>(
        OnlyPositional.new,
        null,
      );
      expect(() => dc.positionalArgs, throwsA(isA<ArgumentError>()));
    });


    test('returns null when parameters is a Map and constructor is positional-only', () {
      final dc = DynamicConstructor<OnlyPositional>(
        OnlyPositional.new,
        {'a': 1, 'b': 'x'}, // Map passed but ctor is positional
      );
      // parameters is a Map and constructor is not named-only → positionalArgs returns null
      expect(dc.positionalArgs, isNull);
    });
  });

  // -------------------------------------------------------------------------
  // namedArgs
  // -------------------------------------------------------------------------
  group('namedArgs', () {
    test('returns correct named args from a plain Map', () {
      final dc = DynamicConstructor<OnlyNamed>(
        OnlyNamed.new,
        {'x': 5, 'y': 'test'},
      );
      expect(dc.namedArgs, equals({Symbol('x'): 5, Symbol('y'): 'test'}));
    });

    test('picks the last Map in a List as named args', () {
      final dc = DynamicConstructor<Mixed>(
        Mixed.new,
        [100, {'name': 'alice'}],
      );
      expect(dc.namedArgs, equals({Symbol('name'): 'alice'}));
    });

    test('returns null when parameters is null', () {
      final dc = DynamicConstructor<OnlyNamed>(OnlyNamed.new, null);
      expect(dc.namedArgs, isNull);
    });

    test('returns null when constructor has no named args', () {
      final dc = DynamicConstructor<OnlyPositional>(
        OnlyPositional.new,
        [1, 'x'],
      );
      expect(dc.namedArgs, isNull);
    });

    test('returns null when list has no trailing Map', () {
      final dc = DynamicConstructor<Mixed>(
        Mixed.new,
        [42], // no named-args Map provided
      );
      expect(dc.namedArgs, isNull);
    });

    test('omits optional named args not in the provided Map', () {
      final dc = DynamicConstructor<OnlyNamed>(
        OnlyNamed.new,
        {'x': 3}, // y is optional and omitted
      );
      final named = dc.namedArgs!;
      expect(named[Symbol('x')], equals(3));
      expect(named.containsKey(Symbol('y')), isFalse);
    });
  });

  // -------------------------------------------------------------------------
  // instance (end-to-end)
  // -------------------------------------------------------------------------
  group('instance', () {
    test('creates instance with only positional args', () {
      final dc = DynamicConstructor<OnlyPositional>(
        OnlyPositional.new,
        [7, 'dart'],
      );
      final obj = dc.instance;
      expect(obj.a, equals(7));
      expect(obj.b, equals('dart'));
    });

    test('creates instance with only named args', () {
      final dc = DynamicConstructor<OnlyNamed>(
        OnlyNamed.new,
        {'x': 99, 'y': 'named'},
      );
      final obj = dc.instance;
      expect(obj.x, equals(99));
      expect(obj.y, equals('named'));
    });

    test('creates instance with mixed positional and named args', () {
      final dc = DynamicConstructor<Mixed>(
        Mixed.new,
        [55, {'name': 'mixed'}],
      );
      final obj = dc.instance;
      expect(obj.pos, equals(55));
      expect(obj.name, equals('mixed'));
    });

    test('creates instance from a single scalar positional value', () {
      final dc = DynamicConstructor<SinglePositional>(
        SinglePositional.new,
        2.71,
      );
      expect(dc.instance.value, closeTo(2.71, 0.0001));
    });

    test('creates instance with generic-typed positional args', () {
      // Both args are positional; Map<String, List<int>> should NOT be stripped
      final dc = DynamicConstructor<WithGenerics>(
        WithGenerics.new,
        [[10, 20], {'a': [1, 2]}],
      );
      final obj = dc.instance;
      expect(obj.items, equals([10, 20]));
      expect(obj.lookup['a'], equals([1, 2]));
    });

    test('creates instance when optional named arg is omitted', () {
      final dc = DynamicConstructor<OnlyNamed>(
        OnlyNamed.new,
        {'x': 1},
      );
      final obj = dc.instance;
      expect(obj.x, equals(1));
      expect(obj.y, isNull);
    });

    test('creates instance when optional named arg in mixed ctor is omitted', () {
      final dc = DynamicConstructor<Mixed>(
        Mixed.new,
        [8, {'name': null}],
      );
      final obj = dc.instance;
      expect(obj.pos, equals(8));
      expect(obj.name, isNull);
    });

    test('creates instance with default values when non-nullable named arg is omitted', () {
      final dc = DynamicConstructor<WithDefaults>(
        WithDefaults.new,
        {'id': 'D1'}, // price is omitted, should use default 10.0
      );
      final obj = dc.instance;
      expect(obj.id, equals('D1'));
      expect(obj.price, equals(10.0));
    });
  });

  // -------------------------------------------------------------------------
  // _splitTypes (via positionalArgs behaviour)
  // -------------------------------------------------------------------------
  group('_splitTypes (nested generics)', () {
    test('Map<String, List<int>> counts as one type token, not three', () {
      // WithGenerics(List<int> items, Map<String, List<int>> lookup)
      // The inner ", " inside Map<String, List<int>> must not be split
      final dc = DynamicConstructor<WithGenerics>(
        WithGenerics.new,
        [[1], {'k': [2]}],
      );
      expect(() => dc.positionalArgs, returnsNormally);
      expect(dc.positionalArgs?.length, equals(2));
    });
  });
}
