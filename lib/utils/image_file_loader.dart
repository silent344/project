import 'package:flutter/widgets.dart';

import 'image_file_loader_stub.dart'
    if (dart.library.io) 'image_file_loader_io.dart';

ImageProvider? getLocalFileImageProvider(String path) => getFileImageProvider(path);
