// Run from the workspace root after flutter pub get and gen-l10n.
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';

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

const services = {
  'dio': 'HexaBlock API (Dio)',
  'drift': 'SQLite (Drift)',
  'drift_flutter': 'SQLite (Drift)',
  'flutter_secure_storage': 'Secure storage',
  'shared_preferences': 'Shared preferences',
  'connectivity_plus': 'Connectivity',
  'audioplayers': 'Audio players',
};

// The analyzer takes platform paths; roots, filters and output use '/'.
String posix(String path) => path.replaceAll(r'\', '/');

final base = posix(Directory.current.uri.toFilePath());
final edges = <String>{};

String? local(Element e) {
  final fullName = e.library?.firstFragment.source.fullName;
  if (fullName == null) return null;
  final path = posix(fullName);
  if (!path.startsWith(base)) return null;
  final file = path.substring(base.length);
  final isType =
      e is InterfaceElement || e is TypeAliasElement || e is ExtensionElement;
  final name = isType ? e.name : '@${e.name}';
  for (final entry in roots.entries) {
    if (file.startsWith(entry.key)) return '${entry.value}\t$file\t$name';
  }
  return null;
}

class References extends RecursiveAstVisitor<void> {
  References(this.origin);
  final String origin;

  void record(Element? element) {
    if (element == null) return;
    final uri = element.library?.uri;
    final service = uri?.scheme == 'package'
        ? services[uri!.pathSegments.first]
        : null;
    if (service != null) {
      edges.add('$origin\t5\t-\t$service');
      return;
    }
    // Resolve members to their declaring type, even through inferred receivers.
    var owner = element;
    while (owner.enclosingElement != null &&
        owner.enclosingElement is! LibraryElement) {
      owner = owner.enclosingElement!;
    }
    if (owner.name == null) return;
    final target = local(owner);
    if (target != null && target[0] != origin[0]) edges.add('$origin\t$target');
  }

  @override
  void visitComment(Comment node) {}

  @override
  void visitNamedType(NamedType node) {
    record(node.element);
    super.visitNamedType(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    record(node.element);
    super.visitSimpleIdentifier(node);
  }
}

Future<void> main() async {
  final contexts = AnalysisContextCollection(
    includedPaths: [Directory.current.path],
  );
  for (final root in roots.keys) {
    final files = root.endsWith('/')
        ? Directory(root).listSync(recursive: true).whereType<File>()
        : [File(root)];
    for (final file in files) {
      final path = file.absolute.uri.toFilePath();
      final name = posix(path);
      if (!name.endsWith('.dart') ||
          name.endsWith('.g.dart') ||
          name.endsWith('.steps.dart') ||
          name.contains('/frameworks/l10n/')) {
        continue;
      }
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
      for (final decl in result.unit.declarations) {
        final declarations = <Declaration>[
          if (decl is TopLevelVariableDeclaration)
            ...decl.variables.variables
          else
            decl,
        ];
        for (final declaration in declarations) {
          final element = declaration.declaredFragment?.element;
          if (element == null || element.name == null) continue;
          final source = local(element);
          if (source != null) decl.accept(References(source));
        }
      }
    }
  }
  for (final edge in edges.toList()..sort()) {
    stdout.writeln(edge);
  }
}
