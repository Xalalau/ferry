package test.share;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.database.Cursor;
import android.database.MatrixCursor;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.provider.OpenableColumns;
import java.io.File;
import java.io.FileNotFoundException;
import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.StandardCopyOption;

public final class FixtureProvider extends ContentProvider {
    static final Uri RECEIPT = Uri.parse("content://test.share.files/Receipt.pdf");
    static final Uri PHOTO = Uri.parse("content://test.share.files/Photo.png");

    private File file(Uri uri) {
        if (!RECEIPT.equals(uri) && !PHOTO.equals(uri)) throw new IllegalArgumentException("Unknown fixture");
        return new File(getContext().getFilesDir(), uri.getLastPathSegment());
    }

    @Override public boolean onCreate() {
        for (Uri uri : new Uri[] {RECEIPT, PHOTO}) {
            File target = file(uri);
            try (InputStream in = getContext().getAssets().open(target.getName())) {
                Files.copy(in, target.toPath(), StandardCopyOption.REPLACE_EXISTING);
            } catch (IOException e) {
                throw new IllegalStateException(e);
            }
        }
        return true;
    }

    @Override public String getType(Uri uri) {
        if (RECEIPT.equals(uri)) return "application/pdf";
        if (PHOTO.equals(uri)) return "image/png";
        return null;
    }

    @Override public Cursor query(Uri uri, String[] projection, String selection, String[] args, String sort) {
        File target = file(uri);
        if (projection == null) projection = new String[] {OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE};
        MatrixCursor cursor = new MatrixCursor(projection, 1);
        MatrixCursor.RowBuilder row = cursor.newRow();
        for (String column : projection) {
            if (OpenableColumns.DISPLAY_NAME.equals(column)) row.add(target.getName());
            else if (OpenableColumns.SIZE.equals(column)) row.add(target.length());
            else row.add(null);
        }
        return cursor;
    }

    @Override public ParcelFileDescriptor openFile(Uri uri, String mode) throws FileNotFoundException {
        if (!"r".equals(mode)) throw new FileNotFoundException("Read only");
        return ParcelFileDescriptor.open(file(uri), ParcelFileDescriptor.MODE_READ_ONLY);
    }

    @Override public Uri insert(Uri uri, ContentValues values) { throw new UnsupportedOperationException(); }
    @Override public int delete(Uri uri, String selection, String[] args) { throw new UnsupportedOperationException(); }
    @Override public int update(Uri uri, ContentValues values, String selection, String[] args) {
        throw new UnsupportedOperationException();
    }
}
