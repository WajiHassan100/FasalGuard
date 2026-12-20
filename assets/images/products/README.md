Only add images you have the right to use.

Bundled product studio photos (`<productId>.webp`, `<productId>.png`, or `<productId>.jpg`) automatically override the code-drawn `ProductPackArt` fallback via `AssetManifest` lookup in `ProductVisualTile`.

Resolution order:
1. Exact asset matching `assets/images/products/<productId>.(webp|png|jpg)`
2. Category & pack-shape representative photo from bundled `assets/images/products/` assets (when available in `AssetManifest`)
3. Safe deterministic `ProductPackArt` or icon fallback if no matching assets exist or decoding fails.
