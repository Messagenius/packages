// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

package io.flutter.plugins.imagepicker;

import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Matrix;
import android.media.MediaMetadataRetriever;
import android.media.ThumbnailUtils;
import android.net.Uri;
import android.os.Build;
import android.util.Log;
import android.util.Size;
import android.webkit.MimeTypeMap;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.exifinterface.media.ExifInterface;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.util.Locale;

/** Reads the metadata and makes the thumbnail of a picked file. */
class PickedMediaReader {
  private static final String TAG = "PickedMediaReader";
  private static final int THUMBNAIL_QUALITY = 80;

  private final Context context;

  PickedMediaReader(@NonNull Context context) {
    this.context = context;
  }

  /**
   * Describes the file at {@code path}, copied from {@code uri}. A value that can't be read is left
   * null.
   */
  @NonNull
  PickedMediaResult read(@NonNull String path, @NonNull Uri uri, @Nullable Long thumbnailMaxSize) {
    String mimeType = readMimeType(path, uri);
    boolean isVideo = mimeType != null && mimeType.startsWith("video/");
    Long durationMs = null;
    long[] size = null;
    if (isVideo) {
      MediaMetadataRetriever retriever = new MediaMetadataRetriever();
      try {
        retriever.setDataSource(path);
        durationMs =
            parseLong(retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION));
        size =
            displaySize(
                parseLong(
                    retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH)),
                parseLong(
                    retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT)),
                parseLong(
                    retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)));
      } catch (RuntimeException e) {
        Log.w(TAG, "Cannot read video metadata", e);
      } finally {
        release(retriever);
      }
    } else {
      BitmapFactory.Options options = new BitmapFactory.Options();
      options.inJustDecodeBounds = true;
      BitmapFactory.decodeFile(path, options);
      // A resized image is re-encoded, so its format can differ from the picked one.
      if (options.outMimeType != null) {
        mimeType = options.outMimeType;
      }
      size =
          displaySize(
              (long) options.outWidth, (long) options.outHeight, (long) readRotationDegrees(path));
    }
    File file = new File(path);
    return new PickedMediaResult(
        path,
        uri.toString(),
        mimeType,
        durationMs,
        size == null ? null : size[0],
        size == null ? null : size[1],
        file.isFile() ? file.length() : null,
        thumbnailMaxSize == null
            ? null
            : writeThumbnail(path, uri, isVideo, thumbnailMaxSize.intValue()));
  }

  @Nullable
  private String readMimeType(@NonNull String path, @NonNull Uri uri) {
    try {
      String mimeType = context.getContentResolver().getType(uri);
      if (mimeType != null) {
        return mimeType;
      }
    } catch (RuntimeException e) {
      Log.w(TAG, "Cannot read MIME type of " + uri, e);
    }
    String extension = MimeTypeMap.getFileExtensionFromUrl(Uri.fromFile(new File(path)).toString());
    return MimeTypeMap.getSingleton().getMimeTypeFromExtension(extension.toLowerCase(Locale.ROOT));
  }

  @Nullable
  private String writeThumbnail(
      @NonNull String path, @NonNull Uri uri, boolean isVideo, int maxSize) {
    try {
      Bitmap bitmap = loadThumbnail(path, uri, isVideo, maxSize);
      if (bitmap == null) {
        return null;
      }
      File thumbnail =
          File.createTempFile("image_picker_thumbnail_", ".jpg", context.getCacheDir());
      try (FileOutputStream outputStream = new FileOutputStream(thumbnail)) {
        scaleToFit(bitmap, maxSize)
            .compress(Bitmap.CompressFormat.JPEG, THUMBNAIL_QUALITY, outputStream);
      }
      return thumbnail.getPath();
    } catch (IOException | RuntimeException e) {
      Log.w(TAG, "Cannot make thumbnail of " + uri, e);
      return null;
    }
  }

  /** Prefers the system thumbnail of {@code uri}, then makes one from the file at {@code path}. */
  @Nullable
  private Bitmap loadThumbnail(@NonNull String path, @NonNull Uri uri, boolean isVideo, int maxSize)
      throws IOException {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      Size size = new Size(maxSize, maxSize);
      try {
        return context.getContentResolver().loadThumbnail(uri, size, null);
      } catch (IOException | RuntimeException e) {
        Log.w(TAG, "No system thumbnail for " + uri, e);
      }
      File file = new File(path);
      return isVideo
          ? ThumbnailUtils.createVideoThumbnail(file, size, null)
          : ThumbnailUtils.createImageThumbnail(file, size, null);
    }
    return isVideo ? loadVideoFrame(path, maxSize) : loadImage(path, maxSize);
  }

  @Nullable
  private static Bitmap loadVideoFrame(@NonNull String path, int maxSize) {
    MediaMetadataRetriever retriever = new MediaMetadataRetriever();
    try {
      retriever.setDataSource(path);
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
        return retriever.getScaledFrameAtTime(
            -1, MediaMetadataRetriever.OPTION_CLOSEST_SYNC, maxSize, maxSize);
      }
      return retriever.getFrameAtTime();
    } finally {
      release(retriever);
    }
  }

  @Nullable
  private static Bitmap loadImage(@NonNull String path, int maxSize) {
    BitmapFactory.Options options = new BitmapFactory.Options();
    options.inJustDecodeBounds = true;
    BitmapFactory.decodeFile(path, options);
    options.inSampleSize = 1;
    while (Math.max(options.outWidth, options.outHeight) / (options.inSampleSize * 2) >= maxSize) {
      options.inSampleSize *= 2;
    }
    options.inJustDecodeBounds = false;
    Bitmap bitmap = BitmapFactory.decodeFile(path, options);
    int rotation = readRotationDegrees(path);
    if (bitmap == null || rotation == 0) {
      return bitmap;
    }
    Matrix matrix = new Matrix();
    matrix.postRotate(rotation);
    return Bitmap.createBitmap(bitmap, 0, 0, bitmap.getWidth(), bitmap.getHeight(), matrix, true);
  }

  @NonNull
  private static Bitmap scaleToFit(@NonNull Bitmap bitmap, int maxSize) {
    int longestSide = Math.max(bitmap.getWidth(), bitmap.getHeight());
    if (longestSide <= maxSize) {
      return bitmap;
    }
    float scale = (float) maxSize / longestSide;
    return Bitmap.createScaledBitmap(
        bitmap,
        Math.max(1, Math.round(bitmap.getWidth() * scale)),
        Math.max(1, Math.round(bitmap.getHeight() * scale)),
        true);
  }

  private static int readRotationDegrees(@NonNull String path) {
    try {
      return new ExifInterface(path).getRotationDegrees();
    } catch (IOException | RuntimeException e) {
      return 0;
    }
  }

  /** Returns {width, height} as displayed, or null if either is unknown. */
  @Nullable
  private static long[] displaySize(
      @Nullable Long width, @Nullable Long height, @Nullable Long rotationDegrees) {
    if (width == null || height == null || width <= 0 || height <= 0) {
      return null;
    }
    boolean rotated = rotationDegrees != null && rotationDegrees % 180 != 0;
    return rotated ? new long[] {height, width} : new long[] {width, height};
  }

  @Nullable
  private static Long parseLong(@Nullable String value) {
    if (value == null) {
      return null;
    }
    try {
      return Long.parseLong(value);
    } catch (NumberFormatException e) {
      return null;
    }
  }

  private static void release(@NonNull MediaMetadataRetriever retriever) {
    try {
      retriever.release();
    } catch (IOException | RuntimeException e) {
      Log.w(TAG, "Cannot release MediaMetadataRetriever", e);
    }
  }
}
