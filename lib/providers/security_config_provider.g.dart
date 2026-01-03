// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'security_config_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(SecurityConfig)
final securityConfigProvider = SecurityConfigProvider._();

final class SecurityConfigProvider
    extends $NotifierProvider<SecurityConfig, List<String>> {
  SecurityConfigProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'securityConfigProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$securityConfigHash();

  @$internal
  @override
  SecurityConfig create() => SecurityConfig();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<String>>(value),
    );
  }
}

String _$securityConfigHash() => r'ba594897be543c4c8bb3bbccd1b9917a33250adc';

abstract class _$SecurityConfig extends $Notifier<List<String>> {
  List<String> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<List<String>, List<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<String>, List<String>>,
              List<String>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
