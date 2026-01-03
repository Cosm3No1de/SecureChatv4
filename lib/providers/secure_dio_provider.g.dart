// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'secure_dio_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(secureDio)
final secureDioProvider = SecureDioProvider._();

final class SecureDioProvider extends $FunctionalProvider<Dio, Dio, Dio>
    with $Provider<Dio> {
  SecureDioProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'secureDioProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$secureDioHash();

  @$internal
  @override
  $ProviderElement<Dio> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Dio create(Ref ref) {
    return secureDio(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Dio value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Dio>(value),
    );
  }
}

String _$secureDioHash() => r'f063d7264721c381885213e7e03e05e79d1f903a';
