// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'decoy_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(DecoyController)
final decoyControllerProvider = DecoyControllerProvider._();

final class DecoyControllerProvider
    extends $NotifierProvider<DecoyController, bool> {
  DecoyControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'decoyControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$decoyControllerHash();

  @$internal
  @override
  DecoyController create() => DecoyController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$decoyControllerHash() => r'5e23bf2bd7e4c8ad3477c10a735a79222a5aad4f';

abstract class _$DecoyController extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
