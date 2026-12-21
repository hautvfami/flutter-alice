class AliceFormDataFile {
  final String fileName;
  final String contentType;
  final int length;

  /// The form field name the file was sent under.
  final String name;

  const AliceFormDataFile(
    this.fileName,
    this.contentType,
    this.length, {
    this.name = '',
  });
}
