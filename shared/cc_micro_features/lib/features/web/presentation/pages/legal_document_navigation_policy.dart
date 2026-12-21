/// Keeps a bundled document's JavaScript inside explicitly approved assets.
class LegalDocumentNavigationPolicy {
  LegalDocumentNavigationPolicy({
    required this.assetPath,
    this.allowedAssetPaths = const [],
  });

  final String assetPath;
  final List<String> allowedAssetPaths;
  String? _assetRoot;

  /// Binds once to the initial URL resolved by WebView.loadFlutterAsset.
  void bindInitialUrl(String url) {
    if (_assetRoot != null) return;
    final uri = _localUri(url);
    if (uri != null && _hasInitialAsset(uri)) {
      _assetRoot = uri.path.substring(0, uri.path.length - assetPath.length);
    }
  }

  bool allowsNavigation(String url) {
    final uri = _localUri(url);
    if (uri == null) return false;
    final root = _assetRoot;
    if (root == null) return _hasInitialAsset(uri);
    return [
      assetPath,
      ...allowedAssetPaths,
    ].any((asset) => _hasValidAssetPath(asset) && uri.path == '$root$asset');
  }

  bool _hasInitialAsset(Uri uri) =>
      _hasValidAssetPath(assetPath) && uri.path.endsWith('/$assetPath');

  static bool _hasValidAssetPath(String asset) =>
      asset.isNotEmpty &&
      !asset.startsWith('/') &&
      !asset.contains(RegExp(r'[%\\?#:]')) &&
      !asset
          .split('/')
          .any((part) => part.isEmpty || part == '.' || part == '..');

  static Uri? _localUri(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'file' ||
        uri.host.isNotEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        url.contains(RegExp(r'%2f|%5c', caseSensitive: false))) {
      return null;
    }
    return uri.normalizePath();
  }
}
