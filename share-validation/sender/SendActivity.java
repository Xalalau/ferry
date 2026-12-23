package test.share;

import android.app.Activity;
import android.content.ClipData;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;

public final class SendActivity extends Activity {
    @Override protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        if (saved == null) {
            String kind = getIntent().getStringExtra("kind");
            Uri uri;
            if ("pdf".equals(kind)) uri = FixtureProvider.RECEIPT;
            else if ("photo".equals(kind)) uri = FixtureProvider.PHOTO;
            else throw new IllegalArgumentException("Expected pdf or photo");

            Intent send = new Intent(Intent.ACTION_SEND)
                .setPackage("com.max1874.ferry")
                .setType(getContentResolver().getType(uri))
                .putExtra(Intent.EXTRA_STREAM, uri)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            send.setClipData(ClipData.newUri(getContentResolver(), "Test file", uri));
            startActivity(send);
        }
        finish();
    }
}
