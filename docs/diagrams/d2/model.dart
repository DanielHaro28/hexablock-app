// Extracts the class model of the four layers from the resolved Dart code.
//
// Run from the workspace root after `flutter pub get` and `flutter gen-l10n`
// in app/. It prints one JSON document that render.py turns into diagrams:
// - types: every class, enum, mixin, extension and extension type of the
//   layers, and their public top-level functions, with their members in
//   declaration order;
// - relations: one entry per pair of declarations, classified from where the
//   reference appears (extends, implements, with, a field or any other use);
// - services: the external packages each declaration calls directly.
//
// References are resolved by the analyzer, so two types with the same name in
// different libraries stay apart. A reference to a private helper function or
// variable is followed to the declarations that helper uses.
import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';

const roots = {
  'packages/hexa_engine/lib/': 1,
  'packages/hexa_topologies/lib/': 1,
  'packages/hexa_variants/lib/': 1,
  'packages/hexa_application/lib/': 2,
  'app/lib/adapters/': 3,
  'app/lib/config/': 4,
  'app/lib/frameworks/': 4,
  'app/lib/main.dart': 4,
};

/// External packages drawn as services around the architecture.
const services = {
  'dio': 'api',
  'drift': 'sqlite',
  'drift_flutter': 'sqlite',
  'sqlite3': 'sqlite',
  'flutter_secure_storage': 'secure',
  'shared_preferences': 'prefs',
  'connectivity_plus': 'connectivity',
  'audioplayers': 'audio',
};

