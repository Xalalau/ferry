package test.share;

import android.app.Activity;
import android.content.ClipData;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import java.util.ArrayList;

public final class SendActivity extends Activity {
    @Override protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        if (saved == null) {
            String kind = getIntent().getStringExtra("kind");
            boolean chooser = getIntent().getBooleanExtra("chooser", false);
            Intent send = new Intent(Intent.ACTION_SEND);
            if (!chooser) send.setPackage("com.max1874.ferry");
            if ("link".equals(kind)) {
                send.setType("text/plain").putExtra(Intent.EXTRA_TEXT, "https://example.test/receipt?item=123");
            } else if ("both".equals(kind)) {
                ArrayList<Uri> originals = new ArrayList<>();
                originals.add(FixtureProvider.RECEIPT);
                originals.add(FixtureProvider.PHOTO);
                send.setAction(Intent.ACTION_SEND_MULTIPLE).setType("*/*")
                    .putParcelableArrayListExtra(Intent.EXTRA_STREAM, originals)
                    .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                ClipData clip = ClipData.newUri(getContentResolver(), "Test files", originals.get(0));
                clip.addItem(new ClipData.Item(originals.get(1)));
                send.setClipData(clip);
            } else {
                Uri uri;
                if ("pdf".equals(kind) || "caption".equals(kind) || "clip".equals(kind)) uri = FixtureProvider.RECEIPT;
                else if ("photo".equals(kind)) uri = FixtureProvider.PHOTO;
                else throw new IllegalArgumentException("Unknown share kind");
                send.setType(getContentResolver().getType(uri)).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                if (!"clip".equals(kind)) send.putExtra(Intent.EXTRA_STREAM, uri);
                if ("caption".equals(kind)) {
                    String caption = "Private caption, do not forward";
                    send.putExtra(Intent.EXTRA_TEXT, caption);
                    ClipData clip = new ClipData("Receipt", new String[] {"application/pdf", "text/plain"},
                        new ClipData.Item(caption, null, null, uri));
                    // A metadata-only item must not invalidate the explicit stream or become an upload.
                    clip.addItem(new ClipData.Item("Another line of private metadata"));
                    send.setClipData(clip);
                } else {
                    send.setClipData(ClipData.newUri(getContentResolver(), "Test file", uri));
                }
            }
            startActivity(chooser ? Intent.createChooser(send, null) : send);
        }
        finish();
    }
}
