import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// A file part of a multipart request: [bytes] already in memory, or a [path]
/// on disk that is streamed, so a large upload is never held in memory.
/// [contentType] is a MIME type such as `image/jpeg`; without it the part is
/// sent as `application/octet-stream`.
class NetworkFileModel extends Equatable {
  const NetworkFileModel({
    required Uint8List this.bytes,
    required this.filename,
    this.contentType,
  }) : path = null;

  const NetworkFileModel.path(
    String this.path, {
    required this.filename,
    this.contentType,
  }) : bytes = null;

  final Uint8List? bytes;
  final String? path;
  final String filename;
  final String? contentType;

  @override
  List<Object?> get props => [bytes, path, filename, contentType];
}
