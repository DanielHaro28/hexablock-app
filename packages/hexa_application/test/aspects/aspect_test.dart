import 'package:hexa_test_support/hexa_test_support.dart';
import 'package:test/test.dart';

/// The base `Aspect` keeps the type of what it wraps and lets each kind of
/// aspect appear once (D-160). It is seen through `AspectChain`, which is
/// how every use case gets its aspects.
void main() {
  group('D-160', () {
    test('should_keep_the_service_type_when_an_aspect_wraps_it', () async {
      // Arrange
      final aspects = AspectsTestApi();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenItSucceeds();
    });

    test('should_chain_the_aspects_when_each_kind_appears_once', () async {
      // Arrange
      final aspects = AspectsTestApi()
          .givenTheUseCaseRequiresASession()
          .givenTheUseCaseIsMeasured()
          .givenThePlayerIsSignedIn();

      // Act
      await aspects.whenTheUseCaseRuns();

      // Assert
      aspects.thenItSucceeds();
    });

    test('should_throw_when_an_aspect_wraps_the_same_kind_of_aspect', () async {
      // Arrange: not logged, the outermost aspect of the wrapped use case
      // is the one that wraps it again.
      final aspects = AspectsTestApi()
          .givenTheUseCaseIsNotLogged()
          .givenTheUseCaseIsAlreadyWrapped();

      // Act
      await aspects.whenTheUseCaseIsWrapped();

      // Assert
      aspects.thenTheWrapIsRefused();
    });

    test(
      'should_throw_when_the_same_kind_of_aspect_has_wider_type_arguments',
      () async {
        // Arrange: Dart's covariance lets a wider service wrap the chain, so
        // the two runtime types differ.
        final aspects = AspectsTestApi().givenTheUseCaseIsAlreadyWrapped();

        // Act
        await aspects.whenTheUseCaseIsWrappedAsAWiderService();

        // Assert
        aspects.thenTheWrapIsRefused();
      },
    );

    test(
      'should_throw_when_the_same_kind_of_aspect_is_deeper_in_the_chain',
      () async {
        // Arrange: logged, the aspect that wraps the use case again is under
        // the logging of the first wrap.
        final aspects = AspectsTestApi()
            .givenTheUseCaseIsMeasured()
            .givenTheUseCaseIsAlreadyWrapped();

        // Act
        await aspects.whenTheUseCaseIsWrapped();

        // Assert
        aspects.thenTheWrapIsRefused();
      },
    );
  });
}
