/// Major Pakistani crops supported during farm profile setup.
enum CropType {
  wheat('wheat'),
  rice('rice'),
  cotton('cotton'),
  sugarcane('sugarcane'),
  maize('maize');

  const CropType(this.id);

  final String id;

  static CropType? fromId(String id) {
    for (final crop in values) {
      if (crop.id == id) return crop;
    }
    return null;
  }
}