// The analyzer takes platform paths; roots, filters and output use '/'.
String posix(String path) => path.replaceAll(r'\', '/');

final base = posix(Directory.current.uri.toFilePath());

/// Generated code and localizations are not drawn.
bool generated(String file) =>
    file.endsWith('.g.dart') ||
    file.endsWith('.steps.dart') ||
    file.contains('/frameworks/l10n/');

String? fileOf(Element element) {
  final fullName = element.library?.firstFragment.source.fullName;
  if (fullName == null) return null;
  final path = posix(fullName);
  if (!path.startsWith(base)) return null;
  final file = path.substring(base.length);
  return roots.keys.any(file.startsWith) && !generated(file) ? file : null;
}

int layerOf(String file) =>
    roots.entries.firstWhere((root) => file.startsWith(root.key)).value;

String show(DartType? type) => type?.getDisplayString() ?? 'dynamic';

class Type {
  Type(this.element, this.node, this.file, this.kind);

  final Element element;
  final AstNode node;
  final String file;
  final String kind;
  late final String id;
  final members = <List<String>>[];
  final bases = <String>[];
  final columns = <Map<String, String>>[];
  String generics = '';
}

final types = <Element, Type>{};
final helpers = <Element, AstNode>{};
final relations = <String, Map<String, Object>>{};
final serviceUses = <String>{};

/// Relationship strength: a stronger kind replaces a weaker one.
const strength = {
  'usa': 0,
  'asociación': 1,
  'mixin': 2,
  'implementa': 3,
  'extiende': 4,
};

/// The declaration that owns [element]: its type, or a top-level helper.
Element? ownerOf(Element element) {
  var owner = element;
  while (owner.enclosingElement != null &&
      owner.enclosingElement is! LibraryElement) {
    owner = owner.enclosingElement!;
  }
  if (owner is PropertyAccessorElement) {
    owner = owner.variable;
  }
  if (owner is TypeAliasElement) {
    final aliased = owner.aliasedType;
    return aliased is InterfaceType ? aliased.element : null;
  }
  return owner;
}

class References extends RecursiveAstVisitor<void> {
  References(this.origin, [this.via]);

  final Type origin;
  final String? via;
  final visited = <Element>{};

  String context(AstNode node) {
    for (AstNode? n = node; n != null && n != origin.node; n = n.parent) {
      if (n is ExtendsClause) return 'extiende';
      if (n is ImplementsClause) return 'implementa';
      if (n is WithClause) return 'mixin';
      if (n is FieldDeclaration) {
        final type = n.fields.type;
        final inType =
            type != null && node.offset >= type.offset && node.end <= type.end;
        return inType ? 'asociación' : 'usa';
      }
      if (n is FunctionBody || n is FormalParameterList) return 'usa';
    }
    return 'usa';
  }

  void record(Element? element, AstNode node) {
    if (element == null) return;
    final uri = element.library?.uri;
    if (uri?.scheme == 'package') {
      final service = services[uri!.pathSegments.first];
      if (service != null) serviceUses.add('${origin.id}\t$service');
    }
    final owner = ownerOf(element);
    if (owner == null || owner == origin.element) return;
    final target = types[owner];
    if (target != null) {
      add(origin, target, via == null ? context(node) : 'usa', via);
      return;
    }
    final helper = helpers[owner];
    if (helper != null && visited.add(owner)) {
      helper.accept(
        References(origin, via ?? owner.name)..visited.addAll(visited),
      );
    }
  }

  @override
  void visitComment(Comment node) {}

  @override
  void visitNamedType(NamedType node) {
    record(node.element, node);
    super.visitNamedType(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    record(node.element, node);
    super.visitSimpleIdentifier(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    record(node.constructorName.type.element, node);
    super.visitInstanceCreationExpression(node);
  }
}

void add(Type from, Type to, String kind, String? via, [String? multiplicity]) {
  final key = '${from.id}>${to.id}';
  final old = relations[key];
  if (old != null && strength[old['kind']]! > strength[kind]!) return;
  if (old != null && old['kind'] == kind) {
    // Two fields of the same type: keep the widest multiplicity.
    if (multiplicity == null || old['multiplicity'] == '0..*') return;
    if (old['multiplicity'] != null && multiplicity != '0..*') return;
  }
  relations[key] = {
    'from': from.id,
    'to': to.id,
    'kind': kind,
    if (via != null) 'via': via,
    if (multiplicity != null) 'multiplicity': multiplicity,
  };
}

/// A field holds its declared type and the type arguments inside it. The
/// multiplicity comes from the field: nullable, a collection or exactly one.
void associate(Type from, DartType type, [String? within]) {
  if (type is! InterfaceType) return;
  final nullable = type.nullabilitySuffix == NullabilitySuffix.question;
  final target = types[type.element];
  if (target != null && target != from) {
    add(from, target, 'asociación', null, within ?? (nullable ? '0..1' : '1'));
  }
  final collection =
      type.isDartCoreList ||
      type.isDartCoreSet ||
      type.isDartCoreMap ||
      type.isDartCoreIterable;
  for (final argument in type.typeArguments) {
    associate(from, argument, collection ? '0..*' : within);
  }
}

String visibility(String name) => name.startsWith('_') ? '-' : '+';

String params(FormalParameterList? list) {
  if (list == null) return '()';
  final shown = [
    for (final p in list.parameters)
      () {
        final element = p.declaredFragment!.element;
        final optional = element.isOptional && !element.isRequiredNamed;
        return '${element.name}${optional ? '?' : ''}: ${show(element.type)}';
      }(),
  ];
  return '(${shown.join(', ')})';
}

String typeParams(TypeParameterList? list) =>
    list == null ? '' : list.toSource().replaceAll(RegExp(r'\s+'), ' ');

class Members extends SimpleAstVisitor<void> {
  Members(this.type);

  final Type type;

  void visitAll(NodeList<ClassMember> members) {
    for (final member in members) {
      member.accept(this);
    }
  }

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    final modifiers = [
      if (node.isStatic) 'static',
      if (node.fields.isConst) 'const',
    ].map((m) => '$m ').join();
    for (final variable in node.fields.variables) {
      final element = variable.declaredFragment!.element;
      if (!node.isStatic) associate(type, element.type);
      type.members.add([
        '${visibility(element.name!)}$modifiers${element.name}',
        show(element.type),
      ]);
    }
  }

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {
    final named = node.name == null ? '' : '.${node.name!.lexeme}';
    final factory = node.factoryKeyword != null ? 'factory ' : '';
    final name = node.name?.lexeme ?? '';
    type.members.add([
      '${visibility(name)}$factory${type.element.name}$named${params(node.parameters)}',
    ]);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final element = node.declaredFragment!.element;
    final name = node.name.lexeme;
    final modifiers = [
      if (node.isStatic) 'static',
      if (element.isAbstract) 'abstract',
    ].map((m) => '$m ').join();
    final operator = node.isOperator ? 'operator ' : '';
    if (node.isGetter) {
      type.members.add([
        '${visibility(name)}${modifiers}get $name',
        show(element.returnType),
      ]);
    } else if (node.isSetter) {
      type.members.add([
        '${visibility(name)}${modifiers}set $name${params(node.parameters)}',
      ]);
    } else {
      type.members.add([
        '${visibility(name)}$modifiers$operator$name${typeParams(node.typeParameters)}'
            '${params(node.parameters)}',
        show(element.returnType),
      ]);
    }
  }
}

String kindOf(CompilationUnitMember node) {
  return switch (node) {
    ClassDeclaration(:final abstractKeyword?, :final sealedKeyword) =>
      abstractKeyword.lexeme == 'abstract' && sealedKeyword == null
          ? (node.interfaceKeyword != null ? 'interface' : 'abstract')
          : 'abstract',
    ClassDeclaration(sealedKeyword: _?) => 'sealed',
    ClassDeclaration() => '',
    MixinDeclaration() => 'mixin',
    EnumDeclaration() => 'enum',
    ExtensionTypeDeclaration() => 'extension type',
    ExtensionDeclaration() => 'extension',
    _ => 'function',
  };
}

void describe(Type type) {
  final node = type.node;
  final members = Members(type);
  void bases(
    InterfaceType? superclass,
    List<InterfaceType> mixins,
    List<InterfaceType> interfaces,
  ) {
    type.bases.addAll([
      if (superclass != null && !superclass.isDartCoreObject) show(superclass),
      ...mixins.map(show),
      ...interfaces.map(show),
    ]);
  }

  switch (node) {
    case ClassDeclaration():
      final element = node.declaredFragment!.element;
      type.generics = typeParams(node.namePart.typeParameters);
      bases(element.supertype, element.mixins, element.interfaces);
      final body = node.body;
      if (body is BlockClassBody) {
        members.visitAll(body.members);
        if (element.supertype?.element.name == 'Table') table(type, body);
      }
    case MixinDeclaration():
      final element = node.declaredFragment!.element;
      type.generics = typeParams(node.typeParameters);
      bases(null, element.superclassConstraints, element.interfaces);
      final body = node.body;
      if (body is BlockClassBody) members.visitAll(body.members);
    case EnumDeclaration():
      final element = node.declaredFragment!.element;
      bases(null, element.mixins, element.interfaces);
      for (final constant in node.body.constants) {
        type.members.add(['+${constant.name.lexeme}']);
      }
      members.visitAll(node.body.members);
    case ExtensionTypeDeclaration():
      final element = node.declaredFragment!.element;
      type.generics = typeParams(node.namePart.typeParameters);
      type.members.add([
        '+${element.representation.name}',
        show(element.representation.type),
      ]);
      bases(null, const [], element.interfaces);
      final body = node.body;
      if (body is BlockClassBody) members.visitAll(body.members);
    case ExtensionDeclaration():
      type.generics = typeParams(node.typeParameters);
      type.bases.add('on ${show(node.declaredFragment!.element.extendedType)}');
      final body = node.body;
      if (body is BlockClassBody) members.visitAll(body.members);
    case FunctionDeclaration():
      final function = node.declaredFragment!.element;
      type.members.add([
        '+${function.name}${typeParams(node.functionExpression.typeParameters)}'
            '${params(node.functionExpression.parameters)}',
        show(function.returnType),
      ]);
  }
}

/// The columns of a Drift table, for the data model.
void table(Type type, BlockClassBody body) {
  for (final member in body.members.whereType<MethodDeclaration>()) {
    if (!member.isGetter) continue;
    final doc = member.documentationComment?.tokens
        .map((t) => t.lexeme.replaceFirst(RegExp(r'^///\s?'), ''))
        .join(' ');
    type.columns.add({
      'name': member.name.lexeme,
      'type': show(member.declaredFragment!.element.returnType),
      'body': member.body.toSource(),
      'doc': ?doc,
    });
  }
}

Future<void> main() async {
  final contexts = AnalysisContextCollection(
    includedPaths: [Directory.current.path],
  );
  final units = <String, CompilationUnit>{};
  for (final root in roots.keys) {
    // Sorted, so that the output does not depend on the file system order.
    final files = root.endsWith('/')
        ? (Directory(root).listSync(recursive: true).whereType<File>().toList()
            ..sort((a, b) => a.path.compareTo(b.path)))
        : [File(root)];
    for (final file in files) {
      final path = file.absolute.uri.toFilePath();
      final name = posix(path).substring(base.length);
      if (!name.endsWith('.dart') || generated(name)) continue;
      final result = await contexts
          .contextFor(path)
          .currentSession
          .getResolvedUnit(path);
      if (result is! ResolvedUnitResult) throw StateError(path);
      for (final diagnostic in result.diagnostics) {
        if (diagnostic.severity.name == 'error') {
          throw StateError('$path: $diagnostic');
        }
      }
      units[name] = result.unit;
    }
  }
  // First every declaration, so that references can find their targets.
  for (final MapEntry(key: file, value: unit) in units.entries) {
    for (final declaration in unit.declarations) {
      if (declaration is TopLevelVariableDeclaration) {
        for (final variable in declaration.variables.variables) {
          helpers[variable.declaredFragment!.element] = variable;
        }
        continue;
      }
      final element = declaration.declaredFragment?.element;
      if (element == null || element.name == null) continue;
      if (declaration is FunctionDeclaration && element.isPrivate) {
        helpers[element] = declaration;
        continue;
      }
      if (declaration is TypeAlias) continue;
      types[element] = Type(element, declaration, file, kindOf(declaration));
    }
  }
  final byName = <String, List<Type>>{};
  for (final type in types.values) {
    (byName[type.element.name!] ??= []).add(type);
  }
  for (final MapEntry(key: name, value: same) in byName.entries) {
    for (final type in same) {
      // Same-named types keep their name and get the library as a suffix.
      type.id = same.length == 1
          ? name
          : '${name}__${type.file.split('/').last.replaceAll('.dart', '')}';
    }
  }
  for (final type in types.values) {
    describe(type);
    type.node.accept(References(type));
  }
  final sorted = types.values.toList()..sort((a, b) => a.id.compareTo(b.id));
  stdout.writeln(
    const JsonEncoder.withIndent(' ').convert({
      'types': [
        for (final type in sorted)
          {
            'id': type.id,
            'name': type.element.name,
            'file': type.file,
            'layer': layerOf(type.file),
            'kind': type.kind,
            'generics': type.generics,
            'bases': type.bases,
            'members': type.members,
            if (type.columns.isNotEmpty) 'columns': type.columns,
          },
      ],
      'relations': relations.values.toList()
        ..sort(
          (a, b) =>
              '${a['from']}>${a['to']}'.compareTo('${b['from']}>${b['to']}'),
        ),
      'services': serviceUses.toList()..sort(),
    }),
  );
}
